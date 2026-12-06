#!/bin/sh
# Installs Vela OS from the ISO onto a blank disk and boots from that disk
# without the CD.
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
disk="$here/out/install.img"
installLog="$here/out/install.log"
bootLog="$here/out/installed-boot.log"
rm -f "$disk" "$installLog" "$bootLog"

# A blank 1 GiB disk marked for installation.
dd if=/dev/zero of="$disk" bs=1048576 count=2048 2>/dev/null
printf 'VELA-INSTALL' | dd of="$disk" bs=1 seek=0 conv=notrunc 2>/dev/null

wait_for() {
  log=$1
  marker=$2
  limit=$3
  n=0
  while [ $n -lt "$limit" ] && ! grep -q "$marker" "$log" 2>/dev/null; do
    sleep 2
    n=$((n+2))
  done
}

# First boot: the ISO installs itself onto the disk.
qemu-system-aarch64 \
  -M virt -accel hvf -cpu host -m 4096 \
  -bios "$firmware" \
  -drive file="$disk",if=none,id=disk0,format=raw \
  -device virtio-blk-pci,drive=disk0 \
  -cdrom "$iso" \
  -serial "file:$installLog" -display none -monitor none &
pid=$!
wait_for "$installLog" "install complete" 300
kill "$pid" 2>/dev/null || true
wait "$pid" 2>/dev/null || true

if ! grep -q "vela-init: install complete" "$installLog"; then
  echo "installation did not finish:" >&2
  grep -a "vela-init:" "$installLog" | tail -10 >&2 || tail -20 "$installLog" >&2
  exit 1
fi

# Second boot: no CD, only the installed disk.
qemu-system-aarch64 \
  -M virt -accel hvf -cpu host -m 4096 \
  -bios "$firmware" \
  -drive file="$disk",if=none,id=disk0,format=raw \
  -device virtio-blk-pci,drive=disk0 \
  -serial "file:$bootLog" -display none -monitor none &
pid=$!
wait_for "$bootLog" "vela-session: starting desktop" 150
kill "$pid" 2>/dev/null || true
wait "$pid" 2>/dev/null || true

if ! grep -q "vela-session: starting desktop" "$bootLog"; then
  echo "the installed system did not boot:" >&2
  tail -20 "$bootLog" >&2
  exit 1
fi
echo "VM install OK: booted Vela OS from the installed disk"
