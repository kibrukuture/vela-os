#!/bin/sh
# Vela OS Wayland session.
#
# The Wayland compositor and the terminal come from the Alpine base
# distribution; the Vela shell and apps are terminal programs hosted inside
# that terminal, and Linux GUI apps from Alpine run as ordinary Wayland
# clients alongside it.
set -eu

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-1}"

# cage is a kiosk Wayland compositor packaged in Alpine: it runs one client
# fullscreen, here a terminal hosting the Vela shell.
exec cage -s -- foot /usr/local/bin/vela-shell
