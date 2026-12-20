# Lightning crackle (tintable white): jagged bolts as chains of thin streaks, new shape every 2 frames
# (flash, not bounce). Stun ticks, Epic crate, Heisenberg, camera jam.
from fxlib import WHITE3, shape, glow, polar
import math

FRAMES = 16
WIDTH = 100.0
SEED = 121


def bolt(out, rng, start, ang, segs, seg_len, width, depth):
    y, z = start
    for k in range(segs):
        a = ang + rng.uniform(-45, 45)
        dy, dz = polar(seg_len, a)
        cy, cz = y + dy / 2, z + dz / 2
        out.append(shape("streak", (cy, cz, depth - k * 0.1), seg_len * 1.7, WHITE3, (width, 0, 0, 0), noise=0.0,
                         th=(0.4, 0.1), rot=a, stretch=(1, 0.35)))
        y, z = y + dy, z + dz


def draw(f, t, rng):
    out = []
    import random
    r2 = random.Random(SEED * 100 + f // 2)  # a new shape every 2 frames
    n = 3 if f < 12 else 1
    for i in range(n):
        bolt(out, r2, (r2.uniform(-10, 10), r2.uniform(-10, 10)), r2.uniform(0, 360), 7, r2.uniform(9, 13), 0.5, -10 - i)
    if f % 4 == 0:
        out.append(glow((0, 0, -30), 80, (0.8, 0.9, 1), 0.5, 2.5))
    return out
