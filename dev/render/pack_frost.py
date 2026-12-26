# Packs the frost of a wagon: one layer to draw over it while it is frozen, for all directions and for ramps.
# Usage: python pack_frost.py <wagon> <vehicle of the game under it> <frames dir> <graphics mod folder> <quant.exe>
# The frames come from the modes frost and ramp-frost, see frost.h and vanilla-wagons/render.cpp. For a vehicle of the game itself give
# its name twice. Writes graphics/entity/<wagon>/<wagon>-frost-N.png, -frost-slope-N.png and frost.lua, which has body and slope
# with the same fields as sprite.lua, and directions.
import os
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "wagons", "vanilla-wagons"))
import sketch

name, below, frames, mod, quant = sys.argv[1:6]
own = name == below
out = os.path.join(mod, "graphics", "entity", name)
os.makedirs(out, exist_ok=True)
CANVAS = {860160: ((480, 448), (240, 310)), 983040: ((480, 512), (240, 310)), 1433600: ((560, 640), (280, 360))}


def read(path):
    with open(path, "rb") as f:
        return f.read()


def picture(folder, n, ramp):
    """The frost of one direction, on a canvas with the origin of the wagon at (280, 430)."""
    data = read(os.path.join(folder, f"{n:03}.under"))
    size, (ox, oy) = CANVAS[len(data)]
    if name == "pumpjack-wagon":  # its canvases are higher
        ox, oy = (280, 430) if ramp else (240, 366)
    at = (280 - ox, 430 - oy)

    def on_canvas(raw):
        im = Image.new("RGBA", (560, 710))
        im.paste(Image.frombytes("RGBA", size, raw), at)
        return im
    van = Image.new("RGBA", (560, 710))
    van.paste(sketch.vehicle(below, n, ramp), (0, 70))
    result = sketch.frost(van, on_canvas(data))
    if not own:
        result = Image.alpha_composite(result, on_canvas(read(os.path.join(folder, f"{n:03}.frost"))))
    return result


def save(sheet, path):
    """Saves with 32 colours: in frost nobody sees the difference, and all wagons with 256 would be too big for the mod portal."""
    with tempfile.TemporaryDirectory() as tmp:
        raw, res = os.path.join(tmp, "in"), os.path.join(tmp, "out")
        with open(raw, "wb") as f:
            f.write(sheet.tobytes())
        subprocess.run([os.path.abspath(quant), raw, res, "32"], check=True)
        data = read(res)
    im = Image.frombytes("P", sheet.size, data[1024:])
    im.putpalette(b"".join(data[i:i + 3] for i in range(0, 128, 4)))
    im.save(path, optimize=True, transparency=data[3:128:4])


def pack(suffix, folder, count, ramp):
    with ThreadPoolExecutor(3) as pool:
        images = list(pool.map(lambda n: picture(folder, n, ramp), range(count)))
    boxes = [i.getchannel("A").getbbox() for i in images]
    x0, y0, x1, y1 = (f(b[k] for b in boxes) for k, f in enumerate((min, min, max, max)))
    w, h, columns, rows = x1 - x0, y1 - y0, 8, 5 if ramp else 8
    files = []
    for f in range(0, count, columns * rows):
        sheet = Image.new("RGBA", (w * columns, h * rows))
        for k, im in enumerate(images[f:f + columns * rows]):
            sheet.paste(im.crop((x0, y0, x1, y1)), (k % columns * w, k // columns * h))
        files.append(f"{name}{suffix}-{len(files) + 1}.png")
        save(sheet, os.path.join(out, files[-1]))
    names = ", ".join(f'"{n}"' for n in files)
    shift = f"{{{((x0 + x1) / 2 - 280) / 64}, {((y0 + y1) / 2 - 430) / 64}}}"
    return f"{{files = {{{names}}}, width = {w}, height = {h}, line_length = {columns}, lines_per_file = {rows}, scale = 0.5, shift = {shift}, directions = {count}}}"


turns = 2 if below in ("locomotive", "artillery-wagon") else 1  # their back differs from their front
body = pack("-frost", frames, 128 * turns, False)
slope = pack("-frost-slope", os.path.join(frames, "slope"), 80 * turns, True)
with open(os.path.join(out, "frost.lua"), "w", newline="\n") as f:
    f.write(f"-- Written by pack_frost.py\nreturn {{\n  body = {body},\n  slope = {slope}\n}}\n")
