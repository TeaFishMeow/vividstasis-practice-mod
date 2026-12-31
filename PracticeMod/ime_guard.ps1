param(
    [switch]$Once
)

Add-Type @'
using System;
using System.Runtime.InteropServices;

public static class VividStasisImeNative {
    [DllImport("imm32.dll", SetLastError = true)]
    public static extern IntPtr ImmAssociateContext(IntPtr hWnd, IntPtr hIMC);

    [DllImport("imm32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool ImmAssociateContextEx(IntPtr hWnd, IntPtr hIMC, uint dwFlags);

    [DllImport("user32.dll")]
    public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint processId);

    [DllImport("user32.dll")]
    public static extern IntPtr GetForegroundWindow();

    [DllImport("imm32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static extern bool ImmDisableIME(uint idThread);
}
'@

function Find-VividStasisProcess {
    Get-Process -Name @('VIVIDSTASIS', 'VSPTrainingQA') -ErrorAction SilentlyContinue |
        Select-Object -First 1
}

function Disable-VividStasisIme([IntPtr]$windowHandle, [int]$processId) {
    if ($windowHandle -eq [IntPtr]::Zero) {
        return
    }
    [uint32]$ownerPid = 0
    $threadId = [VividStasisImeNative]::GetWindowThreadProcessId($windowHandle, [ref]$ownerPid)
    if ($threadId -eq 0) {
        return
    }
    if ($processId -ne 0 -and $ownerPid -ne [uint32]$processId) { return }
    [void][VividStasisImeNative]::ImmDisableIME($threadId)
    [void][VividStasisImeNative]::ImmAssociateContextEx($windowHandle, [IntPtr]::Zero, 0x0010)
    [void][VividStasisImeNative]::ImmAssociateContext($windowHandle, [IntPtr]::Zero)
}

function Disable-VividStasisProcessIme($process) {
    if ($null -eq $process) { return }
    $targetProcessId = $process.Id
    Disable-VividStasisIme $process.MainWindowHandle $targetProcessId
    $foreground = [VividStasisImeNative]::GetForegroundWindow()
    if ($foreground -ne [IntPtr]::Zero) {
        if ($foreground -ne $process.MainWindowHandle) {
            Disable-VividStasisIme $foreground $targetProcessId
        }
    }
}

if ($Once) {
    $process = Find-VividStasisProcess
    if ($null -ne $process) {
        Disable-VividStasisProcessIme $process
        exit 0
    }
    exit 2
}

$missingCycles = 0
while ($true) {
    $process = Find-VividStasisProcess
    if ($null -eq $process) {
        $missingCycles++
        if ($missingCycles -ge 12) { exit 0 }
        Start-Sleep -Milliseconds 250
        continue
    }
    $missingCycles = 0
    Disable-VividStasisProcessIme $process
    Start-Sleep -Milliseconds 250
}
