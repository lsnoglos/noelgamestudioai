$ErrorActionPreference="Stop"
$kit="$env:RUNNER_TEMP/player"
$rom="$env:RUNNER_TEMP/test"
$base="https://github.com/godotengine/godot/releases/download/4.7.2-stable"
curl.exe -fsSL --retry 3 "$base/Godot_v4.7.2-stable_win64.exe.zip" -o "$kit/g.zip"
if ((Get-FileHash "$kit/g.zip" -Algorithm SHA512).Hash -ne "83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993") {throw "Godot"}
Expand-Archive "$kit/g.zip" $kit
& ./retro/install.ps1 "$kit/runtime"
Copy-Item "$env:RUNNER_TEMP/diagnostic/Noel.z64" "$kit/blue.z64"
if ($LASTEXITCODE) {throw "IPL3"}
& "$kit/Godot_v4.7.2-stable_win64_console.exe" --headless --script tests/retro.gd -- $rom $kit "$kit/runtime/data" Windows "$kit/blue.z64"
if ($LASTEXITCODE) {throw "Godot test"}
foreach ($i in 0,1,2) {
    if ($i -eq 2) { $env:WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS="--use-angle=swiftshader" }
    $exe=Get-Content "$rom/$i.txt"
    $game=Join-Path (Split-Path $exe) game
    $process=Start-Process -FilePath $exe -ArgumentList '--check' -PassThru
    if (!$process.WaitForExit(90000)) { $process.Kill() }
    if (Test-Path "$game/browser.log") {Get-Content "$game/browser.log" | Select-Object -Last 24}
    if (Test-Path "$game/error.txt") { Get-Content "$game/error.txt" }
    if (!(Test-Path "$game/started.txt")) { throw "Fallo al arrancar $i" }
    Copy-Item "$game/screen.png" "$env:RUNNER_TEMP/win$i.png"
    Write-Host "Player initialized $i"
}
