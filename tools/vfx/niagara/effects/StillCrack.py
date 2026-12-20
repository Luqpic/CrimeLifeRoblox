# Still decal: a ground crack (black ink lines from a centre), for slams, heavy hits, hard landings.
from fxlib import INK, shape

FRAMES = 1
WIDTH = 100.0
SEED = 206
CELL = 256


def draw(f, t, rng):
    return [shape("lines", (0, 0, 0), 98, (INK, INK, INK), (9, 0.05, 0.95, 0.04), seed=4.0, noise=0.08),
            shape("disc", (0, 0, -1), 22, (INK, INK, INK), (0.4, 0, 0, 0), seed=5.0, noise=0.05)]
