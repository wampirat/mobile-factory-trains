# Draws test frames without the game: vanilla wagon + body + spokes + sparks.
# Usage: python contact.py <frames dir> <factorio data dir> <out.png>
import os
import sys
from PIL import Image

here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
import sparks

fr, data, result = sys.argv[1:4]
# preview.py reads its arguments and the packed sheets at import; take only its helpers for the vanilla wagon
sys.argv = ["preview.py", "power-plant-wagon", ".", data, "0.9,0.8,0.2", "x"]
src = open(os.path.join(here, "preview.py")).read().split("def cell")[0]
exec(src.replace('text = open(f"{mod}/graphics/entity/{name}/sprite.lua").read()', 'text = ""'))


def raw(i, ext, mode, size):
    with open(f"{fr}/{i:03}.{ext}", "rb") as f:
        return Image.frombytes(mode, size, f.read())


def frame(i, phase, spark):
    ox, oy = 270, 305
    c = Image.new("RGBA", (540, 460), SAND + (255,))
    sh = Image.new("L", c.size)
    put(sh, VSHADOW, i, ox, oy, "shadow")
    g = raw(i, "shadow", "L", (400, 224)).resize((800, 448))
    sh.paste(255, (ox - 280, oy - 220), g)
    c.paste((25, 21, 16), (0, 0), sh.point(lambda a: a // 2))
    put(c, BODY, i, ox, oy)
    put(c, MASK, i, ox, oy, "mask")

    def over(im, x, y):
        t = Image.new("RGBA", c.size)
        t.paste(im, (x, y))
        c.alpha_composite(t)

    over(raw(i, "rgba", "RGBA", (480, 448)), ox - 240, oy - 310)
    over(raw(i, "motion", "RGBA", (88, 800)).crop((0, phase * 100, 88, phase * 100 + 100)), ox - 44, oy - 144)
    if spark is not None:
        over(sparks.sparks(i, spark), ox - sparks.OX, oy - sparks.OY)
    return c


if __name__ == "__main__":
    s = Image.new("RGB", (1620, 920))
    for k, i in enumerate((64, 80, 100, 0, 20, 44)):
        s.paste(frame(i, k, k).convert("RGB"), (k % 3 * 540, k // 3 * 460))
    s.save(result)
