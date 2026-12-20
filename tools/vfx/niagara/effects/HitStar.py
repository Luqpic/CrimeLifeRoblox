# G7 / M-hits base: the anime impact star (tintable white). Full light on frame 0, then it breaks apart.
# Layers: flash glow, spiky star (8 spikes) with an ink twin behind, radial speed lines, a thin ring, specks.
import math
from fxlib import WHITE3, INK, blob, shape, glow, life, ease_out, polar

FRAMES = 16
WIDTH = 100.0
SEED = 7


def draw(f, t, rng):
    out = []
    # flash: frames 0-1, the biggest thing on screen
    if f <= 1:
        out.append(glow((0, 0, -40), 95 if f == 0 else 70, (1, 1, 1), 1.2 if f == 0 else 0.6, 2.2))
    # star: born frame 0, holds 2 frames, then shrinks a little while holes eat it (to frame 8)
    a = life(t, 0.0, 8 / 15)
    if a is not None:
        size = 92 * (1.0 - 0.3 * ease_out(a, 2))
        erode = max(0.0, (a - 0.25) / 0.75)
        out.append(shape("star", (0, 0, -20), size * 1.12, (INK, INK, INK), (7, 0.4, 0.32, 0.55), erode=erode * 0.9,
                         seed=3.0, noise=0.12, rot=8))
        out.append(shape("star", (0, 0, -22), size, WHITE3, (7, 0.4, 0.3, 0.5), erode=erode, seed=3.0, noise=0.12,
                         th=(0.62, 0.3), rot=8))
    # radial speed lines: frames 1-7, flying outward
    b = life(t, 1 / 15, 6 / 15)
    if b is not None:
        r0 = 0.15 + 0.5 * ease_out(b)
        out.append(shape("lines", (0, 0, -24), 98, WHITE3, (11, r0, min(0.98, r0 + 0.45 * (1 - b)), 0.08 * (1 - b) + 0.015),
                         seed=9.0, noise=0.02, th=(0.3, 0.1)))
    # ring: frames 2-11
    c = life(t, 2 / 15, 9 / 15)
    if c is not None:
        rad = 0.35 + 0.6 * ease_out(c, 2)
        out.append(shape("ring", (0, 0, -26), 98, WHITE3, (rad, 0.07 * (1 - c) + 0.01, 0.6, 0), erode=c * 0.8, seed=5.0,
                         noise=0.03, th=(0.5, 0.2)))
    # specks: 9 small blobs thrown out with drag, frames 1-13
    for i in range(9):
        ang = rng.uniform(0, 360)
        spd = rng.uniform(0.6, 1.0)
        sz = rng.uniform(3.0, 6.0)
        d = life(t, 1 / 15, rng.uniform(9, 12) / 15)
        if d is None:
            continue
        r = 48 * spd * ease_out(d, 3)
        y, z = polar(r, ang)
        out.append(blob((y, z - 6 * d * d, -30 - i), sz * (1 - d * 0.7), WHITE3, erode=d * 0.6, seed=i * 1.7, rim=True))
    return out
