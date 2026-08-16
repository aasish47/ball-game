# Input handling changes in `test.sh`

## Summary

This document explains the input-handling problem observed in `test.sh`, what I changed, why I chose that approach, and how the new logic works. It also documents configuration options and how to test the behavior.

File: [EXPLAIN_INPUT_HANDLING.md](EXPLAIN_INPUT_HANDLING.md)

## Problem (what was before)

- Original behavior: `move_paddle()` directly changed paddle positions whenever a key event was read. The input reader wrote each raw key press into a temporary file, which the main loop drained every frame.
- Terminal key autorepeat: when a user holds a key (e.g. `w`) the terminal emits repeated keypress events. However, many terminals and OSes interrupt that autorepeat when a different key is pressed (for example pressing an arrow key while still holding `w`). When that interruption happened the script stopped receiving `w` repeats, so the paddle stopped moving even though the user was still physically holding `w`.
- Effect: pressing and holding `w`, then pressing the Up arrow, could cause the left paddle's movement to stop because the second keypress effectively interrupted the OS-level repeat stream.

## Design goals

- Make paddles continue to move as the user expects when holding a key, even if another keypress briefly appears and interrupts terminal key-repeat.
- Avoid complex platform-specific terminal hacks; choose a simple, robust approach that works across typical macOS / Linux terminals.
- Provide both a short "hold-frame" persistence mode (preserve movement for a small number of frames after the last key event) and a sticky/toggle mode (toggle continuous movement on/off per paddle).

## What I changed (code-level)

- Added movement state variables near the top of `test.sh`:
  - `LEFT_MOVE`, `RIGHT_MOVE`: current direction (-1 up, 1 down, 0 none)
  - `LEFT_MOVE_FRAMES`, `RIGHT_MOVE_FRAMES`: countdown frames for non-sticky hold persistence
  - `HOLD_FRAMES`: how many frames to preserve movement after a keypress (default 3)
  - `STICKY_MODE`: when `1`, paddle keys toggle continuous movement; when `0`, keys only refresh the short `HOLD_FRAMES` countdown.

- Reworked `move_paddle()` so that it no longer mutates paddle coordinates directly. Instead it sets `LEFT_MOVE`/`RIGHT_MOVE` (and refreshes frame counters when not in sticky mode) or toggles the movement flag when sticky mode is enabled.

- Updated the main loop to apply paddle movement per frame based on the movement flags and frame counters:
  - If `STICKY_MODE=1`, the main loop moves a paddle every frame while its `*_MOVE` flag is non-zero.
  - If `STICKY_MODE=0`, a keypress sets the direction and sets the corresponding `*_MOVE_FRAMES=$HOLD_FRAMES`. Each frame the main loop moves the paddle while `*_MOVE_FRAMES>0` and decrements the counter; when it hits zero the direction resets to `0`.

## Why I chose this approach

- Terminal behavior is outside the script's control — the terminal/OS decides when repeats are emitted and whether they are interrupted by other keys. Trying to change stty/timing to capture all intermediate bytes reliably across every terminal is fragile.
- Frame-based and toggle-based movement are simple, deterministic fixes implemented entirely inside the game loop:
  - Frame-based persistence smooths short interruptions: if key-repeat is briefly interrupted, a few frames of movement remain, which is usually enough to hide the interruption.
  - Sticky/toggle movement avoids dependence on autorepeat entirely: the user presses a key to start movement and presses again to stop.
- Both modes are unobtrusive and configurable via two variables (`HOLD_FRAMES` and `STICKY_MODE`) at the top of `test.sh`.

## How it works (step-by-step)

1. Input reader (unchanged) runs in background, writing each key press string into a temporary file.
2. Each main-loop frame calls `consume_input()` which reads any queued keys and passes them to `move_paddle()` in arrival order.
3. `move_paddle()` sets the paddle movement flags:
   - If `STICKY_MODE=1`, pressing `w` toggles `LEFT_MOVE` between `-1` and `0`. Pressing `s` toggles `LEFT_MOVE` between `1` and `0`.
   - If `STICKY_MODE=0`, pressing `w` sets `LEFT_MOVE=-1` and `LEFT_MOVE_FRAMES=HOLD_FRAMES` (similar for other keys).
4. After consuming input, the main loop applies movement:
   - In sticky mode, if `LEFT_MOVE` is `-1` the left paddle moves up one cell this frame; if `1` it moves down; if `0` it does not move.
   - In non-sticky (hold-frame) mode, the same movement happens while `LEFT_MOVE_FRAMES>0`, and the frame counter is decremented each frame. When it hits zero the movement stops.
5. Then ball movement and collision detection run as before.

Because the movement is applied in the main loop and driven by internal flags/counters rather than relying on the terminal's repeat stream, brief interruptions or additional simultaneous keypresses won't immediately cancel a held direction.

## Configuration

- To toggle sticky/toggle mode (default is enabled): edit near the top of `test.sh` and set:

```
STICKY_MODE=1   # 1=sticky/toggle, 0=short hold persistence
HOLD_FRAMES=3   # frames of persistence when STICKY_MODE=0
```

- Increasing `HOLD_FRAMES` makes non-sticky hold persistence longer; setting it too large makes the control feel sluggish.

## Testing steps

1. Run the game:

```bash
./test.sh
```

2. Reproduce the original issue and verify behavior:
   - With `STICKY_MODE=0` and `HOLD_FRAMES=3`, press and hold `w`, then press Up arrow; the left paddle should continue moving for a few frames after the interruption.
   - With `STICKY_MODE=1`, press `w` once — the left paddle should continue moving up each frame without needing to hold the key; press `w` again to stop. Pressing the Up arrow should not cancel the left paddle's sticky movement.

3. Tune `HOLD_FRAMES` or switch `STICKY_MODE` to match your preferred control feel.

## Notes and further improvements

- The script now supports two complementary strategies; choose the one you prefer or expose a runtime toggle key to switch modes.
- If you want visual feedback, we can add an on-screen indicator showing `Sticky: ON/OFF` and the current directions.
- An alternative approach is to detect modifier keys or to implement absolute key-down/ key-up events, but doing that portably in a POSIX shell and terminal is more complex and less reliable than the approach used here.

---

If you'd like, I can also add an on-screen hint showing the sticky mode and which keys toggle movement, or provide a runtime key to toggle `STICKY_MODE` without editing the file.
