param(
    [Parameter(Mandatory=$true)][string]$Cases,
    [int]$TimeoutSeconds=90
)
$ErrorActionPreference='Stop'
if ($Cases -notmatch '^[a-z0-9-]+(,[a-z0-9-]+)*$') { throw 'Invalid test list' }
$failures=@()
foreach ($caseName in $Cases.Split(',')) {
    Write-Output ("Running " + $caseName)
    $lines=& (Join-Path $PSScriptRoot 'run.ps1') -Case $caseName -TimeoutSeconds $TimeoutSeconds
    $result=$LASTEXITCODE
    if ($result -ne 0) {
        $lines | Select-Object -Last 26
        $failures+=$caseName
        if ($result -eq 2) { break }
    } else {
        $lines | Select-String 'QA pid |QA BENCH |QA loader tasks|QA FAIL|QA END|QA draw surface' | ForEach-Object { $_.Line } | Select-Object -Unique
    }
}
if ($failures.Count -gt 0) { throw ('Failed cases '+($failures -join ', ')) }
Write-Output 'All cases passed'
