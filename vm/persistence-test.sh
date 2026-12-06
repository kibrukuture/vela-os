#!/bin/sh
# Boots the Vela OS ISO twice against the same data disk and asserts that the
# home directory and settings survive the reboot.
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
disk="$here/out/data.img"
first="$here/out/first.log"
second="$here/out/second.log"
rm -f "$disk" "$first" "$second"
dd if=/dev/zero of="$disk" bs=1048576 count=64 2>/dev/null

boot() {
  log=$1
  qemu-system-aarch64 \
    -M virt -accel hvf -cpu host -m 4096 \
    -bios "$firmware" \
    -drive file="$disk",if=none,id=data0,format=raw \
    -device virtio-blk-pci,drive=data0 \
    -cdrom "$iso" \
    -serial "file:$log" -display none -monitor none &
  pid=$!
  n=0
  while [ $n -lt 150 ] && ! grep -q "boot count" "$log" 2>/dev/null; do
    sleep 1
    n=$((n+1))
  done
  kill "$pid" 2>/dev/null || true
  wait "$pid" 2>/dev/null || true
}

boot "$first"
boot "$second"

check() {
  if ! grep -q "$2" "$1"; then
    echo "expected '$2' in $1:" >&2
    grep -a "vela-init:" "$1" | tail -10 >&2
    exit 1
  fi
}

check "$first" "vela-init: boot count 1"
check "$first" "vela-init: settings initialized"
check "$second" "vela-init: boot count 2"
check "$second" "vela-init: settings restored"
echo "VM persistence OK: home and settings survived a reboot"
