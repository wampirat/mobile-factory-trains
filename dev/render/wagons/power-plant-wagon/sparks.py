# Draws the sparks of the power plant wagon: jagged arcs across both spark gaps, for every direction.
# The geometry (spark gap at u = 38, v = +-11, z = 172) and the camera match power() and View in render.cpp.
import math
import random
from PIL import Image, ImageDraw, ImageFilter

K = math.sqrt(0.5)
GAP_U, GAP_V, GAP_Z = 38, 11, 172
W, H, OX, OY = 144, 128, 72, 184  # canvas and the wagon's position in it, 64 pixels per tile
FIRE = [(1,), (1,), (-1,), (-1,), (1, -1), (1,)]  # which gaps fire in each frame


def project(i, u, v, z, n=128):
    t = math.pi * i / n
    s, c = math.sin(t), math.cos(t)
    u *= 1 + .245 * c * c
    return u * s + v * c, K * (-u * c + v * s - z)


def project_ramp(i, u, v, z):
    """The same for slope i of 80, from the middle between the gaps, like screen() in render.cpp."""
    def place(u, v, z):
        k, north = i % 40, i < 40
        a = math.radians(25 - 1.25 * k if k < 20 else -1.25 * (k - 19))
        u *= 1.245 if north else 1
        along, up = u * math.cos(a) - (z - 3) * math.sin(a), 3 + u * math.sin(a) + (z - 3) * math.cos(a)
        return (v, K * (-along - up)) if north else (along, K * (v - up))
    (x, y), (x0, y0) = place(u, v, z), place(0, 0, GAP_Z)
    return x - round(x0) + W / 2 - OX, y - round(y0) + H / 2 - OY


def path(rng, spread):
    """Midpoint displacement: list of (v, du, dz) from ball to ball."""
    pts = [(-GAP_V, 0, 0), (GAP_V, 0, 0)]
    while len(pts) < 17:
        new = []
        for a, b in zip(pts, pts[1:]):
            mid = [(p + q) / 2 for p, q in zip(a, b)]
            new += [a, (mid[0], mid[1] + rng.uniform(-spread, spread), mid[2] + rng.uniform(-spread, spread))]
        pts = new + [pts[-1]]
        spread *= .55
    return pts


def sparks(i, frame, project=project):
    """One frame, as RGBA. The arc has the same shape in all directions."""
    S = 4
    core, halo = Image.new("L", (W * S, H * S)), Image.new("L", (W * S, H * S))
    dc, dh = ImageDraw.Draw(core), ImageDraw.Draw(halo)
    for side in FIRE[frame]:
        rng = random.Random(frame * 10 + side)
        main = path(rng, 5)
        branch = [(v, du + k * .5, dz + k * .6) for k, (v, du, dz) in enumerate(main[5:12])]
        for pts, width in ((main, 1.5), (branch, .8)):
            xy = []
            for v, du, dz in pts:
                x, y = project(i, side * (GAP_U + du), side * v, GAP_Z + dz)
                xy.append(((x + OX) * S, (y + OY) * S))
            dc.line(xy, 235, round(width * S), "curve")
            dh.line(xy, 255, round(width * 2.4 * S), "curve")
        for v in (-GAP_V, GAP_V):
            x, y = project(i, side * GAP_U, side * v, GAP_Z)
            x, y, r = (x + OX) * S, (y + OY) * S, 2.6 * S
            dh.ellipse((x - r, y - r, x + r, y + r), 255)
            dc.ellipse((x - r / 2, y - r / 2, x + r / 2, y + r / 2), 235)
    size = (W, H)
    small = halo.resize(size, Image.Resampling.BOX)
    wide = small.filter(ImageFilter.GaussianBlur(5)).point(lambda a: min(127, a))
    near = small.filter(ImageFilter.GaussianBlur(1.6))
    core = core.resize(size, Image.Resampling.BOX)
    out = Image.new("RGBA", size)
    for color, alpha in (((70, 140, 255), wide), ((120, 190, 255), near), ((240, 250, 255), core)):
        layer = Image.new("RGBA", size, color)
        layer.putalpha(alpha)
        out.alpha_composite(layer)
    return out
