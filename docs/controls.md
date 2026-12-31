# In-game controls

## Song setup

Open an ordinary single-player song and select **Practice Mode** below **Gauge Type**. Choose **ON / NO SCORE** before selecting **START PRACTICE**.

The following options belong to the current practice session.

| Option | Values | Effect |
| --- | --- | --- |
| Adaptive Speed | OFF, GENTLE, TRAINING, AGGRESSIVE | Uses a hit-based charge bar to change the transport speed |
| Speed Range | STANDARD, WIDE, EXTREME | Sets the minimum and maximum practice speed |
| Fixed Scroll Speed | OFF, ON | Keeps visual note movement at the speed used when practice starts |

Adaptive Speed starts at half charge. A.CRITICAL and CRITICAL add a small amount, GREAT removes a small amount, and GOOD, FAILED or a missed hold remove more. A full bar increases speed by one step. An empty bar decreases speed by one step. Each profile has its own step size and cooldown so the change remains readable during dense sections.

## Practice transport

| Input | Action |
| --- | --- |
| Click the time bar | Seek to the clicked time |
| Drag the time bar | Preview the chart, including holds crossing the playhead |
| Release after a normal drag | Start from the previewed time |
| Shift + drag | Set an A-B loop in either direction and start from A |
| Shift + click | Set A, then set B |
| Ctrl + click, right-click the time bar or CLEAR | Clear the loop |
| Left / Right | Seek backward or forward by 5 seconds |
| Hold Shift + Left / Right | Pause and move slowly and continuously. All seven lane cursors and held-note state are rebuilt each frame |
| Space | Pause or resume |
| `[` / `]` or `-` / `+` | Change speed by 0.05x |
| Hold Shift while changing speed | Change speed by 0.25x |
| Click the speed readout | Reset to 1.00x |
| Quick Restart | Return to A when a loop exists, otherwise return to the song start |
| Esc | Open the game's native pause menu |

A seek outside the A-B range clears the loop. A normal drag previews notes while the audio is frozen, then starts immediately on release.

Lane bindings take priority over practice shortcuts. If Space or an arrow is assigned to a lane, use the mouse controls in the upper left and the bottom buttons.

## Lane Keys

Open **Settings → Gameplay → Lane Keys** at the top of the Gameplay tab. With the default menu bindings, press `E` twice from the first settings tab, then press Enter twice to begin recording.

1. Choose **Set all** and press four keys from left to right. A duplicate leaves the current lane selected.
2. Edit one lane by selecting its keycap and pressing Enter. Choosing another lane's key swaps the two.
3. Try the new layout before saving. The keycaps light while held.
4. Choose **Apply** to save or **Cancel** to discard the edit. **Reset** selects `S D J K` and still requires Apply.

Esc or right-click during capture restores the draft from before that recording. Losing focus cancels a partial recording. The editor supports letters, digits, number pad keys, common punctuation, arrows and Space. Confirm, Back and enabled Quick Restart keys remain reserved.

## Optimization

Use **Settings → Video / Performance → Optimization Mode**.

- **Off** keeps the original preload and visual effects
- **Balanced** reduces particle density, glow buffers and selected texture residency
- **Maximum** also skips selected gameplay post-processing and additional particles

Loading art on demand can cause a short delay when entering a story scene. The performance mode does not change chart timing, scoring or save behavior.