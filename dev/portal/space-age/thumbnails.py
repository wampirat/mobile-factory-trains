# Thumbnails of the two Space Age mods from a "thumb" picture of the scene next to this file. Usage: python thumbnails.py <picture> <repo> <preview.png>
import sys
from PIL import Image, ImageDraw, ImageFont
shot, repo, preview = sys.argv[1:]
FONT = "D:/SteamLibrary/steamapps/common/Factorio/data/core/fonts/TitilliumWeb-Bold.ttf"
L, S = Image.Resampling.LANCZOS, 1152
base = Image.open(shot).convert("RGB").resize((S, S), L)
sheet = Image.new("RGB", (1280, 860), (49, 48, 49))
for k, (mod, lines, colour) in enumerate([("mobile-factory-trains-space-age", ("MOBILE FACTORY", "SPACE AGE"), (214, 70, 160)),
                                          ("mobile-factory-trains-space-age-graphics", ("MOBILE FACTORY", "SPACE AGE GRAPHICS"), (74, 142, 178))]):
    im = base.copy(); d = ImageDraw.Draw(im)
    for line, y in zip(lines, (138, 1014)):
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
