param([string]$OutDir)
$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force $OutDir | Out-Null
$version = "1.0.2903.40"
nuget install Microsoft.Web.WebView2 -Version $version -OutputDirectory "$env:RUNNER_TEMP/wv" -NonInteractive -Source https://api.nuget.org/v3/index.json
if ($LASTEXITCODE) { throw "WebView2 SDK" }
$pkg = "$env:RUNNER_TEMP/wv/Microsoft.Web.WebView2.$version"
$ref = "$pkg/lib/net462"
$cs = "$env:WINDIR/Microsoft.NET/Framework64/v4.0.30319/csc.exe"
& $cs /nologo /target:winexe /platform:x64 "/out:$OutDir/Player.exe" /r:System.Windows.Forms.dll /r:System.Drawing.dll "/r:$ref/Microsoft.Web.WebView2.Core.dll" "/r:$ref/Microsoft.Web.WebView2.WinForms.dll" "$PSScriptRoot\windows.cs"
if ($LASTEXITCODE) { throw "C# player" }
Copy-Item "$ref/Microsoft.Web.WebView2.Core.dll","$ref/Microsoft.Web.WebView2.WinForms.dll","$pkg/runtimes/win-x64/native/WebView2Loader.dll" $OutDir
Get-ChildItem $pkg -Filter "*LICENSE*" -File | Select-Object -First 1 | Copy-Item -Destination "$OutDir/WebView2-LICENSE.txt"
Get-ChildItem $OutDir
