#!/bin/sh
# Stages a new root image on the data disk from the CD, then reboots and
# asserts the initramfs preferred the staged update.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
iso="$here/../iso/out/vela-os.iso"
if [ ! -s "$iso" ]; then
  echo "missing ISO; run vela-os/iso/build.sh first" >&2
  exit 1
fi

if ! command -v qemu-system-aarch64 >/dev/null 2>&1; then
  if ! command -v brew >/dev/null 2>&1; then
    echo "QEMU is missing and brew is not installed" >&2
    exit 1
  fi
  brew install qemu
fi

firmware="$(brew --prefix)/share/qemu/edk2-aarch64-code.fd"
if [ ! -f "$firmware" ]; then
  echo "missing EFI firmware: $firmware" >&2
  exit 1
fi

mkdir -p "$here/out"
disk="$here/out/update-data.img"
first="$here/out/update-first.log"
second="$here/out/update-second.log"
rm -f "$disk" "$first" "$second"
dd if=/dev/zero of="$disk" bs=1048576 count=2048 2>/dev/null

# First boot: mount the CD and stage the update through the serial shell.
(
  sleep 30
  echo "df -h /data"
  echo "ls -l /mnt/boot/rootfs.squashfs"
  echo "/usr/local/bin/vela-update /mnt/boot/rootfs.squashfs 2.0.0"
  echo "echo UPDATE-DONE"
  sleep 120
) | qemu-system-aarch64 \
  -M virt -accel hvf -cpu host -m 2048 \
  -bios "$firmware" \
  -drive file="$disk",if=none,id=data0,format=raw \
  -device virtio-blk-pci,drive=data0 \
  -cdrom "$iso" \
  -serial stdio -display none -monitor none > "$first" 2>&1 &
qpid=$!
n=0
while [ $n -lt 200 ] && ! grep -q "UPDATE-DONE" "$first" 2>/dev/null; do
  sleep 2
  n=$((n+2))
done
kill "$qpid" 2>/dev/null || true
wait "$qpid" 2>/dev/null || true

if ! grep -q "update staged: 0" "$first"; then
  echo "staging the update failed:" >&2
  grep -a -E "update staged|vela-update|No such|error" "$first" | tail -10 >&2
  exit 1
fi

# Second boot: no CD, the staged image on the data disk must be preferred.
qemu-system-aarch64 \
  -M virt -accel hvf -cpu host -m 2048 \
  -bios "$firmware" \
  -drive file="$disk",if=none,id=data0,format=raw \
  -device virtio-blk-pci,drive=data0 \
  -cdrom "$iso" \
  -serial "file:$second" -display none -monitor none &
qpid=$!
n=0
while [ $n -lt 150 ] && ! grep -q "booting staged update" "$second" 2>/dev/null; do
  sleep 2
  n=$((n+2))
done
kill "$qpid" 2>/dev/null || true
wait "$qpid" 2>/dev/null || true

if ! grep -q "booting staged update 2.0.0" "$second"; then
  echo "the staged update was not booted:" >&2
  tail -20 "$second" >&2
  exit 1
fi
echo "VM update OK: booted the staged version 2.0.0"
