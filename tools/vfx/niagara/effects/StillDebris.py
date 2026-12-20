# Still: a debris chunk (tintable grey), a squat lumpy rock with flat cel tones.
from fxlib import SMOKE3, blob

FRAMES = 1
WIDTH = 100.0
SEED = 203
CELL = 128


def draw(f, t, rng):
    return [blob((0, 0, 0), 70, SMOKE3, seed=5.0, lump=0.35, stretch=(1.2, 0.8, 1), rot=20)]
