# Updates

Vela OS can stage a new root image and boot it on the next start.

- The running version is `/etc/vela/version` and is printed at boot.
- `vela-update <image> <version>` (a Vela program) copies the image to
  `/data/update/rootfs.squashfs` and writes `/data/update/version`, then syncs.
- At boot the initramfs prefers `/data/update/rootfs.squashfs` over the image on
  the CD and logs `booting staged update <version>`.

The update therefore lives on the persistent data disk. Rolling back means
removing `/data/update` (or the staged files) from the data disk.

## Verifying

```sh
vela-os/vm/update-test.sh
```

It stages the update from the CD through the serial shell on the first boot,
then reboots and asserts the staged version is preferred.
