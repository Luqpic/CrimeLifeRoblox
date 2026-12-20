# Glint / sparkle (tintable white): 4-point stars popping in and out at staggered times. Pickups, heals, rewards.
from fxlib import WHITE3, shape, glow, life, ease_out, polar

FRAMES = 16
WIDTH = 100.0
SEED = 111


def draw(f, t, rng):
    out = []
    for i in range(7):
        born = rng.uniform(0, 0.45)
        a = life(t, born, rng.uniform(0.35, 0.5))
        r = rng.uniform(0, 36)
        y, z = polar(r, rng.uniform(0, 360))
        sz = rng.uniform(34, 60)
        if a is None:
            continue
        k = 1 - abs(a * 2 - 1)  # pop up and down
        out.append(shape("glint", (y, z, -i), sz * (0.3 + 0.7 * k), WHITE3, (0.45, 0, 0, 0), seed=i, noise=0.0,
                         th=(0.45, 0.15), rot=rng.uniform(-15, 15)))
    if f == 0:
        out.append(shape("glint", (0, 0, -20), 90, WHITE3, (0.4, 0, 0, 0), noise=0.0, th=(0.5, 0.2)))
    return out
