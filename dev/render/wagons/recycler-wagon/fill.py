# Copies the nearest rendered frame to the missing ones, for a draft of a few directions. Usage: python fill.py <frames dir>
import os
import shutil
import sys

for folder, count in ((sys.argv[1], 128), (os.path.join(sys.argv[1], "slope"), 80)):
    kinds = {}
    for name in os.listdir(folder):
        number, _, kind = name.partition(".")
        if number.isdigit():
            kinds.setdefault(kind, []).append(int(number))
    for kind, have in kinds.items():
        for i in set(range(count)) - set(have):
            near = min(have, key=lambda k: min(abs(k - i), count - abs(k - i)) if count == 128 else abs(k - i))
            shutil.copyfile(f"{folder}/{near:03}.{kind}", f"{folder}/{i:03}.{kind}")
