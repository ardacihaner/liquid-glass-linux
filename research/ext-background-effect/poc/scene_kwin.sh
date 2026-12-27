#!/bin/sh
# Runs inside a nested KWin (see run_kwin.sh): starts the clients, captures screenshots.
# Usage: scene_kwin.sh WALLPAPER.png OUTDIR TAG [SCALE]
set -u
here=$(cd "$(dirname "$0")" && pwd)
bin=$here/build/glassdemo
wall=$1 out=$2 tag=$3 scale=${4:-1}
mkdir -p "$out"

shot() { python3 "$here/kwin_capture.py" workspace "$out/$tag-$1.png" --native; }
run() { "$bin" "$@" >>"$out/$tag-log.txt" 2>&1 & echo $!; }

[ "$scale" != 1 ] && WAYLAND_DISPLAY=glassdemo-kwin kscreen-doctor output.Virtual-0.scale.$scale >/dev/null 2>&1
sleep 1
w=$(run wallpaper "$wall")
p=$(run pattern)
sleep 1

# 1. compositor blur + client layers (light), panel and dock
a=$(run panel); b=$(run dock); sleep 1.5; shot light; kill $a $b

# 2. compositor blur only (what the protocol gives without client layers)
a=$(run panel --no-layers); b=$(run dock --no-layers); sleep 1.5; shot blur-only; kill $a $b

# 3. dark tint
a=$(run panel --dark); b=$(run dock --dark); sleep 1.5; shot dark; kill $a $b

# 4. dock refracts the known wallpaper itself (no compositor blur)
a=$(run panel); b=$(run dock --refract "$wall"); sleep 2.5; shot refract; kill $a $b

# 5. coarse region (8 px bands) to show the cost of fewer rectangles
a=$(run panel --band 8); b=$(run dock --band 8); sleep 1.5; shot band8; kill $a $b

# 6. panel without set_window_geometry: the blur region lines up (KWin offset bug)
a=$(run panel --no-geometry); sleep 1.5; shot no-geometry; kill $a

# 7. dock reads the pixels behind itself (ScreenShot2, own windows hidden) and refracts them
a=$(run panel); b=$(run dock --capture-behind); sleep 4; shot capture-behind; kill $a $b

# 8. capture-behind latency from a separate process: what a glass client would see via ScreenShot2 CaptureArea
b=$(run dock); sleep 1
python3 "$here/kwin_capture.py" area 320 680 640 120 "$out/$tag-capture-area.png" --repeat 30 \
    >>"$out/$tag-log.txt" 2>&1
kill $b

kill $w $p
