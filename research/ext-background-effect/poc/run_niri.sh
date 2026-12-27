#!/bin/sh
# Nested niri inside a headless KWin (niri's winit backend needs a parent compositor).
# Usage: run_niri.sh WALLPAPER.png OUTDIR [true|false]   (xray default for glass surfaces)
set -eu
here=$(cd "$(dirname "$0")" && pwd)
wall=$(realpath "$1") out=$(realpath -m "$2") xray=${3:-true}
tmp=$(mktemp -d)
mkdir -p "$tmp/config" "$tmp/data" "$tmp/cache" "$out"
sed "s/XRAY_DEFAULT/$xray/" "$here/niri-test.kdl" >"$tmp/niri.kdl"
printf 'spawn-at-startup "sh" "%s" "%s" "%s" "%s"\n' "$here/scene_niri.sh" "$wall" "$out" \
    "niri-xray-$xray" >>"$tmp/niri.kdl"
cat >"$tmp/inner.sh" <<INNER
#!/bin/sh
sleep 1
WAYLAND_DISPLAY=glassdemo-kwin niri -c "$tmp/niri.kdl" 2>"$out/niri-xray-$xray-compositor.log"
INNER
chmod +x "$tmp/inner.sh"
XDG_CONFIG_HOME=$tmp/config XDG_DATA_HOME=$tmp/data XDG_CACHE_HOME=$tmp/cache \
    dbus-run-session -- kwin_wayland --virtual --width 1600 --height 1000 \
    --socket glassdemo-kwin --exit-with-session "$tmp/inner.sh" 2>/dev/null || true
rm -rf "$tmp"
