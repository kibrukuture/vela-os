#!/bin/sh
# Proves what happens to runtime apk installs: the read-only squashfs root
# rejects them, and they do not survive a reboot, while /data does persist.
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
disk="$here/out/persist-data.img"
first="$here/out/persist-first.log"
second="$here/out/persist-second.log"
rm -f "$disk" "$first" "$second"
dd if=/dev/zero of="$disk" bs=1048576 count=64 2>/dev/null

# Boots the VM once, feeds commands to the serial shell and waits for the
# final marker.
boot() {
  log=$1
  commands=$2
  (
    sleep 30
    printf '%s\n' "$commands"
    sleep 35
  ) | qemu-system-aarch64 \
    -M virt -accel hvf -cpu host -m 2048 \
    -bios "$firmware" \
    -drive file="$disk",if=none,id=data0,format=raw \
    -device virtio-blk-pci,drive=data0 \
    -cdrom "$iso" \
    -serial stdio -display none -monitor none > "$log" 2>&1 &
  qpid=$!
  n=0
  while [ $n -lt 120 ] && ! grep -q "STAGE-DONE" "$log" 2>/dev/null; do
    sleep 2
    n=$((n+2))
  done
  kill "$qpid" 2>/dev/null || true
  wait "$qpid" 2>/dev/null || true
}

boot "$first" "echo READY-1
apk add htop
command -v htop || echo MISSING-HTOP
touch /data/persist-marker
sync
echo STAGE-DONE"

boot "$second" "echo READY-2
command -v htop || echo MISSING-HTOP
ls /data/persist-marker && echo MARKER-PRESENT
echo STAGE-DONE"

check() {
  if ! grep -q "$2" "$1"; then
    echo "expected '$2' in $1:" >&2
    tail -15 "$1" >&2
    exit 1
  fi
}

check "$first" "MISSING-HTOP"
check "$first" "STAGE-DONE"
check "$second" "MISSING-HTOP"
check "$second" "MARKER-PRESENT"
check "$second" "STAGE-DONE"
echo "VM install persistence OK: apk installs do not persist, /data does"
