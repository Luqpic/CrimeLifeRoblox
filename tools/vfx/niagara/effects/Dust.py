# Ground dust wave (baked dust colour): a low skirt of puffs pushed sideways from the centre. Landings, slams, skids.
from fxlib import DUST3, blob, life, ease_out

FRAMES = 16
WIDTH = 100.0
SEED = 81


def draw(f, t, rng):
    out = []
    for i in range(10):
        side = -1 if i % 2 == 0 else 1
        a = life(t, rng.uniform(0, 0.1), rng.uniform(0.75, 0.9))
        if a is None:
            continue
        x = side * (6 + 40 * rng.uniform(0.5, 1.0) * ease_out(a, 3))
        out.append(blob((x, -30 + 10 * a + rng.uniform(-3, 3), -i), 18 + 16 * ease_out(a), DUST3,
                        erode=max(0, a - 0.35) * 1.5, seed=i * 1.9, lump=0.2, stretch=(1.3, 0.8, 1)))
    return out
