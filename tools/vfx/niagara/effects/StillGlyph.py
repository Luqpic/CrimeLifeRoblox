# Still: a speech-mark burst (tintable white): a spiky comic balloon, for "HA" / "$" / "BUSTED" pops (the text rides
# a BillboardGui; this is the backing).
from fxlib import WHITE3, INK, shape

FRAMES = 1
WIDTH = 100.0
SEED = 211
CELL = 256


def draw(f, t, rng):
    return [shape("star", (0, 0, 0), 98, (INK, INK, INK), (14, 0.2, 0.75, 0.5), seed=2.0, noise=0.03),
            shape("star", (0, 0, -1), 92, WHITE3, (14, 0.2, 0.72, 0.5), seed=2.0, noise=0.03, th=(0.3, 0.1))]
