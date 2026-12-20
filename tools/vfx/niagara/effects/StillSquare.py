# Still: a pixel square speck (tintable white) for Agent 47's vanish and the camera jam.
from fxlib import WHITE3, shape

FRAMES = 1
WIDTH = 100.0
SEED = 212
CELL = 64


def draw(f, t, rng):
    return [shape("rect", (0, 0, 0), 90, WHITE3, (0.9, 0.9, 0.08, 0), noise=0.0, th=(0.5, 0.2))]
