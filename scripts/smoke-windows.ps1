# Run on a Windows test machine. No account secrets, installer or graphics device needed.
$ErrorActionPreference = 'Stop'
$build = Join-Path ([IO.Path]::GetTempPath()) ("NoelQC-" + [guid]::NewGuid().ToString("N"))
New-Item -Type Directory -Path $build | Out-Null
$prefix = 'https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_'
function Get-VerifiedPackage($filename, $sha) {
    $dest = Join-Path $build $filename
    Invoke-WebRequest -Uri ($prefix + $filename) -OutFile $dest
    if ((Get-FileHash -Algorithm SHA512 $dest).Hash -ne $sha) { throw "SHA512 mismatch $filename" }
    return $dest
}
function Invoke-SmokeTest($exe, $arguments, $logName) {
    $out = Join-Path $build ($logName + '.out')
    $err = Join-Path $build ($logName + '.err')
    $p = Start-Process -PassThru -Wait -NoNewWindow -FilePath $exe -ArgumentList $arguments -RedirectStandardOutput $out -RedirectStandardError $err
    Get-Content $out
    Get-Content $err
    if ($p.ExitCode -ne 0 -or (Select-String -Path $err,$out -Pattern 'SCRIPT ERROR:|^ERROR:|^FAIL ')) { throw "Test failed $logName" }
}
$editor = Get-VerifiedPackage 'win64.exe.zip' '83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993'
Expand-Archive $editor $build
$godot = Join-Path $build 'Godot_v4.7.2-stable_win64.exe'
New-Item -ItemType File -Path "$build/_sc_" | Out-Null
$tpz = Get-VerifiedPackage 'export_templates.tpz' 'ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079'
$templates = Join-Path $build 'editor_data/export_templates/4.7.2.stable'
New-Item -Type Directory -Path $templates -Force | Out-Null
$z = [IO.Compression.ZipFile]::OpenRead($tpz)
foreach ($name in 'windows_release_x86_64.exe','windows_release_x86_64_console.exe','version.txt') {
    [IO.Compression.ZipFileExtensions]::ExtractToFile($z.GetEntry("templates/$name"), "$templates/$name")
}
$z.Dispose()
Invoke-SmokeTest $godot '--headless --script tests/acceptance.gd' 'acceptance'
Invoke-SmokeTest $godot '--headless --fixed-fps 60 --script tests/studio2.gd' 'studio2'
Invoke-SmokeTest $godot '--headless --fixed-fps 60 --script tests/inspect.gd' 'character3'
Invoke-SmokeTest $godot '--headless --fixed-fps 60 --script tests/route2.gd' 'route2'
Invoke-SmokeTest $godot ('--headless --script scripts/pack.gd -- "'+$build+'/Noel.pck"') 'pack'
Copy-Item "$templates/windows_release_x86_64.exe" "$build/Noel.exe"
Invoke-SmokeTest "$build/Noel.exe" '--headless --quit-after 10' 'portable'
Invoke-SmokeTest $godot ('--headless --script scripts/projects.gd -- "'+$build+'"') 'nls'
Invoke-SmokeTest $godot ('--headless --script scripts/export.gd -- Windows "'+$build+'" "'+$build+'/Bosque.nls"') 'export'
$game = Get-ChildItem -Path "$build/Windows-*/Bosque_abandonado.exe" | Select-Object -First 1
if (!$game) { throw 'Game EXE missing' }
Invoke-SmokeTest $game.FullName '--headless --quit-after 30' 'game'
if (!(Select-String -Path "$build/game.out" -Pattern 'Noel runtime.*469')) { throw 'First area missing' }
Invoke-SmokeTest $godot ('--headless --script tests/deliver.gd -- "'+$build+'" Windows') 'export2'
$platformer = Get-ChildItem -Path "$build/Windows-*/Noel_Adventure.exe" | Select-Object -First 1
if (!$platformer) { throw 'Adventure EXE missing' }
Invoke-SmokeTest $platformer.FullName '--headless --quit-after 45' 'platformer'
if (!(Select-String -Path "$build/platformer.out" -Pattern 'Noel runtime.*Noel Adventure')) { throw 'Platformer scene missing' }
foreach ($test in 'canvas','progression','menus','drive','journey','route_ops','stop_scene','race_scene','race_plan','endurance','capsules','graphics','models','avenue','wizard','composition','worlds','lan_field','editor_visual','combat3d','updater','procedural_models') {
    Invoke-SmokeTest $godot ("--headless --fixed-fps 60 --script tests/"+$test+".gd") $test
}
Invoke-SmokeTest $godot '--headless --script tests/lan_room.gd' 'lan_room'
Invoke-SmokeTest $godot '--headless --script tests/combat_lan.gd' 'combat_lan'
Invoke-SmokeTest $godot ('--headless --script scripts/export.gd -- Windows "'+$build+'" "'+$build+'/NoelRacing.nls"') 'exportRace'
$race = Get-ChildItem -Path "$build/Windows-*/Noel_Racing*.exe" | Select-Object -First 1
if (!$race) { throw 'Race EXE missing' }
Invoke-SmokeTest $race.FullName '--headless --quit-after 45' 'racing'
if (!(Select-String -Path "$build/racing.out" -Pattern 'Noel runtime.*Noel Racing.*Carreras')) { throw 'Race scene missing' }
