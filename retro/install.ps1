param([string]$Destination)
$ErrorActionPreference = 'Stop'
$zip = Join-Path ([IO.Path]::GetTempPath()) ("noel-" + [Guid]::NewGuid() + ".7z")
try {
    $seven = Join-Path $env:ProgramFiles "7-Zip/7z.exe"
    if (!(Test-Path $seven)) { $seven = (Get-Command 7z.exe -ErrorAction SilentlyContinue).Source }
    if (!$seven) { throw "Instala 7-Zip para extraer los componentes." }
    curl.exe -fsSL --retry 3 'https://github.com/EmulatorJS/EmulatorJS/releases/download/v4.2.3/4.2.3.7z' -o $zip
    if ($LASTEXITCODE -or (Get-FileHash $zip -Algorithm SHA256).Hash -ne '07d451bc06fa3ad04ab30d9b94eb63ac34ad0babee52d60357b002bde8f3850b') { throw "Archivo de EmulatorJS no verificado." }
    & $seven x -y "-o$Destination" $zip data/loader.js "data/emulator.min.*" "data/compression/*" "data/cores/fceumm-*" "data/cores/snes9x-*" "data/cores/mupen64plus_next-*" "data/cores/reports/*.json"
    if ($LASTEXITCODE -or !(Test-Path "$Destination/data/cores/fceumm-wasm.data")) { throw "Instalación incompleta." }
} finally {
    Remove-Item $zip -Force -ErrorAction SilentlyContinue
}
