# Looping gas cloud (tintable grey): lumpy puffs churning in place, holes opening and closing (Joker's gas, smoke
# screens). Every puff wraps at t = 1 for a seamless loop.
from fxlib import SMOKE3, blob, periodic, polar

FRAMES = 16
WIDTH = 100.0
SEED = 181
LOOP = True


def draw(f, t, rng):
    out = []
    for i in range(9):
        ang = rng.uniform(0, 360)
        a = periodic(t, rng.uniform(0, 1))
        y, z = polar(rng.uniform(5, 26), ang + 40 * a)
        import math
        s = 30 + 12 * math.sin(a * 6.2832)
        er = 0.5 + 0.35 * math.sin(a * 6.2832 + i)
        out.append(blob((y, z, -i), s, SMOKE3, erode=max(0, er - 0.4), seed=i * 2.7, lump=0.25))
    return out
