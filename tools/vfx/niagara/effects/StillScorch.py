# Still decal: a scorch mark (near black, lumpy, with holes), for explosions.
from fxlib import INK, srgb, shape

FRAMES = 1
WIDTH = 100.0
SEED = 207
CELL = 256


def draw(f, t, rng):
    soot = (srgb("#2a2420"), srgb("#1a1614"), INK)
    return [shape("disc", (0, 0, 0), 96, soot, (0.35, 0, 0, 0), erode=0.25, seed=2.0, noise=0.12, holes=5.0)]
