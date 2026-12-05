#!/bin/sh
# Builds the Vela OS ISO in Docker and leaves it in vela-os/iso/out/.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)

mkdir -p "$here/out"
rm -f "$here/out/vela-os.iso"

docker build -f "$here/Dockerfile" -t vela-os-iso "$root"
docker run --rm -v "$here/out:/out" vela-os-iso

test -s "$here/out/vela-os.iso"
ls -l "$here/out/vela-os.iso"
