# Traces a vehicle blueprint sheet (2026-12-10; the developer's reference sheets: front and rear views on top, the side
# view in the middle, the top view below; line art on white, grey grid dashes). For each view: the ground line, the
# outer silhouette, and every enclosed white region inside it (windows, lights, grille, handles, panels), as pixel
# polygons. Writes <sheet>.views.json and <sheet>.debug.png (each region numbered) for picking parts by hand.
# usage: uv run --no-project --with opencv-python-headless --with numpy python extract.py sedan.jpg
import json, sys
import cv2
import numpy as np

DARK = 80  # outlines are near black, the grid dashes no darker than ~100
# the first sheet's view boxes (fractions of width and height); the others differ in layout and scale, so the views are
# found on each sheet (find_views) and this is only the fallback
VIEWS = {"front": (0.29, 0.045, 0.495, 0.335), "rear": (0.51, 0.045, 0.71, 0.335),
         "side": (0.315, 0.35, 0.685, 0.63), "top": (0.315, 0.645, 0.685, 0.98)}


def find_views(gray):
    """The four drawings on a sheet: the ink grouped into blobs (a page frame and specks dropped); the lowest is the top
    view, the widest of the rest the side view, the other two the front (left) and rear (right). Boxes as fractions."""
    H, W = gray.shape
    ink = (gray < DARK).astype(np.uint8)
    k = max(9, W // 110)
    n, lab, stats, _ = cv2.connectedComponentsWithStats(cv2.dilate(ink, np.ones((k, k), np.uint8)), 8)
    blobs = []
    for i in range(1, n):
        x, y, w, h, _a = stats[i]
        if w > 0.85 * W or h > 0.85 * H:  # a frame round the page
            continue
        if int((ink[y:y + h, x:x + w] * (lab[y:y + h, x:x + w] == i)).sum()) < 1500:
            continue
        blobs.append((x, y, x + w, y + h))
    if len(blobs) < 4:
        return None
    blobs = sorted(blobs, key=lambda b: (b[2] - b[0]) * (b[3] - b[1]), reverse=True)[:4]
    top = max(blobs, key=lambda b: (b[1] + b[3]) / 2)
    rest = [b for b in blobs if b != top]
    side = max(rest, key=lambda b: b[2] - b[0])
    fr = sorted([b for b in rest if b != side], key=lambda b: b[0])
    m = 12
    def frac(b):
        return (max(0, b[0] - m) / W, max(0, b[1] - m) / H, min(W, b[2] + m) / W, min(H, b[3] + m) / H)
    return {"front": frac(fr[0]), "rear": frac(fr[1]), "side": frac(side), "top": frac(top)}


def ground_row(mask):
    """The ground: the lowest inked row (a ground line where the sheet draws one, else the tyres' bottoms; a bull bar's
    long row higher up was taken for the ground once). Returns (ground row, first row to erase or None)."""
    h, w = mask.shape
    rows = mask.sum(1) / 255
    low = next((y for y in range(h - 1, h // 3, -1) if rows[y] > 0.02 * w), None)
    if low is None:
        return None, None
    if rows[low] < 0.3 * w:  # no line: the tyres touch down here
        return low, None
    top = low
    while top > h // 3 and rows[top - 1] > 0.3 * w:
        top -= 1
    return low, top - 1


def trace(gray, box, has_ground=True):
    H, W = gray.shape
    x0, y0, x1, y1 = int(box[0] * W), int(box[1] * H), int(box[2] * W), int(box[3] * H)
    roi = gray[y0:y1, x0:x1]
    dark = np.where(roi < DARK, 255, 0).astype(np.uint8)
    dark = cv2.morphologyEx(dark, cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8))
    g, erase = ground_row(dark) if has_ground else (None, None)  # (a boxy top view's long straight edge is no ground)
    if erase is not None:
        dark[erase:] = 0  # the ground line and below
    # the exterior: flood the white from the box's border
    free = cv2.bitwise_not(dark)
    ext = np.zeros((free.shape[0] + 2, free.shape[1] + 2), np.uint8)
    filled = free.copy()
    for (sx, sy) in [(0, 0), (free.shape[1] - 1, 0), (0, free.shape[0] - 1), (free.shape[1] - 1, free.shape[0] - 1)]:
        if filled[sy, sx] == 255:
            cv2.floodFill(filled, ext, (sx, sy), 128)
    exterior = (filled == 128)
    sil = np.where(exterior, 0, 255).astype(np.uint8)
    cs, _ = cv2.findContours(sil, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    cs = sorted(cs, key=cv2.contourArea, reverse=True)
    outline = cs[0][:, 0, :].tolist() if cs else []
    others = [c[:, 0, :].tolist() for c in cs[1:] if cv2.contourArea(c) > 400]
    # enclosed white regions inside the silhouette
    inner = np.where((~exterior) & (dark == 0), 255, 0).astype(np.uint8)
    n, lab, stats, cent = cv2.connectedComponentsWithStats(inner, 8)
    regions = []
    for i in range(1, n):
        x, y, w, h, area = stats[i]
        if area < 60:
            continue
        comp = np.where(lab == i, 255, 0).astype(np.uint8)
        c, _ = cv2.findContours(comp, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
        c = max(c, key=cv2.contourArea)
        poly = cv2.approxPolyDP(c, 1.5, True)[:, 0, :].tolist()
        regions.append(dict(id=len(regions), area=int(area), bbox=[int(x), int(y), int(w), int(h)],
                            centre=[float(cent[i][0]), float(cent[i][1])], poly=poly))
    # the extent (it sets the scale) from the silhouette opened a little: antennas, cables and chains are thin lines that
    # would set a car's height or length; the outline itself keeps them
    opened = cv2.morphologyEx(sil, cv2.MORPH_OPEN, np.ones((7, 7), np.uint8))
    co, _ = cv2.findContours(opened, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    co = max(co, key=cv2.contourArea)[:, 0, :] if co else np.array(outline)
    ext = [int(co[:, 0].min()), int(co[:, 1].min()), int(co[:, 0].max()), int(co[:, 1].max())] if len(co) else None
    return dict(origin=[x0, y0], ground=g, outline=outline, islands=others, regions=regions,
                extent=ext), (x0, y0, dark, exterior)


def main(path):
    img = cv2.imread(path)
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    out, debug = {}, img.copy()
    views = find_views(gray) or VIEWS
    for name, box in views.items():
        v, (x0, y0, _, _) = trace(gray, box, name != "top")
        out[name] = v
        if v["outline"]:
            cv2.polylines(debug, [np.array(v["outline"]) + [x0, y0]], True, (0, 160, 0), 3)
        for r in v["regions"]:
            col = tuple(int(c) for c in np.random.default_rng(r["id"] + len(name)).integers(40, 220, 3))
            cv2.fillPoly(debug, [np.array(r["poly"]) + [x0, y0]], col)
            cx, cy = int(r["centre"][0]) + x0, int(r["centre"][1]) + y0
            cv2.putText(debug, str(r["id"]), (cx - 8, cy + 6), cv2.FONT_HERSHEY_SIMPLEX, 0.7, (0, 0, 0), 2)
        if v["ground"] is not None:
            cv2.line(debug, (x0, y0 + v["ground"]), (x0 + 600, y0 + v["ground"]), (0, 0, 255), 2)
        cv2.rectangle(debug, (int(box[0] * img.shape[1]), int(box[1] * img.shape[0])),
                      (int(box[2] * img.shape[1]), int(box[3] * img.shape[0])), (255, 0, 0), 2)
    stem = path.rsplit(".", 1)[0]
    json.dump(out, open(stem + ".views.json", "w"))
    cv2.imwrite(stem + ".debug.png", cv2.resize(debug, None, fx=0.6, fy=0.6))
    for name, v in out.items():
        print(name, "extent", v["extent"], "ground", v["ground"], "regions", len(v["regions"]), "islands", len(v["islands"]))


if __name__ == "__main__":
    main(sys.argv[1])
