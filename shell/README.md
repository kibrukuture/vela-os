# Vela OS shell

The shell layer of Vela OS. Vela has no GUI toolkit yet, so the Wayland
surface belongs to software from the Alpine base distribution and the Vela
apps run inside a Wayland terminal:

```
sway/cage (Wayland compositor, Alpine)
  └── foot (Wayland terminal, Alpine)
        └── vela-shell (Vela)
              ├── vela-clock (Vela)
              └── vela-notes (Vela)
```

- `session.sh` starts the session (compositor + terminal + Vela shell).
- `apps/shell.vela` is the interactive Vela shell: read a line, run it
  through `/bin/sh`, wait.
- `apps/clock.vela` prints the elapsed time since start, once a second.
- `apps/notes.vela` appends a note to `$HOME/.vela-notes.txt`.
- `lib/` holds the pure logic shared with `tests/apps_test.vela`.

A native Vela Wayland client library is future work; until then Vela apps are
terminal programs and Alpine's Wayland apps cover the graphical desktop.
