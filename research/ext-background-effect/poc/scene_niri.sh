#!/bin/sh
# Runs inside nested niri (see run_niri.sh): starts the clients, captures with grim.
# Usage: scene_niri.sh WALLPAPER.png OUTDIR TAG
set -u
here=$(cd "$(dirname "$0")" && pwd)
bin=$here/build/glassdemo
wall=$1 out=$2 tag=$3
mkdir -p "$out"

shot() { grim "$out/$tag-$1.png"; }
run() { "$bin" "$@" >>"$out/$tag-log.txt" 2>&1 & echo $!; }

sleep 1
w=$(run wallpaper "$wall")
p=$(run pattern)
sleep 1
a=$(run panel); b=$(run dock); sleep 2; shot light; kill $a $b
a=$(run panel --no-layers); b=$(run dock --no-layers); sleep 2; shot blur-only; kill $a $b
a=$(run panel); b=$(run dock --refract "$wall"); sleep 2.5; shot refract; kill $a $b
# capture-behind latency with wlr-screencopy (grim); includes the dock itself
b=$(run dock); sleep 1
t0=$(date +%s%N)
for i in $(seq 20); do grim -g "320,680 640x120" "$out/$tag-capture-area.png"; done
t1=$(date +%s%N)
echo "grim region capture: $(( (t1 - t0) / 20000000 )) ms per capture (incl. process start)" >>"$out/$tag-log.txt"
kill $b
kill $w $p
niri msg action quit --skip-confirmation
