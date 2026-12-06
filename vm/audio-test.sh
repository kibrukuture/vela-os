#!/bin/sh
# Boots the Vela OS ISO with a sound device and asserts the desktop applied
# the persisted volume through amixer.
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
log="$here/out/audio.log"
rm -f "$log"

qemu-system-aarch64 \
  -M virt -accel hvf -cpu host -m 4096 \
  -bios "$firmware" \
  -audiodev coreaudio,id=snd0 -device intel-hda -device hda-output,audiodev=snd0 \
  -cdrom "$iso" \
  -serial "file:$log" -display none -monitor none &
pid=$!
n=0
while [ $n -lt 150 ] && ! grep -q "vela-desktop: volume" "$log" 2>/dev/null; do
  sleep 1
  n=$((n+1))
done
kill "$pid" 2>/dev/null || true
wait "$pid" 2>/dev/null || true

if ! grep -q "vela-desktop: volume 40" "$log"; then
  echo "the desktop did not apply the volume:" >&2
  grep -a -E "amixer|volume|hda|snd" "$log" | tail -10 >&2 || tail -20 "$log" >&2
  exit 1
fi
percent=$(grep -o '\[[0-9]*%\]' "$log" | head -1 | tr -d '[]%')
if [ -z "$percent" ] || [ "$percent" -lt 38 ] || [ "$percent" -gt 42 ]; then
  echo "amixer did not report ~40% (got '${percent:-nothing}'):" >&2
  grep -a -E "Playback|volume" "$log" | tail -10 >&2
  exit 1
fi
if ! grep -q "\[on\]" "$log"; then
  echo "the master channel is still muted" >&2
  exit 1
fi
echo "VM audio OK: volume set to ${percent}%"
