# Installation guide

## Recommended method

Download the ZIP from GitHub Releases and extract it to a temporary folder. Double-click `Install-Mod.cmd` to open the graphical installer.

The installer searches the Steam installation registry and `libraryfolders.vdf`. It also has a `Browse...` button for portable Steam libraries or custom paths.

The selected folder must contain both `VIVIDSTASIS.exe` and `data.win`. The installer verifies the supported build before changing anything. It creates `data.win.original.bak` only after the original hash matches the release manifest.

## What gets changed

Only the game's `data.win` is replaced. The original file is retained as `data.win.original.bak`. The installer does not install a DLL, inject a process, change Steam launch options, or touch save files.

## Recovery

Use `Uninstall-Mod.cmd` to restore the verified original file. Steam file verification can also restore the original game files. After Steam updates the game, use the Release that matches the new supported version.

## Manual verification

Use `Verify-Mod.cmd` or the `Verify Files` button. The check accepts the original build, the current practice build, and the recorded previous practice build.

## PowerShell policy

The included CMD launchers call PowerShell with `-ExecutionPolicy Bypass` for this process only. No policy is changed permanently. The installer uses Windows PowerShell and the .NET Framework classes already present on supported Windows installations.
