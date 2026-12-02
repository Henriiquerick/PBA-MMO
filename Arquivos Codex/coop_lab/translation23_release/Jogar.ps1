param([ValidateSet('menu','host','guest','offline','original')][string]$Modo='menu',[string]$IP='',[int]$Porta=24620,[string]$Perfil='coop',[ValidateRange(1,3)][int]$Slot=1,[switch]$Validar,[switch]$DiagnosticoAudio)
$ErrorActionPreference='Stop'
$lock=$null
try {
    if($DiagnosticoAudio -and $Validar) { throw 'Use DiagnosticoAudio OU Validar.' }
    if($Perfil -notmatch '^[A-Za-z0-9_-]{1,40}$') { throw 'Nome de perfil invalido.' }
    if($Porta -lt 1024 -or $Porta -gt 65535) { throw 'Porta invalida.' }
    if($Modo -eq 'guest' -and !$IP) { $IP=Read-Host 'IP do anfitriao no Radmin VPN' }
    if($Modo -eq 'guest') {
        $address=$null
        if(![Net.IPAddress]::TryParse($IP,[ref]$address)) { throw 'Informe um IP valido do Radmin VPN.' }
    }
    $record=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'installation.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $pack=Join-Path $PSScriptRoot 'PokemonBattleAdvanced.pck'
    if((Get-FileHash -LiteralPath $pack -Algorithm SHA256).Hash.ToLowerInvariant() -ne $record.coop_pack_sha256) { throw 'PCK restaurado ou alterado. Use o EXE direto ou instale em outra pasta.' }
    if($record.translation_only -and $Modo -ne 'original') { throw 'Instalacao somente de traducao: abra Jogar-Sozinho.bat.' }
    if($Modo -ne 'original') {
    $data=Join-Path $PSScriptRoot ('userdata\'+$Perfil)
    [void][IO.Directory]::CreateDirectory($data)
    $lock=[IO.File]::Open((Join-Path $data 'profile.lock'),[IO.FileMode]::OpenOrCreate,[IO.FileAccess]::ReadWrite,[IO.FileShare]::ReadWrite)
    try { $lock.Lock(0,1) } catch { throw 'Este perfil ja esta aberto. Feche a outra instancia.' }
    $relative='Godot\app_userdata\Pok'+[char]233+'mon Battle Advanced'
    $user=Join-Path $data $relative
    [void][IO.Directory]::CreateDirectory($user)
    $personal=Join-Path $env:APPDATA $relative
    if($true) {
        foreach($name in @('key_bindings.cfg','settings.cfg','audio.cfg')) {
            $from=Join-Path $personal $name;$to=Join-Path $user $name
            if((Test-Path -LiteralPath $from) -and !(Test-Path -LiteralPath $to)) { [IO.File]::Copy($from,$to,$false) }
        }
    }
    }
    $logs=Join-Path $PSScriptRoot 'logs';[void][IO.Directory]::CreateDirectory($logs)
    $runId=(Get-Date -Format 'yyyyMMdd-HHmmss-ffff')+'-'+[Guid]::NewGuid().ToString('N').Substring(0,10)
    $log=Join-Path $logs ($Modo+'-'+$runId+'.log')
    if($Validar -and $Modo -notin @('offline','original')) { throw 'Validar exige Modo offline e um perfil de teste.' }
    $arguments=@()
    if($env:PBA_AGENT_SILENT -eq '1' -or $Validar -or $DiagnosticoAudio) { $arguments+=@('--audio-driver','Dummy') }
    if($DiagnosticoAudio) { if($Modo -ne 'original') { throw 'DiagnosticoAudio exige Modo original.' };$arguments+='--mod-audio-smoke' }
    if($Validar) { $arguments+='--headless' }
    $arguments+='--'
    $arguments+='--coop-run-id='+$runId
    if($Modo -eq 'menu') { $arguments+='--coop-menu' }
    elseif($Modo -ne 'original') { $arguments+=@('--coop-campaign',('--coop-role='+$Modo),('--coop-ip='+$IP),('--coop-port='+$Porta),'--coop-start=save',('--coop-slot='+($Slot-1))) }
    if($Modo -ne 'original') { $arguments+='--native-save-root='+$personal }
    $arguments+='--mod-preferences='+(Join-Path $PSScriptRoot 'mod-preferences.cfg')
    if($Validar) { $arguments+= $(if($Modo -eq 'original') {'--mod-solo-smoke'} else {'--coop-persist-smoke'}) }
    $previousAppData=$env:APPDATA
    try {
        if($Modo -ne 'original') { $env:APPDATA=$data }
        if($DiagnosticoAudio) {
            $diagnostic=Join-Path $logs ('audio-diagnostic-'+(Get-Date -Format 'yyyyMMdd-HHmmss-ffff'))
            $diagnosticUser=Join-Path $diagnostic ('Godot\app_userdata\Pok'+[char]233+'mon Battle Advanced')
            [void][IO.Directory]::CreateDirectory($diagnosticUser)
            $nativeUser=Join-Path $previousAppData ('Godot\app_userdata\Pok'+[char]233+'mon Battle Advanced')
            foreach($name in @('audio.cfg','settings.cfg')) {
                $nativeFile=Join-Path $nativeUser $name
                if(Test-Path -LiteralPath $nativeFile) { [IO.File]::Copy($nativeFile,(Join-Path $diagnosticUser $name),$false) }
            }
            $env:APPDATA=$diagnostic
        }
        $start=New-Object Diagnostics.ProcessStartInfo
        $start.FileName=Join-Path $PSScriptRoot 'PokemonBattleAdvanced.exe'
        $start.WorkingDirectory=$PSScriptRoot
        $start.Arguments=($arguments | ForEach-Object { '"'+$_+'"' }) -join ' '
        $start.UseShellExecute=$false
        $start.RedirectStandardOutput=$true
        $start.RedirectStandardError=$true
        $start.StandardOutputEncoding=[Text.Encoding]::UTF8
        $start.StandardErrorEncoding=[Text.Encoding]::UTF8
        $process=New-Object Diagnostics.Process
        $process.StartInfo=$start
        [void]$process.Start()
        $stdout=$process.StandardOutput.ReadToEndAsync()
        $stderr=$process.StandardError.ReadToEndAsync()
        $process.WaitForExit()
        $result=$process.ExitCode
        $header='[pba-run] version=consolidation-2.3 mode='+$Modo+' run_id='+$runId+[Environment]::NewLine
        [IO.File]::WriteAllText($log,$header+$stdout.Result+$stderr.Result,(New-Object Text.UTF8Encoding($false)))
        [IO.File]::Copy($log,(Join-Path $logs ($Modo+'.log')),$true)
        $process.Dispose()
    } finally { $env:APPDATA=$previousAppData }
    Write-Host "Log: $log"
    if($result) { throw "O jogo encerrou com codigo $result. Use Coletar-Logs.bat." }
} catch { Write-Error $_.Exception.Message;exit 1 } finally { if($lock) {$lock.Dispose()} }
