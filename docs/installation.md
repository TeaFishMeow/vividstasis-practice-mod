# Windows installation and recovery

The supported game build is **6.2.2.2 [F3D3B703]**. The player ZIP uses Windows PowerShell 5.1, Windows Forms and the .NET Framework that ship with supported Windows systems. Python, a mod loader and a separate runtime are not required.

Allow about 6 GB of free space on the game drive. The installer keeps a verified original archive for future updates and restores.

## Install or update

1. Close vivid/stasis and wait for Steam updates or file verification to finish.
2. Download `vividstasis-practice-mod-v1.2.0.zip` and its matching `.sha256` sidecar from the Release page.
3. Verify the SHA-256 value and extract the ZIP to a separate folder.
4. Double-click `Install-Mod.cmd`.
5. Choose the Steam folder containing both `VIVIDSTASIS.exe` and `data.win`. **Detect Steam** scans the registry and `steamapps\libraryfolders.vdf`. Use **Browse...** when needed.
6. Select **Install / Update** and launch the game through Steam after it finishes.

The installer recognizes the original game and the v1.0.0, v1.1.0 and v1.2.0 practice archives. It always reconstructs the new archive from the verified original backup. The process does not read or edit the game's save directory.

## Check the download

Run this in the folder containing the ZIP.

```powershell
Get-FileHash -Algorithm SHA256 -LiteralPath .\vividstasis-practice-mod-v1.2.0.zip
```

Compare the result with the matching `.sha256` file. The scripts are unsigned. Use downloads from a source you trust. The launchers set the PowerShell execution policy for their own process and do not change the system policy.

## Verify and restore

**Verify Files** or `Verify-Mod.cmd` checks the package files, active game build, original backup and IME helper without changing the game directory.

**Restore Original** or `Uninstall-Mod.cmd` restores the verified `data.win.original.bak`. It removes only an unchanged IME helper installed by this Mod. A helper edited by the player is retained. It does not edit saves or keyboard settings.

If the backup is missing or damaged, move the invalid file aside and verify the game through Steam. Steam will restore the currently available version. Wait for a release that supports that version before installing again. Do not rename a patched archive to use as the original backup.

## IME protection

The game starts a hidden local helper while it is running. The helper checks the game process every 250 milliseconds, disables Windows IME association on the game thread, and retries when the fullscreen window handle changes. This protects against Pinyin candidate windows resizing the game or causing a fullscreen exit. Other applications and system input settings are not changed.

If Windows blocks PowerShell or the game folder is read-only, the helper can be unavailable. Check the installer log and use **Verify Files** after resolving the permission issue.