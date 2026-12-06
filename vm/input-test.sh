#!/bin/sh
# Boots the Vela OS ISO, sends a key through the QEMU monitor, and asserts the
# desktop changed (workspace switch).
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
before="$here/out/before.ppm"
after="$here/out/after.ppm"
rm -f "$before" "$after"

log=$(mktemp)
cleanup() {
  rm -f "$log"
}
trap cleanup EXIT INT TERM

(
  n=0
  while [ $n -lt 150 ] && ! grep -q "vela-session: starting desktop" "$log" 2>/dev/null; do
    sleep 1
    n=$((n+1))
  done
  sleep 12
  echo "screendump $before"
  sleep 2
  echo "sendkey 2"
  sleep 2
  echo "screendump $after"
  sleep 2
  echo quit
) | qemu-system-aarch64 \
  -M virt -accel hvf -cpu host -m 4096 \
  -bios "$firmware" \
  -device virtio-gpu-pci -device virtio-keyboard-pci -device virtio-mouse-pci \
  -vnc :5 \
  -cdrom "$iso" \
  -serial "file:$log" -monitor stdio >/dev/null 2>&1 || true

if [ ! -s "$before" ] || [ ! -s "$after" ]; then
  echo "no screendump produced" >&2
  exit 1
fi

bun "$here/input-check.ts" "$before" "$after"
echo "VM input OK: workspace switch changed the desktop"
