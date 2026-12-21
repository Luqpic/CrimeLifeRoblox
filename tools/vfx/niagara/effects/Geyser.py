# A water geyser (baked water colours): a looping column of lumpy toon water bursting up from the bottom of the frame,
# crowned with spray, white foam at the root. Every blob wraps at t = 1 (the loop rule). Fire hydrants.
from fxlib import srgb, blob, periodic

FRAMES = 16
WIDTH = 100.0
SEED = 502
LOOP = True
WATER = (srgb("#e8fbff"), srgb("#5fc8ff"), srgb("#1f5fa8"))
FOAM = (srgb("#ffffff"), srgb("#cdeeff"), srgb("#7fb6d9"))


def draw(f, t, rng):
    out = []
    for i in range(16):
        x = rng.uniform(-9, 9)
        a = periodic(t * 2.0, rng.uniform(0, 1))
        h = -46 + 96 * a
        spread = 1 + 2.2 * max(0, a - 0.6)
        out.append(blob((x * spread, h, -i), (15 + 6 * rng.random()) * (1 + 0.5 * a), WATER, erode=max(0, a - 0.62) * 2.4,
                        seed=i * 2.1, lump=0.3, stretch=(0.8, 1.6, 0.8)))
    for i in range(6):
        x = rng.uniform(-16, 16)
        a = periodic(t * 2.0, rng.uniform(0, 1))
        out.append(blob((x, -44 + 4 * a, -20 - i), 18 + 6 * a, FOAM, erode=max(0, a - 0.5) * 1.6, seed=40 + i, lump=0.25,
                        stretch=(1.4, 0.7, 1)))
    return out
