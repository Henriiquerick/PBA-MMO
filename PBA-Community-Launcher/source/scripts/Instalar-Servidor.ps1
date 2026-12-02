param([string]$Nome='PBA-Relay-Alpha',[int]$Porta=44330)
$ErrorActionPreference='Stop'
if($Porta -lt 1024 -or $Porta -gt 65535){throw 'Porta invalida'}
$path=Join-Path $PSScriptRoot 'server.json'
function Salvar-Publico($Certificate,[int]$Port) {
 $hash=[Security.Cryptography.SHA256]::Create()
 try{$finger=-join($hash.ComputeHash($Certificate.RawData)|ForEach-Object {$_.ToString('x2')})}finally{$hash.Dispose()}
 $publicPath=Join-Path $PSScriptRoot 'server-public.json';$hostName='CONFIGURE_PUBLIC_DNS_OR_IP'
 if(Test-Path -LiteralPath $publicPath){$oldPublic=Get-Content -LiteralPath $publicPath -Raw -Encoding UTF8|ConvertFrom-Json;if($oldPublic.server){$hostName=$oldPublic.server}}
 [IO.File]::WriteAllText($publicPath,(@{server=$hostName;port=$Port;pin=$finger;protocol='pba-consolidation-2.4'}|ConvertTo-Json),[Text.UTF8Encoding]::new($false))
}
$existing=$null
if(Test-Path -LiteralPath $path){
 $existing=Get-Content -LiteralPath $path -Raw -Encoding UTF8|ConvertFrom-Json
 $current=Get-Item -LiteralPath ('Cert:\CurrentUser\My\'+$existing.certificate_thumbprint) -ErrorAction SilentlyContinue
 if($current -and $current.HasPrivateKey -and $current.NotAfter -gt (Get-Date).AddDays(7)){
  $existing.port=$Porta
  [IO.File]::WriteAllText($path,($existing|ConvertTo-Json -Depth 10),[Text.UTF8Encoding]::new($false))
  Salvar-Publico $current $Porta
  Write-Host 'Configuracao atualizada; certificado e credenciais existentes preservados.'
  exit 0
 }
}
# Private TLS key stays in the current user's Windows certificate store.
$cert=New-SelfSignedCertificate -DnsName $Nome -CertStoreLocation Cert:\CurrentUser\My -KeyAlgorithm RSA -KeyLength 3072 -HashAlgorithm SHA256 -KeyExportPolicy NonExportable -NotAfter (Get-Date).AddYears(1)
$sha=[Security.Cryptography.SHA256]::Create()
try{$pin=-join($sha.ComputeHash($cert.RawData)|ForEach-Object {$_.ToString('x2')})}finally{$sha.Dispose()}
$config=@{bind='0.0.0.0';port=$Porta;certificate_thumbprint=$cert.Thumbprint;protocol='pba-consolidation-2.4';min_client='2.5.0';max_connections=16;max_rooms=4;idle_seconds=60;invites=@{}}
if($existing){$config=$existing;$config.certificate_thumbprint=$cert.Thumbprint;$config.port=$Porta}
[IO.File]::WriteAllText($path,($config|ConvertTo-Json -Depth 6),[Text.UTF8Encoding]::new($false))
$public=@{server='CONFIGURE_PUBLIC_DNS_OR_IP';port=$Porta;pin=$pin;protocol='pba-consolidation-2.4'}
[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'server-public.json'),($public|ConvertTo-Json),[Text.UTF8Encoding]::new($false))
Write-Host 'Servidor configurado. Chave TLS privada no armazenamento Windows deste usuario. Gere o codigo no painel antes de liberar acesso externo.'
Write-Host ('Fingerprint publico SHA256: '+$pin)
