# Packs the turning dish of the radar wagon: one full turn in 64 frames, clockwise from north.
# Usage: python pack_dish.py <frames dir> <mod dir> <quant.exe>
import os
import subprocess
import sys
import tempfile
from PIL import Image

frames, mod, quant = sys.argv[1:4]
out = os.path.join(mod, "graphics", "entity", "radar-wagon")
os.makedirs(out, exist_ok=True)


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


def pack(key, file, ext, mode, size, origin, scale):
    images = []
    for i in range(64):
        with open(os.path.join(frames, f"{i:03}.{ext}"), "rb") as f:
            im = Image.frombytes(mode, size, f.read())
        if mode == "L":
            black = Image.new("L", size)
            im = Image.merge("RGBA", (black, black, black, im))
        images.append(im)
    boxes = [i.getchannel("A").getbbox() for i in images]
    x0, y0 = min(b[0] for b in boxes), min(b[1] for b in boxes)
    x1, y1 = max(b[2] for b in boxes), max(b[3] for b in boxes)
    if x0 == 0 or y0 == 0 or x1 == size[0] or y1 == size[1]:
        sys.exit(f"{key} touches the edge of the canvas: {x0, y0, x1, y1}")
    w, h = x1 - x0, y1 - y0
    sheet = Image.new("RGBA", (w * 8, h * 8))
    for k, im in enumerate(images):
        sheet.paste(im.crop((x0, y0, x1, y1)), (k % 8 * w, k // 8 * h))
    save(sheet, os.path.join(out, file))
    sx, sy = ((x0 + x1) / 2 - origin[0]) * scale / 32, ((y0 + y1) / 2 - origin[1]) * scale / 32
    return f'{key} = {{file = "{file}", width = {w}, height = {h}, scale = {scale}, shift = {{{sx}, {sy}}}}}'


parts = [
    pack("dish", "radar-wagon-dish.png", "rgba", "RGBA", (160, 224), (80, 200), 0.5),
    pack("shadow", "radar-wagon-dish-shadow.png", "shadow", "L", (200, 112), (30, 60), 1),
]
with open(os.path.join(out, "dish.lua"), "w", newline="\n") as f:
    f.write("-- Written by pack_dish.py\nreturn {\n  " + ",\n  ".join(parts) + "\n}\n")
