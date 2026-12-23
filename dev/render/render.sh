#!/bin/sh
# Renders a wagon and packs it into a graphics mod folder: level track, ramps and the icon.
# Usage: sh dev/render/render.sh <wagon> <work dir> <draft|final> <graphics mod dir> [motion]
# motion: the model has parts with + MOVING. Finished frames are kept, so it can be stopped and started again:
# after a change of the model use a new work dir, or old and new frames get mixed. THREADS=6 by default.
set -e
[ $# -ge 4 ] || { sed -n 2,5p "$0"; exit 1; }
here=$(cd "$(dirname "$0")" && pwd)
wagon=$1; samples=3; [ "$3" = draft ] && samples=1
mkdir -p "$2/$3/slope" "$2/$3/icon"; out=$(cd "$2/$3" && pwd)
mod=$(cd "$4" && pwd)
# The programs live in the work dir, so a render of another wagon is never disturbed. -static: they start from any shell
[ -x "$out/quant.exe" ] || g++ -O3 -march=native -static -o "$out/quant.exe" "$here/quant.cpp"
[ -x "$out/render.exe" ] || g++ -O3 -march=native -ffast-math -static -o "$out/render.exe" "$here/render.cpp"
part() {  # dir, mode, extension of the last file of a frame, frame numbers
  list=
  for i in $4; do [ -s "$1/$(printf %03d "$i").$3" ] || list=$list,$i; done
  [ -z "$list" ] || nice -n 15 "$out/render.exe" "$wagon" "$1" $samples "${THREADS:-6}" "${list#,}" "$2"
  echo "$2 $(date +%T)"
}
part "$out" body shadow "$(seq 0 127)"
[ "$5" = motion ] && part "$out" motion motion "$(seq 0 127)"
part "$out/slope" slope shadow "$(seq 0 79)"
part "$out/icon" icon rgba 40
python "$here/pack.py" "$wagon" "$out" "$out/icon/040.rgba" "$mod" "$out/quant.exe"
echo "packed into $mod"
