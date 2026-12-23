# Light slope of the vanilla cargo wagon's shadow, from the wagon that points north: right edge of the shadow = 30 + 109 / slope
import sys
sys.argv = ["preview.py", "power-plant-wagon", ".", sys.argv[1], "1,1,1", "x"]
src = open("render/preview.py").read().split("def cell")[0]
exec(src.replace('text = open(f"{mod}/graphics/entity/{name}/sprite.lua").read()', 'text = ""'))
for i in (0, 1, 127):
    sh = Image.new("L", (900, 900)); put(sh, VSHADOW, i, 450, 450, "shadow")
    sh = sh.point(lambda a: 255 if a > 100 else 0)
    rows = [sh.crop((0, y, 900, y + 1)).getbbox() for y in range(900)]
    r = sorted(b[2] - 450 for b in rows if b)
    edge = r[len(r) // 2]
    print(i, "right edges min/median/max", r[0], edge, r[-1], "slope", round(109 / (edge - 30), 2))
