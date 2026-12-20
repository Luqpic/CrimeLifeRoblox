# Shock ring (tintable white): grows on an ease-out, thins and breaks up. Used flat (VelocityPerpendicular).
from fxlib import WHITE3, shape, life, ease_out

FRAMES = 16
WIDTH = 100.0
SEED = 61


def draw(f, t, rng):
    a = life(t, 0, 1.0)
    rad = 0.12 + 0.84 * ease_out(a, 2.5)
    w = 0.1 * (1 - a) + 0.01
    return [shape("ring", (0, 0, -20), 98, WHITE3, (rad, w, 0.8, 0), erode=max(0, a - 0.3) * 1.2, seed=3.0, noise=0.04,
                  th=(0.55, 0.2))]
