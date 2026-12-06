#!/bin/sh
# Boots the desktop on sway, clicks the Browser dock entry in the VM, and
# asserts Chromium was launched and a window appeared.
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
before="$here/out/browser-before.ppm"
after="$here/out/browser-after.ppm"
log="$here/out/browser.log"
socket="$here/out/qmp.sock"
rm -f "$before" "$after" "$log" "$socket"

qemu-system-aarch64 \
  -M virt -accel hvf -cpu host -m 4096 \
  -bios "$firmware" \
  -device virtio-gpu-pci -device virtio-keyboard-pci \
  -device qemu-xhci -device usb-tablet \
  -vnc :5 \
  -cdrom "$iso" \
  -serial "file:$log" -qmp "unix:$socket,server,nowait" -display none &
qpid=$!

cleanup() {
  kill "$qpid" 2>/dev/null || true
  wait "$qpid" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

n=0
while [ $n -lt 150 ] && ! grep -q "vela-session: starting desktop" "$log" 2>/dev/null; do
  sleep 1
  n=$((n+1))
done
sleep 15

QMP_SOCKET="$socket" BEFORE="$before" AFTER="$after" bun "$here/qmp-drive.ts" || true

wait "$qpid" 2>/dev/null || true
trap - EXIT INT TERM

if [ ! -s "$before" ] || [ ! -s "$after" ]; then
  echo "no screendump produced" >&2
  exit 1
fi

if ! grep -q "vela-browser: starting" "$log"; then
  echo "the dock entry did not launch the browser:" >&2
  tail -15 "$log" >&2
  exit 1
fi

bun "$here/browser-check.ts" "$before" "$after"
echo "VM browser OK: Chromium launched from the dock entry"
