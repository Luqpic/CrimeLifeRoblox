# A tintable white anime blast (16 frames): the Explosion's layers in white / grey tones so Roblox tints it
# per ability (Heisenberg's blue flask, signature blasts, crate reveals).
import Explosion
from fxlib import WHITE3, SMOKE3, srgb

FRAMES = 16
WIDTH = 200.0
SEED = 12
GREYS = [WHITE3[0], WHITE3[1], WHITE3[2], srgb("#4d5263"), srgb("#1d1f27")]


def tones(age):
    i = min(int(age * 3.2), 2)
    return GREYS[i], GREYS[i + 1], GREYS[i + 2]


def draw(f, t, rng):
    return Explosion._draw(f, t, rng, T=15.0, tones=tones, smoke=SMOKE3, ink=(GREYS[4], GREYS[4], GREYS[4]))
