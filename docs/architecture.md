# Vela OS architecture

Vela OS is layered: Linux at the bottom, a Vela userspace and desktop on top,
with Alpine providing everything in between.

```
┌──────────────────────────────────────────────────────────────┐
│ Vela apps        terminal · calculator · editor · files ·    │
│                  settings · browser · clock · mail · media  │
├──────────────────────────────────────────────────────────────┤
│ Vela desktop     theme tokens · wallpaper · menu bar · dock   │
│                  window manager · control center · lock       │
│                  palette · notifications                      │
├──────────────────────────────────────────────────────────────┤
│ vela-ui          Box · Label · Button · Image · Slider        │
├──────────────────────────────────────────────────────────────┤
│ SDL2 C shim      window · rect/roundRect/circle · text · png  │
│                  mouse/key/text events                        │
├──────────────────────────────────────────────────────────────┤
│ Wayland          sway compositor from Alpine                 │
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
xorriso, clang, squashfs-tools and SDL development files. `mkiso.sh` builds an
Alpine base rootfs with the Vela binaries, packs it as `rootfs.squashfs`, and
builds a tiny initramfs (static busybox plus only the needed kernel modules:
virtio, isofs, squashfs, vfat, loop, ext4). That initramfs finds the image on
the CD or an installed disk, mounts it read-only and `chroot`s into it; the
rootfs `/init` then starts udev, seatd, networking, the data disk and the sway
session. `build.sh` runs Docker and checks the result.

### Boot, data and updates

- The root is read-only squashfs; `/run` and `/tmp` are tmpfs and `/data` is
  the optional data disk.
- `/etc/vela/version` names the running image.
- `vela-update <image> <version>` stages `/data/update/rootfs.squashfs` and its
  version; the initramfs prefers it at the next boot and logs
  `booting staged update <version>`.

### Accounts and lock

`desktop/lib/accounts.vela` stores salted SHA-256 password hashes in
`/data/etc-vela/accounts.conf` (default account `vela` / `vela`).
`desktop/lib/lockscreen.vela` holds the password buffer, failure state and
power menu; the session unlocks only when `authenticate` accepts the input.

### VM (`vm/`)

QEMU tests boot the ISO with EDK2 EFI firmware and assert real behavior from
screendumps and the serial console: `boot-test.sh`, `screenshot-test.sh`
(desktop pixels), `input-test.sh` (injected keys), `browser-test.sh`
(Chromium from the dock entry), `apps-test.sh`, `audio-test.sh`,
`network-test.sh`, `persistence-test.sh`, `install-test.sh`, `update-test.sh`
and `install-persist-test.sh`.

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
