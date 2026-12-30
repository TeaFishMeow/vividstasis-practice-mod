[CmdletBinding()]
param(
    [string]$Version = 'v1.0.0',
    [string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$Repo = Split-Path -Parent $PSScriptRoot
if (-not $OutputDirectory) { $OutputDirectory = $PSScriptRoot }
$Manifest = Get-Content -Raw -LiteralPath (Join-Path $Repo 'PracticeMod\version.json') | ConvertFrom-Json
$Stage = Join-Path $OutputDirectory ("stage-$Version")
$Zip = Join-Path $OutputDirectory ("vividstasis-practice-mod-$Version.zip")
$HashFile = "$Zip.sha256"

if (Test-Path -LiteralPath $Stage) { Remove-Item -LiteralPath $Stage -Recurse -Force }
if (Test-Path -LiteralPath $Zip) { Remove-Item -LiteralPath $Zip -Force }
if (Test-Path -LiteralPath $HashFile) { Remove-Item -LiteralPath $HashFile -Force }

New-Item -ItemType Directory -Force -Path $Stage, (Join-Path $Stage 'PracticeMod') | Out-Null
$rootFiles = @(
    'README-FIRST.txt',
    'README.md',
    'NOTICE.md',
    'Install-Mod.cmd',
    'Uninstall-Mod.cmd',
    'Verify-Mod.cmd',
    'Install-VividStasisPracticeMod.ps1',
    'Uninstall-VividStasisPracticeMod.ps1',
    'Verify-VividStasisPracticeMod.ps1'
)
foreach ($file in $rootFiles) { Copy-Item -LiteralPath (Join-Path $Repo $file) -Destination (Join-Path $Stage $file) }
foreach ($file in @('practice.delta', 'version.json')) {
    Copy-Item -LiteralPath (Join-Path $Repo "PracticeMod\$file") -Destination (Join-Path $Stage "PracticeMod\$file")
}

$zipRoot = Join-Path $OutputDirectory "vividstasis-practice-mod-$Version"
if (Test-Path -LiteralPath $zipRoot) { Remove-Item -LiteralPath $zipRoot -Recurse -Force }
Move-Item -LiteralPath $Stage -Destination $zipRoot
Compress-Archive -Path (Join-Path $zipRoot '*') -DestinationPath $Zip -CompressionLevel Optimal
Remove-Item -LiteralPath $zipRoot -Recurse -Force

$zipHash = (Get-FileHash -LiteralPath $Zip -Algorithm SHA256).Hash.ToLowerInvariant()
"$zipHash  $(Split-Path -Leaf $Zip)" | Set-Content -LiteralPath $HashFile -Encoding ascii
Write-Host "Built $Zip"
Write-Host "Game build $($Manifest.version)"
Write-Host "ZIP SHA256 $zipHash"
