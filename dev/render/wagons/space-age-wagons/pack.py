# Packs the raw frames from render.cpp into sprite sheets for the mod and writes the sprite sizes as Lua.
# Usage: python pack.py <wagon> <frames dir> <icon .rgba> <mod dir> <quant.exe>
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


def load(ext, mode, size, count=128, folder=frames):
    result = []
    for i in range(count):
        with open(os.path.join(folder, f"{i:03}.{ext}"), "rb") as f:
            im = Image.frombytes(mode, size, f.read())
        result.append(im)
    return result


def drawn_shift(angle):
    """The game draws a wagon away from its position: vertical_selection_shift along the track, most when it points north.
    LuaRendering does not, so the moving part carries the shift in its frames. In sprite pixels, 64 per tile."""
    o = math.atan2(math.sin(angle), math.cos(angle) * math.sqrt(0.5))  # direction on the screen
    d = 0.796875 * 64 * math.cos(o)
    return -math.sin(o) * d, math.cos(o) * d


def part_sheet(key, size, count, at, full):
    """A moving part around the point at = (distance from the middle, height). The game turns oriented_offset {0, -distance} by the
    orientation o of the wagon on the map, but the picture is for the view angle t: the rest of the way is in the frames."""
    (w, h), (reach, height), images = size, at, []
    for n, im in enumerate(load(key, "RGBA", (w, h * count))):
        t = (2 if full else 1) * math.pi * n / 128
        x, y = rest_of_way(t, reach, height)
        for k in range(count):
            canvas = Image.new("RGBA", (500, 600))
            canvas.paste(im.crop((0, k * h, w, k * h + h)), (250 - w // 2 + round(x), 300 - h // 2 + round(y)))
            images.append(canvas)
    boxes = [b for b in (i.getchannel("A").getbbox() for i in images) if b]
    wide, high = max(b[2] for b in boxes) - min(b[0] for b in boxes), max(b[3] for b in boxes) - min(b[1] for b in boxes)
    columns = 32 if wide <= 128 else 16                # sheets of up to 4096 pixels
    rows = 1
    while rows * 2 * high <= 4096 and columns * rows < len(images):
        rows *= 2
    glow = GLOWS.get(key, "")
    sheet = pack(f"-{key}", images, (250, 300), columns, rows, 0.5)[:-1]
    return f'    ["{key}"] = {sheet}, frame_count = {count}, distance = {reach}, turn = {str(full).lower()}{glow}}}'


def rest_of_way(t, reach, height):
    x, y = drawn_shift(t)
    o = math.atan2(math.sin(t), math.cos(t) * K)
    return (x + reach * (math.sin(t) * stretch(t) - math.sin(o)),
            y + (-reach * math.cos(t) * stretch(t) - height) * K + reach * math.cos(o))


K = math.sqrt(0.5)


def stretch(t):
    return 1 + 0.245 * math.cos(t) ** 2  # View.st in render.cpp


# The moving parts, listed by render.exe: name, canvas, pictures, point of the model (distance from the middle, height), full turn, lower, 1 = light or 2 = hot
with open(os.path.join(frames, "parts.txt")) as f:
    PARTS = [line.split() for line in f]
GLOWS = {p[0]: {"1": ", glow = true", "2": ", hot = true"}[p[8]] for p in PARTS if p[8] != "0"}

parts = [
    "body = " + pack("", load("rgba", "RGBA", (480, 448)), (240, 310), 8, 8, 0.5),
    "shadow = " + pack("-shadow", load("shadow", "L", (400, 224)), (140, 110), 8, 16, 1),
]
# distance = from the middle of the wagon. turn = the pictures show one end for a full turn, or else the whole wagon for half a turn
moving = [part_sheet(p[0], (int(p[1]), int(p[2])), int(p[3]), (int(p[4]), int(p[5])), p[6] == "1") for p in PARTS]
parts.append("parts = {\n" + ",\n".join(moving) + "\n  }")
slope = os.path.join(frames, "slope")  # from render <wagon> <frames dir>/slope <samples> <threads> all slope
if os.path.isdir(slope):
    parts.append("slope = " + pack("-slope", load("rgba", "RGBA", (480, 512), 80, slope), (240, 310), 8, 5, 0.5))
    parts.append("slope_shadow = " + pack("-slope-shadow", load("shadow", "L", (400, 320), 80, slope), (140, 160), 8, 10, 1))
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
