# Packs the frames of the pumpjack wagon. Usage: python pack_pumpjack.py <frames dir> <out dir>
# The body covers half a turn (front equals back), the motion of one pumpjack a full turn.
import glob
import os
import subprocess
import sys
import tempfile
from PIL import Image

frames, out = sys.argv[1:3]
NAME = "pumpjack-wagon"
QUANT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "quant.exe")
os.makedirs(out, exist_ok=True)


def save(sheet, path):
    """Saves with a 256 colour palette."""
    with tempfile.TemporaryDirectory() as tmp:
        raw, res = os.path.join(tmp, "in"), os.path.join(tmp, "out")
        with open(raw, "wb") as f:
            f.write(sheet.tobytes())
        subprocess.run([QUANT, raw, res], check=True)
        with open(res, "rb") as f:
            palette, pixels = f.read(1024), f.read()
    im = Image.frombytes("P", sheet.size, pixels)
    im.putpalette(b"".join(palette[i:i + 3] for i in range(0, 1024, 4)))
    im.save(path, optimize=True, transparency=palette[3::4])


def pack(suffix, images, origin, columns, max_rows, scale, extra):
    """Crops all frames to their common box. origin = the point of the canvas that the game puts on the target."""
    boxes = [b for b in ((i if i.mode == "L" else i.getchannel("A")).getbbox() for i in images) if b]
    x0, y0 = min(b[0] for b in boxes), min(b[1] for b in boxes)
    x1, y1 = max(b[2] for b in boxes), max(b[3] for b in boxes)
    w, h = x1 - x0, y1 - y0
    columns = min(columns, 8192 // w)
    rows = min(max_rows, 8192 // h, -(-len(images) // columns))
    files, total = [], 0
    for f in range(0, len(images), columns * rows):
        sheet = Image.new("RGBA", (w * columns, h * rows))
        for k, im in enumerate(images[f:f + columns * rows]):
            if im.mode == "L":
                black = Image.new("L", im.size)
                im = Image.merge("RGBA", (black, black, black, im))
            sheet.paste(im.crop((x0, y0, x1, y1)), (k % columns * w, k // columns * h))
        files.append(f"{NAME}{suffix}-{len(files) + 1}.png")
        save(sheet, os.path.join(out, files[-1]))
        total += os.path.getsize(os.path.join(out, files[-1]))
    print(f"{NAME}{suffix}: {len(images)} frames of {w} x {h}, {len(files)} files, {total / 1e6:.2f} MB, {w * h * len(images) * 4 / 1e6:.0f} MB raw")
    names = ", ".join(f'"{n}"' for n in files)
    sx, sy = ((x0 + x1) / 2 - origin[0]) * scale / 32, ((y0 + y1) / 2 - origin[1]) * scale / 32
    return (f"{{files = {{{names}}}, width = {w}, height = {h}, line_length = {columns}, lines_per_file = {rows}, "
            f"scale = {scale}, shift = {{{sx}, {sy}}}, {extra}}}")


def load(ext, mode, size, period, step, folder=frames):
    """All directions from 0 to period. In a quick test with few of them rendered, the others show the nearest one."""
    have = {int(os.path.basename(p)[:3]): p for p in glob.glob(os.path.join(folder, "*." + ext))}
    images = {}
    for i, path in have.items():
        with open(path, "rb") as f:
            images[i] = Image.frombytes(mode, size, f.read())
    return [images[min(have, key=lambda k: min(abs(k - i), period - abs(k - i)))] for i in range(0, period, step)]


body, shadow = load("rgba", "RGBA", (480, 512), 128, 1), load("shadow", "L", (400, 224), 128, 1)
phases = os.path.getsize(glob.glob(os.path.join(frames, "*.motion"))[0]) // (256 * 256 * 4)
strips = load("motion", "RGBA", (256, 256 * phases), 256, 2)
motion = [im.crop((0, k * 256, 256, k * 256 + 256)) for im in strips for k in range(phases)]
parts = [
    "body = " + pack("", body, (240, 366), 8, 8, 0.5, f"direction_count = {len(body)}"),
    "shadow = " + pack("-shadow", shadow, (140, 110), 8, 16, 1, f"direction_count = {len(body)}"),
    "motion = " + pack("-motion", motion, (128, 250), 32, 32, 0.5, f"direction_count = {len(strips)}, frame_count = {phases}"),
]
slope = os.path.join(frames, "slope")  # pictures for ramps: 40 slopes pointing north, then 40 pointing east, with the beams standing still
if len(glob.glob(os.path.join(slope, "*.shadow"))) == 80:
    parts.append("slope = " + pack("-slope", load("rgba", "RGBA", (560, 640), 80, 1, slope), (280, 430), 8, 5, 0.5, "direction_count = 80"))
    parts.append("slope_shadow = " + pack("-slope-shadow", load("shadow", "L", (400, 320), 80, 1, slope), (140, 160), 8, 10, 1, "direction_count = 80"))
with open(os.path.join(out, "sprite.lua"), "w", newline="\n") as f:
    f.write("-- Written by pack_pumpjack.py\nreturn {\n  " + ",\n  ".join(parts) + "\n}\n")
