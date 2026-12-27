#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Regenerates the README screenshots in docs/screenshots.
#
#   scripts/readme-screenshots.sh [BUILD_DIR]
#
# Needs a build (default: build/), kwin_wayland, dbus-run-session, python3 with
# dbus and PIL, and KCalc for the widget style. Everything runs in headless
# KWin sessions with their own D-Bus session and temporary home or XDG folders,
# so the user's files, settings and fonts neither appear nor change.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
build=$(realpath "${1:-$root/build}")
bin=$build/bin
out=$root/docs/screenshots
shot=$root/scripts/screenshot.sh
capture=$root/research/ext-background-effect/poc/kwin_capture.py
# Short path: Wayland socket paths are limited to 108 bytes.
tmp=$(mktemp -d /tmp/lg-readme-XXXXXX)
cleanup() {
    # Services started by the sessions (portal, secret service) outlive their bus.
    for p in $(pgrep -u "$(id -u)"); do
        grep -qzx "LG_README_SESSION=$tmp" "/proc/$p/environ" 2>/dev/null && kill "$p" 2>/dev/null || true
    done
    for _ in 1 2 3 4 5; do rm -rf "$tmp" 2>/dev/null && return; sleep 1; done
}
trap cleanup EXIT
trap 'exit 130' INT TERM
mkdir -p "$out"
export LG_README_SESSION="$tmp"

# The same result on every desktop: no platform theme, plugins or style from
# the caller's environment.
unset QT_QPA_PLATFORMTHEME QT_PLUGIN_PATH QT_STYLE_OVERRIDE QT_QUICK_CONTROLS_STYLE

# Photos for the gallery: KDE wallpapers under LGPL-3.0 (credited in the
# README). The catalog and controls banners use Cascade from the same package.
mkdir -p "$tmp/photos"
for w in Cascade ColorfulCups Canopee Opal Kokkini; do
    f=$(find "/usr/share/wallpapers/$w/contents/images" -type f | sort -V | tail -n 1)
    [ -n "$f" ] && ln -s "$f" "$tmp/photos/$w.${f##*.}"
done

# Qt Quick: the examples save their own window (--grab).
"$shot" -s 1200x820 "$out/catalog-glass.png" "$bin/liquidglass-catalog" --page glass --appearance light
"$shot" -s 1200x820 "$out/catalog-materials-dark.png" "$bin/liquidglass-catalog" --page materials --appearance dark
"$shot" -s 1200x820 "$out/catalog-sheet.png" "$bin/liquidglass-catalog" --page alerts --open sheet --appearance light
"$shot" -s 1200x820 "$out/catalog-lists-dark.png" "$bin/liquidglass-catalog" --page lists --appearance dark
"$shot" -s 1100x760 "$out/gallery.png" "$bin/liquidglass-gallery" --images "$tmp/photos" --no-panel --scroll 200
"$shot" -s 900x700 "$out/controls.png" "$bin/liquidglass-controls"
"$shot" -s 900x700 "$out/controls-dark-menu.png" "$bin/liquidglass-controls" --dark --open menu

# Qt Widgets: KCalc through `liquid-glass run`, in a nested KWin with a
# temporary home folder and a KDE environment (the Plasma platform theme
# reports the colour scheme).
kcalc_shot() {  # OUT.png light|dark
    home=$tmp/home-$2
    mkdir -p "$home/.config" "$home/.local/share" "$home/.cache" "$home/.local/state" "$tmp/run-$2"
    chmod 700 "$tmp/run-$2"
    if [ "$2" = dark ]; then
        cp /usr/share/color-schemes/BreezeDark.colors "$home/.config/kdeglobals"
    fi
    cat >"$tmp/scene-$2.sh" <<SCENE
#!/bin/sh
sleep 1
'$bin/liquid-glass' run kcalc & p=\$!
sleep 4
python3 '$capture' window '$1'
kill \$p
wait \$p 2>/dev/null
SCENE
    chmod +x "$tmp/scene-$2.sh"
    rm -f "$1"
    HOME=$home XDG_CONFIG_HOME=$home/.config XDG_DATA_HOME=$home/.local/share \
        XDG_CACHE_HOME=$home/.cache XDG_STATE_HOME=$home/.local/state XDG_RUNTIME_DIR=$tmp/run-$2 \
        XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6 QT_QPA_PLATFORMTHEME=kde \
        dbus-run-session -- kwin_wayland --virtual --no-lockscreen --width 1280 --height 800 \
        --socket lg-readme --exit-with-session "$tmp/scene-$2.sh" >"$tmp/kwin-$2.log" 2>&1 || true
    [ -f "$1" ] || { cat "$tmp/kwin-$2.log" >&2; echo "readme-screenshots.sh: Failed to capture KCalc" >&2; exit 1; }
    echo "$1"
}
kcalc_shot "$out/kcalc.png" light
kcalc_shot "$out/kcalc-dark.png" dark

# Lossless size reduction: the windows are opaque, so drop the alpha channel.
python3 - "$out"/*.png <<'PY'
import sys
from PIL import Image
for path in sys.argv[1:]:
    Image.open(path).convert("RGB").save(path, optimize=True)
PY
ls -l "$out"
