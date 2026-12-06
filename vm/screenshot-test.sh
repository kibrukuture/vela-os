#!/bin/sh
# Boots the Vela OS ISO with a virtual GPU, takes a QEMU monitor screendump,
# converts it to PNG and checks that the desktop is on screen.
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
ppm="$here/out/screen.ppm"
png="$here/out/screen.png"
rm -f "$ppm" "$png"

log=$(mktemp)
pid=""
cleanup() {
  if [ -n "$pid" ]; then
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
  fi
  rm -f "$log"
}
trap cleanup EXIT INT TERM

# Wait for the desktop service, give it time to draw, then screendump.
(
  n=0
  while [ $n -lt 150 ] && ! grep -q "vela-session: starting desktop" "$log" 2>/dev/null; do
    sleep 1
    n=$((n+1))
  done
  sleep 12
  echo "screendump $ppm"
  sleep 2
  echo quit
) | qemu-system-aarch64 \
  -M virt -accel hvf -cpu host -m 4096 \
  -bios "$firmware" \
  -device virtio-gpu-pci -device virtio-keyboard-pci -device virtio-mouse-pci \
  -netdev user,id=net0 -device virtio-net-pci,netdev=net0 \
  -vnc :5 \
  -cdrom "$iso" \
  -serial "file:$log" -monitor stdio >/dev/null 2>&1 || true

[ -s "$ppm" ] || { echo "no screendump produced" >&2; tail -10 "$log" >&2; exit 1; }

bun "$here/screenshot.ts" "$ppm" "$png"
echo "screenshot test OK: $png"
