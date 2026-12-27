#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Screenshots of Liquid Glass applications without a display.
#
#   scripts/screenshot.sh [-s WxH] OUT.png APP [ARGUMENTS]
#
# Runs APP in a headless KWin (kwin_wayland --virtual) with its own Wayland
# socket and passes it `--grab OUT.png`: the application saves its window and
# quits (the examples and `liquid-glass new-app` projects support --grab and
# --delay MS). QT_QPA_PLATFORM=offscreen is no substitute: it uses the software
# renderer, which draws no glass.

set -eu

size=1200x820
if [ "${1:-}" = -s ]; then size=$2; shift 2; fi
[ $# -ge 2 ] || { echo "Usage: screenshot.sh [-s WxH] OUT.png APP [ARGUMENTS]" >&2; exit 2; }
out=$(realpath -m "$1"); shift
width=${size%x*}
height=${size#*x}

command -v kwin_wayland >/dev/null || { echo "screenshot.sh: kwin_wayland not found" >&2; exit 1; }
runtime=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
socket="lg-shot-$$"
kwin_wayland --virtual --no-lockscreen --socket "$socket" --width "$width" --height "$height" \
    >/dev/null 2>&1 &
kwin=$!
trap 'kill $kwin 2>/dev/null; wait $kwin 2>/dev/null || true' EXIT
i=0
while [ ! -S "$runtime/$socket" ] && [ $i -lt 100 ]; do sleep 0.1; i=$((i + 1)); done
[ -S "$runtime/$socket" ] || { echo "screenshot.sh: Failed to start KWin" >&2; exit 1; }

rm -f "$out"
WAYLAND_DISPLAY=$socket QT_QPA_PLATFORM=wayland QT_FORCE_STDERR_LOGGING=1 \
    timeout 60 "$@" --grab "$out" 2>&1 | grep -vE '^$|qt\.qpa\.wayland' || true
[ -f "$out" ] || { echo "screenshot.sh: Failed to save screenshot: $out" >&2; exit 1; }
echo "$out"
