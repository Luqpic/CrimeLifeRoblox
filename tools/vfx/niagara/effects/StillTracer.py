# Still: the tracer (tintable white, hot core): a horizontal tapered streak; a Beam stretches it along its length.
from fxlib import WHITE3, shape

FRAMES = 1
WIDTH = 100.0
SEED = 213
CELL = 128


def draw(f, t, rng):
    return [shape("streak", (0, 0, -10), 98, WHITE3, (0.3, 0, 0, 0), noise=0.0, th=(0.5, 0.15), rot=0)]
