# Packs the pictures for ramps from raw frames: the wagon without its moving parts, and the moving parts for the script.
# Writes the sheets and ramp.lua into the graphics mod. Render the modes ramp-* first, all frames. If <frames dir>/slope has frames of the
# mode ramp-body or slope, the sheets of the wagon on ramps and their lines in sprite.lua are written too, or else they stay as they are.
# Usage: python pack_ramp.py <wagon> <frames dir> <graphics mod folder> <quant.exe>
import math
import os
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from PIL import Image, ImageChops, ImageFilter
for folder in ("power-plant-wagon", "robot-and-accumulator-wagons"):
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "wagons", folder))
import arcs
import sparks

name, frames, mod, quant = sys.argv[1:5]
out = os.path.join(mod, "graphics", "entity", name)
K = math.sqrt(0.5)

# Moving parts of each wagon: key in the mod, extension of the frames, the point u, z of the model in the middle of the canvas
# (as in render.cpp), canvas size, phases, what is in the frames.
# With u other than 0 there are 160 pictures: this end of the wagon for all 80 slopes, then the other end.
# WHOLE = the canvas of the whole wagon, whose origin the game puts at the target
RGBA, LA = "RGBA", "LA"
GREY, GREY2 = (0, 1), (2, 3)  # channels of a grey picture that is tinted in the game, and of the one for the second ore
WHOLE = (None, None, (480, 512), 1)
FLUID, PUMPS = (0, 99, (220, 240)), (0, 148, (220, 240))
SMELTING = [("ore", "ramp-ore", *WHOLE, RGBA), ("pour", "ramp-pour", 0, 113, (300, 300), 6, RGBA),
            ("fire", "ramp-fire", *FLUID, 16, RGBA), ("light", "ramp-light", *WHOLE, RGBA)]


def small(key, u, z, w, h, phases):
    """A part from PARTS in scenes.h of the four newest wagons, whose canvases are larger on ramps."""
    return key, f"ramp-{key}", u, z, (w + 60, h + 80), phases, RGBA


