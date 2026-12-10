# Helps pick a traced sheet's parts (2026-12-10): a compact region table in studs per view and a numbered crop of each
# view (regions filled, ids drawn large) side by side. usage: python pick.py <sheet stem> <height> [out.png]
import json, sys
import cv2
import numpy as np
from frames import load

stem, height = sys.argv[1], float(sys.argv[2])
out = sys.argv[3] if len(sys.argv) > 3 else stem + ".pick.png"
QUIET = "-q" in sys.argv
F = load(stem, height)
img = cv2.imread(stem + ".jpg")
print(f"L {F.length:.2f}")
tiles = []
for view in ("front", "rear", "side", "top"):
    v = F.v[view]
    ox, oy = v["origin"]
    x0, y0, x1, y1 = v["extent"]
    crop = img[oy + y0 - 6:oy + (v["ground"] or y1) + 8, ox + x0 - 6:ox + x1 + 8].copy()
    rows = []
    for r in v["regions"]:
        if r["area"] < 150:
            continue
        x, y, w, h = r["bbox"]
        a, b = F.poly(view, [(x, y), (x + w, y + h)])
        lo = [round(min(a[i], b[i]), 2) for i in (0, 1)]
        hi = [round(max(a[i], b[i]), 2) for i in (0, 1)]
        rows.append(f"{r['id']}:{lo[0]},{lo[1]}..{hi[0]},{hi[1]}")
        col = tuple(int(c) for c in np.random.default_rng(r["id"] * 7 + 3).integers(90, 230, 3))
        cv2.fillPoly(crop, [np.array(r["poly"]) - [x0 - 6, y0 - 6]], col)
    for r in v["regions"]:
        if r["area"] < 150:
            continue
        cx, cy = int(r["centre"][0] - x0 + 6), int(r["centre"][1] - y0 + 6)
        fs = 0.9 if r["area"] > 1500 else 0.6
        cv2.putText(crop, str(r["id"]), (cx - 10, cy + 8), cv2.FONT_HERSHEY_SIMPLEX, fs, (255, 255, 255), 4)
        cv2.putText(crop, str(r["id"]), (cx - 10, cy + 8), cv2.FONT_HERSHEY_SIMPLEX, fs, (0, 0, 0), 2)
    if not QUIET: print(f"== {view} ({'x,z' if view in ('front', 'rear') else 'y,z' if view == 'side' else 'x,y'}): " + "  ".join(rows))
    tiles.append(crop)
# front | rear on top, side, top below; each scaled to a common width
Wd = 1500
def fit(t, w):
    return cv2.resize(t, (w, int(t.shape[0] * w / t.shape[1])))
a, b = fit(tiles[0], Wd // 2), fit(tiles[1], Wd // 2)
h = max(a.shape[0], b.shape[0])
pad = lambda t: np.vstack([t, np.full((h - t.shape[0], t.shape[1], 3), 255, np.uint8)])
sheet = np.vstack([np.hstack([pad(a), pad(b)]), fit(tiles[2], Wd), fit(tiles[3], Wd)])
if out != "-": cv2.imwrite(out, sheet)
