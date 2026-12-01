# Weapon stats hexagon art (2026-12-01, developer: "It looks generic, I want like this style" with a hexagon radar
# reference). Drawn at 4x in the kit's palette and outline weight (kit.py OW = 5 css px = 20 px at 4x):
#   HexChart.png  the chart: flat-top hexagon, dark rim, navy well, four rings, six spokes, bottom lip
#   HexBadge.png  white flat-top hexagon badge with the kit rim and lip (tinted per stat in Roblox)
#   TriL.png / TriR.png  right triangles (right angle top-left / top-right) the radar polygon is built from
#   AvatarFrame.png  the player card's gold pointy-top hexagon frame with a navy well (the round avatar sits in it;
#                    developer 2026-12-01: "My profile picture is glitched, provide a frame for it", picked "Gold hexagon")
# Run: scratchpad venv python3 -I tools/guikit/stathex.py  -> Art/GUIKit/Stats/*.png
import math
import os
import sys

from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "Art", "GUIKit", "Stats")
S = 4  # art scale
SS = 4  # supersample for anti-aliasing
OUTLINE = (11, 14, 28, 255)
WELL = (24, 30, 58, 255)
RING = (66, 80, 140, 255)
RIM_LIGHT = (92, 110, 182, 255)
OW = 5 * S  # outline at 4x


def hexagon(cx, cy, r):
    return [(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a))) for a in range(0, 360, 60)]


def canvas(w, h):
    return Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))


def down(img, w, h):
    return img.resize((w, h), Image.LANCZOS)


def scaled(points):
    return [(x * SS, y * SS) for x, y in points]


def chart():
    r_out = 84 * S  # outer rim radius (1x 84)
    lip = 4 * S
    w = int(2 * r_out + 8 * S)
    h = int(math.sqrt(3) * r_out + lip + 8 * S)
    cx, cy = w / 2, (h - lip) / 2
    img = canvas(w, h)
    d = ImageDraw.Draw(img)
    d.polygon(scaled(hexagon(cx, cy + lip, r_out)), fill=OUTLINE)  # lip
    d.polygon(scaled(hexagon(cx, cy, r_out)), fill=OUTLINE)
    d.polygon(scaled(hexagon(cx, cy, r_out - OW)), fill=RIM_LIGHT)
    d.polygon(scaled(hexagon(cx, cy, r_out - OW - 2 * S)), fill=WELL)
    r_in = 70 * S  # the polygon's full radius (1x 70)
    for k, width in ((1.0, 2.5), (0.75, 1.5), (0.5, 1.5), (0.25, 1.5)):
        d.line(scaled(hexagon(cx, cy, r_in * k) + [hexagon(cx, cy, r_in * k)[0]]), fill=RING, width=int(width * S * SS), joint="curve")
    for x, y in hexagon(cx, cy, r_in):
        d.line(scaled([(cx, cy), (x, y)]), fill=RING, width=int(1.5 * S * SS))
    return down(img, w, h), (w, h)


def badge():
    r = 23 * S  # flat-top hexagon, 1x 46 wide
    lip = 2 * S
    w = int(2 * r + 4 * S)
    h = int(math.sqrt(3) * r + lip + 4 * S)
    cx, cy = w / 2, (h - lip) / 2
    img = canvas(w, h)
    d = ImageDraw.Draw(img)
    d.polygon(scaled(hexagon(cx, cy + lip, r)), fill=OUTLINE)
    d.polygon(scaled(hexagon(cx, cy, r)), fill=OUTLINE)
    d.polygon(scaled(hexagon(cx, cy, r - OW)), fill=(168, 168, 168, 255))  # shade (tinted darker)
    d.polygon(scaled(hexagon(cx, cy - 2 * S, r - OW - 1 * S)), fill=(255, 255, 255, 255))  # face
    d.polygon(scaled(hexagon(cx, cy - 2 * S, r - OW - 6 * S)), fill=(232, 232, 232, 255))  # inner plate
    return down(img, w, h), (w, h)


GOLD_LIGHT = (255, 224, 110, 255)
GOLD = (245, 178, 40, 255)
GOLD_DARK = (178, 112, 18, 255)


def pointy(cx, cy, r):
    return [(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a))) for a in range(30, 390, 60)]


def avatar_frame():
    r = 75 * S  # pointy-top hexagon, 1x 130 wide, 150 tall
    lip = 4 * S
    w = int(math.sqrt(3) * r + 4 * S)
    h = int(2 * r + lip + 4 * S)
    cx, cy = w / 2, (h - lip) / 2
    img = canvas(w, h)
    d = ImageDraw.Draw(img)
    d.polygon(scaled(pointy(cx, cy + lip, r)), fill=OUTLINE)
    d.polygon(scaled(pointy(cx, cy, r)), fill=OUTLINE)
    d.polygon(scaled(pointy(cx, cy, r - OW)), fill=GOLD_DARK)  # bottom shade
    d.polygon(scaled(pointy(cx, cy - 2 * S, r - OW - 1.5 * S)), fill=GOLD_LIGHT)  # top highlight
    d.polygon(scaled(pointy(cx, cy + 0.5 * S, r - OW - 3.5 * S)), fill=GOLD)  # face
    r_in = r - 19 * S
    d.polygon(scaled(pointy(cx, cy, r_in + 3 * S)), fill=OUTLINE)
    d.polygon(scaled(pointy(cx, cy, r_in)), fill=WELL)
    return down(img, w, h), (w, h)


def triangle(right):
    n = 256
    img = canvas(n, n)
    d = ImageDraw.Draw(img)
    pts = [(0, 0), (n, 0), (n, n)] if right else [(0, 0), (n, 0), (0, n)]
    d.polygon(scaled(pts), fill=(255, 255, 255, 255))
    return down(img, n, n)


def main():
    os.makedirs(OUT, exist_ok=True)
    c, cs = chart()
    c.save(os.path.join(OUT, "HexChart.png"))
    b, bs = badge()
    b.save(os.path.join(OUT, "HexBadge.png"))
    triangle(False).save(os.path.join(OUT, "TriL.png"))
    triangle(True).save(os.path.join(OUT, "TriR.png"))
    a, size = avatar_frame()
    a.save(os.path.join(OUT, "AvatarFrame.png"))
    print("AvatarFrame", size)
    print("HexChart", cs, "HexBadge", bs, file=sys.stdout)


if __name__ == "__main__":
    main()
