# Compares the shadow of a plain fluid wagon body for several light heights with the vanilla shadow sprite. Usage: python fit_shadow.py
import os, subprocess, sys
from PIL import Image, ImageChops
from still import van, raw
F = (0, 14, 25, 39, 64, 90, 103, 114)
for sun in (2.0, 2.2):
    d = f"../frames/fit{sun}"; os.makedirs(d, exist_ok=True)
    subprocess.run(["./render2.exe", "pumpjack-in", d, "1", "4", ",".join(map(str, F)), "fit"], env={**os.environ, "SUN": str(sun), "GDY": sys.argv[1]}, check=True)
    iou, edge = [], []
    for i in F:
        a = Image.new("L", (800, 448)); im, x, y = van("-shadow", i)
        a.paste(255, (280 + x, 220 + y), im.getchannel("A")); a = a.point(lambda v: 255 * (v > 100))
        b = raw(f"{d}/{i:03}.shadow", "L", (400, 224)).resize((800, 448)).point(lambda v: 255 * (v > 100))
        n = lambda q: q.histogram()[255]
        iou.append(n(ImageChops.multiply(a, b)) / n(ImageChops.lighter(a, b))); edge.append(b.getbbox()[2] - a.getbbox()[2])
    print(sun, "overlap", [round(v, 2) for v in iou], "mean", round(sum(iou) / len(F), 3), "right edge", edge)
