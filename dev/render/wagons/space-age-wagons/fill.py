# Copies the nearest rendered frame to the missing ones, for a draft of a few directions. Usage: python fill.py <frames dir>
import os
import shutil
import sys

ends = set()
with open(os.path.join(sys.argv[1], "parts.txt")) as f:
    for line in f:
        name, *_, full, _, _ = line.split()
        if full == "1":
            ends.add("ramp-" + name)
for folder in (sys.argv[1], os.path.join(sys.argv[1], "slope")):
    kinds = {}
    for name in os.listdir(folder):
        number, _, kind = name.partition(".")
        if number.isdigit():
            kinds.setdefault(kind, []).append(int(number))
    for kind, have in kinds.items():
        ramp = kind.startswith("ramp-") or folder != sys.argv[1]
        count = 160 if kind in ends else 80 if ramp else 128
        for i in set(range(count)) - set(have):
            # On ramps 40 pictures belong to one direction, on level track the last one is next to the first
            near = min(have, key=lambda k: (k // 40 != i // 40, abs(k - i)) if ramp else min(abs(k - i), count - abs(k - i)))
            shutil.copyfile(f"{folder}/{near:03}.{kind}", f"{folder}/{i:03}.{kind}")
