# Manga focus lines (tintable white): a ring of thin wedge lines pointing at the centre, a new set every frame so they
# flicker (the anime "speed lines" behind a charge). Loops; the centre stays clear. Crate charge, finisher start.
from fxlib import WHITE3, shape

FRAMES = 16
WIDTH = 100.0
SEED = 501
LOOP = True


def draw(f, t, rng):
    import random
    r = random.Random(SEED * 31 + f)
    return [shape("lines", (0, 0, -10), 99, WHITE3, (22, 0.42, 0.99, 0.03 + 0.015 * r.random()), seed=f * 3.7 + 1, noise=0.0,
                  th=(0.3, 0.1)),
            shape("lines", (0, 0, -11), 99, WHITE3, (14, 0.55, 0.99, 0.022), seed=f * 5.1 + 9, noise=0.0, th=(0.3, 0.1))]
