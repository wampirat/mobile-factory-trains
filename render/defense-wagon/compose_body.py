# Takes the turret out of finished frames of the defense wagon: pastes the window rendered with WINDOW=150,90,400,310 into copies of them.
# Usage: python compose_body.py <old frames dir> <window frames dir> <out dir> [nearest]
# nearest: use the closest frame that is ready, for a quick test
import os
import sys
from PIL import Image, ImageChops

old, new, out = sys.argv[1:4]
BOX, SIZE = (150, 90, 400, 310), (480, 448)
os.makedirs(out, exist_ok=True)
ready = [i for i in range(128) if os.path.exists(f"{new}/{i:03}.shadow") and os.path.getsize(f"{new}/{i:03}.shadow") == 89600]
if len(ready) < 128 and "nearest" not in sys.argv:
    sys.exit(f"only {len(ready)} frames ready")
worst = 0
for i in range(128):
    j = min(ready, key=lambda k: min(abs(k - i), 128 - abs(k - i)))
    a = Image.frombytes("RGBA", SIZE, open(f"{old}/{j:03}.rgba", "rb").read())
    b = Image.frombytes("RGBA", SIZE, open(f"{new}/{j:03}.rgba", "rb").read())
    # the outermost pixels of the window have to be the same in both, or the seam would show
    x0, y0, x1, y1 = BOX
    for edge in ((x0, y0, x1, y0 + 1), (x0, y1 - 1, x1, y1), (x0, y0, x0 + 1, y1), (x1 - 1, y0, x1, y1)):
        d = ImageChops.difference(a.crop(edge), b.crop(edge))
        worst = max(worst, max(m for _, m in d.getextrema()))
    a.paste(b.crop(BOX), BOX[:2])
    open(f"{out}/{i:03}.rgba", "wb").write(a.tobytes())
    open(f"{out}/{i:03}.shadow", "wb").write(open(f"{new}/{j:03}.shadow", "rb").read())
print("ready", len(ready), "largest difference at the seam", worst)
