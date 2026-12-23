# Contact sheet of the dish frames. Usage: python preview_dish.py <frames dir> <step> <out.png>
import os
import sys
from PIL import Image
frames, step, out = sys.argv[1], int(sys.argv[2]), sys.argv[3]
names = [i for i in range(0, 64, step) if os.path.exists(f"{frames}/{i:03}.shadow")]
S = Image.new("RGBA", (6 * 320, (len(names) + 5) // 6 * 320), (124, 106, 78, 255))
for k, i in enumerate(names):
    c = Image.new("RGBA", (160, 160))
    c.alpha_composite(Image.frombytes("RGBA", (160, 224), open(f"{frames}/{i:03}.rgba", "rb").read()).crop((0, 0, 160, 160)))
    S.alpha_composite(c.resize((320, 320), Image.Resampling.LANCZOS), (k % 6 * 320, k // 6 * 320))
S.convert("RGB").save(out)
