# Packs the raw frames from render.cpp into sprite sheets for the mod and writes the sprite sizes as Lua.
# Usage: python pack.py <wagon> <frames dir> <icon .rgba> <mod dir> <quant.exe>
import math
import os
import random
import subprocess
import sys
import tempfile
from PIL import Image, ImageChops, ImageDraw, ImageFilter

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


def part_sheet(kind, size, count, columns, rows, at, full):
    """A moving part around the point at = (distance from the middle, height). The game turns oriented_offset {0, -distance} by the
    orientation o of the wagon on the map, but the picture is for the view angle t: the rest of the way is in the frames."""
    (w, h), (reach, height), images = size, at, []
    for n, im in enumerate(load(kind, "RGBA", (w, h * count))):
        t = (2 if full else 1) * math.pi * n / 128
        x, y = rest_of_way(t, reach, height)
        for k in range(count):
            canvas = Image.new("RGBA", (400, 500))
            canvas.paste(im.crop((0, k * h, w, k * h + h)), (200 - w // 2 + round(x), 250 - h // 2 + round(y)))
            images.append(canvas)
    return f"{kind} = " + pack(f"-{kind}", images, (200, 250), columns, rows, 0.5)


def rest_of_way(t, reach, height):
    x, y = drawn_shift(t)
    o = math.atan2(math.sin(t), math.cos(t) * K)
    return (x + reach * (math.sin(t) * stretch(t) - math.sin(o)),
            y + (-reach * math.cos(t) * stretch(t) - height) * K + reach * math.cos(o))


K = math.sqrt(0.5)


def stretch(t):
    return 1 + 0.245 * math.cos(t) ** 2  # View.st in render.cpp


# ---- lightning between the electrodes of one accumulator, drawn as lines between points of the model
TIP = (47, 48, 172)     # as in scenes.h
ARCS, PITCH = 8, 128


def bolt(rng, a, b, rough):
    """Crooked line from a to b."""
    if math.dist(a, b) < 9:
        return [a]
    m = [(p + q) / 2 + rng.uniform(-rough, rough) for p, q in zip(a, b)]
    return bolt(rng, a, m, rough * 0.55) + bolt(rng, m, b, rough * 0.55)


def bolts(k):
    """The lightning of picture k: along some sides of the square of electrodes, and sometimes down to a cell."""
    rng = random.Random(100 + k)
    u, v, z = TIP
    corners = [(-u, -v, z), (u, -v, z), (u, v, z), (-u, v, z)]
    lines = [(bolt(rng, corners[i], corners[(i + 1) % 4], 13) + [corners[(i + 1) % 4]], 1) for i in range(4) if (k + i) % 3]
    c = corners[rng.randrange(4)]
    end = (math.copysign(25, c[0]), math.copysign(24, c[1]), 150)
    lines.append((bolt(rng, c, end, 7) + [end], 0.7))
    return lines


def arcs_sheet(kind, reach, full):
    images, S, W, H = [], 3, 300, 260
    shapes = [bolts(k) for k in range(ARCS)]
    for n in range(128):
        t = (2 if full else 1) * math.pi * n / 128
        s, c, st = math.sin(t), math.cos(t), stretch(t)
        x0, y0 = rest_of_way(t, reach, 0)
        for lines in shapes:
            big = Image.new("L", (W * S, H * S))
            halo = Image.new("L", (W, H))
            draw, soft = ImageDraw.Draw(big), ImageDraw.Draw(halo)
            for points, strength in lines:
                flat = [(W / 2 + x0 + u * st * s + v * c, 230 + y0 + (-u * st * c + v * s - z) * K) for u, v, z in points]
                draw.line([(x * S, y * S) for x, y in flat], fill=round(255 * strength), width=round(5 * strength), joint="curve")
                soft.line(flat, fill=round(210 * strength), width=5)
            core, halo = big.resize((W, H), Image.Resampling.LANCZOS), halo.filter(ImageFilter.GaussianBlur(4))
            alpha = ImageChops.lighter(core, halo)
            white = core.point(lambda a: round(a * 0.75))
            images.append(Image.merge("RGBA", (white.point(lambda a: 40 + a), white.point(lambda a: min(255, 185 + a)), Image.new("L", (W, H), 255), alpha)))
    return f"{kind} = " + pack(f"-{kind}", images, (W // 2, 230), 16, 32, 0.5)


parts = [
    "body = " + pack("", load("rgba", "RGBA", (480, 448)), (240, 310), 8, 8, 0.5),
    "shadow = " + pack("-shadow", load("shadow", "L", (400, 224)), (140, 110), 8, 16, 1),
]
if name == "roboport-wagon":
    parts.append(part_sheet("door", (72, 60), 8, 32, 32, (0, 163), False))
    parts.append(part_sheet("antenna", (64, 56), 8, 32, 32, (166, 158), True))
    parts.append(part_sheet("robots", (112, 104), 2, 16, 16, (118, 134), True))
else:
    # The light of the charge, drawn over the whole wagon
    glow = []
    for i, im in enumerate(load("glow", "RGBA", (480, 448))):
        x, y = drawn_shift(math.pi * i / 128)
        canvas = Image.new("RGBA", (592, 508))
        canvas.paste(im, (56 + round(x), round(y)))
        glow.append(canvas)
    parts.append("glow = " + pack("-glow", glow, (296, 310), 8, 16, 0.5))
    parts.append(part_sheet("gauge", (160, 160), 10, 32, 40, (0, 152), False))
    parts.append(arcs_sheet("arcs", 0, False))
    parts.append(arcs_sheet("end_arcs", PITCH, True))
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
