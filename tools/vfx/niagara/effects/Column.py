# Light column (tintable white): a pillar bursting up with a ground ring and rising specks. Level up, revive,
# recruit, spawn, crate reveals.
from fxlib import WHITE3, shape, glow, blob, life, ease_out

FRAMES = 16
WIDTH = 100.0
SEED = 131


def draw(f, t, rng):
    out = []
    a = life(t, 0, 1.0)
    w = 34 * (1 - ease_out(a, 1.5)) + 4
    h = 98 * ease_out(min(1, a * 3), 2)
    out.append(shape("rect", (0, -49 + h / 2, -10), w, WHITE3, (0.8, 0.98, 0.4, 0), erode=max(0, a - 0.5) * 1.6, seed=2.0,
                     noise=0.04, th=(0.6, 0.25), stretch=(1, max(h, 1) / w)))
    b = life(t, 0, 0.7)
    if b is not None:
        out.append(shape("ring", (0, -40, -14), 98, WHITE3, (0.2 + 0.75 * ease_out(b), 0.08 * (1 - b) + 0.01, 0.5, 0),
                         erode=b * 0.8, seed=3.0, noise=0.03, stretch=(1, 0.3)))
    for i in range(8):
        c = life(t, rng.uniform(0.05, 0.4), rng.uniform(0.45, 0.6))
        if c is None:
            continue
        out.append(shape("glint", (rng.uniform(-20, 20), -40 + 80 * ease_out(c), -20 - i), 14 * (1 - c) + 2, WHITE3,
                         (0.45, 0, 0, 0), noise=0.0))
    if f <= 1:
        out.append(glow((0, -20, -40), 90, (1, 1, 1), 0.6, 2.0))
    return out
