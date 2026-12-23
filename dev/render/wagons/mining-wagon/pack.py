# Packs the raw frames from render.cpp into sprite sheets for the mod and writes the sprite sizes as Lua.
# Packs every direction it finds: 128 in the final render, fewer in a draft.
# Usage: python pack.py <wagon> <frames dir> <icon .rgba> <mod dir> <quant.exe>
import glob
import math
import os
import subprocess
import sys
import tempfile
from PIL import Image

name, frames, icon, mod, quant = sys.argv[1:6]
out = os.path.join(mod, "graphics", "entity", name)
os.makedirs(out, exist_ok=True)
os.makedirs(os.path.join(mod, "graphics", "icons"), exist_ok=True)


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
    """Crops all frames to their common box. origin = the wagon's position in the canvas."""
    boxes = [b for b in ((i if i.mode == "L" else i.getchannel("A")).getbbox() for i in images) if b]
    x0, y0 = min(b[0] for b in boxes), min(b[1] for b in boxes)
    x1, y1 = max(b[2] for b in boxes), max(b[3] for b in boxes)
    w, h = x1 - x0, y1 - y0
    per = columns * rows
    files = []
    for f in range(0, len(images), per):
        part = images[f:f + per]
        sheet = Image.new("RGBA", (w * columns, h * rows))
        for k, im in enumerate(part):
            if im.mode == "L":
                black = Image.new("L", im.size)
                im = Image.merge("RGBA", (black, black, black, im))
            sheet.paste(im.crop((x0, y0, x1, y1)), (k % columns * w, k // columns * h))
        files.append(f"{name}{suffix}-{f // per + 1}.png")
        save(sheet, os.path.join(out, files[-1]))
    sx = ((x0 + x1) / 2 - origin[0]) * scale
    sy = ((y0 + y1) / 2 - origin[1]) * scale
    names = ", ".join(f'"{n}"' for n in files)
    return (f"{{files = {{{names}}}, width = {w}, height = {h}, line_length = {columns}, lines_per_file = {rows}, "
            f"scale = {scale}, shift = {{{sx / 32}, {sy / 32}}}}}")


STEP = 128 // len(glob.glob(os.path.join(frames, "*.rgba")))


def load(ext, mode, size, indices=range(0, 128, STEP), folder=frames):
    result = []
    for i in indices:
        with open(os.path.join(folder, f"{i:03}.{ext}"), "rb") as f:
            result.append(Image.frombytes(mode, size, f.read()))
    return result


def every(images):
    """The wagon itself needs all 128 directions, also in a draft."""
    return [images[(i + STEP // 2) // STEP % len(images)] for i in range(128)]


def drawn_shift(angle):
    """The game draws a wagon away from its position: vertical_selection_shift along the track, most when it points north.
    LuaRendering does not, so parts drawn by script carry the shift in their frames. In sprite pixels, 64 per tile."""
    o = math.atan2(math.sin(angle), math.cos(angle) * math.sqrt(0.5))  # direction on the screen
    d = 0.796875 * 64 * math.cos(o)
    return -math.sin(o) * d, math.cos(o) * d


parts = [
    "body = " + pack("", every(load("rgba", "RGBA", (480, 448))), (240, 310), 8, 8, 0.5),
    "shadow = " + pack("-shadow", every(load("shadow", "L", (400, 224))), (140, 110), 8, 16, 1),
]
phases = []
for n, im in enumerate(load("motion", "RGBA", (48, 896))):
    x, y = map(round, drawn_shift(math.pi * n * STEP / 128))
    for k in range(8):
        canvas = Image.new("RGBA", (160, 192))
        canvas.paste(im.crop((0, k * 112, 48, k * 112 + 112)), (56 + x, y))
        phases.append(canvas)
parts.append("motion = " + pack("-motion", phases, (80, 160), 32, len(phases) // 32, 0.5))  # full files only: the game reads the file twice, for both halves of the turn

# The ore: grey, one bin per picture, for the full circle. Picture t is drawn for a wagon whose orientation on the map is o
# (measured with shots/probe.ps1), and the game turns oriented_offset {0, -reach} by o. The rest of the way to the bin is in the frames
# More contrast, with the lit sides nearly white, so that they take on the full tint
CURVE = [min(255, round(255 * (v / 255 * 1.18) ** 1.6)) for v in range(256)]


def pack_ore(ext, key, reach, channels):
    images = []
    for n, im in enumerate(load(ext, "RGBA", (140, 1200))):
        t = 2 * math.pi * n * STEP / 128
        long = 1 + 0.245 * math.cos(t) ** 2  # View.st in render.cpp
        x, y = drawn_shift(t)
        o = math.atan2(math.sin(t), math.cos(t) * math.sqrt(0.5))
        x += reach * (math.sin(t) * long - math.sin(o))
        y += (-reach * math.cos(t) * long - 128) * math.sqrt(0.5) + reach * math.cos(o)
        planes = im.split()
        grey, alpha = planes[channels[0]].point(CURVE), planes[channels[1]]
        im = Image.merge("RGBA", (grey, grey, grey, alpha))
        for k in range(8):
            canvas = Image.new("RGBA", (300, 400))
            canvas.paste(im.crop((0, k * 150, 140, k * 150 + 150)), (80 + round(x), 125 + round(y)))
            images.append(canvas)
    parts.append(f"{key} = " + pack("-" + key, images, (150, 200), 16, 32, 0.5))


pack_ore("load", "ore", 125, (0, 1))
pack_ore("load", "ore2", 125, (2, 3))
pack_ore("belt", "belt", 80, (0, 1))
pack_ore("belt", "belt2", 80, (2, 3))
parts.append(f"directions = {128 // STEP}")
slope = os.path.join(frames, "slope")  # from render <wagon> <frames dir>/slope <samples> <threads> all slope
if os.path.isdir(slope):
    parts.append("slope = " + pack("-slope", load("rgba", "RGBA", (480, 512), range(80), slope), (240, 310), 8, 5, 0.5))
    parts.append("slope_shadow = " + pack("-slope-shadow", load("shadow", "L", (400, 320), range(80), slope), (140, 160), 8, 10, 1))
with open(os.path.join(out, "sprite.lua"), "w", newline="\n") as f:
    f.write("-- Written by pack.py\nreturn {\n  " + ",\n  ".join(parts) + "\n}\n")

with open(icon, "rb") as f:
    im = Image.frombytes("RGBA", (960, 896), f.read())
im = im.crop(im.getbbox())
side = max(im.size)
square = Image.new("RGBA", (side, side))
square.paste(im, ((side - im.width) // 2, side - im.height))
mips = Image.new("RGBA", (120, 64))  # 64 + 32 + 16 + 8
x = 0
for s in (64, 32, 16, 8):
    mips.paste(square.resize((s, s), Image.Resampling.LANCZOS), (x, 0))
    x += s
mips.save(os.path.join(mod, "graphics", "icons", f"{name}-machine.png"), optimize=True)
