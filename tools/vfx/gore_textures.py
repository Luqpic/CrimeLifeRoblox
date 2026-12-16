"""Purple gore textures for CrimeLife (2026-12-17, realistic injuries batch).

White/grey shapes with the shape in alpha: the Decal's Color3 or the particle's Color tints them purple in Studio,
so the shade can be tuned without a new upload. Stylised (developer pick): no bone, no meat.

Run: uv run --with numpy --with pillow python tools/vfx/gore_textures.py   (writes tools/vfx/gore/*.png)
"""
import os
import sys

sys.path.insert(0, os.path.expanduser("~/.claude/skills/roblox-vfx/scripts"))
import numpy as np  # noqa: E402
import vfxtex as vt  # noqa: E402

vt.OUTPUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "gore")


def drip(x, y, top, length, width):
    """A tapered drip running down from `top` (x, y) by `length`."""
    path = vt.tex_curve([top, (top[0] + 0.02, top[1] - length * 0.5), (top[0] - 0.01, top[1] - length)], samples=32)
    stroke = vt.tex_stroke(x, y, path, width=lambda u: width * (1.0 - 0.55 * u))
    bead = width * 0.75 - np.hypot(x - (top[0] - 0.01), y - (top[1] - length))
    return np.maximum(stroke, bead)


def wound(size):
    """A bullet wound: a dark hole inside a lumpy purple rim, two short drips."""
    x, y = vt.tex_coords(size)
    wx, wy = vt.tex_warp(x, y, 0.06, 4, seed=3)
    rim = vt.tex_blob(wx, wy, 0.42, lumps=7, roughness=0.45, seed=11, centre=(0.0, 0.12))
    hole = vt.tex_blob(wx, wy, 0.19, lumps=5, roughness=0.35, seed=5, centre=(0.02, 0.14))
    drips = np.maximum(drip(x, y, (-0.1, -0.12), 0.38, 0.13), drip(x, y, (0.15, -0.1), 0.24, 0.1))
    shape = np.maximum(rim, drips)
    alpha = vt.tex_edge(shape, 0.0, 0.012)
    # value: a darker bruise round the hole, brighter toward the rim (radial, so the lobes leave no lines)
    r = np.hypot(wx - 0.02, wy - 0.14)
    value = 0.45 + 0.5 * np.clip((r - 0.15) / 0.3, 0, 1)
    value = np.where(drips > rim, 0.75, value)
    value = value * (1 - vt.tex_edge(hole, 0.0, 0.012)) + 0.06 * vt.tex_edge(hole, 0.0, 0.012)
    return alpha, value


def slash(size):
    """A blade cut: a long lens, dark split down the middle, drips off the lower lip."""
    x, y = vt.tex_coords(size)
    wx, wy = vt.tex_warp(x, y, 0.035, 5, seed=8)
    half = 0.17 * np.clip(1 - (wx / 0.92) ** 2, 0, 1) ** 0.75
    lens = half - np.abs(wy - 0.1 - 0.06 * wx)
    split = half * 0.32 - np.abs(wy - 0.1 - 0.06 * wx)
    drips = np.maximum(drip(x, y, (-0.25, 0.0), 0.42, 0.07), drip(x, y, (0.3, 0.02), 0.3, 0.06))
    alpha = vt.tex_edge(np.maximum(lens, drips), 0.0, 0.01)
    value = np.where(drips > lens, 0.7, 0.62 + 0.38 * vt.tex_edge(-lens, -0.035, 0.015))
    value = value * (1 - vt.tex_edge(split, 0.0, 0.01)) + 0.08 * vt.tex_edge(split, 0.0, 0.01)
    return alpha, value


def splat(size):
    """A splash on a wall or floor: a lopsided blob thrown one way, streaks and satellite drops."""
    x, y = vt.tex_coords(size)
    rng = np.random.default_rng(21)
    wx, wy = vt.tex_warp(x, y, 0.07, 3, seed=2)
    body = vt.tex_blob(wx, wy, 0.38, lumps=9, roughness=0.7, seed=4, centre=(-0.12, 0.0))
    field = body
    for _ in range(4):  # streaks thrown to the right
        a = rng.uniform(-0.6, 0.6)
        start = (-0.1 + np.cos(a) * 0.25, np.sin(a) * 0.25)
        end = (start[0] + np.cos(a) * rng.uniform(0.35, 0.6), start[1] + np.sin(a) * rng.uniform(0.35, 0.6))
        path = vt.tex_curve([start, end], samples=16)
        field = np.maximum(field, vt.tex_stroke(x, y, path, width=lambda u, w=rng.uniform(0.08, 0.13): w * (1 - 0.7 * u)))
    for _ in range(14):  # drops
        a = rng.uniform(-1.2, 1.2) if rng.random() < 0.75 else rng.uniform(1.6, 4.6)
        d = rng.uniform(0.5, 0.9)
        r = rng.uniform(0.015, 0.05)
        field = np.maximum(field, r - np.hypot(x - (-0.1 + np.cos(a) * d), y - np.sin(a) * d))
    alpha = vt.tex_edge(field, 0.0, 0.01)
    value = 0.55 + 0.45 * np.clip(np.hypot(wx + 0.12, wy) / 0.45, 0, 1)
    return alpha, value


