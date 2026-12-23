# Quick look at raw frames, stacked like in the game. Usage: python still.py <out .png|.gif> <columns> <scale> <burner|furnace>:<frame>:<on|off>[:ore] ...
import math, random, re, sys
from PIL import Image, ImageChops
B = "D:/SteamLibrary/steamapps/common/Factorio/data/base/graphics/entity/"
VAN = B + "cargo-wagon/cargo-wagon"
ORE = {"iron": (.57, .70, .78), "copper": (1, .58, .38), "stone": (.80, .70, .46), "uranium": (.48, .88, .18)}
COLOUR = {"burner": (.5, .3, .2), "furnace": (.8, .3, .1)}
W, H, OX, OY = 560, 470, 250, 320

def raw(path, mode, size, k=0):
    n = size[0] * size[1] * len(mode)
    with open(path, "rb") as f:
        f.seek(n * k)
        return Image.frombytes(mode, size, f.read(n))
def van(part, i, w, h):
    k = i % 32
    return Image.open(f"{VAN}{part}-{i // 32 + 1}.png").convert("RGBA").crop((k % 4 * w, k // 4 * h, k % 4 * w + w, k // 4 * h + h))
def tinted(im, t):
    return Image.merge("RGBA", [c.point(lambda a, t=t: int(min(255, a * t))) for c, t in zip(im.split(), t)] + [im.getchannel("A")])
sh = re.search(r"width = (\d+),\s*height = (\d+),\s*shift = util.by_pixel\(\s*([-\d.]+),\s*([-\d.]+)", open(VAN + "-shadow.lua").read())
def base(n, i):
    d = f"../frames/{n}/{i:03}."
    c, s = Image.new("RGBA", (W, H), (124, 106, 78, 255)), Image.new("L", (W, H))
    im = van("-shadow", i, int(sh[1]), int(sh[2]))
    s.paste(255, (round(OX + float(sh[3]) * 2 - im.width / 2), round(OY + float(sh[4]) * 2 - im.height / 2)), im.getchannel("A"))
    s.paste(255, (OX - 280, OY - 220), raw(d + "shadow", "L", (400, 224)).resize((800, 448)))
    c.paste((25, 21, 16), (0, 0), s.point(lambda a: a // 2))
    c.alpha_composite(van("", i, 442, 408), (OX - 221, OY - 254))
    c.alpha_composite(tinted(van("-mask", i, 400, 372), [t * 2 for t in COLOUR[n]]), (OX - 198, OY - 246))
    c.alpha_composite(raw(d + "rgba", "RGBA", (480, 448)), (OX - 240, OY - 310))
    return c
def chimneys(i):
    a = math.pi * i / 128; s, c = math.sin(a), math.cos(a)
    return [(OX + u * s * (1 + .245 * c * c), OY - u * c * (1 + .245 * c * c) * .7071 - 208 * .7071) for u in (-21, 21)]
SMOKE = B + "smoke/smoke.png"
def puffs(c, i, t, n):
    """n = frames in the loop. Rough copy of the furnace smoke, only for the preview."""
    im = Image.open(SMOKE).convert("RGBA"); w, h = 152, 120
    for e, (x, y) in enumerate(chimneys(i)):
        for k in range(8):
            age = ((t / n * 2 + k / 8 + e / 16) % 1); f = (k * 7 + e * 3) % 60
            p = im.crop((f % 5 * w, f // 5 * h, f % 5 * w + w, f // 5 * h + h)); z = .16 + .55 * age
            p = p.resize((int(w * z), int(h * z)))
            p = tinted(p, (.30, .30, .30)); p.putalpha(p.getchannel("A").point(lambda a: int(a * .75 * (1 - age) * min(1, age * 8 + .3))))
            c.alpha_composite(p, (int(x + 30 * age - p.width / 2), max(0, int(y - 95 * age - p.height / 2))))
cache = {}
def cell(n, i, on, t, count, ore="iron"):
    if (n, i) not in cache: cache[n, i] = base(n, i)
    c, d = cache[n, i].copy(), f"../frames/{n}/{i:03}."
    if ore != "none": c.alpha_composite(tinted(raw(d + "ore", "RGBA", (480, 448)), ORE[ore]), (OX - 240, OY - 310)); c.alpha_composite(tinted(raw(d + "pour", "RGBA", (240, 260), t % 6 if on else 0), ORE[ore]), (OX - 120, OY - 210))
    if on:
        l = raw(d + "light", "RGBA", (480, 448)); a = l.getchannel("A")
        add = Image.new("RGB", c.size); add.paste(Image.composite(l.convert("RGB"), Image.new("RGB", l.size), a), (OX - 240, OY - 310))
        c = ImageChops.add(c.convert("RGB"), add).convert("RGBA")
        c.alpha_composite(raw(d + "fire", "RGBA", (160, 200), t % 16), (OX - 80, OY - 170))
    if n == "furnace": c.alpha_composite(raw(d + "motion", "RGBA", (160, 200), t % 8 if on else 0), (OX - 80, OY - 205))
    if on and n == "burner": puffs(c, i, t, count)
    return c
out, cols, scale = sys.argv[1], int(sys.argv[2]), float(sys.argv[3]); items = [a.split(":") for a in sys.argv[4:]]
count = 32 if out.endswith(".gif") else 1; res = []
for t in range(count):
    s = Image.new("RGB", (W * cols, H * -(-len(items) // cols)))
    for k, (n, i, on, *ore) in enumerate(items): s.paste(cell(n, int(i), on == "on", t, count, *ore).convert("RGB"), (k % cols * W, k // cols * H))
    res.append(s.resize((int(s.width * scale), int(s.height * scale)), Image.Resampling.LANCZOS))
if count == 1: res[0].save(out)
else:
    res = [f.quantize(255, dither=Image.Dither.NONE) for f in res]; res[0].save(out, save_all=True, append_images=res[1:], duration=80, loop=0)
