"""Paints <name>.png (1024) from what crates.py measured: every texel knows its place on the crate in studs, its part and
its direction, so ink lines, grain and highlights are drawn on the crate itself and run on over UV seams.
usage: uv run -q --with pillow --with numpy --with scipy python paint.py <standard|premium> <tmpdir>"""
import sys, os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
NAME, TMP = sys.argv[1:3]
HERE = os.path.dirname(os.path.abspath(__file__))
D = np.load(f'{TMP}/{NAME}.npz'); NAMES = [str(n) for n in D['names']]
SS = 2; R = 1024 * SS

def hexc(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)

# ---- rasterise the UV triangles: texel -> triangle, place in studs
tri, uv = D['tri'], D['uv'] * [1, -1] + [0, 1]
ID = np.full((R, R), -1, np.int32); POS = np.zeros((R, R, 3), np.float32)
for i, (t, q) in enumerate(zip(tri, uv * R)):
    x0, y0 = np.floor(q.min(0)).astype(int); x1, y1 = np.ceil(q.max(0)).astype(int) + 1
    X, Y = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5)
    a, b, c = q; det = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    if abs(det) < 1e-9: continue
    w1 = ((X - a[0]) * (c[1] - a[1]) - (Y - a[1]) * (c[0] - a[0])) / det
    w2 = ((b[0] - a[0]) * (Y - a[1]) - (b[1] - a[1]) * (X - a[0])) / det
    m = (w1 >= -1e-6) & (w2 >= -1e-6) & (w1 + w2 <= 1 + 1e-6)
    yy, xx = np.nonzero(m); w1, w2 = w1[m], w2[m]
    ID[y0 + yy, x0 + xx] = i; POS[y0 + yy, x0 + xx] = t[0] + w1[:, None] * (t[1] - t[0]) + w2[:, None] * (t[2] - t[0])
COV = ID >= 0; T = ID[COV]; P = POS[COV]; N = D['nor'][T].astype(np.float32); PID = D['pid'][T]; KL = D['kl'][T]
x, y, z = P.T; nx, ny, nz = N.T; M = len(P)

# ---- baked occlusion: closed crate outside, open crate for what shows only when the lid is off; softened inside the charts
def ao(tag):
    lo = ID[::SS, ::SS] >= 0; a = np.where(lo, D[tag], 0)
    a = ndi.gaussian_filter(a, 1.3) / np.maximum(ndi.gaussian_filter(lo.astype(float), 1.3), 1e-3)
    return ndi.zoom(a, SS, order=1)[COV]
AO = np.clip(np.where(KL == 0, ao('closed'), ao('open')), 0, 1)

# ---- drawing helpers, all in studs
_rng = np.random.default_rng(7); _lat = _rng.random((64, 64, 64))
_memo = {}
def noise(p, s):
    if p is P:
        if s not in _memo: _memo[s] = _noise(P, s)
        return _memo[s]
    return _noise(p, s)
def _noise(p, s):
    q = (p * s).astype(np.float32); i = np.floor(q).astype(int); f = q - i; f = f * f * (3 - 2 * f); out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = np.where(dx, f[:, 0], 1 - f[:, 0]) * np.where(dy, f[:, 1], 1 - f[:, 1]) * np.where(dz, f[:, 2], 1 - f[:, 2])
                out = out + w * _lat[(i[:, 0] + dx) % 64, (i[:, 1] + dy) % 64, (i[:, 2] + dz) % 64]
    return out
def ss(e0, e1, v): t = np.clip((v - e0) / (e1 - e0), 0, 1); return t * t * (3 - 2 * t)
C = np.zeros((M, 3), np.float32)
def put(mask, col, a=1.0):
    """col over the paint, mask 0..1 or bool"""
    ix = np.nonzero(mask)[0]; m = np.clip(np.asarray(mask)[ix].astype(float) * a, 0, 1)[:, None]
    c = hexc(col) if isinstance(col, str) else col[ix] if np.ndim(col) == 2 else col
    C[ix] = C[ix] * (1 - m) + c * m
