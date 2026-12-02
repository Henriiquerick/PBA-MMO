$ErrorActionPreference='Stop'
$exe=Join-Path $PSScriptRoot 'PBA-Relay.exe';$config=Join-Path $PSScriptRoot 'server.json';$pidFile=Join-Path $PSScriptRoot 'server-process.json'
if(!(Test-Path -LiteralPath $config)){throw 'Execute Instalar-Servidor.bat primeiro'}
if(Test-Path -LiteralPath $pidFile){$record=Get-Content -LiteralPath $pidFile -Raw|ConvertFrom-Json;$existing=Get-Process -Id $record.pid -ErrorAction SilentlyContinue;if($existing -and $existing.Path -eq $exe){throw 'Servidor ja aberto'}}
[void][IO.Directory]::CreateDirectory((Join-Path $PSScriptRoot 'logs'))
$run=Get-Date -Format 'yyyyMMdd-HHmmss-ffff'
$p=Start-Process -FilePath $exe -ArgumentList ('"'+$config+'"') -WorkingDirectory $PSScriptRoot -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $PSScriptRoot ('logs\server-'+$run+'.out.log')) -RedirectStandardError (Join-Path $PSScriptRoot ('logs\server-'+$run+'.err.log'))
Start-Sleep -Milliseconds 700
if($p.HasExited){throw 'Servidor encerrou. Confira logs de erro.'}
@{pid=$p.Id;started=$p.StartTime.ToUniversalTime().ToString('o');exe=$exe}|ConvertTo-Json|Set-Content -LiteralPath $pidFile -Encoding UTF8
Write-Host ('Relay iniciado, PID '+$p.Id)
