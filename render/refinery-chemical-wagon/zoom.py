# Close-up: windows of the chemical plant with its liquid and foam (top) and of the wagons (bottom).
import sys
sys.path.insert(0, "render")
from PIL import Image
import still
B = still.B + "chemical-plant/chemical-plant-"
s = Image.new("RGB", (1500, 1000), (124, 106, 78))
x = 0
for r, d, w, h, sx, sy, fw, fh, fx, fy in (("acid", "south", 66, 42, 0, 17, 60, 40, 1, 17), ("lubricant", "east", 70, 36, 0, 22, 68, 36, 0, 22), ("cracking", "west", 74, 36, -10, 13, 68, 28, -9, 15)):
    m = open(B + d + "-base.lua").read()
    import re
    bw, bh = int(re.search(r"width = (\d+)", m)[1]), int(re.search(r"height = (\d+)", m)[1])
    bx, by = map(float, re.search(r"by_pixel\(\s*([-\d.]+),\s*([-\d.]+)", m).groups())
    c = Image.new("RGBA", (400, 400), (124, 106, 78, 255))
    c.alpha_composite(Image.open(B + d + "-base.png").convert("RGBA").crop((0, 0, bw, bh)), (round(200 + bx * 2 - bw / 2), round(200 + by * 2 - bh / 2)))
    t = still.RECIPES[r]
    for n, a, b, px, py, k in (("liquid", w, h, sx, sy, 0), ("foam", fw, fh, fx, fy, 1)):
        c.alpha_composite(still.tinted(Image.open(B + n + "-" + d + ".png").convert("RGBA").crop((0, 0, a, b)), t[k]), (round(200 + px * 2 - a / 2), round(200 + py * 2 - b / 2)))
    cx, cy = 200 + sx * 2, 200 + sy * 2
    s.paste(c.crop((cx - 50, cy - 48, cx + 50, cy + 48)).resize((500, 480), Image.Resampling.BICUBIC).convert("RGB"), (x, 0))
    x += 500
for k, (n, r) in enumerate((("chemical", "acid"), ("chemical", "lubricant"), ("refinery", "advanced"))):
    c = still.cell(n, 64, r, True, 3)
    s.paste(c.crop((230, 300, 330, 400)).resize((500, 500), Image.Resampling.BICUBIC).convert("RGB"), (k * 500, 490))
s.save("frames/zoom.png")
