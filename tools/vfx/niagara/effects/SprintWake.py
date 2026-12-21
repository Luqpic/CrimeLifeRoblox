# Sprint wake (tintable white): wind lines streaming back from a runner. Drawn with the runner at the BOTTOM and the
# wake opening toward the TOP (Roblox plays it VelocityParallel at Rotation -90 on particles thrown backwards, so the
# image's top trails behind). Tapered streaks and two curling arcs shoot up and tear apart; a puff of dust at the root.
from fxlib import WHITE3, shape, blob, life, ease_out, DUST3

FRAMES = 16
WIDTH = 100.0
SEED = 401


def draw(f, t, rng):
    out = []
    for i in range(7):
        x = rng.uniform(-30, 30)
        born = rng.uniform(0, 0.25)
        a = life(t, born, rng.uniform(0.55, 0.7))
        if a is None:
            continue
        k = ease_out(a, 2)
        length = 30 + 40 * k
        y = -40 + 30 * k + length / 2
        out.append(shape("streak", (x * (1 + 0.4 * k), y, -i), length, WHITE3, (0.18 * (1 - 0.6 * a) + 0.04, 0, 0, 0),
                         erode=max(0, a - 0.45) * 1.8, seed=i * 1.3, noise=0.03, th=(0.45, 0.15), rot=90 + x * 0.25,
                         stretch=(1, 0.35)))
    for k2, side in enumerate((-1, 1)):
        a = life(t, 0.05 + 0.08 * k2, 0.6)
        if a is None:
            continue
        g = ease_out(a, 2)
        out.append(shape("crescent", (side * (14 + 14 * g), -24 + 44 * g, -10 - k2), 50 + 30 * g, WHITE3, (0.97, 0.07, 1, 0),
                         erode=max(0, a - 0.4) * 1.7, seed=5 + k2, noise=0.02, th=(0.45, 0.15), rot=90 + side * 55))
    a = life(t, 0, 0.7)
    if a is not None:
        out.append(blob((0, -40 + 6 * a, 4), 18 + 14 * ease_out(a), DUST3, erode=max(0, a - 0.35) * 1.6, seed=9.0, lump=0.2,
                        stretch=(1.3, 0.8, 1)))
    return out
