# Send a fixed test sequence to the QA runner's own window. It works in the
# background and never sends global keyboard input or changes foreground focus.
param([Diagnostics.Process]$Runner, [string]$LogFile)
$ErrorActionPreference = 'Stop'
if ($Runner.ProcessName -ne 'VSPTrainingQA') { throw 'Expected a QA runner' }
if (-not ('VspTestKeys' -as [type])) {
    Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class VspTestKeys {
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint pid);
    [DllImport("user32.dll")] static extern uint MapVirtualKey(uint key, uint map);
    [DllImport("user32.dll")] static extern bool PostMessage(IntPtr hwnd, uint msg, IntPtr wp, IntPtr lp);
    public static void Key(IntPtr hwnd, uint owner, uint vk, bool down) {
        uint pid;
        if (GetWindowThreadProcessId(hwnd, out pid)==0 || pid!=owner) throw new InvalidOperationException("Wrong QA window");
        int flags = unchecked((int)((MapVirtualKey(vk,0)<<16)|1u|(down ? 0u : 0xc0000000u)));
        if (!PostMessage(hwnd, down ? 256u : 257u, (IntPtr)vk, (IntPtr)flags)) throw new InvalidOperationException("QA input unavailable");
    }
}
'@
}
for ($attempt=0; $attempt -lt 300; $attempt++) {
    if ($Runner.HasExited) { return }
    if (Test-Path -LiteralPath $LogFile) {
        $record = Select-String -LiteralPath $LogFile -Pattern 'VSP QA INPUT (?:0x)?([0-9a-f]+)' | Select-Object -Last 1
        if ($record) {
            $hwnd = [IntPtr][Convert]::ToInt64($record.Matches[0].Groups[1].Value,16)
            foreach ($vk in 69,69,13,13,68,70,74,75,13,70) {
                if ($Runner.HasExited) { return }
                [VspTestKeys]::Key($hwnd, $Runner.Id, $vk, $true)
                Start-Sleep -Milliseconds 95
                if ($Runner.HasExited) { return }
                [VspTestKeys]::Key($hwnd, $Runner.Id, $vk, $false)
                Start-Sleep -Milliseconds 110
            }
            return
        }
    }
    Start-Sleep -Milliseconds 100
}
