#!/bin/sh
# Final render of the mining wagon into full/. Starts after the fluid wagons are finished and no other wagon render has run for 3 minutes.
# Can be stopped and started again: frames that exist are kept.
cd "$(dirname "$0")/.."
g++ -O3 -march=native -ffast-math -static render/render.cpp -o render/miner-final.exe || exit 1
FLUID=../fluid-wagons-work/full/chem/slope
free=0; n=0
while [ $free -lt 3 ] && [ $n -lt 600 ]; do
  if [ $(ls $FLUID 2>/dev/null | grep -c shadow) -ge 80 ] &&
    powershell -NoProfile -Command "if (Get-Process | ? { \$_.ProcessName -match '^(render\d*|r\d+|fluid-final|heat-render)\$' }) { exit 1 }"; then free=$((free+1)); else free=0; fi
  n=$((n+1)); sleep 60
done
[ $free -lt 3 ] && { echo "still busy"; exit 1; }
# part <dir> <mode> <extension> <frames>
part() {
  mkdir -p $1; list=
  for i in $(seq 0 $(($4 - 1))); do f=$(printf %03d $i); [ -s $1/$f.$3 ] || list=$list,$i; done
  [ -z "$list" ] || nice -n 15 render/miner-final.exe mining-wagon $1 3 6 ${list#,} $2 || exit 1
  echo "$2 $(date +%T)"
}
part full body shadow 128; part full motion motion 128; part full load load 128; part full belt belt 128
part full/slope slope shadow 80
part full/icon icon rgba 1
echo "done $(date +%T)"; ls full full/slope | sed 's/.*\.//' | sort | uniq -c
