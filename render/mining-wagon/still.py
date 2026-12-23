# Preview from raw frames: vanilla wagon + body + ore + drill. Usage: python still.py <frames> <out.png>
import math, sys
from PIL import Image
sys.argv = [sys.argv[0], "mining-wagon", "", "D:/SteamLibrary/steamapps/common/Factorio/data", ".4,.7,.3", ""] + sys.argv[1:]
exec(open("preview_vanilla.py").read())
F, OUT = sys.argv[6], sys.argv[7]
ORES = dict(iron=(.415,.525,.58), copper=(.803,.388,.215), coal=(.2,.19,.17), stone=(.69,.611,.427), uranium=(.45,.75,.15), tungsten=(.383,.336,.586))
def raw(p, mode, size): return Image.frombytes(mode, size, open(f"{F}/{p}", "rb").read())
def grey(j, kind, f, tint, second=False):
    im = raw(f"{j:03}.{kind}", "RGBA", (140, 150 * 8)).crop((0, f * 150, 140, f * 150 + 150)).split()
    l, a = (im[2], im[3]) if second else (im[0], im[1])
    return Image.merge("RGBA", [l.point(lambda v, t=t: int(v * t)) for t in tint] + [a])
def wagon(i, level, ore, second=None, phase=0):
    c, ox, oy = Image.new("RGBA", (640, 460), SAND + (255,)), 270, 305
    sh = Image.new("L", c.size); put(sh, VSHADOW, i, ox, oy, "shadow")
    s = raw(f"{i:03}.shadow", "L", (400, 224)).resize((800, 448)); sh.paste(255, (ox - 280, oy - 220), s)
    c.paste((25, 21, 16), (0, 0), sh.point(lambda a: a // 2))
    put(c, BODY, i, ox, oy); put(c, MASK, i, ox, oy, "mask")
    c.alpha_composite(raw(f"{i:03}.rgba", "RGBA", (480, 448)), (ox - 240, oy - 310) if oy >= 310 else (ox - 240, 0), (0, max(0, 310 - oy)))
    for j in (i // 2, i // 2 + 64):
        t = math.pi * j * 2 / 128; st = 1 + .245 * math.cos(t) ** 2
        def at(cu): return round(ox + cu * st * math.sin(t)) - 70, round(oy + (-cu * st * math.cos(t) - 128) * math.sqrt(.5)) - 75
        def add(im, cu):
            x, y = at(cu); c.alpha_composite(im, (max(x, 0), max(y, 0)), (max(-x, 0), max(-y, 0)))
        if level >= 0:
            add(grey(j, "load", level, ORES[ore]), 125)
            if second: add(grey(j, "load", level, ORES[second], True), 125)
        if phase >= 0: add(grey(j, "belt", phase, ORES[ore]), 80)
    m = raw(f"{i:03}.motion", "RGBA", (48, 896)).crop((0, 0, 48, 112)); c.alpha_composite(m, (ox - 24, oy - 160))
    return c
if __name__ == "__main__":
    cells = [(64,-1,"iron",None,-1),(64,0,"iron"),(64,3,"copper"),(64,5,"stone"),(64,7,"iron"),(64,7,"uranium"),
             (32,1,"coal"),(32,4,"copper"),(32,7,"coal"),(0,1,"stone"),(0,4,"iron"),(0,7,"copper"),
             (100,2,"tungsten"),(100,5,"iron","copper"),(100,7,"stone","coal")]
    W = Image.new("RGB", (3 * 520, 5 * 400))
    for k, a in enumerate(cells): W.paste(wagon(*a).convert("RGB").crop((20, 40, 540, 440)), (k % 3 * 520, k // 3 * 400))
    W.save(OUT)
