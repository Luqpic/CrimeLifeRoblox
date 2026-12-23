"""python3 sheet.py -> _sheet.jpg: the six crate screen concepts, labelled, plus today's screen."""
from PIL import Image, ImageDraw, ImageFont
W, H, P, L = 1000, 558, 16, 46
names = [("TODAY", "ref_crates_now.jpg")] + [(f"COMIC {i}", f"raw/comic_{i}.jpg") for i in (1, 2, 3)] + [(f"CASE FILE {i}", f"raw/case_{i}.jpg") for i in (1, 2, 3)]
cells = [(0, 0)] + [(0, r) for r in (1, 2, 3)] + [(1, r) for r in (1, 2, 3)]
S = Image.new("RGB", (2 * W + 3 * P, 4 * (H + L) + 5 * P), "#11131a"); d = ImageDraw.Draw(S)
f = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial Bold.ttf", 32)
for (n, p), (c, r) in zip(names, cells):
    im = Image.open(p).convert("RGB"); im.thumbnail((W, H)); x, y = P + c * (W + P), P + r * (H + L + P)
    d.text((x, y + 4), n, font=f, fill="#ffd22e"); S.paste(im, (x, y + L))
S.save("_sheet.jpg", quality=88); print(S.size, Image.open("raw/comic_1.jpg").size)
