# Packs the pictures for ramps from raw frames: the wagon without its moving parts, and the moving parts for the script.
# Writes the sheets and ramp.lua into the graphics mod, and the slope lines of sprite.lua. Render the modes slope (into <frames dir>/slope)
# and ramp-* first, all frames.
# Usage: python pack_ramp.py <wagon> <frames dir> <graphics mod folder> <quant.exe>
import math
import os
import re
import subprocess
import sys
import tempfile
from PIL import Image

name, frames, mod, quant = sys.argv[1:5]
out = os.path.join(mod, "graphics", "entity", name)
K = math.sqrt(0.5)

# Moving parts of each wagon: key in the mod, extension of the frames, the point u, z of the model in the middle of the canvas
# (as in render.cpp), canvas size, phases, channels of a grey picture that is tinted in the game (None = colours).
# With u other than 0 there are 160 pictures: this end of the wagon for all 80 slopes, then the other end
PARTS = {
    "mining-wagon": [
        ("motion", "ramp-motion", 0, 145, (160, 180), 8, None),
        ("ore", "ramp-load", 125, 128, (160, 180), 8, (0, 1)),
        ("ore2", "ramp-load", 125, 128, (160, 180), 8, (2, 3)),
        ("belt", "ramp-belt", 80, 128, (160, 180), 8, (0, 1)),
        ("belt2", "ramp-belt", 80, 128, (160, 180), 8, (2, 3)),
    ],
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


def offset(j, u, z):
    """Where the middle of picture j belongs, in tiles from the point where the game draws a script's object on this wagon.
    The first lines are View in render.cpp."""
    i, u = j % 80, u if j < 80 else -u
    k = i % 40
    a = math.radians(25 - 1.25 * k if k < 20 else -1.25 * (k - 19))
    north = i < 40
    along = u * (1.245 if north else 1)
    x = along * math.cos(a) - (z - 3) * math.sin(a)
    up = 3 + along * math.sin(a) + (z - 3) * math.cos(a)
    if not north:
        return round(x) / 64, round(-up * K) / 64
    # On a track to the north the game draws the wagon below its position, but not what scripts draw on it. Measured
    s = math.tan(a) * K  # draw_data.slope
    return 0, round((-x - up) * K) / 64 + 0.797 + 0.76 * s - 0.74 * s * s


def read(path, mode, size):
    with open(path, "rb") as f:
        return Image.frombytes(mode, size, f.read())


slope = os.path.join(frames, "slope")
body = pack("-slope", [read(f"{slope}/{i:03}.rgba", "RGBA", (480, 512)) for i in range(80)], (240, 310), 8, 5, 0.5)
shadow = pack("-slope-shadow", [read(f"{slope}/{i:03}.shadow", "L", (400, 320)) for i in range(80)], (140, 160), 8, 10, 1)
path = os.path.join(out, "sprite.lua")
with open(path, encoding="utf-8") as f:
    text = f.read()
for key, value in (("slope", body), ("slope_shadow", shadow)):
    text, n = re.subn(rf"^(  {key} = \{{).*?(\}},?)$", lambda m: m[1] + value + m[2], text, flags=re.M)
    assert n == 1, key
with open(path, "w", newline="\n", encoding="utf-8") as f:
    f.write(text)

lines = []
for key, ext, u, z, (w, h), phases, channels in PARTS[name]:
    count = 160 if u else 80
    images = []
    for j in range(count):
        im = read(f"{frames}/{j:03}.{ext}", "RGBA", (w, h * phases))
        if channels:
            planes = im.split()
            grey, alpha = planes[channels[0]].point(CURVE), planes[channels[1]]
            im = Image.merge("RGBA", (grey, grey, grey, alpha))
        images += [im.crop((0, k * h, w, k * h + h)) for k in range(phases)]
    text = pack(f"-ramp-{key}", images, (w / 2, h / 2), phases * 2, 40, 0.5)
    offsets = ", ".join("{%.4g, %.4g}" % offset(j, u, z) for j in range(count))
    lines.append(f"  {key} = {{{text}, frame_count = {phases}, direction_count = {count},\n    offsets = {{{offsets}}}}}")
with open(os.path.join(out, "ramp.lua"), "w", newline="\n") as f:
    f.write("-- Written by dev/render/pack_ramp.py. Moving parts on ramps: a picture for each slope, and where it belongs\n"
            "return {\n" + ",\n".join(lines) + "\n}\n")
