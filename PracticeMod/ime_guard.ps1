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
    public static extern uint GetWindowThreadProcessId(IntPtr hWnd, IntPtr processId);
}
'@

function Find-VividStasisProcess {
    Get-Process -Name @('VIVIDSTASIS', 'VSPTrainingQA') -ErrorAction SilentlyContinue |
        Where-Object { $_.MainWindowHandle -ne 0 } |
        Select-Object -First 1
}

function Disable-VividStasisIme([IntPtr]$windowHandle) {
    if ($windowHandle -eq [IntPtr]::Zero) {
        return
    }
    [void][VividStasisImeNative]::ImmAssociateContextEx($windowHandle, [IntPtr]::Zero, 0x0010)
    [void][VividStasisImeNative]::ImmAssociateContext($windowHandle, [IntPtr]::Zero)
}

if ($Once) {
    $process = Find-VividStasisProcess
    if ($null -ne $process) {
        Disable-VividStasisIme $process.MainWindowHandle
        exit 0
    }
    exit 2
}

while ($true) {
    $process = Find-VividStasisProcess
    if ($null -eq $process) {
        exit 0
    }
    Disable-VividStasisIme $process.MainWindowHandle
    Start-Sleep -Milliseconds 250
}
