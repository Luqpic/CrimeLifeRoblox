# Still: a glass / metal shard (tintable white): a thin angular sliver.
from fxlib import WHITE3, cone

FRAMES = 1
WIDTH = 100.0
SEED = 204
CELL = 128


def draw(f, t, rng):
    return [cone((0, 0, 0), 90, 26, WHITE3, rot=25, seed=1.0)]
