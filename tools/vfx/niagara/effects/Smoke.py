# Cel smoke puff (tintable grey): billows out, lumpy rim, holes eat it apart. Smoke grenades, dust, car smoke.
from fxlib import SMOKE3, blob, life, ease_out, polar

FRAMES = 16
WIDTH = 100.0
SEED = 71


def draw(f, t, rng):
    out = []
    for i in range(6):
        ang = rng.uniform(0, 360)
        a = life(t, rng.uniform(0, 0.12), rng.uniform(0.8, 0.88))
        if a is None:
            continue
        y, z = polar(20 * ease_out(a, 2), ang)
        out.append(blob((y, z + 8 * a, -i), 34 + 22 * ease_out(a), SMOKE3, erode=max(0, a - 0.3) * 1.45, seed=i * 2.1,
                        lump=0.22))
    return out
