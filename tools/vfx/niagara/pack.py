# Black / white cut-out and 4x4 sheet packing (2026-12-21; the video's trick).
#   .venv/bin/python pack.py <effect> [<effect> ...]
# Reads out/<effect>/b_###.exr and w_###.exr (linear float, filmed on black and on white), works in sRGB:
#   alpha  = 1 - mean(white - black)          (where the two differ is how see-through the pixel is)
#   colour = black / alpha                     (black is the colour already multiplied by alpha)
# then downsamples premultiplied (1024 -> 256 per cell) and packs 16 frames per 1024 sheet: sheets/<effect>[_N].png.
# Also writes sheets/review/<effect>.png: every frame on a dark and on a light street colour, for checking by eye.
import os
import subprocess
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
CELL = 256
FFMPEG = "/opt/homebrew/bin/ffmpeg"


def read_exr(path):
    raw = subprocess.run([FFMPEG, "-v", "error", "-i", path, "-f", "rawvideo", "-pix_fmt", "gbrpf32le", "-"],
                         capture_output=True, check=True).stdout
    a = np.frombuffer(raw, dtype=np.float32)
    n = a.size // 3
    side = int(round(n ** 0.5))
    g, b, r = a.reshape(3, side, side)
    return np.stack([r, g, b], axis=-1)


def to_srgb(lin):
    lin = np.clip(lin, 0.0, 1.0)
    return np.where(lin <= 0.0031308, lin * 12.92, 1.055 * np.power(lin, 1 / 2.4) - 0.055)


def cutout(black, white):
    b = to_srgb(black)
    w = to_srgb(white)
    alpha = np.clip(1.0 - (w - b).mean(axis=-1), 0.0, 1.0)
    return b, alpha  # premultiplied colour, alpha


def down(premul, alpha, cell):
    h = premul.shape[0]
    k = h // cell
    p = premul.reshape(cell, k, cell, k, 3).mean(axis=(1, 3))
    a = alpha.reshape(cell, k, cell, k).mean(axis=(1, 3))
    col = np.where(a[..., None] > 1e-4, p / np.maximum(a[..., None], 1e-4), 0.0)
    return np.clip(col, 0, 1), np.clip(a, 0, 1)


def pack(name):
    import json
    src = os.path.join(HERE, "out", name)
    meta = json.load(open(os.path.join(src, "meta.json")))
    if meta["frames"] == 1:
        return still(name, src, meta["cell"])
    frames = sorted(f for f in os.listdir(src) if f.startswith("b_") and f.endswith(".exr"))
    cells = []
    for fn in frames:
        b = read_exr(os.path.join(src, fn))
        w = read_exr(os.path.join(src, "w_" + fn[2:]))
        premul, alpha = cutout(b, w)
        cells.append(down(premul, alpha, CELL))
    os.makedirs(os.path.join(HERE, "sheets", "review"), exist_ok=True)
    nsheets = (len(cells) + 15) // 16
    paths = []
    for s in range(nsheets):
        sheet = np.zeros((CELL * 4, CELL * 4, 4), dtype=np.float32)
        for i in range(16):
            j = s * 16 + i
            if j >= len(cells):
                break
            col, a = cells[j]
            y, x = divmod(i, 4)
            sheet[y * CELL:(y + 1) * CELL, x * CELL:(x + 1) * CELL, :3] = col
            sheet[y * CELL:(y + 1) * CELL, x * CELL:(x + 1) * CELL, 3] = a
        out = os.path.join(HERE, "sheets", name + ("" if nsheets == 1 else "_%d" % (s + 1)) + ".png")
        Image.fromarray((sheet * 255 + 0.5).astype(np.uint8), "RGBA").save(out)
        paths.append(out)
    # review strip: each frame over a dark asphalt and a light pavement colour
    n = len(cells)
    rv = np.zeros((CELL * 2, CELL * n, 3), dtype=np.float32)
    for i, (col, a) in enumerate(cells):
        for row, bg in enumerate(((0.16, 0.16, 0.19), (0.72, 0.7, 0.66))):
            bgc = np.array(bg, dtype=np.float32)
            rv[row * CELL:(row + 1) * CELL, i * CELL:(i + 1) * CELL] = col * a[..., None] + bgc * (1 - a[..., None])
    img = Image.fromarray((rv * 255 + 0.5).astype(np.uint8), "RGB")
    if n > 16:
        img = img.resize((img.width // 2, img.height // 2), Image.LANCZOS)
    img.save(os.path.join(HERE, "sheets", "review", name + ".png"))
    cover = float(np.mean([c[1].mean() for c in cells]))
    print("%s: %d frames -> %s (mean coverage %.3f)" % (name, n, ", ".join(os.path.basename(p) for p in paths), cover))
    return paths


def still(name, src, cell):
    b = read_exr(os.path.join(src, "b_000.exr"))
    w = read_exr(os.path.join(src, "w_000.exr"))
    premul, alpha = cutout(b, w)
    col, a = down(premul, alpha, cell)
    img = np.concatenate([col, a[..., None]], axis=-1)
    os.makedirs(os.path.join(HERE, "sheets", "review"), exist_ok=True)
    out = os.path.join(HERE, "sheets", name + ".png")
    Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save(out)
    rv = np.zeros((cell, cell * 2, 3), dtype=np.float32)
    for k, bg in enumerate(((0.16, 0.16, 0.19), (0.72, 0.7, 0.66))):
        rv[:, k * cell:(k + 1) * cell] = col * a[..., None] + np.array(bg) * (1 - a[..., None])
    Image.fromarray((rv * 255 + 0.5).astype(np.uint8), "RGB").save(os.path.join(HERE, "sheets", "review", name + ".png"))
    print("%s: still -> %s (coverage %.3f)" % (name, os.path.basename(out), float(a.mean())))
    return [out]


if __name__ == "__main__":
    for nm in sys.argv[1:]:
        pack(nm)