def pool(size):
    """A pool spreading on the floor: one lumpy body, a darker middle, a glossy streak."""
    x, y = vt.tex_coords(size)
    wx, wy = vt.tex_warp(x, y, 0.08, 3, seed=7)
    body = vt.tex_blob(wx, wy, 0.8, lumps=10, roughness=0.55, seed=9)
    alpha = vt.tex_edge(body, 0.0, 0.008)
    value = 0.45 + 0.4 * np.clip((np.hypot(wx, wy) - 0.45) / 0.4, 0, 1)  # lighter toward the edge
    gloss = 0.09 - np.hypot((x + 0.2) * 0.5, (y - 0.3) * 1.5)
    value = np.maximum(value, 0.95 * vt.tex_edge(gloss, 0.0, 0.03))
    return alpha, value


def drop(size):
    """One droplet (a particle): round bottom, pointed top."""
    x, y = vt.tex_coords(size)
    body = 0.42 - np.hypot(x, y + 0.25)
    tip = vt.tex_stroke(x, y, np.array([(0.0, 0.05), (0.0, 0.8)]), width=lambda u: 0.62 * (1 - u) ** 1.3)
    return vt.tex_edge(np.maximum(body, tip), 0.0, 0.02)


def spray(size):
    """A cluster of drops of different sizes (a spurt particle)."""
    x, y = vt.tex_coords(size)
    rng = np.random.default_rng(13)
    field = np.full(x.shape, -1.0, dtype=np.float32)
    for _ in range(11):
        a, d = rng.uniform(0, 6.283), rng.uniform(0.0, 0.7) ** 0.8
        r = rng.uniform(0.05, 0.17) * (1.1 - d * 0.6)
        field = np.maximum(field, r - np.hypot(x - np.cos(a) * d, y - np.sin(a) * d))
    return vt.tex_edge(field, 0.0, 0.015)


def stump(size):
    """The face of a clean cut (stylised): a purple ring, a darker lumpy middle, no bone."""
    x, y = vt.tex_coords(size)
    wx, wy = vt.tex_warp(x, y, 0.05, 4, seed=17)
    disc = 0.96 - np.hypot(x, y)
    inner = vt.tex_blob(wx, wy, 0.66, lumps=8, roughness=0.4, seed=19)
    core = vt.tex_blob(wx, wy, 0.26, lumps=5, roughness=0.5, seed=23, centre=(0.05, -0.04))
    alpha = vt.tex_edge(disc, 0.0, 0.01)
    value = 0.95 - 0.35 * vt.tex_edge(inner, 0.0, 0.015) - 0.4 * vt.tex_edge(core, 0.0, 0.015)
    return alpha, value


def bruise(size):
    """A bruise (2026-12-17 night): a soft, blotchy patch in colour (the decal is not tinted): deep purple-blue in the
    middle, reddish purple round it, a faint yellow-green rim; mottled, edges soft (a bruise has no hard edge)."""
    x, y = vt.tex_coords(size)
    wx, wy = vt.tex_warp(x, y, 0.12, 3, seed=31)
    body = vt.tex_blob(wx, wy, 0.62, lumps=7, roughness=0.55, seed=33)
    n = vt.tex_noise(size, 6, 4, seed=35)
    r = np.clip(np.hypot(wx, wy) / 0.75, 0, 1)
    alpha = vt.tex_edge(body, 0.0, 0.18) * (0.55 + 0.45 * n) * (1 - 0.35 * r)
    core = np.array([62, 36, 104]) / 255
    mid = np.array([112, 44, 84]) / 255
    rim = np.array([150, 146, 74]) / 255
    t1 = np.clip(r / 0.6, 0, 1)[..., None]
    t2 = np.clip((r - 0.6) / 0.4, 0, 1)[..., None]
    rgb = core * (1 - t1) + mid * t1
    rgb = rgb * (1 - t2) + rim * t2
    rgb = rgb * (0.85 + 0.3 * n[..., None])
    return np.concatenate([rgb, alpha[..., None]], axis=-1)


if __name__ == "__main__":
    for name, fn, size in [("GoreWound", wound, 256), ("GoreSlash", slash, 512), ("GoreSplat", splat, 512),
                           ("GorePool", pool, 512), ("GoreDrop", drop, 128), ("GoreSpray", spray, 256),
                           ("GoreStump", stump, 256), ("GoreBruise", bruise, 256)]:
        print(vt.draw_texture(name, fn, size=size))
