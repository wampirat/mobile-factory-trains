#!/bin/sh
# Renders and packs one of the wagons, on level track and on ramps. Finished frames are kept; after a change of the model use a new work dir.
# For a quick look FRAMES, FRAMES_FULL (parts of one end), FRAMES_SLOPE and FRAMES_SLOPE_FULL name the frames to render, and the nearest ones stand in for the others.
# Usage: sh render.sh <wagon> <work dir> <draft|final> <graphics mod dir>
set -e
[ $# -eq 4 ] || { sed -n 4,4p "$0"; exit 1; }
here=$(cd "$(dirname "$0")" && pwd)
wagon=$1; samples=3; [ "$3" = draft ] && samples=1
mkdir -p "$2/$3/$wagon/slope" "$2/$3/$wagon/icon"; bin=$(cd "$2/$3" && pwd); out=$bin/$wagon; mod=$(cd "$4" && pwd)
[ -x "$bin/quant.exe" ] || g++ -O3 -march=native -static -o "$bin/quant.exe" "$here/../../quant.cpp"
[ -x "$bin/render.exe" ] || g++ -O3 -march=native -ffast-math -static -o "$bin/render.exe" "$here/render.cpp"
"$bin/render.exe" "$wagon" parts | tr -d '\r' > "$out/parts.txt"
part() {  # dir, mode, extension of the last file of a frame, frame numbers
  list=
  for i in $4; do [ -s "$1/$(printf %03d "$i").$3" ] || list=$list,$i; done
  [ -z "$list" ] || nice -n 15 "$bin/render.exe" "$wagon" "$1" $samples "${THREADS:-6}" "${list#,}" "$2"
  echo "$wagon $2 $(date +%T)"
}
all=$(seq 0 127); slopes=$(seq 0 79)
part "$out" body shadow "${FRAMES:-$all}"
# Ramps: the wagon without its moving parts, then the parts. Those at an end have 160 pictures, first this end, then the other
part "$out/slope" ramp-body shadow "${FRAMES_SLOPE:-$slopes}"
while read -r p w h n u z full lower light; do
  if [ "$full" = 1 ]; then part "$out" "$p" "$p" "${FRAMES_FULL:-${FRAMES:-$all}}"; else part "$out" "$p" "$p" "${FRAMES:-$all}"; fi
  if [ "$full" = 1 ]; then part "$out" "ramp-$p" "ramp-$p" "${FRAMES_SLOPE_FULL:-${FRAMES_SLOPE:-$(seq 0 159)}}"
  else part "$out" "ramp-$p" "ramp-$p" "${FRAMES_SLOPE:-$slopes}"; fi
done < "$out/parts.txt"
part "$out/icon" icon rgba 40
[ -z "$FRAMES" ] || python "$here/fill.py" "$out"
python "$here/pack.py" "$wagon" "$out" "$out/icon/040.rgba" "$mod" "$bin/quant.exe"
python "$here/../../pack_ramp.py" "$wagon" "$out" "$mod" "$bin/quant.exe"
echo "packed $wagon into $mod"
