# Roll swirl (tintable white): a wind spiral curling round the rolling body: crescents chasing round the centre while it
# grows, then torn apart, with a low dust skirt. Facing the camera; Roblox spins it.
import math
from fxlib import WHITE3, DUST3, shape, blob, life, ease_out

FRAMES = 16
WIDTH = 100.0
SEED = 402


def draw(f, t, rng):
    out = []
    a = life(t, 0, 1.0)
    g = ease_out(a, 2)
    for k in range(3):
        rot = 120 * k + 260 * g
        size = 44 + 44 * g - 8 * k
        out.append(shape("crescent", (0, 0, -10 - k), size, WHITE3, (0.95, 0.1 + 0.02 * k, 1, 0), erode=max(0, a - 0.35) * 1.6,
                         seed=3 + k, noise=0.04, th=(0.5, 0.2), rot=rot))
    for i in range(6):
        side = -1 if i % 2 == 0 else 1
        b = life(t, rng.uniform(0, 0.15), rng.uniform(0.6, 0.8))
        if b is None:
            continue
        out.append(blob((side * (8 + 34 * ease_out(b, 3)), -34 + 6 * b, 4 + i), 14 + 12 * ease_out(b), DUST3,
                        erode=max(0, b - 0.35) * 1.6, seed=20 + i, lump=0.2, stretch=(1.3, 0.8, 1)))
    return out
