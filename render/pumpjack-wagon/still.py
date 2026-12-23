# Quick look at unpacked frames over the vanilla fluid wagon.
# Usage: python still.py <out.png> <columns> <frames dir>:<frame> ...
import re
import sys
from PIL import Image

PER = 32  # frames per file
D = "D:/SteamLibrary/steamapps/common/Factorio/data/base/graphics/entity/fluid-wagon/fluid-wagon"


def van(part, i):
    t = open(f"{D}{part}.lua").read()
    w, h = int(re.search(r"width = (\d+)", t)[1]), int(re.search(r"height = (\d+)", t)[1])
    sx, sy = map(float, re.search(r"by_pixel\(\s*([-\d.]+),\s*([-\d.]+)", t).groups())
    im, k = Image.open(f"{D}{part}-{i // PER + 1}.png").convert("RGBA"), i % PER
    return im.crop((k % 4 * w, k // 4 * h, k % 4 * w + w, k // 4 * h + h)), round(sx * 2 - w / 2), round(sy * 2 - h / 2)


def raw(path, mode, size):
    with open(path, "rb") as f:
        return Image.frombytes(mode, size, f.read())


def cell(d, i, W=640, H=560, ox=290, oy=370):
    c, sh = Image.new("RGBA", (W, H), (124, 106, 78, 255)), Image.new("L", (W, H))
    im, x, y = van("-shadow", i)
    sh.paste(255, (ox + x, oy + y), im.getchannel("A"))
    sh.paste(255, (ox - 280, oy - 220), raw(f"{d}/{i:03}.shadow", "L", (400, 224)).resize((800, 448)))
    c.paste((25, 21, 16), (0, 0), sh.point(lambda a: a // 2))
    im, x, y = van("", i)
    c.alpha_composite(im, (ox + x, oy + y))
    c.alpha_composite(raw(f"{d}/{i:03}.rgba", "RGBA", (480, 512)), (ox - 240, oy - 366))
    return c


if __name__ == "__main__":
    out, n, items = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
    s = Image.new("RGB", (640 * n, 560 * -(-len(items) // n)))
    for k, t in enumerate(items):
        d, i = t.rsplit(":", 1)
        s.paste(cell(d, int(i)).convert("RGB"), (k % n * 640, k // n * 560))
    s.save(out)
