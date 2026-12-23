#!/bin/sh
# Final render of both wagons. Skips finished frames, so it can be stopped and started again.
cd "$(dirname "$0")/.."
R="nice -n 15 render/fluid-final.exe"
go() {  # wagon, dir, mode, extension of the last file written per frame, number of frames
  mkdir -p $2; list=""
  for i in $(seq 0 $(($5 - 1))); do [ -f $2/$(printf %03d $i).$4 ] || list="$list,$i"; done
  [ -z "$list" ] || $R $1 $2 3 6 ${list#,} $3 || exit 1
  echo "$1 $3 $(date +%T)"
}
for w in "refinery-wagon ref" "chemical-wagon chem"; do
  set -- $w
  go $1 full/$2 body shadow 128
  last=foam; [ $2 = chem ] && last=vat
  go $1 full/$2 fluid $last 128
  go $1 full/$2 motion motion 128
  go $1 full/$2/slope slope shadow 80
  go $1 full/$1-icon icon rgba 1
done
echo done
