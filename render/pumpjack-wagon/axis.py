# Marks where the renderer expects the lids of the three tanks, on the vanilla fluid wagon. Usage: python axis.py <out.png>
import math, sys
from PIL import Image, ImageDraw
from still import van
K = math.sqrt(.5)
S = Image.new("RGB", (4 * 480, 2 * 480), (124, 106, 78))
for n, i in enumerate((8, 16, 24, 32, 40, 48, 96, 112)):
    c = Image.new("RGBA", (480, 480), (124, 106, 78, 255)); ox, oy = 240, 290
    im, x, y = van("", i); c.alpha_composite(im, (ox + x, oy + y)); d = ImageDraw.Draw(c)
    t = math.pi * i / 128; s, k = math.sin(t), math.cos(t); st = 1 + .245 * k * k
    for u in (-128, 0, 128):
        px, py = ox + st * u * s, oy - 10 * abs(k) + (-st * u * k - 118) * K
        d.line((px - 9, py, px + 9, py), fill=(255, 0, 0), width=2); d.line((px, py - 9, px, py + 9), fill=(255, 0, 0), width=2)
    d.text((8, 8), str(i), fill=(255, 255, 255))
    S.paste(c.convert("RGB"), (n % 4 * 480, n // 4 * 480))
S.save(sys.argv[1])
