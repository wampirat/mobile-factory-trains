# Where is the lid of the middle tank in the vanilla fluid wagon? It lies on the axis, so it moves on the screen only by dy.
import math
from PIL import Image, ImageFilter
from still import van
F = list(range(0, 128, 4)); CY = 290 - round(118 * math.sqrt(.5)); R, Q = 17, 13
ELL = [(x, y) for y in range(-Q, Q + 1) for x in range(-R, R + 1) if (x / R) ** 2 + (y / Q) ** 2 <= 1]
def img(i):
    c = Image.new("RGBA", (480, 480), (0, 0, 0, 255)); im, x, y = van("", i); c.alpha_composite(im, (240 + x, 290 + y))
    return c.convert("L").filter(ImageFilter.GaussianBlur(1)).tobytes()
I = {i: img(i) for i in F}
def norm(p):
    m = sum(p) / len(p); s = math.sqrt(sum((v - m) ** 2 for v in p) / len(p)) or 1; return [(v - m) / s for v in p]
def patch(i, dx, dy): a = I[i]; return norm([a[(CY + dy + y) * 480 + 240 + dx + x] for x, y in ELL])
def mean(ps): return norm([sum(v) for v in zip(*ps)])
tpl, off = mean([patch(i, 0, 0) for i in (60, 64, 68)]), {}
P = {(i, x, y): patch(i, x, y) for i in F for x in range(-3, 4) for y in range(-14, 15)}
for it in range(3):
    for i in F:
        off[i] = max((sum(a * b for a, b in zip(P[i, x, y], tpl)) / len(tpl), x, y) for x in range(-3, 4) for y in range(-14, 15))
    tpl = mean([P[(i,) + off[i][1:]] for i in F])
b = off[64][2]
print(" ".join(f"{i}:{off[i][1]},{off[i][2] - b}({off[i][0]:.2f})" for i in F))
c = [abs(math.cos(math.pi * i / 128)) for i in F]; y = [off[i][2] - b for i in F]; mc, my = sum(c) / len(c), sum(y) / len(y)
k = sum((a - mc) * (d - my) for a, d in zip(c, y)) / sum((a - mc) ** 2 for a in c); print(f"dy = {k:.1f} * |cos| + {my - k * mc:.1f}")
