param([string]$Repositorio='', [string]$Tag='mmo011-alpha1', [string]$VersaoMod='2.5.1-alpha.1',[string]$VersaoLauncher='0.1.1',[string]$ChavePrivada='', [string]$AcessoOficial='')
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
if(!$Repositorio){$cfg=Get-Content -LiteralPath (Join-Path $root 'config\distribution.json') -Raw|ConvertFrom-Json;$Repositorio=$cfg.repository}
if($Repositorio -notmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$'){throw 'Mantenedor: configure o repositorio REAL em config/distribution.json ou passe -Repositorio owner/repo. Nenhum endereco sera inventado.'}
if(!$ChavePrivada){$ChavePrivada=Join-Path $env:LOCALAPPDATA 'PBA-Publisher\signing.dpapi'}
if(!(Test-Path -LiteralPath $ChavePrivada)){throw 'Chave de assinatura ausente. Use a chave original protegida no Windows; nao gere outra por release.'}
& (Join-Path $PSScriptRoot 'Build.ps1') -Version $VersaoLauncher;if($LASTEXITCODE){throw 'Build falhou'}
if(!(Test-Path -LiteralPath (Join-Path $root 'game_patch\distribuicao.json'))){python (Join-Path $PSScriptRoot 'Prepare-Game.py') --runtime (Join-Path $root 'lab\runtime011b');if($LASTEXITCODE){throw 'Patch falhou'}}
$publisher=Join-Path $root 'bin\PBA-Publisher.exe'
[void][IO.Directory]::CreateDirectory((Join-Path $root 'artifacts'))
if($AcessoOficial){
 $raw=[IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $AcessoOficial).Path)
 $accessSig=Join-Path $root 'artifacts\access.sig'; & $publisher sign $ChavePrivada $AcessoOficial $accessSig
 if($LASTEXITCODE){throw 'Assinatura de acesso falhou'}
 @{payload=[Convert]::ToBase64String($raw);signature=([IO.File]::ReadAllText($accessSig)).Trim()}|ConvertTo-Json|Set-Content -LiteralPath (Join-Path $root 'config\official.pba-access') -Encoding UTF8
}
python (Join-Path $PSScriptRoot 'Prepare-Release.py') --repository $Repositorio --tag $Tag --version $VersaoMod --launcher-version $VersaoLauncher
if($LASTEXITCODE){throw 'Assets falharam'}
$publisher=Join-Path $root 'bin\PBA-Publisher.exe';$manifest=Join-Path $root 'artifacts\pba-update.json';$sig=Join-Path $root 'artifacts\pba-update.sig'
& $publisher sign $ChavePrivada $manifest $sig;if($LASTEXITCODE){throw 'Assinatura falhou'}
& $publisher verify (Join-Path $root 'config\trusted-key.xml') $manifest $sig;if($LASTEXITCODE){throw 'Verificacao falhou'}
Copy-Item -LiteralPath (Join-Path $root 'docs\CHANGELOG.md') -Destination (Join-Path $root 'artifacts\CHANGELOG.md')
python (Join-Path $PSScriptRoot 'Package.py');if($LASTEXITCODE){throw 'Pacotes falharam'}
Write-Host 'Pronto para REVISAO. Nada publicado. Assets obrigatorios: pba-update.json, pba-update.sig, pba-mod-2.5.1.zip, pba-launcher-0.1.1.zip.'
Write-Host 'A publicacao exige aprovacao do mantenedor. Siga GUIA_PUBLICACAO.md.'
