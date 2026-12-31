# Build and test notes

## Scope

This build targets the Windows game version recorded in `PracticeMod/version.json`. The installer reconstructs the archive from a verified original using a compressed XOR delta. Large unchanged texture and audio ranges are copied from the player's installation. The generated archive must match the manifest before replacement.

The practice controller owns only a session while a player is inside Practice Mode. The session stores the selected adaptive profile, speed range, fixed-scroll flag, current speed, charge bar, A-B markers and lane cursor tables. It is destroyed on return to song select. The original score, achievement, progression and save paths remain guarded.

The slow seek path uses the same `vsp_seek` and `vsp_index_lanes` routines as mouse preview. This keeps all seven `nextNote` cursors, pressed holds and visual feedback synchronized. Fixed Scroll Speed stores the chart's starting scroll multiplier, then compensates it by the active practice rate after every transport refresh.

Adaptive Speed is routed from `vsp_judge`, which receives the original judgement value before the practice score bypass. CRITICAL values add a small amount of charge. weaker judgements and misses reduce charge. A threshold crossing changes speed with a profile-specific step and cooldown. The rate clamp is session-local, so ordinary play keeps the original bounds.

The IME helper disables IME association on the game thread and retries the foreground window after a fullscreen handle change. It exits after the game process has disappeared for a short grace period.

## Developer build

Ordinary players should use the Windows release ZIP. For a local development build, use compatible game files, a verified `data.win.original.bak`, Python 3.10+ and `UndertaleModCli.exe` under `.tools\umt-cli`. Keep game files outside Git.

```powershell
python PracticeMod\build.py both
python PracticeMod\verify.py --all
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\PracticeMod\test\matrix.ps1 -Cases 'controls-normal,controls-gm,shift-seek,adaptive-normal,adaptive-gm,speed-range,fixed-scroll'
```

The test runner uses the isolated `.tools\qa` save namespace and checks that practice files remain byte-identical. The new cases cover slow seeking, adaptive speed in both audio engines, extended speed bounds and fixed scroll compensation.

Run `python PracticeMod\pack.py` only after selecting a verified release candidate. It records the current practice hash and preserves the full chain of compatible prior practice hashes in `legacy_practice_hashes`.

## Windows ZIP

From the repository root, run `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\release\build-release.ps1 -Version v1.2.0`. The builder uses an explicit allowlist and verifies the delta and IME helper before writing the archive and SHA-256 sidecar.

Run `python release\test-package.py` on Windows to check the exact file list and exercise the PowerShell installer against small synthetic fixtures. The test does not require game files.