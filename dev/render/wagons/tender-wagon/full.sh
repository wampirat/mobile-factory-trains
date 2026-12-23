#!/bin/sh
# All frames of the tender. Usage: sh full.sh <frames dir> [samples]. Finished modes are skipped
# Build render.exe here first, see ../README.md
cd "$(dirname "$0")"; mkdir -p "$1/slope" "$1/icon"; s=${2:-3}
half=$(seq -s, 0 63)
[ -s "$1/icon/040.rgba" ] || ./render.exe tender-wagon "$1/icon" $s 6 40 icon
[ -s "$1/127.shadow" ] || ./render.exe tender-wagon "$1" $s 6 all body
for k in chunks cubes logs cans; do
  [ -s "$1/127.side-$k" ] || ./render.exe tender-wagon "$1" $s 6 all side-$k
  [ -s "$1/063.mid-$k" ] || ./render.exe tender-wagon "$1" $s 6 $half mid-$k  # looks the same after half a turn
  echo "$k $(date +%T)"
done
[ -s "$1/slope/079.shadow" ] || ./render.exe tender-wagon "$1/slope" $s 6 all slope
echo done "$(date +%T)"
