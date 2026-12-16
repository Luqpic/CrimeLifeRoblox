"""Throwable warning textures for CrimeLife (2026-12-17, developer: "improve the VFX for the projectile warning").
White shapes with the shape in alpha (grey where a second tone is wanted); tinted red for a grenade, orange for a molotov
in Studio (ThrowableWarningClient).

Run: uv run --with numpy --with pillow python tools/vfx/throw_warning_textures.py   (writes tools/vfx/throw/*.png)
"""
import math
import os
import sys

sys.path.insert(0, os.path.expanduser("~/.claude/skills/roblox-vfx/scripts"))
import numpy as np  # noqa: E402
import vfxtex as vt  # noqa: E402

vt.OUTPUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "throw")


def ring(size):
    """The ground ring: a bold rim, 12 chevrons pointing in at the centre, a dashed inner ring."""
    x, y = vt.tex_coords(size)
    r, a = vt.tex_polar(x, y)
    rim = 0.05 - np.abs(r - 0.93)
    # chevrons: a V per sector, tip toward the centre
    sector = 2 * math.pi / 12
    u = ((a + sector / 2) % sector) - sector / 2  # angle from the sector's middle
    tip = 0.72
    chevron = np.minimum(0.035 - np.abs((r - tip) - np.abs(u) * 1.4), np.minimum(r - tip + 0.005, 0.86 - r))
    chevron = np.minimum(chevron, 0.32 - np.abs(u) * 2.2)
    dash = np.minimum(0.016 - np.abs(r - 0.6), np.cos(a * 16) - 0.2)
    alpha = vt.tex_edge(np.maximum(np.maximum(rim, chevron), dash), 0.0, 0.006)
    return alpha


def fill(size):
    """The countdown fill: a disc brighter toward its crisp rim (a pressure front)."""
    x, y = vt.tex_coords(size)
    r = np.hypot(x, y)
    body = 0.12 + 0.55 * np.clip(r, 0, 1) ** 3
    return vt.tex_edge(0.985 - r, 0.0, 0.006) * body + vt.tex_edge(0.03 - np.abs(r - 0.96), 0, 0.006) * 0.35


def icon_warn(size):
    """A rounded warning triangle with an exclamation mark cut out; a dark outline (two tones)."""
    x, y = vt.tex_coords(size)

    def tri(scale):
        # three half-planes of an upward triangle, rounded by the soft min
        p = [(0.0, 0.86 * scale - 0.1), (-0.92 * scale, -0.72 * scale - 0.1), (0.92 * scale, -0.72 * scale - 0.1)]
        d = []
        for i in range(3):
            (x1, y1), (x2, y2) = p[i], p[(i + 1) % 3]
            nx, ny = y2 - y1, -(x2 - x1)
            ln = math.hypot(nx, ny)
            d.append(((x - x1) * nx + (y - y1) * ny) / ln * -1)
        return np.minimum(np.minimum(d[0], d[1]), d[2])

    outer = tri(1.0) + 0.04
    inner = tri(0.84)
    bar = np.minimum(0.075 - np.abs(x), np.minimum(y - (-0.18), 0.42 - y))
    dot = 0.085 - np.hypot(x, y + 0.42)
    mark = np.maximum(bar, dot)
    alpha = vt.tex_edge(outer, 0.0, 0.01)
    value = 0.18 + 0.82 * vt.tex_edge(inner, 0.0, 0.01)  # dark outline, white body
    value = value * (1 - vt.tex_edge(mark, 0, 0.01)) + 0.18 * vt.tex_edge(mark, 0, 0.01)  # the mark in the outline's dark
    return alpha, value


def icon_fire(size):
    """A flame (a lopsided teardrop with an inner tongue), dark outline, white body, the tongue darker."""
    x, y = vt.tex_coords(size)
    wx, wy = vt.tex_warp(x, y, 0.05, 3, seed=4)

    def flame(s, ox=0.0, oy=0.0):
        body = 0.55 * s - np.hypot(wx - ox, (wy - oy + 0.25 * s) * 1.05)
        path = np.array([(ox, oy - 0.05 * s), (ox + 0.05 * s, oy + 0.45 * s), (ox - 0.08 * s, oy + 0.85 * s)])
        tongue = vt.tex_stroke(wx, wy, vt.tex_curve(path, samples=24), width=lambda u: 0.75 * s * (1 - u) ** 0.9)
        return np.maximum(body, tongue)

    outer = flame(1.0) + 0.05
    inner = flame(0.88)
    core = flame(0.45, 0.02, -0.2)
    alpha = vt.tex_edge(outer, 0.0, 0.01)
    value = 0.18 + 0.82 * vt.tex_edge(inner, 0.0, 0.01)
    value = value * (1 - 0.45 * vt.tex_edge(core, 0, 0.01))
    return alpha, value


if __name__ == "__main__":
    for name, fn, size in [("WarnRing", ring, 512), ("WarnFill", fill, 512), ("WarnIcon", icon_warn, 256),
                           ("FireIcon", icon_fire, 256)]:
        print(vt.draw_texture(name, fn, size=size))
