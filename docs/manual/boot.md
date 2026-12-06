# Boot, init and the data disk

Vela OS boots through EFI firmware → GRUB → Linux (`linux-lts` from Alpine) →
a tiny initramfs → the squashfs root.

## The chain

1. **Firmware/GRUB** loads `/boot/vmlinuz` and `/boot/initramfs.img` from the
   CD (or an installed ESP).
2. **Small initramfs** (`vela-os/iso/mkiso.sh` builds it): static busybox plus
   only the modules needed for the media (virtio, isofs, squashfs, vfat, loop,
   ext4). Its `/init` mounts `/media`, tries the data disk at the future
   `/data`, prefers `/data/update/rootfs.squashfs`, mounts the chosen
   `rootfs.squashfs` and `chroot`s into it with `/proc`, `/sys` and `/dev`
   moved along.
3. **Rootfs `/init`** (also from `mkiso.sh`): mounts `/dev/shm`, `/run` and
   `/tmp` as tmpfs (the root is read-only), starts `udevd`, `seatd`,
   networking (`dhcpcd` on eth0, `iwd` plus DHCP on wlan0 when present),
   mounts the data disk at `/data`, prints the version and hands over to
   `vela-init`.

## The data disk

`/dev/vda` is treated as a data disk when it holds a filesystem: it is mounted
at `/data`, `/home` and the desktop settings live there, and a completely
empty disk is formatted once. A disk starting with `VELA-INSTALL` is instead
installed to (see [installing](../install.md)).

## Serial console

The rootfs init starts a debug shell on `ttyAMA0`, which the VM tests use to
drive commands and read their output.

## Verifying

```sh
vela-os/vm/boot-test.sh          # boots to the desktop at 2 GB
vela-os/vm/persistence-test.sh   # /data survives a reboot
```
