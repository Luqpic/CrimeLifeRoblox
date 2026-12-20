# Still: a toon speck / ember dot (tintable white), a small lit ball with an ink rim.
from fxlib import WHITE3, blob

FRAMES = 1
WIDTH = 100.0
SEED = 202
CELL = 128


def draw(f, t, rng):
    return [blob((0, 0, 0), 80, WHITE3, seed=2.0, lump=0.08)]
