# A tall looping toon fire (baked fire colour): the 2.5x molotov and car fires. Tongues reach the top of the frame;
# every tongue wraps at t = 1 (the loop rule).
from fxlib import blob, fire_tones, periodic

FRAMES = 16
WIDTH = 100.0
SEED = 304
LOOP = True


def draw(f, t, rng):
    out = []
    for i in range(18):
        x = rng.uniform(-26, 26)
        a = periodic(t * 2.0, rng.uniform(0, 1))
        h = 1.0 - abs(x) / 36
        out.append(blob((x * (1 - 0.3 * a), -44 + 92 * a * (0.55 + 0.45 * h), -i), (20 + 12 * h) * (1 - 0.6 * a),
                        fire_tones(a * 0.95), erode=max(0, a - 0.5) * 2, seed=i * 3.7, lump=0.38, stretch=(0.75, 2.0, 0.75),
                        rot=-x * 0.25))
    for i in range(5):
        x = rng.uniform(-22, 22)
        a = periodic(t * 2.0, rng.uniform(0, 1))
        out.append(blob((x, -40, -24 - i), 30, fire_tones(0.08 + 0.12 * a), seed=60 + i, lump=0.25, stretch=(1.4, 0.8, 1)))
    return out
