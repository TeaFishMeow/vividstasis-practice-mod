param([string]$Case='smoke',[int]$TimeoutSeconds=30)
$ErrorActionPreference='Stop'
if ($Case -notmatch '^[a-z0-9-]+$') { throw 'Invalid test case' }
$base = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\.tools\qa'))
$exe=Join-Path $base 'VSPTrainingQA.exe'
$win=Join-Path $base 'data.win'
if (-not (Test-Path -LiteralPath $win) -or -not (Test-Path -LiteralPath $exe)) { throw 'Build QA first' }
if (Get-Process -Name 'VSPTrainingQA' -ErrorAction SilentlyContinue | Where-Object { -not $_.HasExited }) { throw 'A QA run is still active' }
$log=Join-Path $base ("run-" + $Case + "-" + [DateTime]::Now.ToString('HHmmssfff') + '.log')
[IO.File]::WriteAllText((Join-Path $base 'testcase.txt'),$Case,[Text.Encoding]::ASCII)
$start = Start-Process -FilePath $exe -WindowStyle Hidden -WorkingDirectory $base -ArgumentList @('-game',('"' + $win + '"'),'-output',('"' + $log + '"'),'-inawindow','-vsptest',$Case) -PassThru
Write-Output ("QA pid " + $start.Id+"  "+$log)
if ($Case -eq 'keys-native') { & (Join-Path $PSScriptRoot 'native-keys.ps1') -Runner $start -LogFile $log }
$timer=[Diagnostics.Stopwatch]::StartNew()
$samples=New-Object 'System.Collections.Generic.List[string]'
$samples.Add("ms,private_bytes,working_set,cpu_ms")
while (-not ($finished=$start.WaitForExit(100)) -and $timer.Elapsed.TotalSeconds -lt $TimeoutSeconds) {
    $start.Refresh()
    if ($start.HasExited) { $finished=$true; break }
    try {
        $samples.Add(("{0},{1},{2},{3}" -f $timer.ElapsedMilliseconds,$start.PrivateMemorySize64,$start.WorkingSet64,[int]$start.TotalProcessorTime.TotalMilliseconds))
    } catch {
        if (-not $start.HasExited) { throw }
        $finished=$true
        break
    }
}
[IO.File]::WriteAllLines([IO.Path]::ChangeExtension($log,'csv'),$samples)
if (Test-Path -LiteralPath $log) {
    $content=Get-Content -LiteralPath $log
    $content | Select-String 'VSP QA|ERROR|gml_|FATAL|Failed|unhandled' | Select-Object -Last 100 | ForEach-Object { $_.Line }
    $content | Select-Object -Last 10
} else { Write-Output 'No log' }
if (-not $finished) {
    $start.Refresh()
    Write-Output ('QA still running, title '+$start.MainWindowTitle)
    exit 2
}
$exitCode=$start.ExitCode
$start.Dispose()
Write-Output ("Exit " + $exitCode)
if (($exitCode -ne 0) -or -not ($content -match 'VSP QA END') -or ($content -match 'VSP QA FAIL|Warning! - gml_Script_vsp_')) { exit 1 }
if ($Case.Contains('bench')) {
    $frames=Get-Item -LiteralPath (Join-Path $env:LOCALAPPDATA ("VSPTrainingQA\frames-"+$Case+".csv"))
    if ($frames.LastWriteTime -lt (Get-Item -LiteralPath $log).CreationTime) { throw 'Missing fresh samples' }
    Copy-Item -LiteralPath $frames.FullName -Destination ([IO.Path]::ChangeExtension($log,'frames.csv'))
}
exit 0
