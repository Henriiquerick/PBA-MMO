$ErrorActionPreference='Stop'
$cfg=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'server.json') -Raw -Encoding UTF8|ConvertFrom-Json
$public=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'server-public.json') -Raw -Encoding UTF8|ConvertFrom-Json
$tmp=Join-Path $PSScriptRoot 'diagnostic-local.json'
try{@{server='127.0.0.1';port=$cfg.port;pin=$public.pin}|ConvertTo-Json|Set-Content -LiteralPath $tmp -Encoding UTF8;& (Join-Path $PSScriptRoot 'PBA-Relay.exe') --status $tmp;if($LASTEXITCODE){throw 'Relay local indisponivel'};Get-NetTCPConnection -LocalPort $cfg.port -ErrorAction SilentlyContinue|Select-Object State,LocalAddress,LocalPort;Write-Host 'Teste local apenas. Conectividade externa precisa de teste em outra rede.'}finally{if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp}}
