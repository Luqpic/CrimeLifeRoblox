# The rising smoke column after a big blast (2.5x explosions): puffs pushed up a stem into a mushroom cap, the bottom
# lit by the fire's colour, cooling to grey; holes eat the cap apart. Frame spans 100 wide, 100 tall (centre low).
from fxlib import SMOKE3, FIRE, blob, life, ease_out, mix

FRAMES = 16
WIDTH = 100.0
SEED = 303


def draw(f, t, rng):
    out = []
    for i in range(14):
        a = life(t, rng.uniform(0, 0.35), rng.uniform(0.6, 0.75))
        if a is None:
            continue
        stem = i < 8
        x = rng.uniform(-8, 8) if stem else rng.uniform(-26, 26)
        h = (-46 + 70 * ease_out(a, 1.6)) if stem else (10 + 22 * ease_out(a, 2))
        sz = (16 + 12 * a) if stem else (24 + 16 * ease_out(a))
        lit = mix(FIRE[2], SMOKE3[0], min(1, a * 2.2 + (0.4 if not stem else 0)))
        out.append(blob((x, h, -i), sz, (lit, SMOKE3[1], SMOKE3[2]), erode=max(0, a - 0.45) * 1.7, seed=i * 2.3, lump=0.25))
    return out
