# Checks chute.lua against the rendered bins: does every chunk land inside, in all directions and at all levels?
# Usage: python check_pour.py <falls.txt from the game> <dir with .mask files>. Prints how many fail; writes nothing.
import math, sys
from collections import Counter
R = 6  # radius of a chunk on the screen, in sprite pixels
disc = [(x, y) for x in range(-R, R + 1) for y in range(-R, R + 1) if x * x + y * y <= R * R]
masks, land, path, n, worst = {}, Counter(), Counter(), 0, Counter()
for line in open(sys.argv[1]):
    j, side, level, x, y, dx, dy, h, vs = map(float, line.split()); j, side, level = int(j), int(side), int(level)
    view = (j + (64 if side < 0 else 0)) % 128  # the other end is the same picture half a turn on
    if view not in masks: masks[view] = open(f"{sys.argv[2]}/{view:03}.mask", "rb").read()
    t = 2 * math.pi * view / 128; st = 1 + .245 * math.cos(t) ** 2
    cx, cy = 125 * st * math.sin(t), (-125 * st * math.cos(t) - 128) * math.sqrt(.5)
    ticks = (vs + math.sqrt(vs * vs + .008 * h)) / .004; n += 1
    def bad(k, ok):
        z = max(0, h + vs * k - .002 * k * k); px, py = (x + dx * k) * 64 - cx + 70, (y + dy * k - z) * 64 - cy + 75
        return sum(masks[view][int(py + b) * 140 + int(px + a)] not in ok for a, b in disc) / len(disc)
    e = bad(ticks, (1, 2))
    if e > .12: land[view] += 1; worst[level] += 1
    if any(bad(k, (1, 2)) > .12 for k in range(int(ticks * .6), int(ticks) + 1)): path[view] += 1
print(f"{n} falls, {sum(land.values())} land on an edge, {sum(path.values())} touch one in the last 40% of the fall")
print("landing, by direction", sorted(land.items())); print("by level", sorted(worst.items())); print("falling", sorted(path.items()))
