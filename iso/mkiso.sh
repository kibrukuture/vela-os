#!/bin/sh
# Assembles the Vela OS ISO inside the Alpine build container.
set -eu

OUT=${OUT:-/out}
ROOTFS=/rootfs
ISO=/iso

rm -rf "$ROOTFS" "$ISO"
mkdir -p "$ROOTFS/etc/apk/keys" "$ISO/boot/grub" "$OUT"

# Alpine base rootfs: the Linux userland and apps come from the distribution.
cp /etc/apk/repositories "$ROOTFS/etc/apk/repositories"
cp /etc/apk/keys/* "$ROOTFS/etc/apk/keys/" 2>/dev/null || true
apk --root "$ROOTFS" --initdb --no-cache --no-scripts add \
  alpine-base sdl2 sdl2_ttf sdl2_image font-dejavu cage mesa-dri-gallium seatd libdrm kmod xwayland dhcpcd chromium e2fsprogs alsa-utils alsa-ucm-conf eudev dosfstools sway xkeyboard-config swaybg linux-firmware iwd

# --no-scripts skips busybox's applet links, which /init needs (mount, mknod).
/bin/busybox --install -s "$ROOTFS/bin" 2>/dev/null || true

# Standalone EFI bootloader for installing to a disk.
mkdir -p "$ROOTFS/usr/local/lib/vela"
cat > /tmp/embedded.cfg <<'EOF'
set timeout=0
set default=0
search --file --set=root /boot/vmlinuz
menuentry "Vela OS" {
  linux /boot/vmlinuz console=ttyAMA0
  initrd /boot/initramfs.img
}
EOF
grub-mkstandalone \
  -O arm64-efi \
  -o "$ROOTFS/usr/local/lib/vela/BOOTAA64.EFI" \
  --modules="part_gpt part_msdos fat normal linux search search_fs_file" \
  "boot/grub/grub.cfg=/tmp/embedded.cfg"

# Kernel modules so the ISO boots on virtual and real hardware.
mkdir -p "$ROOTFS/lib/modules"
cp -a /lib/modules/. "$ROOTFS/lib/modules/"

# Vela userspace binaries (the rootfs provides musl).
mkdir -p "$ROOTFS/usr/local/bin"
for program in vela-init vela-shell vela-clock vela-notes echo cat true false sleep env vela-update; do
  clang -O2 -o "$ROOTFS/usr/local/bin/$program" "/c/$program.c" -lm
done
clang -O2 -o "$ROOTFS/usr/local/bin/vela-desktop" /c/vela-desktop.c \
  -lSDL2 -lSDL2_ttf -lSDL2_image -lm

# The desktop session: sway is a multi-client compositor from Alpine, so the
# Vela desktop and the Chromium entry can share the screen. cage is the
# single-client fallback.
mkdir -p "$ROOTFS/etc/vela"
cat > "$ROOTFS/etc/vela/sway.conf" <<'EOF'
default_border none
default_floating_border none
output * bg #101820 solid_color
exec /usr/local/bin/vela-desktop
EOF
cat > "$ROOTFS/usr/local/bin/vela-session" <<'EOF'
#!/bin/sh
echo "vela-session: starting desktop"
export XDG_RUNTIME_DIR=/run/vela
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"
if command -v sway >/dev/null 2>&1; then
  sway -c /etc/vela/sway.conf
  echo "vela-session: sway exited"
fi
if command -v cage >/dev/null 2>&1; then
  cage -s -- /usr/local/bin/vela-desktop
  echo "vela-session: cage exited, falling back"
fi
exec /usr/local/bin/vela-desktop
EOF
chmod +x "$ROOTFS/usr/local/bin/vela-session"

# Chromium from Alpine, launched as a Wayland client.
if [ ! -x "$ROOTFS/usr/bin/chromium" ]; then
  echo "chromium is missing from the rootfs" >&2
  exit 1
fi
cat > "$ROOTFS/usr/local/bin/vela-browser" <<'EOF'
#!/bin/sh
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/vela}
echo "vela-browser: starting" >&2
exec /usr/bin/chromium --ozone-platform=wayland --no-sandbox --user-data-dir=/tmp/chromium "$@"
EOF
chmod +x "$ROOTFS/usr/local/bin/vela-browser"

# PID 1: mount the pseudo filesystems, then hand over to the Vela init.
cat > "$ROOTFS/init" <<'EOF'
#!/bin/sh
mount -t proc proc /proc 2>/dev/null
mount -t sysfs sys /sys 2>/dev/null
mount -t devtmpfs dev /dev 2>/dev/null
mkdir -p /dev/shm
mount -t tmpfs tmpfs /dev/shm 2>/dev/null
# The squashfs root is read-only: keep the writable state on tmpfs.
mount -t tmpfs tmpfs /run 2>/dev/null
mount -t tmpfs tmpfs /tmp 2>/dev/null
mkdir -p /run/udev
echo "vela-init: devtmpfs: $(grep devtmpfs /proc/mounts)"
echo "vela-init: dev: $(ls /dev)"
[ -e /dev/console ] || mknod /dev/console c 5 1
mkdir -p /run
udevd --daemon 2>/dev/null || true
udevadm trigger --action=add >/dev/null 2>&1 || true
udevadm settle >/dev/null 2>&1 || true
seatd -g root >/dev/null 2>&1 &
sleep 1
modprobe virtio_pci 2>/dev/null
modprobe virtio_gpu 2>/dev/null
modprobe virtio_net 2>/dev/null
modprobe virtio_blk 2>/dev/null
modprobe virtio_input 2>/dev/null
modprobe xhci_pci 2>/dev/null
modprobe usbhid 2>/dev/null
modprobe hid_generic 2>/dev/null
modprobe snd_hda_intel 2>/dev/null
modprobe drm 2>/dev/null
echo "vela-init: dri devices: $(ls /dev/dri 2>/dev/null)"
# --no-scripts skipped dhcpcd's user creation, so recreate it here.
addgroup -S -g 101 dhcpcd 2>/dev/null || true
adduser -S -D -H -u 100 -G dhcpcd -s /sbin/nologin dhcpcd 2>/dev/null || true
mkdir -p /var/lib/dhcpcd /run/dhcpcd
chown -R dhcpcd:dhcpcd /var/lib/dhcpcd /run/dhcpcd 2>/dev/null || true
ifconfig eth0 up 2>/dev/null || true
if command -v dhcpcd >/dev/null 2>&1; then
  dhcpcd -q -t 10 eth0 || true
fi
if ! ifconfig eth0 2>/dev/null | grep -q "inet "; then
  udhcpc -i eth0 -n -q -t 5 -s /usr/share/udhcpc/default.script || true
fi
ip addr show eth0 2>/dev/null || true
ifconfig eth0 2>/dev/null || true
# Wi-Fi: iwd owns the driver's userland, DHCP comes from the kernel device.
if command -v iwd >/dev/null 2>&1; then
  iwd >/dev/null 2>&1 &
fi
if [ -d /sys/class/net/wlan0 ]; then
  dhcpcd -q -t 10 wlan0 || true
fi
echo "vela-init: network ready"

# Persistent home and settings on an optional disk (/dev/vda), or installation.
mounted=0
if [ -b /dev/vda ]; then
  marker=$(dd if=/dev/vda bs=1 count=12 2>/dev/null)
  if [ "$marker" = "VELA-INSTALL" ]; then
    echo "vela-init: installing to disk"
    mkfs.vfat -F 32 /dev/vda >/dev/null 2>&1 || true
    mkdir -p /mnt
    mount -t vfat /dev/vda /mnt 2>/dev/null || true
    if mount | grep -q "on /mnt "; then
      mkdir -p /mnt/EFI/BOOT /mnt/boot
      cp /usr/local/lib/vela/BOOTAA64.EFI /mnt/EFI/BOOT/BOOTAA64.EFI
      mkdir -p /cdrom
      mount -t iso9660 /dev/vdb /cdrom 2>/dev/null || true
      if [ -f /cdrom/boot/vmlinuz ]; then
        cp /cdrom/boot/vmlinuz /mnt/boot/vmlinuz
        cp /cdrom/boot/initramfs.img /mnt/boot/initramfs.img
        cp /cdrom/boot/rootfs.squashfs /mnt/boot/rootfs.squashfs
      fi
      umount /cdrom 2>/dev/null || true
      umount /mnt
      sync
      echo "vela-init: install complete"
      poweroff -f
    fi
  else
    mkdir -p /data
    if ! mount -t ext4 /dev/vda /data 2>/dev/null; then
      # Only format a completely empty disk, never an installed system.
      nonzero=$(dd if=/dev/vda bs=512 count=1 2>/dev/null | tr -d '\000' | wc -c)
      if [ "$nonzero" = "0" ]; then
        mkfs.ext4 -F /dev/vda >/dev/null 2>&1 || true
        mount -t ext4 /dev/vda /data 2>/dev/null || true
      fi
    fi
    if mount | grep -q "on /data "; then
      mounted=1
    fi
  fi
fi
if [ "$mounted" = "1" ]; then
  mkdir -p /data/home /data/etc-vela
  export HOME=/data/home
  echo boot >> /data/home/boot.log
  echo "vela-init: boot count $(wc -l < /data/home/boot.log)"
  if [ -f /data/etc-vela/desktop.conf ]; then
    echo "vela-init: settings restored"
  else
    cp /etc/vela/desktop.conf /data/etc-vela/desktop.conf
    echo "vela-init: settings initialized"
  fi
  sync
fi
# Debug shell on the serial console, for scripted VM tests.
setsid sh -c 'exec sh </dev/ttyAMA0 >/dev/ttyAMA0 2>&1' &
echo "vela-init: version $(cat /etc/vela/version 2>/dev/null)"
echo "Welcome to Vela OS"
exec /usr/local/bin/vela-init </dev/console >/dev/console 2>&1
EOF
chmod +x "$ROOTFS/init"

# The service supervised by the Vela init.
mkdir -p "$ROOTFS/etc/vela"
cat > "$ROOTFS/etc/vela/service.conf" <<'EOF'
vela-desktop
/usr/local/bin/vela-session
3
EOF
echo "1.0.0" > "$ROOTFS/etc/vela/version"
cat > "$ROOTFS/etc/vela/desktop.conf" <<'EOF'
theme=light
wallpaper=0
workspaces=2
volume=40
EOF

# Mount points for the data disk and the CD inside the read-only root.
mkdir -p "$ROOTFS/data"

# Squashfs root: the big rootfs lives on the ISO, the initramfs stays small.
mkdir -p "$ISO/boot"
mksquashfs "$ROOTFS" "$ISO/boot/rootfs.squashfs" -comp gzip -noappend -quiet

# Small initramfs: busybox plus only the modules needed to find and mount
# the media, the squashfs and a vfat install disk.
INITRAMFS=/initramfs
rm -rf "$INITRAMFS"
mkdir -p "$INITRAMFS/bin" "$INITRAMFS/dev" "$INITRAMFS/proc" "$INITRAMFS/sys" \
  "$INITRAMFS/tmp" "$INITRAMFS/run" "$INITRAMFS/media" "$INITRAMFS/newroot"
cp /bin/busybox.static "$INITRAMFS/bin/busybox"
for applet in sh mount umount mkdir mknod sleep cat grep ls tr chroot insmod; do
  ln -sf busybox "$INITRAMFS/bin/$applet"
done

insmods=""
kernel_version=$(ls /lib/modules | head -1)
modules=$(for module in virtio_pci virtio_blk isofs squashfs vfat loop ext4; do
  modprobe -d / -S "$kernel_version" --show-depends "$module" 2>/dev/null | awk '/^insmod/ { print $2 }'
done | awk '!seen[$0]++')
for module in $modules; do
  target="$INITRAMFS$module"
  mkdir -p "$(dirname "$target")"
  cp "$module" "$target"
  insmods="$insmods
insmod $module"
done

cat > "$INITRAMFS/init" <<'EOF'
#!/bin/sh
mount -t proc proc /proc 2>/dev/null
mount -t sysfs sys /sys 2>/dev/null
mount -t devtmpfs dev /dev 2>/dev/null
mkdir -p /dev/shm
mount -t tmpfs tmpfs /dev/shm 2>/dev/null
@INSMODS@
mkdir -p /media /newroot /newroot/data
echo "vela: block devices: $(ls /dev | grep -E '^(vd|sd|sr)' | tr '\n' ' ')"
echo "vela: filesystems: $(grep -E 'iso9660|squashfs|vfat|ext4' /proc/filesystems | tr '\n' ' ')"
for device in /dev/vdb /dev/vda /dev/sda /dev/sr0; do
  echo "vela: trying $device"
  if [ -b "$device" ] && mount -t iso9660 -o ro "$device" /media 2>/dev/null; then
    echo "vela: mounted $device"
    if [ -f /media/boot/rootfs.squashfs ]; then break; fi
  fi
done
if [ ! -f /media/boot/rootfs.squashfs ]; then
  for device in /dev/vda /dev/sda; do
    if [ -b "$device" ] && mount -t vfat -o ro "$device" /media 2>/dev/null; then
      echo "vela: mounted $device"
      if [ -f /media/boot/rootfs.squashfs ]; then break; fi
    fi
  done
fi
# The data disk may hold a staged update.
if [ -b /dev/vda ]; then
  mount -t ext4 /dev/vda /newroot/data 2>/dev/null || true
fi
rootfs=/media/boot/rootfs.squashfs
if [ -f /newroot/data/update/rootfs.squashfs ]; then
  rootfs=/newroot/data/update/rootfs.squashfs
  echo "vela: booting staged update $(cat /newroot/data/update/version 2>/dev/null)"
fi
if [ ! -f "$rootfs" ]; then
  echo "vela: rootfs not found"
  exec /bin/sh
fi
mount -t squashfs -o ro "$rootfs" /newroot
mkdir -p /newroot/mnt
mount --move /media /newroot/mnt 2>/dev/null || true
mount --move /proc /newroot/proc
mount --move /sys /newroot/sys
mount --move /dev /newroot/dev
exec chroot /newroot /init
EOF
{
  while IFS= read -r line; do
    if [ "$line" = "@INSMODS@" ]; then
      for module in $modules; do echo "insmod $module"; done
    else
      printf '%s\n' "$line"
    fi
  done < "$INITRAMFS/init"
} > "$INITRAMFS/init.new"
mv "$INITRAMFS/init.new" "$INITRAMFS/init"
chmod +x "$INITRAMFS/init"
(cd "$INITRAMFS" && find . | sort | cpio -o -H newc 2>/dev/null) | gzip -9 > "$ISO/boot/initramfs.img"

# Kernel and bootloader configuration.
cp /boot/vmlinuz-lts "$ISO/boot/vmlinuz"
cat > "$ISO/boot/grub/grub.cfg" <<'EOF'
set timeout=0
set default=0

menuentry "Vela OS" {
  linux /boot/vmlinuz console=ttyAMA0
  initrd /boot/initramfs.img
}
EOF

grub-mkrescue -o "$OUT/vela-os.iso" "$ISO"
ls -l "$OUT/vela-os.iso"