def mul(mask, k): C[:] *= (1 - np.clip(np.asarray(mask, float), 0, 1) * (1 - k))[:, None]
AA = .5 / (D['dens'] * SS) * 2
def line(d, w): return 1 - ss(w - AA, w + AA, d)   # 1 inside w
PIX = {n: PID == i for i, n in enumerate(NAMES)}
def part(*ns): return np.logical_or.reduce([PIX[n] for n in ns])
E = D['edges']; EA, EB, EM = E[:, :3], E[:, 3:6], E[:, 6:8].astype(int); EN = E[:, 8:14]; ECV = E[:, 14] > 0
def segdist(sel, segs, shift=0):
    """distance of the selected texels to the nearest of the segments"""
    out = np.full(M, 9.0); ix = np.nonzero(sel)[0]
    if not len(ix) or not len(segs): return out
    q = P[ix] + np.asarray(shift, np.float32); box = q.min(0) - .4, q.max(0) + .4; best = np.full(len(ix), 81.0)
    for s in segs:
        a, b = EA[s], EB[s]; e = b - a; L2 = e @ e + 1e-12
        lo, hi = np.minimum(a, b) - .4, np.maximum(a, b) + .4
        k = np.nonzero(((q > lo) & (q < hi)).all(1))[0]
        if not len(k): continue
        v = q[k] - a; t = np.clip(v @ e / L2, 0, 1); best[k] = np.minimum(best[k], ((v - t[:, None] * e) ** 2).sum(1))
    out[ix] = np.sqrt(best); return out
def joints(pn, skip=()):
    """edges where this part meets another part"""
    i = NAMES.index(pn); sk = [NAMES.index(s) for s in skip if s in NAMES]
    return [k for k in range(len(E)) if EM[k, 0] != EM[k, 1] and i in EM[k] and not (set(EM[k]) - {i}) & set(sk)]
def creases(pn, test=lambda k: True):
    i = NAMES.index(pn); return [k for k in range(len(E)) if EM[k, 0] == i == EM[k, 1] and ECV[k] and test(k)]
def pen(sel, U, V, a, b, w=.022, bow=0.0, col='1C0A06', al=.95, head=.35):
    """a tapering pen stroke from a to b in face coordinates, thickest at `head`, bent by `bow`"""
    a, b = np.array(a, float), np.array(b, float); e = b - a; L = np.hypot(*e) + 1e-9; e /= L; n = np.array([-e[1], e[0]])
    pad = w + abs(bow) + .02; lo, hi = np.minimum(a, b) - pad, np.maximum(a, b) + pad
    ix = np.nonzero(sel & (U > lo[0]) & (U < hi[0]) & (V > lo[1]) & (V < hi[1]))[0]
    if not len(ix): return
    du, dv = U[ix] - a[0], V[ix] - a[1]; u = du * e[0] + dv * e[1]; v = du * n[0] + dv * n[1]; t = np.clip(u / L, 0, 1)
    prof = np.where(t < head, t / head, (1 - t) / (1 - head)) ** .75
    m = ((u > 0) & (u < L)) * (1 - ss(-AA, AA, np.abs(v - bow * 4 * t * (1 - t)) - w * prof)) * al
    C[ix] = C[ix] * (1 - m[:, None]) + hexc(col) * m[:, None]
def dots(sel, U, V, g, col, pitch=.105, al=.9):
    """45 degree halftone, dot size follows g (0..1)"""
    a, b = (U + V) / pitch / 1.0, (U - V) / pitch / 1.0
    r = np.hypot(a - np.round(a), b - np.round(b)) * pitch / np.sqrt(2)
    rad = np.clip(g, 0, 1) ** .6 * pitch * .33
    put(sel * (g > .06) * (1 - ss(rad - AA, rad + AA, r)), col, al)

top, bot = nz > .6, nz < -.6
sx, sy = (np.abs(nx) > .6) & (np.abs(nz) <= .6), (np.abs(ny) > .6) & (np.abs(nz) <= .6) & (np.abs(nx) <= .75)
inside, rim = KL == 1, KL == 2
exec(open(f'{HERE}/paint_{NAME}.py').read())

# ---- out: AO already multiplied in by the crate's own file; bleed every colour past its island, then halve
img = np.zeros((R, R, 3)); img[COV] = np.clip(C, 0, 255)
near = ndi.distance_transform_edt(~COV, return_distances=False, return_indices=True)
img = img[near[0], near[1]].reshape(1024, SS, 1024, SS, 3).mean((1, 3))
Image.fromarray(img.round().astype(np.uint8)).save(f'{HERE}/{NAME}.png', optimize=True)
print(NAME, 'painted, texture cover %.0f%%' % (100 * COV.mean()))
