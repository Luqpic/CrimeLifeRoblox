# Block shield (tintable white): a hexagon flash that cracks and breaks apart.
from fxlib import WHITE3, shape, glow, life, ease_out

FRAMES = 16
WIDTH = 100.0
SEED = 161


def draw(f, t, rng):
    out = []
    a = life(t, 0, 1.0)
    out.append(shape("hex", (0, 0, -10), 96, WHITE3, (0.75 + 0.15 * ease_out(a), 0.08 * (1 - a) + 0.015, 0, 0),
                     erode=max(0, a - 0.25) * 1.4, seed=1.0, noise=0.03, holes=6.0))
    out.append(shape("hex", (0, 0, -12), 96, WHITE3, (0.45 + 0.2 * ease_out(a), 0.04 * (1 - a) + 0.01, 0, 0),
                     erode=max(0, a - 0.15) * 1.6, seed=2.0, noise=0.03, holes=6.0))
    if f <= 1:
        out.append(glow((0, 0, -30), 80, (0.8, 0.9, 1), 0.7, 2.0))
    return out
