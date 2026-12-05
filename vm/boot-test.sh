#!/bin/sh
# Boots the Vela OS ISO in QEMU and asserts the serial console reaches the
# Vela shell. Installs QEMU with brew when it is missing.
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

if [ "$(uname -m)" != "arm64" ]; then
  echo "this boot test targets an Apple Silicon host" >&2
  exit 1
fi

firmware="$(brew --prefix)/share/qemu/edk2-aarch64-code.fd"
if [ ! -f "$firmware" ]; then
  echo "missing EFI firmware: $firmware" >&2
  exit 1
fi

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

qemu-system-aarch64 \
  -M virt -accel hvf -cpu host -m 1024 \
  -bios "$firmware" \
  -netdev user,id=net0 -device virtio-net-pci,netdev=net0 \
  -cdrom "$iso" \
  -serial "file:$log" -display none -monitor none &
pid=$!

deadline=$(( $(date +%s) + 120 ))
while [ "$(date +%s)" -lt "$deadline" ]; do
  if grep -q "vela-session: starting desktop" "$log" 2>/dev/null; then
    break
  fi
  sleep 2
done

kill "$pid" 2>/dev/null || true
wait "$pid" 2>/dev/null || true
pid=""

if ! grep -q "Welcome to Vela OS" "$log"; then
  echo "boot did not reach Vela OS:" >&2
  tail -20 "$log" >&2
  exit 1
fi
if ! grep -q "vela-session: starting desktop" "$log"; then
  echo "boot did not start the desktop session:" >&2
  tail -20 "$log" >&2
  exit 1
fi
echo "VM boot OK: desktop session started"
