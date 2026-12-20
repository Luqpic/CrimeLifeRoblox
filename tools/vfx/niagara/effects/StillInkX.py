# Still: a brush-ink X (baked red and ink), the kill mark.
from fxlib import INK, srgb, shape

FRAMES = 1
WIDTH = 100.0
SEED = 208
CELL = 256


def draw(f, t, rng):
    red = (srgb("#ff4a4a"), srgb("#d1141e"), srgb("#5c0509"))
    return [shape("streak", (0, 0, -2), 100, (INK, INK, INK), (0.2, 0, 0, 0), noise=0.08, rot=45),
            shape("streak", (0, 0, -3), 100, (INK, INK, INK), (0.2, 0, 0, 0), noise=0.08, rot=-45),
            shape("streak", (0, 0, -4), 92, red, (0.14, 0, 0, 0), noise=0.06, rot=45),
            shape("streak", (0, 0, -5), 92, red, (0.14, 0, 0, 0), noise=0.06, rot=-45)]
