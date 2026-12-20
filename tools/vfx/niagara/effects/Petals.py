# Petal ring (tintable white): petals unfold outward from the centre and spin (Poison Ivy's bloom, Don's offer).
from fxlib import WHITE3, shape, life, ease_out

FRAMES = 16
WIDTH = 100.0
SEED = 141


def draw(f, t, rng):
    out = []
    a = life(t, 0, 1.0)
    for i in range(8):
        ang = i * 45 + 60 * ease_out(a)
        r = 8 + 30 * ease_out(a, 2)
        import math
        y, z = r * math.cos(math.radians(ang)), r * math.sin(math.radians(ang))
        out.append(shape("petal", (y, z, -i), 36 * (0.4 + 0.6 * ease_out(a)), WHITE3, (0.45, 0, 0, 0),
                         erode=max(0, a - 0.55) * 2, seed=i, noise=0.05, rot=ang - 90))
    return out
