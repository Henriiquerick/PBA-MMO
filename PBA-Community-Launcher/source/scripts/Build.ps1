param([string]$PrivateKeyPath='', [switch]$CreatePublisherKey,[string]$Version='0.1.1')
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
$out=Join-Path $root 'bin';[void][IO.Directory]::CreateDirectory($out)
if($Version -notmatch '^\d+\.\d+\.\d+$'){throw 'Use versao numerica Major.Minor.Patch'}
$sourceVersion='using System.Reflection;'+[Environment]::NewLine+'[assembly: AssemblyVersion("'+$Version+'.0")]'+[Environment]::NewLine+'[assembly: AssemblyFileVersion("'+$Version+'.0")]'+[Environment]::NewLine+'namespace PbaCommunity {public static class BuildInfo {public const string Version="'+$Version+'";}}'
[IO.File]::WriteAllText((Join-Path $root 'src\Version.cs'),$sourceVersion,[Text.UTF8Encoding]::new($false))
$csc=Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$refs=@('/r:System.dll','/r:System.Core.dll','/r:System.Web.Extensions.dll','/r:System.Security.dll','/r:System.Net.Http.dll','/r:System.IO.Compression.dll','/r:System.IO.Compression.FileSystem.dll','/r:System.Windows.Forms.dll','/r:System.Drawing.dll')
$sources=@(Get-ChildItem -LiteralPath (Join-Path $root 'src') -Filter '*.cs' | ForEach-Object {$_.FullName})
& $csc /nologo /optimize+ /target:exe /main:PbaCommunity.Publisher ('/out:'+(Join-Path $out 'PBA-Publisher.exe')) @refs @sources
if($LASTEXITCODE){throw 'Publisher compile failed'}
if($CreatePublisherKey) {
 if(!$PrivateKeyPath){throw 'Pass an explicit key path OUTSIDE repository/distribution.'}
 $full=[IO.Path]::GetFullPath($PrivateKeyPath)
 if($full.StartsWith((Split-Path $root)+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)){throw 'Private key must be outside workspace/repository'}
 & (Join-Path $out 'PBA-Publisher.exe') keygen $full (Join-Path $root 'config\trusted-key.xml')
 if($LASTEXITCODE){throw 'Key generation failed'}
}
$key=Join-Path $root 'config\trusted-key.xml'
if(!(Test-Path -LiteralPath $key)){throw 'Generate or provision trusted PUBLIC signing key first.'}
& $csc /nologo /optimize+ /target:winexe /main:PbaCommunity.LauncherMain ('/resource:'+$key+',trusted-key.xml') ('/out:'+(Join-Path $out 'PBA-Community-Launcher.exe')) @refs @sources
if($LASTEXITCODE){throw 'Launcher compile failed'}
& $csc /nologo /optimize+ /target:exe /main:PbaCommunity.ServerMain ('/out:'+(Join-Path $out 'PBA-Relay.exe')) @refs @sources
if($LASTEXITCODE){throw 'Relay compile failed'}
& $csc /nologo /optimize+ /target:winexe /main:PbaCommunity.AdminMain ('/resource:'+$key+',trusted-key.xml') ('/out:'+(Join-Path $out 'PBA-Server-Admin.exe')) @refs @sources
if($LASTEXITCODE){throw 'Admin compile failed'}
& $csc /nologo /optimize+ /target:exe /main:PbaCommunity.Bootstrap ('/resource:'+$key+',trusted-key.xml') ('/out:'+(Join-Path $out 'PBA-Bootstrap.exe')) @refs @sources
if($LASTEXITCODE){throw 'Bootstrap compile failed'}
Write-Host 'Build complete: native Windows .NET Framework executables, no game assets.'
