#!/bin/sh
# Apple-like text for the current user: Inter (or SF Pro, if installed) as the
# UI font, rendered without hinting and with greyscale antialiasing.
#
#   scripts/install-fonts.sh            fonts and fontconfig rules
#   scripts/install-fonts.sh --kde      also KDE/Qt font settings (kdeglobals)
#   scripts/install-fonts.sh --gtk      also GTK/GNOME font settings (gsettings)
#   scripts/install-fonts.sh --remove   undo all of it
#
# Everything goes into the home directory; nothing needs root. Changed KDE
# settings are backed up to kdeglobals.liquid-glass.bak first.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
fonts_dir="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/liquid-glass"
conf_dir="${XDG_CONFIG_HOME:-$HOME/.config}/fontconfig/conf.d"
conf="$conf_dir/60-liquid-glass.conf"
kdeglobals="${XDG_CONFIG_HOME:-$HOME/.config}/kdeglobals"

kde=0; gtk=0; remove=0
for arg in "$@"; do
    case "$arg" in
        --kde) kde=1 ;;
        --gtk) gtk=1 ;;
        --remove) remove=1 ;;
        -h|--help) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Unknown option: $arg" >&2; exit 2 ;;
    esac
done

if [ "$remove" = 1 ]; then
    rm -rf "$fonts_dir"
    rm -f "$conf"
    fc-cache -f >/dev/null 2>&1 || true
    if [ -f "$kdeglobals.liquid-glass.bak" ]; then
        mv "$kdeglobals.liquid-glass.bak" "$kdeglobals"
        echo "Restored $kdeglobals"
    fi
    if command -v gsettings >/dev/null 2>&1 && gsettings list-schemas | grep -qx org.gnome.desktop.interface; then
        for key in font-name document-font-name font-hinting font-antialiasing; do
            gsettings reset org.gnome.desktop.interface "$key"
        done
    fi
    echo "Removed."
    exit 0
fi

mkdir -p "$fonts_dir" "$conf_dir"
cp "$root"/src/LiquidGlass/fonts/InterVariable.ttf \
   "$root"/src/LiquidGlass/fonts/InterVariable-Italic.ttf \
   "$root"/src/LiquidGlass/fonts/Inter-LICENSE.txt "$fonts_dir"/
cp "$root"/config/fontconfig/60-liquid-glass.conf "$conf"
fc-cache -f "$fonts_dir" >/dev/null
echo "Fonts:      $fonts_dir"
echo "Fontconfig: $conf"
echo "sans-serif: $(fc-match sans-serif family)"

if fc-list : family | grep -qx "SF Pro Text\|SF Pro"; then
    family="SF Pro"
else
    family="Inter Variable"
fi

if [ "$kde" = 1 ]; then
    write=$(command -v kwriteconfig6 || command -v kwriteconfig5 || true)
    if [ -z "$write" ]; then
        echo "Failed to set KDE fonts: kwriteconfig6 not found" >&2
        exit 1
    fi
    [ -f "$kdeglobals" ] && [ ! -f "$kdeglobals.liquid-glass.bak" ] && cp "$kdeglobals" "$kdeglobals.liquid-glass.bak"
    # QFont::toString(): family, point size, pixel size, style hint, weight, ...
    f() { echo "$family,$1,-1,5,$2,0,0,0,0,0,0,0,0,0,0,1"; }
    "$write" --file kdeglobals --group General --key font "$(f 10 400)"
    "$write" --file kdeglobals --group General --key menuFont "$(f 10 400)"
    "$write" --file kdeglobals --group General --key toolBarFont "$(f 9 400)"
    "$write" --file kdeglobals --group General --key smallestReadableFont "$(f 8 400)"
    "$write" --file kdeglobals --group WM --key activeFont "$(f 10 600)"
    "$write" --file kdeglobals --group General --key XftAntialias true
    "$write" --file kdeglobals --group General --key XftHintStyle hintnone
    "$write" --file kdeglobals --group General --key XftSubPixel none
    echo "KDE:        $family in $kdeglobals (backup: kdeglobals.liquid-glass.bak)"
fi

if [ "$gtk" = 1 ]; then
    if ! command -v gsettings >/dev/null 2>&1; then
        echo "Failed to set GTK fonts: gsettings not found" >&2
        exit 1
    fi
    gsettings set org.gnome.desktop.interface font-name "$family 11"
    gsettings set org.gnome.desktop.interface document-font-name "$family 11"
    gsettings set org.gnome.desktop.interface font-hinting none
    gsettings set org.gnome.desktop.interface font-antialiasing grayscale
    echo "GTK:        $family 11"
fi

echo "Restart applications to apply."
