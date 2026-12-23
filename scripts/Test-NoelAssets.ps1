# Run next to an extracted portable editor or specify -Studio explicitly.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$Studio,
    [switch]$InstallBlender,
    [switch]$InstallTripo,
    [string]$Photo
)
$ErrorActionPreference = "Stop"
$tools = Join-Path (Resolve-Path -LiteralPath $Studio) 'tools'
$blender = Join-Path $tools 'blender/blender.exe'
function Install-NoelDependency([string]$Name) {
    & (Join-Path $tools 'uv.exe') run --no-config --no-project --managed-python --python 3.12.10 (Join-Path $tools 'install.py') $Name
    if ($LASTEXITCODE -ne 0) { throw "Fallo del instalador de $Name. Ver tools/install.log" }
}
if ($InstallBlender) { Install-NoelDependency 'Blender' }
if ($InstallTripo) { Install-NoelDependency 'TripoSR' }
if (!(Test-Path -LiteralPath $blender)) { throw 'Instala Blender desde Modelos 3D o agrega -InstallBlender.' }
$dest = Join-Path $env:TEMP ("NoelAssetTest-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $dest | Out-Null
$kind = 'robot'
if ($Photo) {
    $kind = 'photo'
    $python = Join-Path $tools 'lab/venv/Scripts/python.exe'
    & $python (Join-Path $tools 'lab/noel_worker.py') (Resolve-Path -LiteralPath $Photo).Path (Join-Path $dest 'source.glb') 96
    if ($LASTEXITCODE -ne 0) { throw 'Fallo de TripoSR' }
}
@{kind=$kind;quality=0;style='natural'} | ConvertTo-Json | Set-Content (Join-Path $dest 'job.json') -Encoding ascii
& $blender -b --factory-startup -t 4 --disable-autoexec --python-exit-code 1 --python (Join-Path $tools 'noel_assets.py') -- $dest
if ($LASTEXITCODE -ne 0) { throw "Fallo de Blender. Revisa $dest" }
$info = Get-Content (Join-Path $dest 'report.json') -Raw | ConvertFrom-Json
foreach ($platform in 'pc','android') {
    $file = Join-Path $dest "$platform.glb"
    if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $info.$platform.sha256) { throw 'Hash incorrecto' }
    if ($info.$platform.faces -lt 1) { throw 'Malla vacia' }
}
if ($kind -eq 'robot' -and $info.pc.clips.Count -lt 1) { throw 'Falta la animacion' }
"PASS $dest"
