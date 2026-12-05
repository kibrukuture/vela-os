#!/bin/sh
# Headless render test for the Vela desktop chrome.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)

mkdir -p "$here/out"
rm -f "$here/out"/*.png

docker build -f "$root/vela-os/ui/Dockerfile" -t vela-ui-test "$root"
docker run --rm -v "$here/out:/out" --entrypoint bun vela-ui-test /vela-os/desktop/render-test.ts

ls -l "$here/out"/*.png
echo "desktop render OK: $here/out"
