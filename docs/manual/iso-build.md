# Building the ISO

`vela-os/iso/build.sh` runs Docker and leaves `vela-os/iso/out/vela-os.iso`.

## The Dockerfile

Two stages (`vela-os/iso/Dockerfile`):

1. `oven/bun:1-alpine` compiles the Vela userspace and desktop to C
   (`emit.ts`).
2. `alpine:3.25` installs clang, the Alpine kernel, GRUB, xorriso, squashfs
   and SDL/SDL_ttf/SDL_image development files, plus the system packages the
   rootfs needs (sway, iwd, ALSA, …) when `mkiso.sh` builds the rootfs.

## mkiso.sh

1. Builds an Alpine rootfs with the Vela binaries, desktop config and the
   standalone EFI bootloader.
2. Packs it as `/boot/rootfs.squashfs`.
3. Builds the small initramfs (busybox plus the media modules).
4. Writes `grub.cfg`, copies the kernel and runs `grub-mkrescue`.

## Command

```sh
vela-os/iso/build.sh
```

The result is a hybrid EFI ISO; the VM scripts boot it with EDK2 firmware.
