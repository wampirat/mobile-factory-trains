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


def load(ext, mode, size):
    result = []
    for i in range(0, 128, STEP):
        with open(os.path.join(frames, f"{i:03}.{ext}"), "rb") as f:
            result.append(Image.frombytes(mode, size, f.read()))
    return result


def every(images):
    """The wagon itself needs all 128 directions, also in a draft."""
    return [images[(i + STEP // 2) // STEP % len(images)] for i in range(128)]


def drawn_shift(i):
    """The game draws a wagon away from its position: vertical_selection_shift along the track, most when it points north.
    LuaRendering does not, so the moving part carries the shift in its frames. In sprite pixels, 64 per tile."""
    angle = math.pi * i / 128
    o = math.atan2(math.sin(angle), math.cos(angle) * math.sqrt(0.5))  # direction on the screen
    d = 0.796875 * 64 * math.cos(o)
    return round(-math.sin(o) * d), round(math.cos(o) * d)


parts = [
    "body = " + pack("", every(load("rgba", "RGBA", (480, 448))), (240, 310), 8, 8, 0.5),
    "shadow = " + pack("-shadow", every(load("shadow", "L", (400, 224))), (140, 110), 8, 16, 1),
]


def pack_drawn(ext, mode, w, h, origin, count, columns, rows):
    """A layer drawn by LuaRendering: `count` phases per direction, stacked in one file."""
    images = []
    for n, im in enumerate(load(ext, mode, (w, h * count))):
        im = im.convert("RGBA")
        x, y = drawn_shift(n * STEP)
        for k in range(count):
            canvas = Image.new("RGBA", (w + 112, h + 60))
            canvas.paste(im.crop((0, k * h, w, k * h + h)), (56 + x, y))
            images.append(canvas)
    parts.append(f"{ext} = " + pack("-" + ext, images, (56 + origin[0], origin[1]), columns, rows, 0.5))


slope = os.path.join(frames, "slope")  # from render <wagon> <frames dir>/slope <samples> <threads> all slope
if os.path.isdir(slope):
    def ramps(ext, mode, size):
        images = []
        for k in range(80):
            with open(os.path.join(slope, f"{k:03}.{ext}"), "rb") as f:
                images.append(Image.frombytes(mode, size, f.read()))
        return images
    parts.append("slope = " + pack("-slope", ramps("rgba", "RGBA", (480, 512)), (240, 310), 8, 5, 0.5))
    parts.append("slope_shadow = " + pack("-slope-shadow", ramps("shadow", "L", (400, 320)), (140, 160), 8, 10, 1))
directions = 128 // STEP
pack_drawn("motion", "RGBA", 160, 200, (80, 205), 12, 24, directions // 4)
pack_drawn("fluid", "LA", 160, 200, (80, 170), 12, 24, directions // 4)
if name == "chemical-wagon":
    pack_drawn("foam", "LA", 160, 200, (80, 170), 12, 24, directions // 4)
    pack_drawn("vat", "LA", 480, 448, (240, 310), 1, 8, min(8, 16 // STEP))
parts.append(f"directions = {directions}")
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
