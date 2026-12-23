#!/bin/sh
# Renders and packs the wagon, on level track and on ramps. Finished frames are kept; after a change of the model use a new work dir.
# For a quick look FRAMES, FRAMES_FULL and FRAMES_SLOPE name the frames to render, and the nearest ones stand in for the others.
# Usage: sh render.sh <work dir> <draft|final> <graphics mod dir>
set -e
[ $# -eq 3 ] || { sed -n 4,4p "$0"; exit 1; }
here=$(cd "$(dirname "$0")" && pwd)
wagon=recycler-wagon; samples=3; [ "$2" = draft ] && samples=1
mkdir -p "$1/$2/slope" "$1/$2/icon"; out=$(cd "$1/$2" && pwd); mod=$(cd "$3" && pwd)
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
for p in works jaw glow; do part "$out" $p $p "${FRAMES_FULL:-${FRAMES:-$all}}"; done
# Ramps: the wagon without its moving parts, then the parts. Those at an end have 160 pictures, first this end, then the other
part "$out/slope" ramp-body shadow "${FRAMES_SLOPE:-$(seq 0 79)}"
part "$out" ramp-works ramp-works "${FRAMES_SLOPE:-$(seq 0 79)}"
for p in jaw glow; do part "$out" ramp-$p ramp-$p "${FRAMES_SLOPE_FULL:-$(seq 0 159)}"; done
part "$out/icon" icon rgba 40
[ -z "$FRAMES" ] || python "$here/fill.py" "$out"
python "$here/pack.py" "$wagon" "$out" "$out/icon/040.rgba" "$mod" "$out/quant.exe"
python "$here/../../pack_ramp.py" "$wagon" "$out" "$mod" "$out/quant.exe"
echo "packed into $mod"
