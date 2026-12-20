# G3: shotgun muzzle flash, 7 wide petals and more smoke (baked fire colour), seen down the barrel or from anywhere: a hot core, petals all round
# (one or two long), a puff of smoke. FacingCamera in Roblox at a random rotation, so shots never repeat.
from fxlib import FIRE, SMOKE3, blob, cone, glow, life, ease_out, fire_tones, polar

FRAMES = 16
WIDTH = 100.0
SEED = 23
PETALS = 7
LONG = 1.05
FAT = 1.5
SMOKE = 5


def draw(f, t, rng):
    out = []
    if f <= 1:
        out.append(glow((0, 0, -60), (90 if f == 0 else 60) * LONG, (1, 0.9, 0.6), 1.3 if f == 0 else 0.5, 1.8))
    a = life(t, 0, 7 / 15)
    lens = [rng.uniform(0.55, 1.0) for _ in range(PETALS)]
    lens[0] = 1.0
    offs = [rng.uniform(-14, 14) for _ in range(PETALS)]
    if a is not None:
        k = 1.0 - ease_out(a, 2)
        for i in range(PETALS):
            ang = 360.0 * i / PETALS + offs[i] + 20
            L = 44 * LONG * lens[i] * (0.55 + 0.45 * k)
            y, z = polar(L * 0.5 + 4, ang)
            out.append(cone((y, z, -10 - i), L, (16 * k + 4) * FAT, fire_tones(a * 0.75), rot=ang - 90,
                            erode=max(0, a - 0.35) * 2, seed=3.0 + i))
        out.append(blob((0, 0, -22), (30 * k + 4) * FAT, fire_tones(a * 0.5), erode=max(0, a - 0.5) * 2, seed=9.0, lump=0.15))
    for i in range(SMOKE):
        b = life(t, (3 + i) / 15, 11 / 15)
        if b is None:
            continue
        y, z = polar(10 + 18 * ease_out(b), 90 + rng.uniform(-60, 60))
        out.append(blob((y, z + 8 * b, 5 + i), 12 + 16 * ease_out(b), SMOKE3, erode=b * 1.1, seed=20 + i, lump=0.2))
    return out
