$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
$lab=Join-Path $root 'lab\launch1';[void][IO.Directory]::CreateDirectory($lab)
$state=Get-Content -LiteralPath (Join-Path $root 'lab\install1\active.json') -Raw|ConvertFrom-Json
$translated=Get-ChildItem -LiteralPath (Join-Path $root 'lab\install1\versions') -Directory | Where-Object Name -Like '*translation*' | Select-Object -First 1 -ExpandProperty FullName
$native=Join-Path $lab 'appdata';$user=Join-Path $native ('Godot\app_userdata\Pok'+[char]233+'mon Battle Advanced');[void][IO.Directory]::CreateDirectory($user)
Copy-Item -LiteralPath (Join-Path (Split-Path $root) 'coop_localization25\fixtures\host.json') -Destination (Join-Path $user 'save.json')
$oldData=$env:APPDATA;$oldSilent=$env:PBA_AGENT_SILENT
try {
 $env:APPDATA=$native;$env:PBA_AGENT_SILENT='1'
 & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $translated 'Jogar.ps1') -Modo original -Validar
 if($LASTEXITCODE){throw 'Solo launch failed'}
 & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $state.directory 'Jogar.ps1') -Modo offline -Validar
 if($LASTEXITCODE){throw 'Offline co-op launch failed'}
 $solo=Get-Content -LiteralPath (Join-Path $user 'solo_result.json') -Raw|ConvertFrom-Json
 if(!$solo.passed){throw 'Solo assertions failed'}
 @{passed=$true;native_solo=$true;coop_offline=$true;isolated_appdata=$true;silent=$true;scope='existing launcher integration scripts, not GUI button automation'}|ConvertTo-Json|Set-Content -LiteralPath (Join-Path $root 'evidence\launch.json') -Encoding UTF8
} finally {$env:APPDATA=$oldData;$env:PBA_AGENT_SILENT=$oldSilent}
