# The cars' palette images (2026-12-10): 256 x 256, a 4 x 4 grid of flat 64 px cells in build_cars.PALETTE's order. Every
# car's body and wheel faces sit in one cell each, so a paint is just another image: the six garage paints (shared by
# every car; Paint2 = Paint) and each car's factory look (police: black body, white doors). Writes Art/Cars/Palettes/*.png.
# usage: uv run --no-project --with pillow python palettes.py
import os
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "Palettes")
CELLS = ["Paint", "Paint2", "Trim", "Chrome", "Grille", "HeadLight", "TailLight", "Indicator",
         "Interior", "Seat", "Tyre", "Rim", "Plate", "LightRed", "LightBlue", "Accent"]
BASE = {"Trim": (34, 35, 40), "Chrome": (205, 210, 216), "Grille": (20, 20, 24), "HeadLight": (250, 244, 214),
        "TailLight": (200, 28, 34), "Indicator": (255, 150, 32), "Interior": (46, 44, 44), "Seat": (82, 62, 50),
        "Tyre": (28, 28, 30), "Rim": (186, 190, 196), "Plate": (232, 232, 222), "LightRed": (255, 40, 40),
        "LightBlue": (40, 90, 255), "Accent": (255, 196, 40)}
PAINTS = {  # the garage's (Vehicles.Catalog.PAINTS, Factory aside)
    "Red": (196, 30, 36), "Black": (26, 26, 30), "White": (232, 232, 236), "Lime": (150, 214, 40),
    "Gold": (212, 162, 46), "Navy": (30, 46, 96),
}
FACTORY = {  # each car's own look: (Paint, Paint2)
    "Sedan": ((40, 82, 160), None), "Hatchback": ((28, 146, 150), None), "SUV": ((150, 156, 162), None),
    "Pickup": ((132, 26, 26), None), "Coupe": ((236, 118, 22), None), "Muscle": ((22, 92, 54), None),
    "Supercar": ((210, 22, 32), None), "Van": ((228, 228, 230), None), "Taxi": ((250, 196, 20), None),
    "BoxTruck": ((236, 236, 238), (236, 236, 238)), "Police": ((22, 22, 26), (236, 236, 240)),
    "SWAT": ((26, 32, 46), None),
    # the blueprint folder's new ones (2026-12-10)
    "Ambulance": ((236, 236, 238), None), "Limo": ((20, 20, 23), None), "Offroad": ((97, 107, 61), None),
    "TowTruck": ((217, 77, 20), None), "Armored": ((140, 145, 140), None), "PoliceUnmarked": ((56, 61, 69), None),
    "Luxury": ((115, 18, 33), None),  # deep wine red (the design review's luxury sedan, 2026-12-11)
}


def write(name, paint, paint2=None):
    img = Image.new("RGB", (256, 256))
    d = ImageDraw.Draw(img)
    colours = dict(BASE, Paint=paint, Paint2=paint2 or paint)
    for i, cell in enumerate(CELLS):
        x, y = (i % 4) * 64, (i // 4) * 64
        d.rectangle((x, y, x + 63, y + 63), fill=colours[cell])
    img.save(os.path.join(OUT, name + ".png"))


os.makedirs(OUT, exist_ok=True)
for n, c in PAINTS.items():
    write("Paint_" + n, c)
for n, (c, c2) in FACTORY.items():
    write("Factory_" + n, c, c2)
print(len(os.listdir(OUT)), "palettes")
