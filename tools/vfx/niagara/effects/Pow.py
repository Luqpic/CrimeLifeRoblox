# M5 / F6 / V5 / C13: a blunt hit (tintable white): a round lumpy "pow" disc with a dented ring and impact lines.
from fxlib import WHITE3, INK, blob, shape, glow, life, ease_out, polar

FRAMES = 16
WIDTH = 100.0
SEED = 41


def draw(f, t, rng):
    out = []
    if f <= 1:
        out.append(glow((0, 0, -50), 90 if f == 0 else 60, (1, 1, 1), 1.0 if f == 0 else 0.4, 2.0))
    a = life(t, 0, 7 / 15)
    if a is not None:
        s = 60 * (1 + 0.25 * ease_out(a))
        out.append(shape("disc", (0, 0, -18), s * 1.08, (INK, INK, INK), (0.3, 0, 0, 0), erode=a, seed=3.0, noise=0.06))
        out.append(shape("disc", (0, 0, -20), s, WHITE3, (0.3, 0, 0, 0), erode=a * 1.1, seed=3.0, noise=0.05, th=(0.5, 0.15)))
    b = life(t, 1 / 15, 9 / 15)
    if b is not None:
        out.append(shape("ring", (0, 0, -24), 98, WHITE3, (0.35 + 0.6 * ease_out(b, 2), 0.09 * (1 - b) + 0.01, 0.9, 0),
                         erode=b * 0.7, seed=4.0, noise=0.05))
    c = life(t, 1 / 15, 7 / 15)
    if c is not None:
        r0 = 0.32 + 0.45 * ease_out(c)
        out.append(shape("lines", (0, 0, -26), 98, WHITE3, (8, r0, min(0.98, r0 + 0.35), 0.07 * (1 - c) + 0.012),
                         seed=8.0, noise=0.02))
    return out
