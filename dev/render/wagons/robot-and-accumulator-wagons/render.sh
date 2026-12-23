#!/bin/sh
# Renders and packs one of the two wagons. Finished frames are kept; after a change of the model use a new work dir.
# Usage: sh render.sh <roboport-wagon|accumulator-wagon> <work dir> <draft|final> <graphics mod dir>
set -e
[ $# -eq 4 ] || { sed -n 3,3p "$0"; exit 1; }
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
part "$out" body shadow "$(seq 0 127)"
if [ "$wagon" = roboport-wagon ]; then parts="door antenna robots"; else parts="glow gauge"; fi
for p in $parts; do part "$out" "$p" "$p" "$(seq 0 127)"; done
part "$out/slope" slope shadow "$(seq 0 79)"
part "$out/icon" icon rgba 40
python "$here/pack.py" "$wagon" "$out" "$out/icon/040.rgba" "$mod" "$out/quant.exe"
echo "packed into $mod"
