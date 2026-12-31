# Changelog

## v1.2.0 · 2026-12-31

- Added Shift plus Left or Right slow continuous seeking. Seeking freezes playback and rebuilds all seven lane cursors and active holds.
- Added Adaptive Speed with Off, Gentle, Training and Aggressive profiles, a visible charge bar, hit-based gain and loss, thresholds, steps and cooldowns.
- Added Standard, Wide and Extreme practice ranges. Extreme supports 0.10x through 5.00x.
- Added Fixed Scroll Speed so audio and practice time can change without changing visual note movement.
- Added menu controls below Practice Mode. The three new controls are session-only and do not write to `system`, `profile` or score files.
- Hardened the IME helper for fullscreen window recreation and game-thread IME association. Pinyin candidate windows no longer resize the game window or bring back the fullscreen exit failure.
- Preserved direct upgrade support for v1.0.0 and v1.1.0 with a complete legacy hash chain.
- Added QA cases for slow seek, adaptive speed in both audio engines, speed ranges and fixed scroll compensation.

## v1.1.0 · 2026-12-31

- Added Lane Keys at the top of Settings → Gameplay. Rebind one lane, record four keys, test them and apply or cancel. Reset selects SDJK.
- Preserved the stock keyboard settings, long-note inputs, bumper checks and independent menu controls.
- Added clickable pause and five-second seek controls. Practice shortcuts defer to custom lanes.
- Fixed Steam library discovery and direct upgrades from v1.0.0. Verification is read-only.
- Included the missing IME helper in the Windows player ZIP. The installer protects existing scripts and restores the verified original on request.
- Added keyboard and installer regression tests and in-game screenshots.

## v1.0.0 · 2026-12-31

- Added Practice Mode with no-score isolation.
- Added speed control, seek, preview dragging, A-B loops, keyboard transport and pause control.
- Added IME candidate-window resize protection.
- Added Off, Balanced and Maximum optimization modes.
- Added a Windows GUI installer with automatic Steam detection.
- Added verified installation, restore, file status checks, release packaging and documentation.