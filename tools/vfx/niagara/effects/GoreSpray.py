# Gore: a directional purple spray (the game's purple blood, Gore rule) flung UP the frame (Roblox: VelocityParallel at
# Rotation -90, the top leads): a hot core, ribbons and droplets stretched along their flight, an ink edge.
from fxlib import PURPLE3, INK, blob, shape, glow, life, ease_out, polar, turn

FRAMES = 16
WIDTH = 100.0
SEED = 301


def draw(f, t, rng):
    out = []
    if f == 0:
        out.append(glow((-30, 0, -50), 50, (1, 0.8, 1), 0.7, 2.4))
    a = life(t, 0, 7 / 15)
    if a is not None:
        out.append(shape("star", (-30, 0, -18), 40 * (1 - 0.5 * a), (INK, INK, INK), (6, 0.5, 0.35, 0.5), erode=a, seed=2.0,
                         noise=0.15))
        out.append(shape("star", (-30, 0, -20), 36 * (1 - 0.5 * a), PURPLE3, (6, 0.5, 0.33, 0.45), erode=a * 1.1, seed=2.0,
                         noise=0.14, th=(0.6, 0.3)))
    for i in range(16):
        ang = rng.uniform(-28, 28)
        spd = rng.uniform(0.5, 1.0)
        a = life(t, rng.uniform(0, 3) / 15, rng.uniform(9, 13) / 15)
        if a is None:
            continue
        r = 75 * spd * ease_out(a, 2.5)
        y, z = polar(r, ang)
        y -= 30
        z -= 26 * a * a
        sz = rng.uniform(5, 10) * (1 - 0.55 * a)
        out.append(blob((y, z, -28 - i), sz, PURPLE3, erode=max(0, a - 0.55) * 2, seed=10 + i,
                        stretch=(1.0, 1.0 + 2.2 * (1 - a), 1.0), rot=ang - 90 - 20 * a, lump=0.15))
    return turn(out, 90)
