# Charge / anticipation (tintable white): lines and specks pulled in to the centre, a spiky ring shrinking twice.
from fxlib import WHITE3, shape, blob, life, ease_in, polar

FRAMES = 16
WIDTH = 100.0
SEED = 171


def draw(f, t, rng):
    out = []
    for k in range(2):
        a = life(t, k * 0.45, 0.45)
        if a is not None:
            out.append(shape("ring", (0, 0, -10 - k), 98, WHITE3, (0.95 - 0.85 * ease_in(a, 2), 0.05, 0.9, 0), seed=k,
                             noise=0.05))
    for i in range(10):
        ang = rng.uniform(0, 360)
        a = life(t, rng.uniform(0, 0.5), 0.45)
        if a is None:
            continue
        r = 48 * (1 - ease_in(a, 2))
        y, z = polar(r, ang)
        out.append(shape("streak", (y, z, -20 - i), 26, WHITE3, (0.35, 0, 0, 0), noise=0.0, rot=ang, stretch=(1, 0.4)))
    return out
