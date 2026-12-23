# Noel Studio portable updater. Runs outside Godot so Windows can replace locked files.
[CmdletBinding()]
param(
    [ValidatePattern('^v0\.2\.0-alpha\.[0-9]+$')][string]$Tag,
    [int]$ParentPid=0,
    [switch]$Rollback,
    [string]$LocalBundle,
    [switch]$NoRestart
)
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
# Use the modules of this PowerShell engine, not paths inherited from pwsh/Python.
$env:PSModulePath=[IO.Path]::Combine($PSHOME,'Modules')
$root=$PSScriptRoot
$work=Join-Path $root '.noel-update'
$exe=Join-Path $root 'NoelGameStudioAI.exe'
$version=Join-Path $root 'version.json'
$result=Join-Path $root 'update-result.txt'
$lock=$null
$tx=$null
$changed=@()
$success=$false
Add-Type -AssemblyName System.IO.Compression.FileSystem
[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12

function Hash([string]$p) {
    # Stream the file using .NET; no Get-FileHash cmdlet or module discovery required.
    $algorithm=[Security.Cryptography.SHA256]::Create()
    try {
        $stream=[IO.File]::OpenRead($p)
        try { return [BitConverter]::ToString($algorithm.ComputeHash($stream)).Replace('-','').ToLowerInvariant() }
        finally { $stream.Dispose() }
    } finally { $algorithm.Dispose() }
}
function ManagedPath([string]$rel) {
    if ($rel -notmatch '^[A-Za-z0-9_ ./()+-]+$' -or $rel -match '(^|/)\.{1,2}(/|$)' -or $rel -match '//' -or $rel.StartsWith('/')) { throw "Invalid path: $rel" }
    if ($rel -notin @('NoelGameStudioAI.exe','NoelGameStudioAI.pck','NoelUpdate.ps1','THIRD_PARTY_NOTICES.md','INICIO.md','version.json') -and
        $rel -notmatch '^tools/(Godot\.exe|_sc_|uv\.exe|hardware\.exe|install\.py|noel_model\.py|noel_assets\.py|BLENDER-COPYING\.txt|prepare\.py|noel_worker\.py|windows\.lock|templates/[A-Za-z0-9_.-]+|llama/[A-Za-z0-9_.-]+)$' -and
        $rel -notmatch '^licenses/[A-Za-z0-9_ ./()+-]+$') { throw "Unmanaged path: $rel" }
    $p=$root
    foreach ($part in $rel.Split('/')) {
        $p=Join-Path $p $part
        if ((Test-Path -LiteralPath $p) -and ((Get-Item -LiteralPath $p -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "Link refused: $p" }
    }
    return $p
}
function GetAsset([string]$name,[string]$dest) {
    if ($name -notin @('SHA256SUMS.txt','NoelStudio-Update.json','NoelStudio-core.zip','NoelStudio-tools.zip')) { throw 'Unknown release asset' }
    if ($LocalBundle) { Copy-Item -LiteralPath (Join-Path $LocalBundle $name) -Destination $dest }
    else { Invoke-WebRequest -UseBasicParsing -TimeoutSec 600 -Uri "https://github.com/lsnoglos/noelgamestudioai/releases/download/$Tag/$name" -OutFile $dest }
}
function WriteFile($source,$dest) {
    $dir=Split-Path -Parent $dest
    [IO.Directory]::CreateDirectory($dir) | Out-Null
    $tmp="$dest.noel-update-tmp"
    $replaceBackup="$dest.noel-replace-bak"
    if ((Test-Path -LiteralPath $tmp) -or (Test-Path -LiteralPath $replaceBackup)) { throw "Temporary file already exists: $dest" }
    try {
        [IO.File]::Copy($source,$tmp,$false)
        if ([IO.File]::Exists($dest)) { [IO.File]::Replace($tmp,$dest,$replaceBackup)
            Remove-Item -LiteralPath $replaceBackup -Force }
        else { [IO.File]::Move($tmp,$dest) }
    } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force } }
}
function BackupFiles($paths,$folder) {
    $records=@()
    foreach ($rel in $paths) {
        $dest=ManagedPath $rel
        $exists=Test-Path -LiteralPath $dest -PathType Leaf
        if ($exists) {
            $backup=Join-Path $folder $rel
            [IO.Directory]::CreateDirectory((Split-Path -Parent $backup)) | Out-Null
            [IO.File]::Copy($dest,$backup,$false)
        }
        $records+=@{path=$rel;existed=$exists}
    }
    # An object envelope keeps the array shape consistent in Windows PowerShell 5.1 and pwsh.
    ConvertTo-Json -InputObject @{schema=1;files=@($records)} -Depth 4 | Set-Content -LiteralPath (Join-Path $folder 'records.json') -Encoding UTF8
}
function ReadBackup($folder) {
    $doc=ConvertFrom-Json -InputObject (Get-Content -LiteralPath (Join-Path $folder 'records.json') -Raw)
    # Also accept the unpublished Alpha 12/13 array format without pipeline enumeration.
    if ($doc -is [array]) { $doc=[PSCustomObject]@{schema=1;files=$doc} }
    if ($doc.schema -ne 1 -or $doc.files -isnot [array] -or $doc.files.Count -lt 1) { throw 'Invalid backup records' }
    $seen=@{}
    foreach ($row in $doc.files) {
        if ($row.path -isnot [string] -or $row.existed -isnot [bool] -or $seen.ContainsKey($row.path)) { throw 'Invalid backup file record' }
        $null=ManagedPath $row.path
        $seen[$row.path]=$true
        if ($row.existed -and !(Test-Path -LiteralPath (Join-Path $folder $row.path) -PathType Leaf)) { throw "Missing backup: $($row.path)" }
    }
    return $doc
}
function RestoreFiles($folder) {
    $doc=ReadBackup $folder
    foreach ($row in $doc.files) {
        $rel=[string]$row.path
        $dest=ManagedPath $rel
        if ($row.existed) { WriteFile (Join-Path $folder $rel) $dest }
        elseif (Test-Path -LiteralPath $dest -PathType Leaf) { Remove-Item -LiteralPath $dest -Force }
    }
}
try {
    if ($ParentPid -gt 0) {
        $p=Get-Process -Id $ParentPid -ErrorAction SilentlyContinue
        if ($p) { Wait-Process -Id $ParentPid -Timeout 60 }
    }
    if (!(Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'Not a portable Noel Studio installation' }
    if ((Test-Path -LiteralPath $work) -and ((Get-Item -LiteralPath $work -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'Update directory is a link' }
    [IO.Directory]::CreateDirectory($work) | Out-Null
    $lock=[IO.File]::Open((Join-Path $work 'lock'),[IO.FileMode]::OpenOrCreate,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)
    $tx=Join-Path $work ([Guid]::NewGuid().ToString('N'))
    $backup=Join-Path $tx 'backup'
    $stage=Join-Path $tx 'stage'
    [IO.Directory]::CreateDirectory($backup) | Out-Null
    [IO.Directory]::CreateDirectory($stage) | Out-Null
    $pointer=Join-Path $work 'previous.txt'
    $previousId=if (Test-Path -LiteralPath $pointer) { (Get-Content -LiteralPath $pointer -Raw).Trim() } else { "" }
    if ($Rollback) {
        $prev=(Get-Content -LiteralPath $pointer -Raw).Trim()
        if ($prev -notmatch '^[0-9a-f]{32}$') { throw 'Invalid backup' }
        $old=Join-Path (Join-Path $work $prev) 'backup'
        $doc=ReadBackup $old
        $paths=@()
        foreach ($row in $doc.files) { $paths+=@([string]$row.path) }
        BackupFiles $paths $backup
        $changed=$paths
        RestoreFiles $old
    } else {
        if (!$Tag) { throw 'Missing version' }
        $installed=Get-Content -LiteralPath $version -Raw | ConvertFrom-Json
        if ($installed.tag -notmatch '^v0\.2\.0-alpha\.[0-9]+$') { throw 'Unknown installed version' }
        if ([long]($Tag.Split('.')[-1]) -le [long]($installed.tag.Split('.')[-1])) { throw 'No newer version' }
        $mf=Join-Path $tx 'manifest.json'
        $sums=Join-Path $tx 'SHA256SUMS.txt'
        GetAsset 'SHA256SUMS.txt' $sums
        GetAsset 'NoelStudio-Update.json' $mf
        $line=@(Get-Content -LiteralPath $sums | Where-Object { $_ -match '^[a-fA-F0-9]{64}\s+NoelStudio-Update\.json$' })
        if ($line.Count -ne 1 -or (Hash $mf) -ne ($line[0] -split '\s+')[0].ToLowerInvariant()) { throw 'Manifest checksum mismatch' }
        $manifest=Get-Content -LiteralPath $mf -Raw | ConvertFrom-Json
        if ($manifest.schema -ne 1 -or $manifest.tag -ne $Tag -or @($manifest.groups).Count -ne 2) { throw 'Unsupported manifest' }
        $seen=@{}
        $seenGroups=@{}
        foreach ($group in $manifest.groups) {
            if ($group.name -notin @('core','tools') -or $seenGroups.ContainsKey($group.name) -or $group.asset -ne "NoelStudio-$($group.name).zip" -or $group.sha256 -notmatch '^[0-9a-f]{64}$' -or $group.bytes -le 0 -or $group.bytes -gt 2GB) { throw 'Invalid group' }
            $seenGroups[$group.name]=$true
            $needed=$false
            $different=@()
            $files=@{}
            foreach ($row in $group.files) {
                $rel=[string]$row.path
                $dest=ManagedPath $rel
                if ($rel -eq 'version.json' -or $seen.ContainsKey($rel) -or $row.sha256 -notmatch '^[0-9a-f]{64}$' -or $row.bytes -lt 0 -or $row.bytes -gt 2GB) { throw 'Invalid file record' }
                $seen[$rel]=$true
                $files[$rel]=$row
                if (!(Test-Path -LiteralPath $dest -PathType Leaf) -or (Get-Item -LiteralPath $dest).Length -ne $row.bytes -or (Hash $dest) -ne $row.sha256) { $needed=$true; $different+=@($rel) }
            }
            if (!$needed) { Write-Host "$($group.name): already current"; continue }
            $zip=Join-Path $tx $group.asset
            Write-Host "Downloading $($group.asset) ($([math]::Round($group.bytes/1MB,1)) MB)..."
            GetAsset $group.asset $zip
            if ((Get-Item -LiteralPath $zip).Length -ne $group.bytes -or (Hash $zip) -ne $group.sha256) { throw 'Update ZIP checksum mismatch' }
            $archive=[IO.Compression.ZipFile]::OpenRead($zip)
            try {
                $extracted=@{}
                foreach ($entry in $archive.Entries) {
                    $rel=$entry.FullName
                    if (!$files.ContainsKey($rel) -or $extracted.ContainsKey($rel) -or $entry.Length -ne $files[$rel].bytes) { throw 'Unexpected ZIP entry' }
                    $null=ManagedPath $rel
                    $dest=Join-Path $stage $rel
                    [IO.Directory]::CreateDirectory((Split-Path -Parent $dest)) | Out-Null
                    [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$dest,$false)
                    if ((Hash $dest) -ne $files[$rel].sha256) { throw 'Extracted file checksum mismatch' }
                    $extracted[$rel]=$true
                }
                if ($extracted.Count -ne $files.Count) { throw 'Incomplete ZIP' }
                $changed+=@($different)
            } finally { $archive.Dispose() }
        }
        if (!$seen.ContainsKey('NoelGameStudioAI.pck') -or !$seen.ContainsKey('NoelGameStudioAI.exe') -or !$seen.ContainsKey('NoelUpdate.ps1')) { throw 'Incomplete portable manifest' }
        $changed+=@('version.json')
        [IO.File]::WriteAllText((Join-Path $stage 'version.json'), (@{schema=1;tag=$Tag} | ConvertTo-Json), ([Text.UTF8Encoding]::new($false)))
        BackupFiles $changed $backup
        foreach ($rel in $changed) { WriteFile (Join-Path $stage $rel) (ManagedPath $rel) }
    }
    $id=Split-Path -Leaf $tx
    $next=Join-Path $tx 'pointer.txt'
    Set-Content -LiteralPath $next -Value $id -Encoding ASCII
    WriteFile $next $pointer
    $success=$true
    # Retain only the active backup; downloaded archives and extracted files are temporary.
    try {
        Remove-Item -LiteralPath $stage -Recurse -Force
        Get-ChildItem -LiteralPath $tx -Filter "*.zip" | Remove-Item -Force
        if ($previousId -match '^[0-9a-f]{32}$' -and $previousId -ne $id) {
            $oldTx=Join-Path $work $previousId
            if ((Test-Path -LiteralPath $oldTx) -and !((Get-Item -LiteralPath $oldTx -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) { Remove-Item -LiteralPath $oldTx -Recurse -Force }
        }
    } catch { Write-Warning "Temporary files retained: $($_.Exception.Message)" }
    $message=if ($Rollback) { 'Previous version restored.' } else { "Installed $Tag successfully." }
    Set-Content -LiteralPath $result -Value $message -Encoding UTF8
    Write-Host $message
} catch {
    $message=$_.Exception.Message
    if (!$success -and $tx -and $changed.Count -gt 0 -and (Test-Path -LiteralPath (Join-Path $tx 'backup/records.json'))) {
        try { RestoreFiles (Join-Path $tx 'backup'); $message+=" Previous files restored." }
        catch { $message+=" Rollback failed: $($_.Exception.Message). Backup: $tx"; $NoRestart=$true }
    }
    Write-Warning $message
    Set-Content -LiteralPath $result -Value "Update failed: $message" -Encoding UTF8
} finally {
    if ($lock) { $lock.Dispose() }
    if (!$NoRestart -and (Test-Path -LiteralPath $exe)) { Start-Process -FilePath $exe -WorkingDirectory $root }
}
if (!$success) { exit 1 }
exit 0
