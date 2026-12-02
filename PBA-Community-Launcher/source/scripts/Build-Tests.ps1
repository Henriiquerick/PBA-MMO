$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
$csc=Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$refs=@('/r:System.dll','/r:System.Core.dll','/r:System.Web.Extensions.dll','/r:System.Security.dll','/r:System.Net.Http.dll','/r:System.IO.Compression.dll','/r:System.IO.Compression.FileSystem.dll','/r:System.Windows.Forms.dll','/r:System.Drawing.dll')
$sources=@(Get-ChildItem -LiteralPath (Join-Path $root 'src') -Filter '*.cs' | ForEach-Object {$_.FullName})
foreach($test in @(@('TestMain.cs','TestMain','PBA-Tests.exe'),@('Access-Tests.cs','AccessTests','PBA-AccessTests.exe'),@('Install-Test.cs','InstallTest','PBA-InstallTests.exe'),@('Recovery-Test.cs','RecoveryTest','PBA-RecoveryTests.exe'))) {
 & $csc /nologo /target:exe ('/main:'+$test[1]) ('/out:'+(Join-Path $root ('bin\'+$test[2]))) @refs @sources (Join-Path $root ('tests\'+$test[0]))
 if($LASTEXITCODE){throw 'Test compilation failed'}
}
