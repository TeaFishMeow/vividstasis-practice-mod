# Windows installation and recovery

The supported Steam game build is **6.2.2.2 [F3D3B703]**. The installer uses Windows PowerShell 5.1, Windows Forms and the .NET Framework. No Python, mod loader or separate runtime download is needed. Allow about 6 GB free on the game drive for the original backup and temporary build.

## Install or update

1. Close vivid/stasis and wait for any Steam downloads or verification to finish.
2. From [Releases](https://github.com/TeaFishMeow/vividstasis-practice-mod/releases/latest) download the named `vividstasis-practice-mod-v1.1.0.zip` and the matching `.sha256` file. The source archives are for developers.
3. Check the hash below, then extract the ZIP to a separate folder and double-click **Install-Mod.cmd**.
4. Check the automatically selected Steam installation. **Detect Steam** scans the Steam registry and `steamapps\libraryfolders.vdf`. Use the dropdown or **Browse...** to choose the folder containing both `VIVIDSTASIS.exe` and `data.win`.
5. Choose **Install / Update**. The installer recognizes the original build, v1.0.0 and v1.1.0. It rebuilds from the verified original even when upgrading. Keep `data.win.original.bak` for future upgrades and restores.
6. Launch from Steam. Open **Settings → Gameplay → Lane Keys** to set your layout. Look for **Practice Mode** in single-player song setup. See [controls](controls.md).

## Check the download

Run this in the directory containing the ZIP and compare the result with the value in its `.sha256` file.

```powershell
Get-FileHash -Algorithm SHA256 -LiteralPath .\vividstasis-practice-mod-v1.1.0.zip
```

The scripts are unsigned. Use only downloads you trust. The launchers set the PowerShell execution policy for their own process. They do not change the system policy.

## Files and recovery

**Verify Files** or `Verify-Mod.cmd` checks package files, the active game build and any existing backup without creating files in the game directory. On v1.1.0 it also checks the installed IME helper.

- The installer creates a verified `data.win.original.bak` on the first installation, then replaces `data.win` only after checking the generated file. It places `PracticeMod\ime_guard.ps1` and a small ownership receipt in the game folder when necessary. A different pre-existing helper stops installation.
- **Restore Original** or `Uninstall-Mod.cmd` restores the original archive and retains the backup. It removes only an unchanged helper installed by this installer. It never edits game saves or your keyboard settings. To restore SDJK, choose **Reset → Apply** before uninstalling.
- If the backup is missing or damaged, move any invalid backup aside and verify the game files through Steam. Steam will restore the currently available game version. If that version differs, wait for a compatible release. Do not rename a patched archive to stand in for a backup.
- For an unknown `data.win`, check the game build and other installed mods. Avoid stacking multiple data archive replacements. Close the game and pause updates before retrying.

The IME helper runs while the game is open and targets the game window. If the system blocks PowerShell or the game directory is read-only, the installer or helper may be unavailable on that device.
