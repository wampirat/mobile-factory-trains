# Thumbnails of the two recycler mods from a "thumb" and a "thumb-diagonal" picture of the scene next to this file.
# Usage: python thumbnails.py <thumb> <thumb-diagonal> <repo> <preview.png>
import sys
from PIL import Image, ImageDraw, ImageFont
straight, diagonal, repo, preview = sys.argv[1:]
FONT = "D:/SteamLibrary/steamapps/common/Factorio/data/core/fonts/TitilliumWeb-Bold.ttf"
L, S = Image.Resampling.LANCZOS, 1152
sheet = Image.new("RGB", (1280, 860), (49, 48, 49))
for k, (mod, shot, heights, lines, colour) in enumerate([("mobile-factory-trains-recycler", straight, (215, 945), ("MOBILE FACTORY", "RECYCLER"), (226, 142, 38)),
                                          ("mobile-factory-trains-recycler-graphics", diagonal, (138, 1014), ("MOBILE FACTORY", "RECYCLER GRAPHICS"), (74, 142, 178))]):
    im = Image.open(shot).convert("RGB").resize((S, S), L); d = ImageDraw.Draw(im)
    for line, y in zip(lines, heights):
        size = round(87 / .69)
        while ImageFont.truetype(FONT, size).getlength(line) > S - 180: size -= 1  # the long name has to fit between the frames
        font = ImageFont.truetype(FONT, size); b = d.textbbox((0, 0), line, font=font)
        d.text(((S - b[2] - b[0]) / 2, y - (b[1] + b[3]) / 2), line, font=font, fill=(244, 238, 224), stroke_width=10, stroke_fill=(28, 24, 20))
    d.rectangle((0, 0, S - 1, S - 1), outline=(28, 24, 20), width=44)
    d.rectangle((8, 8, S - 9, S - 9), outline=colour, width=28)
    small = im.resize((144, 144), L); small.save(f"{repo}/{mod}/thumbnail.png", optimize=True)
    x = 32 + k * 640
    sheet.paste(im.resize((576, 576), L), (x, 32)); sheet.paste(small, (x, 656)); sheet.paste(small.resize((64, 64), L), (x + 190, 656))
sheet.save(preview, optimize=True)
