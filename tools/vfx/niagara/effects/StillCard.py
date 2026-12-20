# Still: a calling card (white with a black border and a red mark) for Lupin's card bomb.
from fxlib import INK, srgb, shape

FRAMES = 1
WIDTH = 100.0
SEED = 210
CELL = 128


def draw(f, t, rng):
    paper = (srgb("#ffffff"), srgb("#f1ece2"), srgb("#c9c0b0"))
    red = (srgb("#ff4a6a"), srgb("#d1143a"), srgb("#5c0518"))
    return [shape("rect", (0, 0, 0), 66, (INK, INK, INK), (0.62, 0.95, 0.12, 0), noise=0.0),
            shape("rect", (0, 0, -1), 60, paper, (0.62, 0.95, 0.1, 0), noise=0.0, th=(0.2, 0.05)),
            shape("star", (0, 0, -2), 34, red, (5, 0.0, 0.4, 0.5), noise=0.0)]
