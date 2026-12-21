# G15 / T2 / V3 / W1: the video's 8-layer anime explosion, 48 frames over 3 sheets (baked colour).
# Flash, Dome, Inner fire, Outer fire, Tongues, Ink, Specks, Smoke. Full light on frame 0; the body keeps growing
# after the flash dies; smoke rises and holes eat everything apart.
import math
from fxlib import FIRE, INK, SMOKE3, blob, cone, glow, shape, life, ease_out, fire_tones, polar, mix

FRAMES = 48
WIDTH = 250.0  # (200 until 2026-12-21 later: the rising smoke ran out of the top of the cell)
DROP = 40.0  # the whole blast drawn this much lower in the frame, for the smoke's headroom
SEED = 11


def _draw(f, t, rng, T=47.0, tones=None, smoke=None, ink=None):
    tones = tones or fire_tones
    out = []
    # Flash: frames 0-2, bigger than everything after it
    if f <= 2:
        out.append(glow((0, 10, -90), [190, 150, 90][f], (1, 0.95, 0.8), [1.4, 0.9, 0.4][f], 1.6))
        out.append(shape("star", (0, 10, -80), [170, 130, 0][f] or 1, tones(0.0), (10, 0.5, 0.28, 0.4),
                         seed=1.0, noise=0.1))
    # Dome: a hot hemisphere, frames 0-10
    a = life(t, 0, 10 / T)
    if a is not None:
        out.append(blob((0, 0 + 18 * a, -5), 40 + 55 * ease_out(a, 2), tones(a * 0.6), erode=max(0, a - 0.5) * 2,
                        seed=2.0, lump=0.18))
    # Inner fire: hot lobes, frames 0-20
    for i in range(7):
        ang = rng.uniform(0, 360)
        a = life(t, rng.uniform(0, 2) / T, rng.uniform(14, 20) / T)
        if a is None:
            continue
        y, z = polar(32 * ease_out(a, 3), ang)
        out.append(blob((y, 14 + z * 0.8 + 22 * a, -10 - i), 30 + 22 * ease_out(a), tones(a * 0.9),
                        erode=max(0, a - 0.55) * 2.2, seed=10 + i, lump=0.2))
    # Outer fire: bigger, cooler, frames 2-30
    for i in range(10):
        ang = rng.uniform(0, 360)
        a = life(t, rng.uniform(1, 4) / T, rng.uniform(20, 28) / T)
        if a is None:
            continue
        y, z = polar(58 * ease_out(a, 3), ang)
        out.append(blob((y, 14 + z * 0.75 + 30 * a, 2 + i), 26 + 30 * ease_out(a), tones(0.25 + a * 0.75),
                        erode=max(0, a - 0.45) * 1.8, seed=30 + i, lump=0.22))
    # Tongues: flame spikes flung out, frames 1-14
    for i in range(9):
        ang = rng.uniform(-30, 210)
        a = life(t, rng.uniform(1, 3) / T, rng.uniform(10, 13) / T)
        if a is None:
            continue
        r = 30 + 55 * ease_out(a, 2)
        y, z = polar(r, ang)
        out.append(cone((y, 14 + z, -20 - i), 40 * (1 - a * 0.6), 12 * (1 - a * 0.5), tones(a * 0.8),
                        rot=ang - 90, erode=max(0, a - 0.5) * 2, seed=50 + i))
    # Ink: black twins of the outer lobes, slightly behind and offset (frames 4-26)
    for i in range(6):
        ang = rng.uniform(0, 360)
        a = life(t, rng.uniform(3, 6) / T, rng.uniform(16, 22) / T)
        if a is None:
            continue
        y, z = polar(50 * ease_out(a, 3), ang)
        out.append(blob((y * 1.05, 10 + z * 0.8 + 26 * a, 8 + i), 28 + 26 * ease_out(a), (ink or (INK, INK, INK)),
                        erode=max(0, a - 0.35) * 1.6, seed=70 + i, lump=0.25, rim=False))
    # Smoke: rising, grey with the fire's colour where it is lit, frames 10-47
    for i in range(12):
        ang = rng.uniform(0, 360)
        a = life(t, rng.uniform(9, 16) / T, rng.uniform(28, 36) / T)
        if a is None:
            continue
        y, z = polar(60 * ease_out(a, 2), ang)
        sm = smoke or SMOKE3
        lit = mix(FIRE[2], sm[0], min(1, a * 2.5)) if smoke is None else sm[0]
        out.append(blob((y, 30 + z * 0.5 + 60 * ease_out(a, 1.5), 12 + i), 30 + 34 * ease_out(a), (lit, sm[1], sm[2]),
                        erode=max(0, a - 0.4) * 1.7, seed=90 + i, lump=0.25))
    # Specks: embers thrown out with gravity, frames 2-30
    for i in range(18):
        ang = rng.uniform(0, 360)
        a = life(t, rng.uniform(2, 5) / T, rng.uniform(16, 26) / T)
        if a is None:
            continue
        y, z = polar(92 * rng.uniform(0.6, 1.0) * ease_out(a, 3), ang)
        out.append(blob((y, 14 + z - 30 * a * a, -40 - i * 0.3), 3.5 * (1 - a * 0.5),
                        tones(0.0) if a < 0.5 else tones(0.6), seed=110 + i, rim=False))
    # shock ring: frames 2-12
    a = life(t, 2 / T, 10 / T)
    if a is not None:
        out.append(shape("ring", (0, 6, -60), 196, tones(0.05),
                         (0.3 + 0.66 * ease_out(a, 2), 0.05 * (1 - a) + 0.008, 0.7, 0), erode=a * 0.7, seed=4.0, noise=0.03))
    return out


def draw(f, t, rng):
    out = _draw(f, t, rng)
    for it in out:
        y, z, d = it.get("pos", (0, 0, 0))
        it["pos"] = (y, z - DROP, d)
    return out
