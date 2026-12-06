# Vela OS

Vela OS is a Linux-based operating system with a userspace, shell and desktop
written in Vela. It is built on an Alpine Linux base and inspired by
elementary OS and macOS, without cloning either.

- Kernel, drivers and system packages: Alpine Linux (`linux-lts`).
- Userspace: a Vela init/service supervisor and a coreutils subset.
- Desktop: Vela theme tokens, wallpaper, menu bar, dock and window chrome,
  drawn through a thin SDL2 shim wrapped in the `vela-ui` widget library.
- Wayland: the compositor and terminal come from Alpine; Vela apps run on top.

## Layout

```
vela-os/
  userspace/   init, service supervisor and tests
  coreutils/   echo, cat, true, false, sleep, env
  shell/       Wayland session script and Vela shell/clock/notes apps
  ui/          SDL2 shim examples, vela-ui widgets and the render harness
  desktop/     theme tokens, wallpaper, menu bar, dock, window chrome
  iso/         Docker build of a bootable Alpine ISO
  vm/          QEMU boot test for the ISO
  docs/        design and architecture documents
```

## Requirements

The Vela compiler lives in the sibling [`vela/`](../vela) checkout. The
tooling needs Bun, `clang`, Docker (for the ISO and headless render tests) and
QEMU (for the VM test).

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

# Boot the ISO in QEMU (Apple Silicon)
vela-os/vm/boot-test.sh
```

## Installing apps at runtime

The root filesystem is a read-only squashfs. `apk add` inside the running VM
works only in memory: an install **does not survive a reboot**. The dock has
entries for Mail, Player, Images, PDF, Archive, Screenshot and Code; after
`apk add <package>` they launch for that session. For a durable install, add
the package to the ISO rootfs or install it onto the `/data` disk.

## Documentation

- [Architecture](docs/architecture.md)
- [How elementary OS is built](docs/elementary-os-design.md)
- [ISO build and boot instructions](iso/README.md)
- [Shell and apps](shell/README.md)
