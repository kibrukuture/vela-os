#!/bin/sh
# Verifies the installable app catalog: the Vela entries exist, every apk
# package resolves in the Alpine repos, and the runtime-install limitation is
# documented.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)

output=$(bun run "$root/vela/src/cli.ts" run "$root/vela-os/desktop/tests/apps_catalog_test.vela")
echo "$output"

packages=$(echo "$output" | grep '^pkg:' | sed 's/^pkg://' | tr '\n' ' ')
if [ -z "$packages" ]; then
  echo "the catalog listed no packages" >&2
  exit 1
fi

if ! command -v docker >/dev/null 2>&1; then
  echo "docker is needed to query the Alpine repositories" >&2
  exit 1
fi
docker run --rm alpine:3.25 sh -c "
  apk update >/dev/null 2>&1
  for p in $packages; do
    found=\$(apk search -x \"\$p\")
    if [ -z \"\$found\" ]; then echo \"missing package: \$p\"; exit 1; fi
    echo \"available: \$found\"
  done
"

if ! grep -q "does not survive a reboot" "$root/vela-os/README.md"; then
  echo "the runtime install limitation is not documented" >&2
  exit 1
fi

echo "App catalog OK: $packages"
