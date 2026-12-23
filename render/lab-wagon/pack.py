# Packs the raw frames from render.cpp into sprite sheets for the mod and writes the sprite sizes as Lua.
# Usage: python pack.py <wagon> <frames dir> <icon .rgba> <mod dir> <quant.exe> [old-dy]
# old-dy: the frames were rendered while View.dy was -10 * |cos|; they are moved down to the middle of the roof here
import math
import os
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from PIL import Image, ImageChops, ImageFilter

name, frames, icon, mod, quant = sys.argv[1:6]
old_dy = "old-dy" in sys.argv[6:]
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
        if old_dy and ext != "motion" and folder == frames:
            down = 10 * abs(math.cos(math.pi * i / 128)) * (0.5 if ext == "shadow" else 1)
            moved = Image.new(mode, size)
            moved.paste(im, (0, round(down)))
            im = moved
        result.append(im)
    return result


def drawn_shift(i):
    """The game draws a wagon away from its position: vertical_selection_shift along the track, most when it points north.
    LuaRendering does not, so the moving part carries the shift in its frames. In sprite pixels, 64 per tile."""
    angle = math.pi * i / 128
    o = math.atan2(math.sin(angle), math.cos(angle) * math.sqrt(0.5))  # direction on the screen
    d = 0.796875 * 64 * math.cos(o)
    return round(-math.sin(o) * d), round(math.cos(o) * d)


parts = [
    "body = " + pack("", load("rgba", "RGBA", (480, 448)), (240, 310), 8, 8, 0.5),
    "shadow = " + pack("-shadow", load("shadow", "L", (400, 224)), (140, 110), 8, 16, 1),
]
if os.path.exists(os.path.join(frames, "000.motion")):
    phases = []
    for i, im in enumerate(load("motion", "RGBA", (48, 896))):
        x, y = drawn_shift(i)
        if old_dy:
            y += round(10 * abs(math.cos(math.pi * i / 128)))
        for k in range(8):
            canvas = Image.new("RGBA", (160, 192))
            canvas.paste(im.crop((0, k * 112, 48, k * 112 + 112)), (56 + x, y))
            phases.append(canvas)
    parts.append("motion = " + pack("-motion", phases, (80, 160), 32, 32, 0.5))
if os.path.exists(os.path.join(frames, "000.lights")):
    # Six white light layers, tinted and added over the wagon at runtime: three bands of the dome, three groups of diodes
    layers = [[] for _ in range(6)]
    size = 480 * 448
    for i in range(128):
        with open(os.path.join(frames, f"{i:03}.lights"), "rb") as f:
            planes = f.read()
        x, y = drawn_shift(i)
        for k in range(6):
            light = Image.new("L", (600, 568))
            light.paste(Image.frombytes("L", (480, 448), planes[k * size:(k + 1) * size]), (60 + x, 60 + y))
            radius, strength = (9, .35) if k < 3 else (3, .5)
            halo = light.filter(ImageFilter.GaussianBlur(radius)).point(lambda v: int(v * strength))
            alpha = ImageChops.add(light, halo).point(lambda v: v if v > 3 else 0)
            white = Image.new("L", alpha.size, 255)
            layers[k].append(Image.merge("RGBA", (white, white, white, alpha)))
    parts.append("lights = {\n    " + ",\n    ".join(
        ThreadPoolExecutor(3).map(lambda k: pack(f"-light-{k + 1}", layers[k], (300, 370), 8, 8, 0.5), range(6))) + "\n  }")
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
