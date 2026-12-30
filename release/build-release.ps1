[CmdletBinding()]
param(
    [ValidatePattern('^v\d+\.\d+\.\d+$')][string]$Version = 'v1.1.0',
    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$repo = Split-Path -Parent $PSScriptRoot
if (-not $OutputDirectory) { $OutputDirectory = $PSScriptRoot }
$directory = [IO.Directory]::CreateDirectory($OutputDirectory).FullName
$manifest = Get-Content -Raw -LiteralPath (Join-Path $repo 'PracticeMod\version.json') | ConvertFrom-Json
$zip = Join-Path $directory ("vividstasis-practice-mod-$Version.zip")
$files = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'package-manifest.txt')
foreach ($entry in $files) {
    if ($entry -notmatch '^(?:[a-zA-Z0-9_.-]+/)*[a-zA-Z0-9_.-]+$' -or $entry.Contains('..') -or
        $entry -match '\.(win|exe|dll|dat|vsd|mp3|ogg|wav|mp4|bak)$') { throw "Invalid package path $entry" }
    if (-not [IO.File]::Exists((Join-Path $repo $entry))) { throw "Missing $entry" }
}
if (@($files | Sort-Object -Unique).Count -ne $files.Count) { throw 'Duplicate ZIP entry' }
foreach ($item in @(@('practice.delta',$manifest.delta),@('ime_guard.ps1',$manifest.ime_guard))) {
    $path = Join-Path $repo ('PracticeMod\' + $item[0])
    if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $item[1]) { throw "Checksum mismatch in $path" }
}
# Build only from the reviewed allowlist. Do not stage, recurse over or remove
# a user-supplied directory. Use a fixed entry time for reproducible archives.
$temp = Join-Path $directory ("vsp-" + [Guid]::NewGuid().ToString('N') + '.tmp')
try {
    $archive = [IO.Compression.ZipFile]::Open($temp, 'Create')
    try {
        foreach ($entry in $files) {
            $level = if ($entry -match '\.(png|delta)$') { 'NoCompression' } else { 'Optimal' }
            $file = $archive.CreateEntry($entry, $level)
            $file.LastWriteTime = [DateTimeOffset]::new(2000,1,1,0,0,0,[TimeSpan]::Zero)
            $source = [IO.File]::OpenRead((Join-Path $repo $entry))
            try {
                $target = $file.Open()
                try { $source.CopyTo($target) } finally { $target.Dispose() }
            } finally { $source.Dispose() }
        }
    } finally { $archive.Dispose() }
    $hash = (Get-FileHash -LiteralPath $temp -Algorithm SHA256).Hash.ToLowerInvariant()
    [IO.File]::Copy($temp, $zip, $true)
    [IO.File]::WriteAllText("$zip.sha256", "$hash  $([IO.Path]::GetFileName($zip))" + [char]10, [Text.Encoding]::ASCII)
} finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp }
}
Write-Output "Built $zip for $($manifest.version)"
Write-Output "ZIP SHA256 $hash"
