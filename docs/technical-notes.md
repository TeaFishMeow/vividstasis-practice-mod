# Build and test notes

## Scope

This build targets the Windows VM version recorded in [version.json](../PracticeMod/version.json). The installer reconstructs the archive from a verified original using a compressed XOR delta. It copies the large unchanged texture and audio ranges from the player's own installation. The final archive hash must match the manifest before replacement.

The quick editor registers one option at the front of Gameplay. It uses a separate GUI draw event because the stock settings list is drawn through several cameras. The four playable lanes are the game's `l2in` through `l5in` globals and `system` → `bindings` → `lane1` through `lane4` entries. Apply writes changed entries, reads them back, then updates the live values. The editor retains the original advanced settings entry and the game's keyboard, hold, bumper and controller input paths.

The practice controller defers to lane bindings. Practice scoring and persistence guards remain active only in a practice session. Optimization settings affect selected visual effects and texture residency.

## Developer build

Ordinary players use the Windows release ZIP. For a local development build, use your own compatible game files, a verified `data.win.original.bak`, Python 3.10+ and a compatible UndertaleModCli installation under `.tools\umt-cli`. Work in a separate copy of the game with this repository's `PracticeMod` directory at the root. Keep game files outside Git.

```powershell
python PracticeMod\build.py both
python PracticeMod\verify.py --all
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\PracticeMod\test\matrix.ps1 -Cases 'keys-native,keys,keys-reload,keys-normal,keys-gm-normal,keys-perf-balanced-normal,keys-perf-max-normal,settings-normal,controls-normal,gm-controls,pause,stress,cancel'
```

The test runner checks its save namespace before writing fixtures, disables Steam and presence initialization, and runs from `.tools\qa`. The keyboard tests use two paths.

- `keys-native` posts a fixed DFJK sequence to the test window after checking its process ID, then checks the engine's press, hold and release state. Focus is simulated for this background test. It does not type into the foreground application.
- `keys` supplies frame-specific input for conflicts, cancellation, loss of focus, remapping, and save checks. Run `keys-reload` immediately after it to verify persistence across a fresh process. The normal-mode cases continue into practice and back into normal scoring.

Run `python PracticeMod\pack.py` only after selecting a verified release candidate. It replaces the release delta and records the previous compatible hash. `python PracticeMod\manage.py verify` checks a reconstruction. `python PracticeMod\verify.py --installed` reopens an installed archive for a separate resource and code audit.

## Windows ZIP

From the repository root, use `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\release\build-release.ps1`. The builder reads an explicit allowlist, verifies the delta and IME helper, and writes a ZIP plus its SHA-256 sidecar. The player ZIP does not include the Python developer tools, test runner or game data.

Run `python release\test-package.py` on Windows to check the ZIP and exercise the real PowerShell operations against small synthetic fixtures. These tests require no game files.
