# The icon of the machine, with mipmaps. Usage: python pack_icon.py <icon .rgba> <out.png>
import sys
from PIL import Image
with open(sys.argv[1], "rb") as f:
    im = Image.frombytes("RGBA", (960, 1024), f.read())
im = im.crop(im.getbbox())
side = max(im.size)
square = Image.new("RGBA", (side, side))
square.paste(im, ((side - im.width) // 2, side - im.height))
mips, x = Image.new("RGBA", (120, 64)), 0  # 64 + 32 + 16 + 8
for s in (64, 32, 16, 8):
    mips.paste(square.resize((s, s), Image.Resampling.LANCZOS), (x, 0))
    x += s
mips.save(sys.argv[2], optimize=True)
