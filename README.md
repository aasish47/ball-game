# Ball Game (terminal pong)

Small terminal-based pong game implemented in Bash. This repository contains a lightweight two-player pong clone that runs in a terminal using ANSI cursor control.

Files:
- [test.sh](test.sh) — main game script.
- [EXPLAIN_INPUT_HANDLING.md](EXPLAIN_INPUT_HANDLING.md) — explanation of recent input-handling changes.

Requirements
- A POSIX-compatible shell (tested with bash on macOS / Linux).
- A terminal that supports ANSI cursor movement and hiding the cursor (most modern terminals do).

Run
1. Make the script executable (if not already):

```bash
chmod +x test.sh
```

2. Start the game:

```bash
./test.sh
```

Controls
- Left player:
  - `w` : move paddle up (press once to toggle in sticky mode, or hold in non-sticky mode)
  - `s` : move paddle down
- Right player:
  - Up arrow : move paddle up
  - Down arrow : move paddle down

Configuration
- `STICKY_MODE` (in `test.sh`):
  - `1` (default) — sticky/toggle mode: pressing a paddle key toggles continuous movement for that paddle until the same key (or opposite key) is pressed.
  - `0` — short hold persistence mode: each keypress moves the paddle for `HOLD_FRAMES` frames; this mimics autorepeat but smooths short interruptions.
- `HOLD_FRAMES` (in `test.sh`) — number of frames to preserve movement when `STICKY_MODE=0` (default 3). Increase to make holds last longer; decrease for snappier response.

How input handling works (short)
- The input reader runs in the background and writes each key press into a temporary file.
- The main loop drains queued keys each frame and sets internal movement flags instead of immediately updating coordinates. The loop then moves paddles based on those flags.
- This decoupling prevents brief terminal autorepeat interruptions (or simultaneous keypresses) from stopping held movement.

Screenshots

Here is an preview image showing the game's look in a terminal-style layout. It is an illustrative PNG preview — run the script to see the real terminal UI.

![In-play example](images/preview2.png)

Troubleshooting
- If the screen doesn't render correctly, ensure your TERM environment variable is set to a compatible value (e.g., `xterm-256color`).
- If keys seem unresponsive:
  - Try toggling `STICKY_MODE` in `test.sh`.
  - Run the script directly in a different terminal emulator (iTerm2, Terminal.app, Alacritty).
- If the script exits and the terminal cursor or echo is incorrect, the script should restore terminal state on exit. If it doesn't, run:

```bash
stty sane
```

Development notes
- To change control behavior, edit `test.sh` and adjust `STICKY_MODE` and `HOLD_FRAMES` near the top.
- For clarity on why the change was made and how it works, see [EXPLAIN_INPUT_HANDLING.md](EXPLAIN_INPUT_HANDLING.md).

License
- I made it, anyone can use it, no license.
