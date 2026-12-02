param([string]$Id='', [string]$Sala='', [ValidateSet('host','guest')][string]$Papel='guest')
$ErrorActionPreference='Stop'
if(!$Id){$Id=Read-Host 'ID individual (letras/numeros/_/-)'}
if(!$Sala){$Sala=Read-Host 'Sala compartilhada pelos dois jogadores'}
if($Id -notmatch '^[A-Za-z0-9_-]{1,40}$' -or $Sala -notmatch '^[A-Za-z0-9_-]{1,40}$'){throw 'ID ou sala invalida'}
$path=Join-Path $PSScriptRoot 'server.json';$cfg=Get-Content -LiteralPath $path -Raw -Encoding UTF8|ConvertFrom-Json
if($cfg.invites.PSObject.Properties.Name -contains $Id){throw 'ID ja existe. Nao substituir convite silenciosamente.'}
$rng=[Security.Cryptography.RandomNumberGenerator]::Create();$bytes=New-Object byte[] 32
try{$rng.GetBytes($bytes)}finally{$rng.Dispose()}
$token=[Convert]::ToBase64String($bytes)
$sha=[Security.Cryptography.SHA256]::Create()
try{$hash=-join($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($token))|ForEach-Object {$_.ToString('x2')})}finally{$sha.Dispose()}
$cfg.invites|Add-Member -MemberType NoteProperty -Name $Id -Value @{token_sha256=$hash;room=$Sala;role=$Papel;enabled=$true}
$tmp=$path+'.new';[IO.File]::WriteAllText($tmp,($cfg|ConvertTo-Json -Depth 8),[Text.UTF8Encoding]::new($false));[IO.File]::Replace($tmp,$path,$path+'.bak')
Write-Host 'Convite individual. Entregue por canal privado; nao inclua em feedback/logs:'
Write-Host ('ID: '+$Id+' | Sala: '+$Sala+' | Papel: '+$Papel)
Write-Host ('Chave (exibida somente agora): '+$token)
Write-Host 'Reinicie o relay para carregar os convites. Para revogar: enabled=false em server.json e reinicie.'
