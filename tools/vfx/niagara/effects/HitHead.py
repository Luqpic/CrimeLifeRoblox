# G11: a headshot, bigger with a ring in the game's purple (Gore rule): an anime splash burst, an ink twin, droplets.
from fxlib import PURPLE3, INK, blob, shape, glow, life, ease_out, polar

FRAMES = 16
WIDTH = 100.0
SEED = 32
BIG = 1.3


def draw(f, t, rng):
    out = []
    if f == 0:
        out.append(glow((0, 0, -50), 70 * BIG, (1, 0.85, 1), 0.9, 2.2))
    a = life(t, 0, 9 / 15)
    if a is not None:
        s = (52 + 22 * ease_out(a)) * BIG
        out.append(shape("star", (0, 0, -18), s * 1.1, (INK, INK, INK), (7, 0.55, 0.3, 0.5), erode=a * 0.9, seed=2.0,
                         noise=0.16, rot=20))
        out.append(shape("star", (0, 0, -20), s, PURPLE3, (7, 0.55, 0.28, 0.45), erode=a, seed=2.0, noise=0.14, rot=20,
                         th=(0.65, 0.3)))
    for i in range(10):
        ang = rng.uniform(0, 360)
        a = life(t, rng.uniform(0, 2) / 15, rng.uniform(9, 13) / 15)
        if a is None:
            continue
        y, z = polar(46 * BIG * rng.uniform(0.5, 1.0) * ease_out(a, 3), ang)
        out.append(blob((y, z - 18 * a * a, -28 - i), (8 * rng.uniform(0.6, 1.2)) * BIG * (1 - 0.6 * a), PURPLE3,
                        erode=max(0, a - 0.5) * 2, seed=10 + i, stretch=(1, 1.35, 1), rot=ang - 90))
    if BIG > 1.0:
        a = life(t, 1 / 15, 9 / 15)
        if a is not None:
            out.append(shape("ring", (0, 0, -30), 98, ((1, 0.95, 1), PURPLE3[0], PURPLE3[1]),
                             (0.3 + 0.62 * ease_out(a, 2), 0.06 * (1 - a) + 0.01, 0.5, 0), erode=a * 0.7, seed=6.0, noise=0.03))
    return out
