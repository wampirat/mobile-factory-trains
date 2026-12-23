#!/bin/sh
# Draft frames, one low priority process per kind. Usage: run.sh <out dir> <samples> <threads each> <frames> [kinds]
cd "$(dirname "$0")"; mkdir -p "$1"
for m in ${5:-body load belt motion}; do ( s=$(date +%s); nice -n 5 ./miner.exe mining-wagon "$1" $2 $3 $4 $m; echo "$m $(( $(date +%s) - s ))s" ) & done; wait
