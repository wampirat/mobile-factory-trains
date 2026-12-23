# Draws a wagon from the packed mod sheets on top of the vanilla sprites, the way the game stacks them.
# Usage: python preview.py <wagon> <mod dir> <factorio data dir> <r,g,b tint> <out.png>
import re
import sys
from PIL import Image

name, mod, data, tint, out = sys.argv[1:6]
tint = [float(c) for c in tint.split(",")]
VAN = f"{data}/base/graphics/entity/cargo-wagon/"
SAND = (124, 106, 78)
text = open(f"{mod}/graphics/entity/{name}/sprite.lua").read()


def own(key):
    t = re.search(key + r" = \{(.*)\}", text).group(1)
    n = {k: float(v) for k, v in re.findall(r"(\w+) = (-?[\d.]+)", t)}
    n["files"] = [f"{mod}/graphics/entity/{name}/{f}" for f in re.findall(r'"([^"]+)"', t)]
    n["shift"] = [float(v) * 64 for v in re.search(r"shift = \{([^}]*)\}", t).group(1).split(",")]
    return n


def vanilla(part, w, h, sx, sy):
    return dict(files=[f"{VAN}cargo-wagon{part}-{i}.png" for i in (1, 2, 3, 4)], width=w, height=h, line_length=4,
                lines_per_file=8, scale=.5, shift=[sx * 2, sy * 2])


cache = {}


def put(canvas, s, i, ox, oy, kind=""):
    per = int(s["line_length"] * s["lines_per_file"])
    f = s["files"][i // per]
    if f not in cache:
        cache[f] = Image.open(f).convert("RGBA")
    w, h, k = int(s["width"]), int(s["height"]), i % per
    x, y = k % int(s["line_length"]) * w, k // int(s["line_length"]) * h
    im = cache[f].crop((x, y, x + w, y + h))
    if s["scale"] == 1:
        im = im.resize((w * 2, h * 2), Image.Resampling.BILINEAR)
    if kind == "mask":  # tint_as_overlay, approximated
        r = [c.point(lambda a, t=t: int(min(255, a * t * 2))) for c, t in zip(im.split(), tint)]
        im = Image.merge("RGBA", r + [im.getchannel("A")])
    pos = (round(ox + s["shift"][0] - im.width / 2), round(oy + s["shift"][1] - im.height / 2))
    if kind == "shadow":
        canvas.paste(255, pos, im.getchannel("A"))
    else:
        canvas.alpha_composite(im, pos)


vs = re.search(r"width = (\d+),\s*height = (\d+),\s*shift = util.by_pixel\(\s*([-\d.]+),\s*([-\d.]+)", open(VAN + "cargo-wagon-shadow.lua").read())
VSHADOW = vanilla("-shadow", int(vs[1]), int(vs[2]), float(vs[3]), float(vs[4]))
BODY, MASK = vanilla("", 442, 408, 0, -25), vanilla("-mask", 400, 372, 1, -30)


def cell(i, new=True):
    c, ox, oy = Image.new("RGBA", (640, 460), SAND + (255,)), 270, 305
    sh = Image.new("L", c.size)
    put(sh, VSHADOW, i, ox, oy, "shadow")
    if new:
        put(sh, own("shadow"), i, ox, oy, "shadow")
    c.paste((25, 21, 16), (0, 0), sh.point(lambda a: a // 2))
    put(c, BODY, i, ox, oy)
    put(c, MASK, i, ox, oy, "mask")
    if new:
        put(c, own("body"), i, ox, oy)
    return c


if __name__ == "__main__":
    dirs = [64, 80, 100, 0, 20, 44]
    sheet = Image.new("RGBA", (1920, 920 + 300), SAND + (255,))
    for k, i in enumerate(dirs):
        sheet.paste(cell(i), (k % 3 * 640, k // 3 * 460))
    # icon, as layered in prototypes/sprites.lua, at 4x and at inventory size
    base = Image.open(f"{data}/base/graphics/icons/cargo-wagon.png").convert("RGBA").crop((0, 0, 64, 64))
    top = Image.open(f"{mod}/graphics/icons/{name}-machine.png").convert("RGBA").crop((0, 0, 64, 64)).resize((46, 46), Image.Resampling.LANCZOS)
    icon = Image.new("RGBA", (80, 80))
    icon.alpha_composite(base, (8, 16))
    icon.alpha_composite(top, (17, 7))
    sheet.paste((70, 70, 72), (0, 920, 1920, 1220))
    sheet.alpha_composite(icon.resize((280, 280), Image.Resampling.LANCZOS), (60, 930))
    sheet.alpha_composite(icon, (400, 1030))
    sheet.alpha_composite(icon.resize((40, 40), Image.Resampling.LANCZOS), (530, 1050))
    for n, new in enumerate((False, True)):
        c = cell(64, new).crop((20, 100, 620, 400))
        sheet.paste(c, (680 + n * 620, 920))
    sheet.convert("RGB").save(out)
