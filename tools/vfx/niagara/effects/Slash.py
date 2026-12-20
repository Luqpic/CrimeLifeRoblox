# M1 / M3 / M4 / C7 / F11: a crescent slash (tintable white): a fixed crescent that sweeps in over three frames
# (growing and turning), its ink twin a step behind, a thin wind arc; then holes eat it apart.
from fxlib import WHITE3, INK, shape, glow, life, ease_out

FRAMES = 16
WIDTH = 100.0
SEED = 51


def draw(f, t, rng):
    out = []
    a = life(t, 0, 10 / 15)
    if a is not None:
        sweep = ease_out(min(1.0, a * 4.0), 2)  # frames 0-3
        size = 60 + 36 * sweep
        rot = -80 + 60 * sweep
        er = max(0, a - 0.35) * 1.5
        if f > 0:
            out.append(shape("crescent", (0, 0, -18), size * 1.05, (INK, INK, INK), (0.74, 0.3, 0, 0), erode=er * 0.9,
                             seed=2.0, noise=0.05, rot=rot - 4))
        out.append(shape("crescent", (0, 0, -20), size, WHITE3, (0.78, 0.3, 0, 0), erode=er, seed=2.0, noise=0.04, rot=rot,
                         th=(0.55, 0.25)))
    b = life(t, 2 / 15, 8 / 15)
    if b is not None:
        out.append(shape("crescent", (4, -3, -22), 98, WHITE3, (0.93, 0.1, 0, 0), erode=b, seed=7.0, noise=0.02, rot=-14,
                         th=(0.2, 0.1)))
    if f <= 1:
        out.append(glow((0, 0, -40), 70, (1, 1, 1), 0.5 if f == 0 else 0.25, 2.5))
    return out
