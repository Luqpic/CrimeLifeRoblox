# Still: a hot streak (tintable white) for sparks, tracers and speed lines (VelocityParallel, long axis = up).
from fxlib import WHITE3, shape

FRAMES = 1
WIDTH = 100.0
SEED = 201
CELL = 128


def draw(f, t, rng):
    return [shape("streak", (0, 0, -10), 98, WHITE3, (0.16, 0, 0, 0), noise=0.0, th=(0.45, 0.12), rot=90)]
