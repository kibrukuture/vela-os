# Vela OS ISO

Builds a bootable Alpine-based Linux ISO carrying the Vela OS userspace:
the Vela init and service supervisor, the coreutils subset, the Vela shell
and the clock/notes apps. Everything is built inside Docker.

## Build

From the workspace root:

```sh
vela-os/iso/build.sh
```

This builds the image (`vela-os/iso/Dockerfile`) and runs it; the result is
`vela-os/iso/out/vela-os.iso`.

The build:

1. Compiles the Vela userspace to C in a Bun-on-Alpine stage (`emit.ts`).
2. Installs the Alpine kernel (`linux-lts`), GRUB, xorriso and clang.
3. Creates an Alpine base rootfs (`alpine-base`), adds the static Vela
   binaries and a `/init` that mounts proc/sys/dev and execs `vela-init`.
4. Packs the rootfs as an initramfs and writes a GRUB ISO.

The ISO targets the architecture of the Docker host: it is an **aarch64 EFI**
image when built on Apple Silicon (as in this workspace) and x86_64 when built
on an x86_64 host.

## Install

Write the ISO to a USB drive (replace `/dev/sdX`, this erases it):

```sh
sudo dd if=vela-os/iso/out/vela-os.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

Or attach it as a CD-ROM in a VM.

## Boot in a VM

QEMU is not installed on this machine, so booting is not verified here; only
the ISO build is. On an aarch64 host:

```sh
qemu-system-aarch64 -M virt -cpu cortex-a72 -m 1024 \
  -bios /usr/share/qemu-efi-aarch64/QEMU_EFI.fd \
  -cdrom vela-os/iso/out/vela-os.iso \
  -serial stdio -display none
```

On an x86_64 host the ISO is EFI as well:

```sh
qemu-system-x86_64 -m 1024 \
  -bios /usr/share/OVMF/OVMF_CODE.fd \
  -cdrom vela-os/iso/out/vela-os.iso \
  -serial stdio -display none
```

The serial console shows the Vela init output and the Vela shell prompt.

## What runs

- `/init` (busybox sh) mounts the filesystems and execs `/usr/local/bin/vela-init`.
- `vela-init` reads `/etc/vela/service.conf` and supervises the service with
  restart/backoff policy.
- The service is `vela-shell`: a prompt that runs commands through `/bin/sh`.
- `echo`, `cat`, `true`, `false`, `sleep`, `env`, `vela-clock` and `vela-notes`
  are installed in `/usr/local/bin`.

## Notes and limitations

- The system runs from an initramfs: changes are lost on reboot.
- No display server or Wayland session is baked in yet; the ISO boots to the
  serial/console shell.
- The rootfs includes the kernel modules from the build container, but boot
  has not been exercised in a VM here.
