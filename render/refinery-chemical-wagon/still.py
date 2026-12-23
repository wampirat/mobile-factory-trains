# Quick look at raw frames: vanilla wagon + body + tinted fluid and foam + pumps + smoke, stacked like in the game.
# Usage: python still.py <out .png or .gif> <columns> <scale> <item> ...   item = wagon:frame:recipe:on|off
import re
import sys
from PIL import Image

B = "D:/SteamLibrary/steamapps/common/Factorio/data/base/graphics/entity/"
VAN = B + "cargo-wagon/cargo-wagon"
N = 12
WAGON = {"refinery": ("frames/ref", (.3, .3, .3), 214), "chemical": ("frames/chem", (.1, .7, .2), 214)}  # frames, wagon colour, top of the chimney
RECIPES = {  # crafting_machine_tint of the base game: primary, secondary, tertiary, quaternary
    "basic": [(.489, .316, .549)], "advanced": [(.996, .454, .061)], "coal": [(.406, .095, 0)],
    "acid": [(1, .958, 0), (1, .852, .172), (.876, .869, .597), (.969, 1, .019)],
    "plastic": [(1, 1, 1), (.771, .771, .771), (.768, .665, .762), (0, 0, 0)],
    "lubricant": [(.268, .723, .223), (.432, .793, .386), (.647, .471, .396), (1, .395, .127)],
    "cracking": [(1, .642, .261), (1, .722, .376), (.854, .659, .576), (1, .494, .271)],
}


def raw(path, mode, size):
    with open(path, "rb") as f:
        return Image.frombytes(mode, size, f.read())


def tinted(im, tint):
    im = im.convert("RGBA")
    return Image.merge("RGBA", [c.point(lambda a, t=t: int(a * t)) for c, t in zip(im.split(), tint)] + [im.getchannel("A")])


def van(part, i, w, h):
    k = i % 32
    return Image.open(f"{VAN}{part}-{i // 32 + 1}.png").convert("RGBA").crop((k % 4 * w, k // 4 * h, k % 4 * w + w, k // 4 * h + h))


sh = re.search(r"width = (\d+),\s*height = (\d+),\s*shift = util.by_pixel\(\s*([-\d.]+),\s*([-\d.]+)", open(VAN + "-shadow.lua").read())
SW, SH, SX, SY = int(sh[1]), int(sh[2]), float(sh[3]), float(sh[4])
W, H, OX, OY = 640, 560, 280, 380


def base(name, i):
    d, colour, _ = WAGON[name]
    c, s = Image.new("RGBA", (W, H), (124, 106, 78, 255)), Image.new("L", (W, H))
    im = van("-shadow", i, SW, SH)
    s.paste(255, (round(OX + SX * 2 - SW / 2), round(OY + SY * 2 - SH / 2)), im.getchannel("A"))
    s.paste(255, (OX - 280, OY - 220), raw(f"{d}/{i:03}.shadow", "L", (400, 224)).resize((800, 448)))
    c.paste((25, 21, 16), (0, 0), s.point(lambda a: a // 2))
    c.alpha_composite(van("", i, 442, 408), (OX - 221, OY - 50 - 204))
    c.alpha_composite(tinted(van("-mask", i, 400, 372), [min(1, t * 2) for t in colour]), (OX + 2 - 200, OY - 60 - 186))
    c.alpha_composite(raw(f"{d}/{i:03}.rgba", "RGBA", (480, 448)), (OX - 240, OY - 310))
    return c


def sheet(path, w, h, columns, k):
    return Image.open(B + path).convert("RGBA").crop((k % columns * w, k // columns * h, k % columns * w + w, k // columns * h + h))


def cell(name, i, recipe, on, t, cache={}):
    d, _, top = WAGON[name]
    if (name, i) not in cache:
        cache[name, i] = base(name, i)
    c, tint = cache[name, i].copy(), RECIPES[recipe]

    def part(ext, mode, size, k):
        n = size[0] * size[1] * len(mode)
        with open(f"{d}/{i:03}.{ext}", "rb") as f:
            f.seek(n * k)
            return Image.frombytes(mode, size, f.read(n))
    k = t % N if on else 0
    if on or name == "refinery":
        if name == "chemical":
            c.alpha_composite(tinted(part("vat", "LA", (480, 448), 0), tint[0]), (OX - 240, OY - 310))
        c.alpha_composite(tinted(part("fluid", "LA", (160, 200), k), tint[0]), (OX - 80, OY - 170))
        if name == "chemical":
            c.alpha_composite(tinted(part("foam", "LA", (160, 200), k), tint[1]), (OX - 80, OY - 170))
    c.alpha_composite(part("motion", "RGBA", (160, 200), k), (OX - 80, OY - 205))
    if on:
        y = OY - top * .7071
        if name == "chemical":
            c.alpha_composite(tinted(sheet("chemical-plant/chemical-plant-smoke-outer.png", 90, 188, 16, t * 47 // 48 % 47), tint[2]), (OX - 45 - 4, round(y - 80 - 94)))
            c.alpha_composite(tinted(sheet("chemical-plant/chemical-plant-smoke-inner.png", 40, 84, 16, t * 47 // 48 % 47), tint[3]), (OX - 20, round(y - 28 - 42)))
        else:
            c.alpha_composite(sheet("oil-refinery/oil-refinery-fire-smoke.png", 54, 144, 5, t % 20), (OX - 27 + 2, round(y - 63 - 72)))
            f = sheet("oil-refinery/oil-refinery-fire-light.png", 28, 86, 5, t % 20)
            c.alpha_composite(f, (OX - 14 + 1, round(y - 37 - 43)))
    return c


if __name__ == "__main__":
    out, n, scale, items = sys.argv[1], int(sys.argv[2]), float(sys.argv[3]), [a.split(":") for a in sys.argv[4:]]
    frames = []
    for t in range(0, 48 if out.endswith(".gif") else 1):
        s = Image.new("RGB", (W * n, H * -(-len(items) // n)))
        for k, (name, i, recipe, on) in enumerate(items):
            s.paste(cell(name, int(i), recipe, on == "on", t).convert("RGB"), (k % n * W, k // n * H))
        frames.append(s.resize((int(s.width * scale), int(s.height * scale)), Image.Resampling.LANCZOS))
    if len(frames) == 1:
        frames[0].save(out)
    else:
        frames = [f.quantize(255, dither=Image.Dither.NONE) for f in frames]
        frames[0].save(out, save_all=True, append_images=frames[1:], duration=70, loop=0)
