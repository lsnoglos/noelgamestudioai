$ErrorActionPreference = 'Stop'
$tools = Join-Path ([IO.Path]::GetTempPath()) ("NoelLab-" + [guid]::NewGuid().ToString("N"))
New-Item -Type Directory -Path $tools | Out-Null
$ProgressPreference = "SilentlyContinue"
Invoke-WebRequest -Uri 'https://github.com/astral-sh/uv/releases/download/0.13.15/uv-x86_64-pc-windows-msvc.zip' -OutFile "$tools/uv.zip"
if ((Get-FileHash "$tools/uv.zip").Hash -ne 'acd56d3aa1f34368c52f7f5d3230abdf3e17f43247c396c0096821f5219b5c6c') { throw 'uv SHA-256 mismatch' }
Expand-Archive "$tools/uv.zip" $tools
Copy-Item scripts/install.py,laboratory_3d/prepare.py,laboratory_3d/noel_worker.py,laboratory_3d/windows.lock $tools
& "$tools/uv.exe" run --no-config --no-project --managed-python --python 3.12.10 "$tools/install.py" TripoSR
if ($LASTEXITCODE) {
    if (Test-Path "$tools/install.log") { Get-Content "$tools/install.log" -Tail 35 }
    throw 'TripoSR installation failed'
}
$z=[IO.Compression.ZipFile]::OpenRead("$tools/lab/tripo.zip")
[IO.Compression.ZipFileExtensions]::ExtractToFile($z.GetEntry('TripoSR-107cefdc244c39106fa830359024f6a2f1c78871/examples/captured.jpeg'), "$tools/captured.jpeg")
$z.Dispose()
Write-Output "Reconstructing verified sample"
& "$tools/lab/venv/Scripts/python.exe" "$tools/lab/noel_worker.py" "$tools/captured.jpeg" "$tools/reconstruction.glb" 64
if ($LASTEXITCODE -or !(Test-Path "$tools/reconstruction.glb")) { throw 'Failed to reconstruct' }