PARTS = {
    "mining-wagon": [
        ("ore", "ramp-load", 125, 128, (180, 220), 8, GREY), ("ore2", "ramp-load", 125, 128, (180, 220), 8, GREY2),
        ("belt", "ramp-belt", 80, 128, (180, 220), 1, GREY), ("belt2", "ramp-belt", 80, 128, (180, 220), 1, GREY2),
    ],
    "refinery-wagon": [("motion", "ramp-motion", *PUMPS, 12, RGBA), ("fluid", "ramp-fluid", *FLUID, 12, LA)],
    "chemical-wagon": [("motion", "ramp-motion", *PUMPS, 12, RGBA), ("fluid", "ramp-fluid", *FLUID, 12, LA),
                       ("foam", "ramp-foam", *FLUID, 12, LA), ("vat", "ramp-vat", *WHOLE, LA)],
    "burner-wagon": SMELTING,
    "furnace-wagon": SMELTING + [("motion", "ramp-motion", *PUMPS, 8, RGBA)],
    "power-plant-wagon": [("motion", "ramp-motion", 0, 133, (140, 160), 8, RGBA), ("sparks", None, 0, 172, None, 7, "sparks")],
    "reactor-wagon": [("fan", "ramp-fan", 120, 164, (120, 130), 8, RGBA), ("gauge", "ramp-gauge", 0, 87, (200, 220), 10, RGBA),
                      ("glow", "ramp-glow", *WHOLE, RGBA), ("heat", "ramp-heat", *WHOLE, RGBA)],
    "assembler-wagon": [("works", "ramp-works", 0, 136, (180, 180), 16, RGBA), ("arm", "ramp-arm", 125, 140, (180, 180), 16, RGBA),
                        ("pistons", "ramp-pistons", 125, 84, (230, 230), 16, RGBA), ("gauge", "ramp-gauge", 0, 87, (200, 220), 10, RGBA)],
    "assembler-wagon-1": [], "assembler-wagon-2": [],  # they use the parts of assembler-wagon
    "lab-wagon": [(f"light-{k + 1}", "ramp-lights", *WHOLE, k) for k in range(6)],
    "centrifuge-wagon": [small(end + key, u, z, w, h, phases) for end, u in (("", 0), ("end-", 120))
                         for key, z, w, h, phases in (("drum", 140, 80, 100, 8), ("glow", 140, 116, 120, 8), ("core", 160, 108, 120, 5))],
    "beacon-wagon": [small("module", 106, 128, 60, 60, 1), small("stripe", 106, 128, 60, 60, 1), small("lamps", 106, 128, 72, 72, 3),
                     small("wires", 54, 128, 124, 116, 8), small("mast", 0, 160, 80, 120, 8)],
    "roboport-wagon": [small("door", 0, 163, 72, 60, 8), small("antenna", 166, 158, 64, 56, 8), small("robots", 118, 134, 112, 104, 2)],
    "accumulator-wagon": [("glow", "ramp-glow", *WHOLE, RGBA), small("gauge", 0, 86, 160, 160, 10),
                          ("arcs", None, 0, arcs.MIDDLE, (arcs.W, arcs.H), 8, "arcs"), ("end-arcs", None, arcs.PITCH, arcs.MIDDLE, (arcs.W, arcs.H), 8, "arcs")],
    "recycler-wagon": [small("works", 0, 140, 120, 120, 16), small("jaw", 126, 134, 124, 124, 8), small("glow", 100, 140, 180, 180, 1)],
    "radar-wagon": [("dish", "ramp-dish", 0, 124, (220, 260), 16, RGBA)],
    "tender-wagon": [(f"{bin_}-{look}", f"ramp-{bin_}-{'cans' if look == 'glass' else look}", u, 128, (180, 220), 6, look)
                     for bin_, u in (("side", 125), ("mid", 0)) for look in ("chunks", "cubes", "logs", "cans", "glass")],
}
# Within a layer the game draws what is lower on the screen later, by the point where a picture belongs (measured). On level track the
# parts of a wagon share that point, on ramps a higher part would go behind a lower one. So these get a point that many pixels lower,
# and their pictures move up by as much. It restores the order of the level parts, which is the order in scripts/effects/
LOWER = {
    "burner-wagon": {"ore": -210, "pour": -80, "light": -110},
    "furnace-wagon": {"ore": -210, "pour": -80, "light": -110, "motion": 60},
    "refinery-wagon": {"motion": 70}, "chemical-wagon": {"vat": -200, "motion": 70},
    "power-plant-wagon": {"sparks": 60}, "reactor-wagon": {"gauge": 120}, "centrifuge-wagon": {"core": 30, "end-core": 30},
    "beacon-wagon": {"module": 70, "stripe": 70, "lamps": 70, "mast": 120}, "accumulator-wagon": {"glow": -200}, "recycler-wagon": {"glow": 120},
}
# More contrast, with the lit sides nearly white, so that they take on the full tint. The same as for the level sheets
CURVE = [min(255, round(255 * (v / 255 * 1.18) ** 1.6)) for v in range(256)]


def save(sheet, path):
    """Saves with a 256 colour palette."""
    with tempfile.TemporaryDirectory() as tmp:
        raw, res = os.path.join(tmp, "in"), os.path.join(tmp, "out")
        with open(raw, "wb") as f:
            f.write(sheet.tobytes())
        subprocess.run([os.path.abspath(quant), raw, res], check=True)
        with open(res, "rb") as f:
            palette, pixels = f.read(1024), f.read()
    im = Image.frombytes("P", sheet.size, pixels)
    im.putpalette(b"".join(palette[i:i + 3] for i in range(0, 1024, 4)))
    im.save(path, optimize=True, transparency=palette[3::4])


