# Still: wind lines (tintable white): three thin swept arcs, for dashes, launches, speed.
from fxlib import WHITE3, shape

FRAMES = 1
WIDTH = 100.0
SEED = 209
CELL = 256


def draw(f, t, rng):
    return [shape("crescent", (0, 10 * k - 10, -k), 96 - 10 * k, WHITE3, (0.93, 0.06, 1, 0), noise=0.02, th=(0.3, 0.1),
                  rot=-80) for k in range(3)]
