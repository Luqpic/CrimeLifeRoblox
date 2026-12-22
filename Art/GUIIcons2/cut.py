"""Cut the Flow images (one icon each, flat magenta background) into square transparent 512 px icons.
usage: <venv with pillow numpy scipy>/python cut.py [Name ...]   raw/<Name>.jpg -> Icon<Name>.png, and preview.png of the whole set"""
import glob, os, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
HERE = os.path.dirname(os.path.abspath(__file__)); SIZE = 512; PAD = 0.04

def key(rgb):
    """RGBA from an RGB array on flat magenta: alpha from the magenta excess, then un-mix the spill from edge pixels."""
    a = rgb.astype(np.float32); r, g, b = a[..., 0], a[..., 1], a[..., 2]
    dist = np.sqrt(((a - np.array([255, 0, 255])) ** 2).sum(-1))
    core = dist < 110                                  # clearly background
    lab, n = nd.label(core)
    sizes = nd.sum(core, lab, range(1, n + 1))
    bg = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s > 25])   # holes too (handles, scope rings, chain links)
    near = nd.binary_dilation(bg, iterations=4) & ~bg
    alpha = np.ones(r.shape, np.float32); alpha[bg] = 0
    spill = np.clip((np.minimum(r, b) - g) / 255, 0, 1)                 # 1 = pure magenta
    # Edge pixels are outline ink mixed with magenta: solve for the ink share.
    alpha[near] = np.clip(1 - (spill[near] - 0.10) / 0.80, 0, 1)
    out = a.copy(); m = near & (alpha > 0.02); w = alpha[m][:, None]
    out[m] = np.clip((a[m] - (1 - w) * np.array([255, 0, 255])) / np.maximum(w, .15), 0, 255)
    # Whatever pink is left right at the edge becomes ink.
    e = nd.binary_dilation(bg, iterations=5) & ~bg
    tint = np.minimum(out[..., 0], out[..., 2]) - out[..., 1]; pink = e & (((tint > 70) & (out[..., 1] < 110)) | ((tint > 18) & (out[..., 1] < 50)))
    out[pink] = [10, 16, 48]
    out[alpha <= .02] = [10, 16, 48]
    return np.dstack([out, alpha * 255]).astype(np.uint8)

def square(im, size=SIZE):
    box = im.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox(); im = im.crop(box); s = int(max(im.size) * (1 + 2 * PAD))
    o = Image.new("RGBA", (s, s), (10, 16, 48, 0)); o.paste(im, ((s - im.width) // 2, (s - im.height) // 2)); return o.resize((size, size), Image.LANCZOS)

def drop_specks(rgba):
    """Keep the icon and its own loose parts (sparks, coins); drop crumbs of JPEG noise."""
    lab, n = nd.label(rgba[..., 3] > 40); sz = nd.sum(lab > 0, lab, range(1, n + 1))
    keep = np.isin(lab, [i + 1 for i, s in enumerate(sz) if s > 60]); keep = nd.binary_dilation(keep, iterations=3)
    rgba[~keep] = [10, 16, 48, 0]; return rgba

def preview(names, out, cell=150, cols=12):
    rows = -(-len(names) // cols); im = Image.new("RGB", (cols * cell, rows * (cell + 18)), (34, 53, 122)); d = ImageDraw.Draw(im)
    for i, n in enumerate(names):
        x, y = i % cols * cell, i // cols * (cell + 18); ic = Image.open(f"{HERE}/Icon{n}.png").resize((cell - 14,) * 2, Image.LANCZOS)
        im.paste(ic, (x + 7, y + 4), ic); d.text((x + 8, y + cell), n, fill="white")
    im.save(out)

def cut(n):
    im = Image.open(f"{HERE}/raw/{n}.jpg").convert("RGB"); im.thumbnail((1024, 1024), Image.LANCZOS)   # the pixel sizes in key() are for 1024
    c = Image.fromarray(drop_specks(key(np.asarray(im))))
    (c.crop(c.getbbox()) if n.startswith("Logo") else square(c)).save(f"{HERE}/Icon{n}.png", optimize=True)
    a = np.asarray(c).astype(int); left = ((np.minimum(a[..., 0], a[..., 2]) - a[..., 1] > 120) & (a[..., 0] > 170) & (a[..., 3] > 40)).sum()
    if left > 30: print(f"{n}: {left} magenta-looking pixels left")

if __name__ == "__main__":
    have = [os.path.basename(p)[:-4] for p in sorted(glob.glob(HERE + "/raw/*.jpg"))]
    with Pool(4) as p: p.map(cut, sys.argv[1:] or have)
    preview([n for n in have if not n.startswith("Logo")], HERE + "/preview.png")
