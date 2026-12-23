# Draws the lightning between the electrodes of one accumulator of the accumulator wagon, as lines between points of the model.
import math
import random
from PIL import Image, ImageChops, ImageDraw, ImageFilter

K = math.sqrt(0.5)
W, H, S = 300, 260, 3   # canvas, and how many times larger it is drawn
TIP = (47, 48, 194)     # as in scenes.h
ARCS, PITCH = 8, 128
MIDDLE = 180         # height of the middle of the canvas on ramps


def bolt(rng, a, b, rough):
    """Crooked line from a to b."""
    if math.dist(a, b) < 9:
        return [a]
    m = [(p + q) / 2 + rng.uniform(-rough, rough) for p, q in zip(a, b)]
    return bolt(rng, a, m, rough * 0.55) + bolt(rng, m, b, rough * 0.55)


def bolts(k):
    """The lightning of picture k: along some sides of the square of electrodes, and sometimes down to a cell."""
    rng = random.Random(100 + k)
    u, v, z = TIP
    corners = [(-u, -v, z), (u, -v, z), (u, v, z), (-u, v, z)]
    lines = [(bolt(rng, corners[i], corners[(i + 1) % 4], 13) + [corners[(i + 1) % 4]], 1) for i in range(4) if (k + i) % 3]
    c = corners[rng.randrange(4)]
    end = (math.copysign(25, c[0]), math.copysign(24, c[1]), 172)
    lines.append((bolt(rng, c, end, 7) + [end], 0.7))
    return lines


def draw(place):
    """All ARCS pictures. place = the function that says where a point of the model is in the canvas."""
    images = []
    for lines in SHAPES:
        big = Image.new("L", (W * S, H * S))
        halo = Image.new("L", (W, H))
        sharp, soft = ImageDraw.Draw(big), ImageDraw.Draw(halo)
        for points, strength in lines:
            flat = [place(*p) for p in points]
            sharp.line([(x * S, y * S) for x, y in flat], fill=round(255 * strength), width=round(5 * strength), joint="curve")
            soft.line(flat, fill=round(210 * strength), width=5)
        core, halo = big.resize((W, H), Image.Resampling.LANCZOS), halo.filter(ImageFilter.GaussianBlur(4))
        alpha = ImageChops.lighter(core, halo)
        white = core.point(lambda a: round(a * 0.75))
        images.append(Image.merge("RGBA", (white.point(lambda a: 40 + a), white.point(lambda a: min(255, 185 + a)), Image.new("L", (W, H), 255), alpha)))
    return images


SHAPES = [bolts(k) for k in range(ARCS)]


def draw_ramp(j, reach, screen):
    """For slope j of a ramp, or j - 80 for the other end. screen(j, u, v, z) is the picture of a point of the model. The middle of the
    canvas is the point (reach, 0, MIDDLE) in whole pixels, as offset() in pack_ramp.py expects it."""
    u0 = reach if j < 80 else -reach
    x0, y0 = screen(j, u0, 0, MIDDLE)
    x0, y0 = round(x0), round(y0)

    def place(u, v, z):
        x, y = screen(j, u0 + u, v, z)
        return W / 2 + x - x0, H / 2 + y - y0
    return draw(place)
