#!/bin/sh
# Nested KWin (virtual backend, own D-Bus session and config) running scene_kwin.sh.
# The virtual backend ignores --scale, so the scene sets it with kscreen-doctor.
# Usage: run_kwin.sh WALLPAPER.png OUTDIR [SCALE]
set -eu
here=$(cd "$(dirname "$0")" && pwd)
wall=$(realpath "$1") out=$(realpath -m "$2") scale=${3:-1}
tmp=$(mktemp -d)
mkdir -p "$tmp/config" "$tmp/data" "$tmp/cache" "$out"
XDG_CONFIG_HOME=$tmp/config XDG_DATA_HOME=$tmp/data XDG_CACHE_HOME=$tmp/cache \
    dbus-run-session -- kwin_wayland --virtual --width $((1280 * scale)) --height $((800 * scale)) \
    --socket glassdemo-kwin --exit-with-session "$here/scene_kwin.sh $wall $out kwin-${scale}x $scale" \
    2>"$out/kwin-${scale}x-compositor.log" || true
rm -rf "$tmp"
