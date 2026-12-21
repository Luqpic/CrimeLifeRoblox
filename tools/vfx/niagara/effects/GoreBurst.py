# Gore: a big purple burst (decapitation, a body blown apart): a radial splash of purple tongues with an ink backing,
# droplets thrown out with gravity, a thin ring. Bigger and wetter than HitBlood.
import math
from fxlib import PURPLE3, INK, blob, cone, shape, glow, life, ease_out, polar

FRAMES = 16
WIDTH = 100.0
SEED = 302


def draw(f, t, rng):
    out = []
    if f <= 1:
        out.append(glow((0, 0, -60), 90 if f == 0 else 60, (1, 0.85, 1), 1.0 if f == 0 else 0.4, 2.0))
    a = life(t, 0, 9 / 15)
    if a is not None:
        s = 58 + 30 * ease_out(a)
        out.append(shape("star", (0, 0, -16), s * 1.12, (INK, INK, INK), (9, 0.5, 0.3, 0.5), erode=a * 0.95, seed=3.0,
                         noise=0.16))
        out.append(shape("star", (0, 0, -18), s, PURPLE3, (9, 0.5, 0.28, 0.45), erode=a, seed=3.0, noise=0.14,
                         th=(0.62, 0.3)))
    for i in range(9):
        ang = rng.uniform(0, 360)
        a = life(t, rng.uniform(0, 2) / 15, rng.uniform(8, 11) / 15)
        if a is None:
            continue
        r = 18 + 26 * ease_out(a, 2)
        y, z = polar(r, ang)
        out.append(cone((y, z, -20 - i), 34 * (1 - 0.5 * a), 12 * (1 - 0.5 * a), PURPLE3, rot=ang - 90,
                        erode=max(0, a - 0.45) * 2, seed=20 + i))
    for i in range(14):
        ang = rng.uniform(0, 360)
        a = life(t, rng.uniform(1, 3) / 15, rng.uniform(10, 13) / 15)
        if a is None:
            continue
        y, z = polar(48 * rng.uniform(0.6, 1.0) * ease_out(a, 3), ang)
        out.append(blob((y, z - 22 * a * a, -30 - i), rng.uniform(5, 9) * (1 - 0.5 * a), PURPLE3,
                        erode=max(0, a - 0.55) * 2, seed=40 + i, stretch=(1, 1.4, 1), rot=ang - 90))
    b = life(t, 1 / 15, 9 / 15)
    if b is not None:
        out.append(shape("ring", (0, 0, -40), 98, ((1, 0.9, 1), PURPLE3[0], PURPLE3[1]),
                         (0.3 + 0.64 * ease_out(b, 2), 0.06 * (1 - b) + 0.01, 0.6, 0), erode=b * 0.7, seed=6.0, noise=0.04))
    return out
