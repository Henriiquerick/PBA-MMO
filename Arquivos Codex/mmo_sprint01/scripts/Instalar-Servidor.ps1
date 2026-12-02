param([string]$Nome='PBA-Relay-Alpha',[int]$Porta=44330)
$ErrorActionPreference='Stop'
if($Porta -lt 1024 -or $Porta -gt 65535){throw 'Porta invalida'}
$path=Join-Path $PSScriptRoot 'server.json'
if(Test-Path -LiteralPath $path){throw 'server.json ja existe; preserve certificado/convites. Edite a configuracao existente.'}
# Private TLS key stays in the current user's Windows certificate store.
$cert=New-SelfSignedCertificate -DnsName $Nome -CertStoreLocation Cert:\CurrentUser\My -KeyAlgorithm RSA -KeyLength 3072 -HashAlgorithm SHA256 -KeyExportPolicy NonExportable -NotAfter (Get-Date).AddYears(1)
$sha=[Security.Cryptography.SHA256]::Create()
try{$pin=-join($sha.ComputeHash($cert.RawData)|ForEach-Object {$_.ToString('x2')})}finally{$sha.Dispose()}
$config=@{bind='0.0.0.0';port=$Porta;certificate_thumbprint=$cert.Thumbprint;protocol='pba-consolidation-2.4';min_client='2.5.0';max_connections=16;max_rooms=4;idle_seconds=60;invites=@{}}
[IO.File]::WriteAllText($path,($config|ConvertTo-Json -Depth 6),[Text.UTF8Encoding]::new($false))
$public=@{server='CONFIGURE_PUBLIC_DNS_OR_IP';port=$Porta;pin=$pin;protocol='pba-consolidation-2.4'}
[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'server-public.json'),($public|ConvertTo-Json),[Text.UTF8Encoding]::new($false))
Write-Host 'Servidor configurado. Chave TLS privada no armazenamento Windows deste usuario. Nao abra portas antes de criar convites.'
Write-Host ('Fingerprint publico SHA256: '+$pin)
