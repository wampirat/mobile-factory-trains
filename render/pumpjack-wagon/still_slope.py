# Sloped frames over the vanilla sloped fluid wagon. Usage: python still_slope.py <out.png> <frames dir> <frame> ...
import re, sys
from PIL import Image
import still
still.PER = 20
still.D = "D:/SteamLibrary/steamapps/common/Factorio/data/elevated-rails/graphics/entity/fluid-wagon/fluid-wagon-sloped"
def cell(d, i, W=640, H=640, ox=280, oy=420):
    c, sh = Image.new("RGBA", (W, H), (124, 106, 78, 255)), Image.new("L", (W, H))
    im, x, y = still.van("-shadow", i); sh.paste(255, (ox + x, oy + y), im.getchannel("A"))
    g = still.raw(f"{d}/{i:03}.shadow", "L", (400, 320)).resize((800, 640)); sh.paste(255, (ox - 280, oy - 320), g)
    c.paste((25, 21, 16), (0, 0), sh.point(lambda a: a // 2))
    im, x, y = still.van("", i); c.alpha_composite(im, (ox + x, oy + y))
    b = still.raw(f"{d}/{i:03}.rgba", "RGBA", (560, 640)); print(i, "machine", b.getbbox(), "shadow", g.getbbox())
    c.alpha_composite(b.crop((0, 10, 560, 640)), (ox - 280, oy - 420))
    return c
F = list(map(int, sys.argv[3:])); s = Image.new("RGB", (640 * 4, 640 * -(-len(F) // 4)))
for k, i in enumerate(F): s.paste(cell(sys.argv[2], i).convert("RGB"), (k % 4 * 640, k // 4 * 640))
s.save(sys.argv[1])
