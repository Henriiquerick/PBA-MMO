$ErrorActionPreference='Stop'
$path=Join-Path $PSScriptRoot 'server-process.json'
if(!(Test-Path -LiteralPath $path)){Write-Host 'Nenhum processo registrado';exit 0}
$record=Get-Content -LiteralPath $path -Raw -Encoding UTF8|ConvertFrom-Json
$p=Get-Process -Id $record.pid -ErrorAction SilentlyContinue
if($p){if($p.Path -ne (Join-Path $PSScriptRoot 'PBA-Relay.exe') -or $p.StartTime.ToUniversalTime().ToString('o') -ne $record.started){throw 'PID foi reutilizado. Nada encerrado.'};Stop-Process -InputObject $p}
Write-Host 'Relay encerrado. Saves pertencem aos clientes e nao foram tocados.'
