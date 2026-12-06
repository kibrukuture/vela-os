#!/bin/sh
# Boots the Vela OS ISO with QEMU user-mode networking and asserts the guest
# obtained a DHCP lease.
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
  -M virt -accel hvf -cpu host -m 4096 \
  -bios "$firmware" \
  -netdev user,id=net0 -device virtio-net-pci,netdev=net0 \
  -cdrom "$iso" \
  -serial "file:$log" -display none -monitor none &
pid=$!

deadline=$(( $(date +%s) + 120 ))
while [ "$(date +%s)" -lt "$deadline" ]; do
  if grep -q "network ready" "$log" 2>/dev/null; then
    break
  fi
  sleep 2
done

kill "$pid" 2>/dev/null || true
wait "$pid" 2>/dev/null || true
pid=""

if ! grep -q "10.0.2.15" "$log"; then
  echo "guest did not obtain the user-mode network address:" >&2
  grep -a -E "eth0|network|dhcp" "$log" >&2 || tail -20 "$log" >&2
  exit 1
fi
echo "VM network OK: guest has 10.0.2.15"
