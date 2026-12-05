#!/bin/sh
# Render test for the vela-ui widget library, using the shared SDL harness.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)

mkdir -p "$here/out"
rm -f "$here/out/widgets.png"

docker build -f "$here/Dockerfile" -t vela-ui-test "$root"
docker run --rm -v "$here/out:/out" -e EXAMPLES=widgets.vela vela-ui-test

test -s "$here/out/widgets.png"
echo "widgets test OK: $here/out/widgets.png"
