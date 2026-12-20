# Heal cross (tintable white): a plus pops up and rises, with a thin ring.
from fxlib import WHITE3, shape, life, ease_out

FRAMES = 16
WIDTH = 100.0
SEED = 151


def draw(f, t, rng):
    out = []
    a = life(t, 0, 1.0)
    k = ease_out(min(1, a * 4), 3)
    out.append(shape("cross", (0, -10 + 30 * a, -10), 60 * k + 1, WHITE3, (0.3, 0, 0, 0), erode=max(0, a - 0.55) * 2,
                     seed=1.0, noise=0.02, th=(0.55, 0.2)))
    out.append(shape("ring", (0, -10 + 30 * a, -12), 98, WHITE3, (0.3 + 0.6 * ease_out(a), 0.05 * (1 - a) + 0.01, 0.3, 0),
                     erode=a * 0.9, seed=2.0, noise=0.02))
    return out
