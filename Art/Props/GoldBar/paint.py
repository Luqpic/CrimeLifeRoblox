# The gold bar's texture (2026-12-23): painted gold, so it reads as gold in any light (Metal went brown in the vaults).
# 512 x 512. Top island 0..512 x 0..256, long side 256..352, end 352..448 (left 256), chamfer and bottom swatches right.
import os
from PIL import Image, ImageDraw, ImageFont
W = 512
img = Image.new("RGB", (W, W), (255, 226, 120))
d = ImageDraw.Draw(img)

def grad(box, a, b):
    x0, y0, x1, y1 = box
    for y in range(y0, y1):
        t = (y - y0) / max(1, y1 - y0 - 1)
        d.line([(x0, y), (x1 - 1, y)], fill=tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3)))

grad((0, 0, 512, 256), (255, 228, 98), (255, 208, 60))          # top
d.rectangle((44, 44, 467, 211), fill=(232, 158, 22))            # the stamped field: a dark lip ...
d.rectangle((50, 52, 467, 211), fill=(255, 232, 128))           # ... a lit one opposite ...
d.rectangle((50, 52, 461, 205), fill=(253, 204, 58))            # ... and its floor
def font(size):
    for f in ("/System/Library/Fonts/Supplemental/Arial Black.ttf", "/System/Library/Fonts/Supplemental/Arial Bold.ttf"):
        if os.path.exists(f):
            return ImageFont.truetype(f, size)
    return ImageFont.load_default(size)
for text, size, y in (("FINE GOLD", 46, 92), ("999.9", 62, 158)):
    d.text((256, y + 3), text, font=font(size), fill=(255, 236, 146), anchor="mm")
    d.text((256, y), text, font=font(size), fill=(176, 104, 8), anchor="mm")
glint = Image.new("L", (W, 256), 0)                             # one diagonal glint across the top
g = ImageDraw.Draw(glint)
g.polygon([(96, 0), (146, 0), (66, 256), (16, 256)], fill=120)
g.polygon([(160, 0), (174, 0), (94, 256), (80, 256)], fill=95)
img.paste(Image.new("RGB", (W, 256), (255, 250, 214)), (0, 0), glint)
grad((0, 256, 512, 352), (254, 204, 60), (236, 168, 30))        # long sides
grad((0, 352, 256, 448), (242, 184, 44), (216, 146, 20))         # ends
d.rectangle((256, 352, 383, 511), fill=(255, 243, 168))         # chamfers: the lit edge
d.rectangle((384, 352, 511, 511), fill=(168, 96, 8))            # bottom
d.rectangle((0, 448, 255, 511), fill=(224, 146, 18))
img.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "goldbar.png"))
print("ok")
