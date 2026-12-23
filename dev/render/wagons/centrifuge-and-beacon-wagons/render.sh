#!/bin/sh
# Renders and packs one of the two wagons. Finished frames are kept; after a change of the model use a new work dir.
# For a quick look FRAMES, FRAMES_FULL and FRAMES_SLOPE name the frames to render, and the nearest ones stand in for the others.
# Usage: sh render.sh <centrifuge-wagon|beacon-wagon> <work dir> <draft|final> <graphics mod dir>
set -e
[ $# -eq 4 ] || { sed -n 4,4p "$0"; exit 1; }
here=$(cd "$(dirname "$0")" && pwd)
wagon=$1; samples=3; [ "$3" = draft ] && samples=1
mkdir -p "$2/$3/slope" "$2/$3/icon"; out=$(cd "$2/$3" && pwd); mod=$(cd "$4" && pwd)
[ -x "$out/quant.exe" ] || g++ -O3 -march=native -static -o "$out/quant.exe" "$here/../../quant.cpp"
[ -x "$out/render.exe" ] || g++ -O3 -march=native -ffast-math -static -o "$out/render.exe" "$here/render.cpp"
part() {  # dir, mode, extension of the last file of a frame, frame numbers
  list=
  for i in $4; do [ -s "$1/$(printf %03d "$i").$3" ] || list=$list,$i; done
  [ -z "$list" ] || nice -n 15 "$out/render.exe" "$wagon" "$1" $samples "${THREADS:-6}" "${list#,}" "$2"
  echo "$2 $(date +%T)"
}
all=$(seq 0 127)
part "$out" body shadow "${FRAMES:-$all}"
if [ "$wagon" = beacon-wagon ]; then parts="module stripe lamps wires mast"; else parts="drum end-drum glow end-glow core end-core"; fi
for p in $parts; do part "$out" "$p" "$p" "${FRAMES_FULL:-${FRAMES:-$all}}"; done
part "$out/slope" slope shadow "${FRAMES_SLOPE:-$(seq 0 79)}"
part "$out/icon" icon rgba 40
[ -z "$FRAMES" ] || python "$here/fill.py" "$out"
python "$here/pack.py" "$wagon" "$out" "$out/icon/040.rgba" "$mod" "$out/quant.exe"
echo "packed into $mod"
