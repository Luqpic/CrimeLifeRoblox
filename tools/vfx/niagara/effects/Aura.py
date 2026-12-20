# A looping toon aura (tintable white): a body-high wall of lumpy flame tongues rising and tearing apart. The edge
# is noise, never spikes (the video's aura lesson); each tongue wraps at t = 1 so the loop never jumps.
from fxlib import WHITE3, blob, periodic

FRAMES = 16
WIDTH = 100.0
SEED = 101
LOOP = True


def draw(f, t, rng):
    out = []
    for i in range(16):
        x = rng.uniform(-28, 28)
        a = periodic(t * 2.0, rng.uniform(0, 1))
        h = 1.0 - abs(x) / 40
        base = 18 + 14 * h
        out.append(blob((x + 4 * a * (1 if x > 0 else -1), -42 + 70 * a * (0.6 + 0.4 * h), -i), base * (1 - 0.55 * a),
                        WHITE3, erode=max(0, a - 0.45) * 1.8, seed=i * 2.3, lump=0.35, stretch=(0.75, 1.9, 0.75),
                        rot=-x * 0.35))
    return out
