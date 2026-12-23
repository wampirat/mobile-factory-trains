#!/bin/bash
# The pictures for ramps into frames/full/slope, then all sheets again. Finished frames are kept. Usage: bash render/slope.sh <threads>
cd "$(dirname "$0")" || exit 1
OUT=../frames/full/slope; mkdir -p $OUT
S=$(for ((i = 0; i < 80; i++)); do [ -s "$OUT/$(printf %03d $i).shadow" ] || echo -n "$i,"; done)
[ -n "$S" ] && nice -n 10 ./render3.exe pumpjack-in $OUT 3 "$1" "${S%,}" slope
python pack_pumpjack.py ../frames/full ../mobile-factory-trains_1.0.2/graphics/entity/pumpjack-wagon
