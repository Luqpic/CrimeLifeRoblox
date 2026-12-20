# A looping toon flame (baked fire colour) for molotov ground fire and burning cars: lumpy tongues that rise,
# cool from yellow to red and tear apart; every tongue wraps at t = 1 (the loop rule).
from fxlib import blob, fire_tones, periodic

FRAMES = 16
WIDTH = 100.0
SEED = 91
LOOP = True


def draw(f, t, rng):
    out = []
    for i in range(14):
        x = rng.uniform(-28, 28)
        a = periodic(t * 2.0, rng.uniform(0, 1))
        h = 1.0 - abs(x) / 40
        out.append(blob((x, -40 + 62 * a * (0.5 + 0.5 * h), -i), (22 + 12 * h) * (1 - 0.6 * a), fire_tones(a * 0.9),
                        erode=max(0, a - 0.5) * 2, seed=i * 3.1, lump=0.35, stretch=(0.8, 1.7, 0.8), rot=-x * 0.3))
    for i in range(4):
        x = rng.uniform(-20, 20)
        a = periodic(t * 2.0, rng.uniform(0, 1))
        out.append(blob((x, -36, -20 - i), 28, fire_tones(0.1 + 0.15 * a), seed=40 + i, lump=0.25, stretch=(1.3, 0.8, 1)))
    return out
