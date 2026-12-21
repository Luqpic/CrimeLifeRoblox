# Black / white cut-out and 4x4 sheet packing (2026-12-21; the video's trick).
#   .venv/bin/python pack.py <effect> [<effect> ...]
# Reads out/<effect>/b_###.exr and w_###.exr (linear float, filmed on black and on white), works in sRGB:
#   alpha  = 1 - mean(white - black)          (where the two differ is how see-through the pixel is)
#   colour = black / alpha                     (black is the colour already multiplied by alpha)
# then downsamples premultiplied (1024 -> 256 per cell) and packs 16 frames per 1024 sheet: sheets/<effect>[_N].png.
# (2026-12-21 late; developer: "VFX are not HD ... fix this for all vfx") the downsample is Lanczos (crisp edges, was a
# box average), and `--hd` packs every other frame at 512 px in 2x2 sheets, sheets/<effect>HD_<N>.png: Roblox caps a
# texture at 1024, so a big sprite gets its sharpness from bigger frames in more sheets played in a row.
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


def lanczos(ch, cell):
    img = Image.fromarray(ch.astype(np.float32), "F").resize((cell, cell), Image.LANCZOS)
    return np.asarray(img, dtype=np.float32)


def down(premul, alpha, cell):
    p = np.stack([lanczos(premul[..., c], cell) for c in range(3)], axis=-1)
    a = np.clip(lanczos(alpha, cell), 0, 1)
    p = np.clip(p, 0, a[..., None])  # (Lanczos rings a little past the edge: keep colour inside its alpha)
    col = np.where(a[..., None] > 1e-4, p / np.maximum(a[..., None], 1e-4), 0.0)
    return np.clip(col, 0, 1), np.clip(a, 0, 1)


def pack(name, hd=False):
    import json
    src = os.path.join(HERE, "out", name)
    meta = json.load(open(os.path.join(src, "meta.json")))
    if meta["frames"] == 1:
        return still(name, src, meta["cell"])
    import re
    frames = sorted(f for f in os.listdir(src) if re.fullmatch(r"b_\d{3}\.exr", f))  # (not sync copies, "b_018 2.exr")
    cell, side, tag = (512, 2, "HD") if hd else (CELL, 4, "")
    if hd:  # (a loop: 4 frames evenly over it, one seamless 2x2 sheet; else every other frame)
        frames = frames[::len(frames) // 4][:4] if meta.get("loop") else frames[::2]
    cells = []
    for fn in frames:
        b = read_exr(os.path.join(src, fn))
        w = read_exr(os.path.join(src, "w_" + fn[2:]))
        premul, alpha = cutout(b, w)
        cells.append(down(premul, alpha, cell))
    os.makedirs(os.path.join(HERE, "sheets", "review"), exist_ok=True)
    per = side * side
    nsheets = (len(cells) + per - 1) // per
    paths = []
    for s in range(nsheets):
        sheet = np.zeros((cell * side, cell * side, 4), dtype=np.float32)
        for i in range(per):
            j = s * per + i
            if j >= len(cells):
                break
            col, a = cells[j]
            y, x = divmod(i, side)
            sheet[y * cell:(y + 1) * cell, x * cell:(x + 1) * cell, :3] = col
            sheet[y * cell:(y + 1) * cell, x * cell:(x + 1) * cell, 3] = a
        out = os.path.join(HERE, "sheets", name + tag + ("" if nsheets == 1 and not (hd and not meta.get("loop")) else "_%d" % (s + 1)) + ".png")
        Image.fromarray((sheet * 255 + 0.5).astype(np.uint8), "RGBA").save(out)
        paths.append(out)
    # review strip: each frame over a dark asphalt and a light pavement colour
    n = len(cells)
    rv = np.zeros((cell * 2, cell * n, 3), dtype=np.float32)
    for i, (col, a) in enumerate(cells):
        for row, bg in enumerate(((0.16, 0.16, 0.19), (0.72, 0.7, 0.66))):
            bgc = np.array(bg, dtype=np.float32)
            rv[row * cell:(row + 1) * cell, i * cell:(i + 1) * cell] = col * a[..., None] + bgc * (1 - a[..., None])
    img = Image.fromarray((rv * 255 + 0.5).astype(np.uint8), "RGB")
    if n > 16 or hd:
        img = img.resize((img.width // 2, img.height // 2), Image.LANCZOS)
    img.save(os.path.join(HERE, "sheets", "review", name + tag + ".png"))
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
    hd = "--hd" in sys.argv
    for nm in sys.argv[1:]:
        if not nm.startswith("--"):
            pack(nm, hd)
