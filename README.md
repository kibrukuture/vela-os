# Vela OS

Vela OS is a Linux-based operating system with a userspace, shell and desktop
written in Vela. It is built on an Alpine Linux base and inspired by
elementary OS and macOS, without cloning either.

- Kernel, drivers and system packages: Alpine Linux (`linux-lts`).
- Userspace: a Vela init/service supervisor and a coreutils subset.
- Desktop: Vela theme tokens, wallpaper, menu bar, dock, window chrome,
  control center, lock screen and apps, drawn through a thin SDL2 shim
  wrapped in the `vela-ui` widget library.
- Wayland: the `sway` compositor comes from Alpine; the Vela desktop and
  Chromium run as its clients.
- Boot: a ~650 KB initramfs with only the needed kernel modules mounts a
  read-only **squashfs root** from the ISO (or an installed disk) and
  `chroot`s into it, so the desktop boots with 2 GB of RAM.

## Layout

```
vela-os/
  userspace/   init, service supervisor and tests
  coreutils/   echo, cat, true, false, sleep, env
  shell/       Wayland session script and Vela shell/clock/notes apps
  ui/          SDL2 shim examples, vela-ui widgets and the render harness
  desktop/     theme, desktop chrome, window manager, apps, accounts,
               lock screen, launcher, palette, notifications, settings
  iso/         Docker build of a bootable Alpine ISO (squashfs root)
  vm/          QEMU tests: boot, screenshot, input, audio, network,
               persistence, install, update, browser, apps
  docs/        design and architecture documents
```

## Requirements

The Vela compiler lives in the sibling [`vela/`](../vela) checkout. The
tooling needs Bun, `clang`, Docker (for the ISO and headless render tests) and
QEMU (for the VM tests; installed with brew when missing).

## Running things

```sh
# Vela language test suite
bun test ./vela

# Userspace supervisor tests
bun run vela/src/cli.ts run vela-os/userspace/tests/init_test.vela

# Headless UI and desktop render tests (Docker)
vela-os/ui/render-test.sh
vela-os/desktop/render-test.sh

# Build the bootable ISO
vela-os/iso/build.sh

# VM checks (QEMU, Apple Silicon)
vela-os/vm/boot-test.sh          # boots the desktop
vela-os/vm/screenshot-test.sh    # desktop pixels from a screendump
vela-os/vm/input-test.sh         # key injection changes the desktop
vela-os/vm/browser-test.sh       # Chromium launched from the dock entry
vela-os/vm/apps-test.sh          # app catalog and apk availability
vela-os/vm/audio-test.sh         | vela-os/vm/network-test.sh
vela-os/vm/persistence-test.sh   | vela-os/vm/install-test.sh
vela-os/vm/update-test.sh        # staged update is preferred at boot
vela-os/vm/install-persist-test.sh
```

## Boot and updates

The running version is `/etc/vela/version`. `vela-update <image> <version>`
stages a new root image on the data disk at `/data/update/rootfs.squashfs`
(with `/data/update/version`); the initramfs prefers it over the ISO image on
the next boot and prints `booting staged update <version>`.

## Accounts and lock

Accounts live in `/data/etc-vela/accounts.conf` as salted SHA-256 password
hashes. An empty system gets a default `vela` / `vela` account. `F3` locks the
desktop, typing enters the password and Enter unlocks it; `F1` toggles the
control center, `F2` the command palette, `F4` the light/dark theme and `1`/`2`
switch workspaces.

## Wi-Fi

`iwd` and `linux-firmware` are installed and `wlan0` gets DHCP when the
kernel exposes it. `desktop/lib/network_app.vela` drives `iwctl` (scan, list,
connect with a passphrase, status) and `dhcpcd` for `eth0`. The QEMU VM only
exposes a NAT wired NIC, so Wi-Fi is tested on real hardware or through USB
passthrough; Vela OS never implements the 802.11 driver itself.

## Installing apps at runtime

The root filesystem is a read-only squashfs, so `apk add` cannot write it:
runtime installs fail in the running VM, and an install therefore **does not survive a reboot**. The dock has entries for Mail, Player, Images, PDF,
Archive, Screenshot and Code; install their packages (see `appPackage` in the
app registry) into the ISO rootfs or the `/data` disk before boot.

## Documentation

- [Architecture](docs/architecture.md)
- [Manual](docs/manual/README.md)
- [How elementary OS is built](docs/elementary-os-design.md)
- [ISO build and boot instructions](iso/README.md)
- [Shell and apps](shell/README.md)
