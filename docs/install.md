# Installing Vela OS

The ISO runs live from the CD. Installing writes the boot files to a disk so
the system starts without the CD.

## In the VM (try it)

`vela-os/vm/install-test.sh` does this end to end:

```sh
# 1. a blank 2 GB disk image, marked for installation
dd if=/dev/zero of=vela-os/vm/out/install.img bs=1048576 count=2048
printf 'VELA-INSTALL' | dd of=vela-os/vm/out/install.img bs=1 seek=0 conv=notrunc

# 2. boot the ISO with the disk attached; init installs to it
qemu-system-aarch64 -M virt -accel hvf -cpu host -m 4096 \
  -bios "$(brew --prefix)/share/qemu/edk2-aarch64-code.fd" \
  -drive file=vela-os/vm/out/install.img,if=none,id=disk0,format=raw \
  -device virtio-blk-pci,drive=disk0 \
  -cdrom vela-os/iso/out/vela-os.iso \
  -serial file:install.log -display none

# 3. boot the disk alone (no -cdrom)
qemu-system-aarch64 -M virt -accel hvf -cpu host -m 4096 \
  -bios "$(brew --prefix)/share/qemu/edk2-aarch64-code.fd" \
  -drive file=vela-os/vm/out/install.img,if=none,id=disk0,format=raw \
  -device virtio-blk-pci,drive=disk0 \
  -serial file:boot.log -display none
```

## The installer UI

`desktop/lib/installer.vela` models the same flow with as few questions as
possible:

1. **Disk** – pick the target (default `/dev/vda`).
2. **Confirm** – one question: everything on the disk will be erased.
3. **Progress** – a progress bar while the image is written.
4. **Done** – restart to boot from the disk.

The installer only marks the disk (`installCommand` writes `VELA-INSTALL` to
its first bytes); `init` then writes the EFI loader, kernel, initramfs and
squashfs root on the next boot, which is also how the automated VM test works.

## Notes

- The installation target must be at least as large as the squashfs root
  (about 1.4 GB at the time of writing), so use a 2 GB disk or larger.
- Wi-Fi, the installer and updates are exercised on real hardware as well;
  the VM only exposes a NAT wired NIC.
