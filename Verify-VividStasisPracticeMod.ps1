[CmdletBinding()]
param([string]$GamePath)
$installer = Join-Path $PSScriptRoot 'Install-VividStasisPracticeMod.ps1'
$args = @{ Mode = 'Verify' }
if ($GamePath) { $args.GamePath = $GamePath }
& $installer @args
