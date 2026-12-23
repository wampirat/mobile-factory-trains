#!/bin/bash
# The full render of the pumpjack wagon into frames/full, then the sheets for the mod. Finished frames are kept, so it can be stopped
# and started again. Usage: bash render/full.sh <threads>
cd "$(dirname "$0")" || exit 1
OUT=../frames/full; mkdir -p $OUT; export PHASES=12
todo() { for ((i = 0; i < $1; i += $2)); do f=$(printf %03d $i).$3; [ -s "$OUT/$f" ] || echo -n "$i,"; done; }
B=$(todo 128 1 shadow); [ -n "$B" ] && nice -n 10 ./render2.exe pumpjack-in $OUT 3 "$1" "${B%,}" body
M=$(todo 256 2 motion); [ -n "$M" ] && nice -n 10 ./render2.exe pumpjack-in $OUT 2 "$1" "${M%,}" motion
python pack_pumpjack.py $OUT ../mobile-factory-trains_1.0.2/graphics/entity/pumpjack-wagon