def pack(suffix, images, origin, columns, rows, scale):
    """Crops all frames to their common box. origin = the point of the canvas that the game puts at the target."""
    boxes = [b for b in ((i if i.mode == "L" else i.getchannel("A")).getbbox() for i in images) if b]
    x0, y0 = min(b[0] for b in boxes), min(b[1] for b in boxes)
    x1, y1 = max(b[2] for b in boxes), max(b[3] for b in boxes)
    w, h = x1 - x0, y1 - y0
    files, per = [], columns * rows
    for f in range(0, len(images), per):
        sheet = Image.new("RGBA", (w * columns, h * rows))
        for k, im in enumerate(images[f:f + per]):
            if im.mode == "L":
                black = Image.new("L", im.size)
                im = Image.merge("RGBA", (black, black, black, im))
            sheet.paste(im.crop((x0, y0, x1, y1)), (k % columns * w, k // columns * h))
        files.append(f"{name}{suffix}-{f // per + 1}.png")
        save(sheet, os.path.join(out, files[-1]))
    sx, sy = ((x0 + x1) / 2 - origin[0]) * scale / 32, ((y0 + y1) / 2 - origin[1]) * scale / 32
    listed = ", ".join(f'"{n}"' for n in files)
    return (f"files = {{{listed}}}, width = {w}, height = {h}, line_length = {columns}, lines_per_file = {rows}, "
            f"scale = {scale}, shift = {{{sx}, {sy}}}")


def screen(j, u, v, z):
    """Where a point of the model is in picture j, in pixels from the wagon's origin. The same as View::screen in render.cpp."""
    i = j % 80
    k = i % 40
    a = math.radians(25 - 1.25 * k if k < 20 else -1.25 * (k - 19))
    north = i < 40
    along = u * (1.245 if north else 1)
    x = along * math.cos(a) - (z - 3) * math.sin(a)
    up = 3 + along * math.sin(a) + (z - 3) * math.cos(a)
    if not north:
        return x, (v - up) * K
    return v, (-x - up) * K


def offset(j, u, z, lower):
    """Where the middle of picture j belongs, in tiles from draw_data.position, and lower by that many pixels."""
    if u is None:
        return 0, lower / 64
    x, y = screen(j, u if j < 80 else -u, 0, z)
    return round(x) / 64, (round(y) + lower) / 64


def read(path, mode, size):
    with open(path, "rb") as f:
        return Image.frombytes(mode, size, f.read())



def pack_slope():
    sheets = {"slope": pack("-slope", [read(f"{slope}/{i:03}.rgba", "RGBA", (480, 512)) for i in range(80)], (240, 310), 8, 5, 0.5)}
    if os.path.exists(f"{slope}/000.shadow"):
        sheets["slope_shadow"] = pack("-slope-shadow", [read(f"{slope}/{i:03}.shadow", "L", (400, 320)) for i in range(80)], (140, 160), 8, 10, 1)
    path = os.path.join(out, "sprite.lua")
    with open(path, encoding="utf-8") as f:
        text = f.read()
    for key, value in sheets.items():
        text, n = re.subn(rf"^(  {key} = \{{).*?(\}},?)$", lambda m: m[1] + value + m[2], text, flags=re.M)
        assert n == 1, key
    with open(path, "w", newline="\n", encoding="utf-8") as f:
        f.write(text)


slope = os.path.join(frames, "slope")
if os.path.isdir(slope):
    pack_slope()



def light(im):
    """A layer of light with its halo, as for the level sheets of the lab wagon. im = grey, number k of the six layers in its name."""
    k = im.info["layer"]
    radius, strength = (9, .35) if k < 3 else (3, .5)
    halo = im.filter(ImageFilter.GaussianBlur(radius)).point(lambda v: int(v * strength))
    alpha = ImageChops.add(im, halo).point(lambda v: v if v > 3 else 0)
    white = Image.new("L", im.size, 255)
    return Image.merge("RGBA", (white, white, white, alpha))


def pictures(j, ext, size, phases, kind, u):
    """All phases of picture j."""
    if kind == "sparks":  # drawn here, the last one is empty
        return [sparks.sparks(j, k, lambda i, *p: sparks.project_ramp(i, *p)) if k < 6 else Image.new("RGBA", (sparks.W, sparks.H)) for k in range(phases)]
    if kind == "arcs":
        return arcs.draw_ramp(j, u, screen)
    path = f"{frames}/{j:03}.{ext}"
    w, h = size
    if isinstance(kind, int):
        im = read(path, "L", (w, h * 6)).crop((0, kind * h, w, kind * h + h))
        im.info["layer"] = kind
        return [light(im)]
    if kind == LA:
        im = read(path, "LA", (w, h * phases)).convert("RGBA")
    else:
        im = read(path, "RGBA", (w, h * phases * (2 if ext.endswith("cans") else 1)))
    top = h * phases if kind == "glass" else 0  # the glass is below the canisters
    if kind in ("chunks", "cubes", "glass"):
        grey = im.convert("RGB").convert("L").point(CURVE)
        im = Image.merge("RGBA", (grey, grey, grey, im.getchannel("A")))
    elif kind in (GREY, GREY2):
        planes = im.split()
        grey = planes[kind[0]].point(CURVE)
        im = Image.merge("RGBA", (grey, grey, grey, planes[kind[1]]))
    return [im.crop((0, top + k * h, w, top + k * h + h)) for k in range(phases)]


def part(entry):
    key, ext, u, z, size, phases, kind = entry
    count = 160 if u else 80
    if kind == "sparks":
        size = sparks.W, sparks.H
    images = [im for j in range(count) for im in pictures(j, ext, size, phases, kind, u or 0)]
    if u is not None and kind != "sparks":
        check(key, images)
    # Sheets of up to 4096 pixels
    boxes = [b for b in (i.getchannel("A").getbbox() for i in images) if b]
    w, h = max(b[2] for b in boxes) - min(b[0] for b in boxes), max(b[3] for b in boxes) - min(b[1] for b in boxes)
    columns = min(len(images), 4096 // w)
    rows = min(-(-len(images) // columns), 4096 // h)
    lower = LOWER.get(name, {}).get(key, 0)
    x, y = (240, 310) if u is None else (size[0] / 2, size[1] / 2)
    text = pack(f"-ramp-{key}", images, (x, y + lower), columns, rows, 0.5)
    offsets = ", ".join("{%.4g, %.4g}" % offset(j, u, z, lower) for j in range(count))
    return f'  ["{key}"] = {{{text}, frame_count = {phases}, direction_count = {count},\n    offsets = {{{offsets}}}}}'


def check(key, images):
    for im in images:
        b = im.getchannel("A").getbbox()
        if b and (b[0] == 0 or b[1] == 0 or b[2] == im.width or b[3] == im.height):
            sys.exit(f"{name} {key} touches the edge of its canvas: {b}")


listed = os.path.join(frames, "parts.txt")  # written by render.exe of the space-age-wagons
if os.path.exists(listed):
    with open(listed) as f:
        rows = [line.split() for line in f]
    PARTS[name] = [small(r[0], int(r[4]), int(r[5]), int(r[1]), int(r[2]), int(r[3])) for r in rows]
    LOWER[name] = {r[0]: int(r[7]) for r in rows}
if not PARTS[name]:
    sys.exit()
with ThreadPoolExecutor(3) as pool:
    lines = list(pool.map(part, PARTS[name]))
with open(os.path.join(out, "ramp.lua"), "w", newline="\n") as f:
    f.write("-- Written by dev/render/pack_ramp.py. Moving parts on ramps: a picture for each slope, and where it belongs\n"
            "return {\n" + ",\n".join(lines) + "\n}\n")
