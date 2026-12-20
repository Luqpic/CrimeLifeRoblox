# Still: a brass shell casing (baked brass), seen from the side.
from fxlib import GOLD3, blob

FRAMES = 1
WIDTH = 100.0
SEED = 205
CELL = 128


def draw(f, t, rng):
    return [blob((0, 0, 0), 30, GOLD3, seed=1.0, stretch=(1, 2.6, 1), rot=30)]
