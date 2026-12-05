# Vela OS architecture

Vela OS is layered: Linux at the bottom, a Vela userspace and desktop on top,
with Alpine providing everything in between.

```
┌──────────────────────────────────────────────────────────────┐
│ Vela apps        shell, clock, notes, (later: editor, files)  │
├──────────────────────────────────────────────────────────────┤
│ Vela desktop     theme tokens · wallpaper · menu bar · dock   │
│                  window chrome (decorations)                 │
├──────────────────────────────────────────────────────────────┤
│ vela-ui          Box · Label · Button · Image · Slider        │
├──────────────────────────────────────────────────────────────┤
│ SDL2 C shim      window · rect/roundRect/circle · text · png  │
│                  mouse/key events                            │
├──────────────────────────────────────────────────────────────┤
│ Wayland          compositor + terminal from Alpine (cage)    │
├──────────────────────────────────────────────────────────────┤
│ Vela userspace   init · service supervisor · coreutils       │
├──────────────────────────────────────────────────────────────┤
│ Alpine Linux     musl · busybox · apk · packages              │
├──────────────────────────────────────────────────────────────┤
│ Linux kernel     linux-lts from Alpine                        │
└──────────────────────────────────────────────────────────────┘
```

## Components

### Userspace (`userspace/`)

`supervisor.vela` implements the service model: a config parser (name,
command, max restarts), a restart policy with capped backoff, a shutdown flag
file and the supervise loop (spawn, wait, restart). `init/main.vela` is PID 1:
it loads `/etc/vela/service.conf` and supervises the configured service.

### Coreutils (`coreutils/`)

`echo`, `cat`, `true`, `false`, `sleep` and `env` are Vela programs sharing
`lib/coreutils.vela`; each entry file is a thin `args`-driven program.

### Shell (`shell/`)

`session.sh` starts the Wayland session: the `cage` compositor from Alpine
runs a `foot` terminal hosting the Vela shell. `apps/shell.vela` reads a line
and runs it through `/bin/sh`; `apps/clock.vela` shows elapsed time;
`apps/notes.vela` appends notes under `$HOME`.

### UI stack (`ui/`, `desktop/`)

- The SDL2 shim is emitted by the Vela C backend: it creates the window and
  renderer, draws rectangles, rounded rectangles, circles and text, polls
  events, reads the mouse and saves PNGs.
- `ui/lib/vela-ui.vela` wraps the shim in widgets and a window/app model.
- `desktop/lib/theme.vela` holds every light/dark color token; `desktop.vela`
  draws the wallpaper gradient, translucent menu bar and dock;
  `decorations.vela` draws rounded windows with traffic lights.
- Render tests run headlessly with the SDL dummy driver in Docker and assert
  exact pixel colors in Vela, then validate the saved PNG.

### ISO (`iso/`)

`iso/Dockerfile` has two stages: a Bun-on-Alpine stage compiles the Vela
sources to C (`emit.ts`), and an Alpine stage installs the kernel, GRUB,
xorriso and clang. `mkiso.sh` builds an Alpine base rootfs, adds the Vela
binaries and an `/init` that execs `vela-init`, packs it as an initramfs and
writes the ISO with `grub-mkrescue`. `build.sh` runs Docker and checks the
result.

### VM (`vm/`)

`boot-test.sh` boots the ISO under QEMU with the EDK2 EFI firmware, captures
the serial console and asserts the Vela shell prompt appears.

## Design principles

1. **One language across the UI.** Every layer we author is Vela; only the
   compositor and SDL are C from the base system.
2. **No GC.** Values are owned; the desktop keeps state in explicit values.
3. **Static types only.** Colors, geometry and widget data are typed values,
   not dynamic objects.
4. **Rendered proof.** UI changes are verified by pixel assertions and PNG
   artifacts, and the OS by a real QEMU boot.
5. **Alpine supplies the Linux side.** Kernel, drivers and packaged apps come
   from the distribution instead of being reimplemented.
