# Which part of the shadow comes from the machine? Row 1: as in the game. Row 2: vanilla shadow grey, machine shadow red, without the wagon.
import sys
sys.path.insert(0, "render")
from PIL import Image
import still
from still import OX, OY, W, H, SW, SH, SX, SY
out = Image.new("RGB", (W * 4, H * 2))
for k, (n, i) in enumerate((("refinery", 0), ("chemical", 0), ("refinery", 20), ("refinery", 64))):
    d = still.WAGON[n][0]
    out.paste(still.cell(n, i, {"refinery": "advanced", "chemical": "acid"}[n], True, 0).convert("RGB"), (k * W, 0))
    c = Image.new("RGB", (W, H), (124, 106, 78))
    c.paste((200, 40, 30), (OX - 280, OY - 220), still.raw(f"{d}/{i:03}.shadow", "L", (400, 224)).resize((800, 448)))
    im = still.van("-shadow", i, SW, SH).getchannel("A").point(lambda a: a * 2 // 3)
    c.paste((25, 21, 16), (round(OX + SX * 2 - SW / 2), round(OY + SY * 2 - SH / 2)), im)
    out.paste(c, (k * W, H))
out.resize((W * 3, H * 3 // 2)).save("frames/shadows.png")
