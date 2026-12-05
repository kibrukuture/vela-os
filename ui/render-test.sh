#!/bin/sh
# Headless SDL render tests for the Vela UI shim. Builds and runs in Docker
# because the host does not have SDL2 installed.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)

mkdir -p "$here/out"
rm -f "$here/out"/*.png

docker build -f "$here/Dockerfile" -t vela-ui-test "$root"
docker run --rm -v "$here/out:/out" vela-ui-test

ls -l "$here/out"/*.png
echo "render tests OK: $here/out"
