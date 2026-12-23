"""CrimeLife UI 3.0 (2026-12-23): "Getaway Comic", the developer's pick (Art/GUI3/concepts, Comic 3). The SAME piece names and
sizes as ui2.py, redrawn as an inked comic page, so every window UI.Kit already skins takes the look with no code change:
  * outline: near-black ink of uneven width (each corner pushed out by its own amount; 9-slice keeps the edges joined)
  * shape: no plain rectangles, two big cut corners and two small ones, all inside the slice margins
  * shade: flat colour, a hard lip, halftone dots only in the bottom right corner slice (never stretched), slash glints
  * surfaces: night purple inside a paper-white gutter, so white text stays readable; cream only on the new Page pieces
New pieces: Page (cream tilted panel), BurstTitle, BurstPick, Splat, SpeedLines.
usage: python3 ui3.py -> ui3_sheet.html, ui3_slices.json ; then render + python3 crop.py ui3 (-> out3/)"""
import json, math, random, re

src = open("ui2.py").read()
assert src.rstrip().endswith("build()")
ns = {"__name__": "ui2"}
exec(compile(src.rstrip()[: -len("build()")], "ui2.py", "exec"), ns)
INK, PAPER = "#0b0a17", "#fbf5e4"
ns["INK"] = INK
rpoly, grad, circle, defs, uid, comp, comps = (ns[k] for k in ("rpoly", "grad", "circle", "defs", "uid", "comp", "comps"))

# colour jobs stay (yellow cash and main action, lime confirm, cherry danger, sky info, grape premium), pushed to comic inks
INKS = {ns["YELLOW"]: ("#fff04d", "#ffd21a", "#ff8f0f", "#a83c00"), ns["LIME"]: ("#e2ff5a", "#9be82a", "#3fb81e", "#135a0c"),
        ns["CHERRY"]: ("#ff8f8f", "#ff3b4e", "#d3122f", "#5f041a"), ns["SKY"]: ("#8ff0ff", "#27b8ff", "#0f6fe8", "#062b78"),
        ns["GRAPE"]: ("#eda6ff", "#b545ff", "#7220d8", "#2c0768"), ns["NAVYB"]: ("#7a68d8", "#5241b4", "#372a8a", "#170f48"),
        ns["PANEL"]: ("#3b2c80", "#2d2168", "#21184f", "#110b2e"), ns["CARD"]: ("#4a399a", "#3b2d82", "#2d2168", "#150e38")}


def cut(x, y, w, h, k):
    """Two big cuts (top left, bottom right), two small ones, no two alike."""
    c = min(k * 0.75, h * 0.34, w * 0.34)
    a, b, d = c * 0.42, c * 0.3, c * 0.85
    return rpoly([(x + c, y), (x + w - a, y), (x + w, y + a * 1.3), (x + w, y + h - d), (x + w - d * 1.15, y + h),
                  (x + b, y + h), (x, y + h - b * 1.2), (x, y + c * 1.1)], min(k * 0.12, 2.2))


def ink_outline(shape, x, y, w, h, k):
    """The outline: the shape again, grown unevenly (0 to 2 px a side), so the line is thick here and thin there."""
    r = random.Random(f"{w}x{h}x{k}")
    l, t, rr_, b = (r.uniform(0.2, 2.0) for _ in range(4))
    return shape(x - l, y - t, w + l + rr_, h + t + b, k)


def clip(d):
    cid = uid("c")
    defs.append(f'<clipPath id="{cid}"><path d="{d}"/></clipPath>')
    return cid


def halftone(x1, y1, size, colour, op, clip_d, step=4.6):
    """Dots shrinking away from the corner (x1, y1) (bottom right), kept inside `size`: the corner slice."""
    dots, n = [], int(size / step) + 1
    for i in range(n):
        for j in range(n):
            px, py = x1 - i * step - (step / 2 if j % 2 else 0), y1 - j * step * 0.9
            rad = 2.15 * (1 - math.hypot(x1 - px, (y1 - py) * 1.05) / size)
            if rad > 0.35:
                dots.append(circle(px, py, rad))
    return f'<g clip-path="url(#{clip(clip_d)})"><path d="{" ".join(dots)}" fill="{colour}" fill-opacity="{op}"/></g>'


def chunky(shape, x, y, w, h, colors, k, ow=5, lip=5, gloss=0.3, shadow=True, glint=True, outline=None):
    top, mid, bot, lipc = INKS.get(colors, colors)
    outline = outline or INK
    if lip == 0 and colors is ns["YELLOW"]:  # a badge or ring rim: thin ink, so the gold shows round its disc
        ow = 3
    p = []
    if shadow:
        p.append(f'<path d="{shape(x + 2, y + 4, w, h, k)}" fill="{INK}" fill-opacity="0.6"/>')
    if outline != INK:  # a coloured rim (selected slot) wears an ink line outside it
        p.append(f'<path d="{ink_outline(shape, x - 1, y - 1, w + 2, h + 2, k)}" fill="{INK}"/><path d="{shape(x + 1, y + 1, w - 2, h - 2, k)}" fill="{outline}"/>')
    else:
        p.append(f'<path d="{ink_outline(shape, x, y, w, h, k)}" fill="{INK}"/>')
    surface = colors in (ns["PANEL"], ns["CARD"]) or k == 16 and w == 92
    if surface and w > 80:  # a window: the paper gutter, then a thin ink line, then the night
        p.append(f'<path d="{shape(x + 4, y + 4, w - 8, h - 8, k)}" fill="{PAPER}"/><path d="{shape(x + 8, y + 8, w - 16, h - 16, k * 0.9)}" fill="{INK}"/>')
        ow, lip = 10, 0
    ix, iy, iw, ih, ik = x + ow, y + ow, w - 2 * ow, h - 2 * ow, max(0, k - ow * 0.6)
    face = shape(ix, iy, iw, ih - lip, ik)
    p.append(f'<path d="{shape(ix, iy, iw, ih, ik)}" fill="{lipc}"/>')
    p.append(f'<path d="{face}" fill="{grad([(0, top, 1), (0.42, mid, 1), (1, bot, 1)])}"/>')
    if iw > 30 and ih > 20:
        p.append(halftone(ix + iw, iy + ih - lip, min(24, ih * 0.62), lipc, 0.5 if not surface else 0.75, face))
    if gloss and not surface:  # one hard comic highlight under the top edge
        p.append(f'<g clip-path="url(#{clip(face)})"><path d="{shape(ix + 2.5, iy + 2, iw - 5, max(3.2, ih * 0.1), ik)}" fill="#fff" fill-opacity="0.75"/></g>')
    if glint and iw > 26 and ih > 22 and shape is not ns["ci"]:
        gx, gy = ix + max(8, ih * 0.34), iy + ih * 0.2
        p.append(f'<path d="M{gx + 4:.1f},{gy:.1f} l4,0 l-4.5,9 l-4,0 Z M{gx + 10.5:.1f},{gy:.1f} l2,0 l-4.5,9 l-2,0 Z" fill="#fff" fill-opacity="0.9"/>')
    return "".join(p)


old_rrect = ns["rrect"]
ns["rr"] = cut
ns["chunky"] = chunky
ns["rrect"] = lambda x, y, w, h, r: old_rrect(x, y, w, h, r) if h < 13 or w < 13 else cut(x, y, w, h, r * 1.05)
# ink colours inside the hand-written pieces (wells, chips, windows, tracks): navy surfaces -> night purple
NIGHT = {"#0c1538": "#120b30", "#172456": "#221753", "#4a64b8": "#7a62d8", "#24387e": "#34267a", "#142152": "#1c1347", "#5f7fe0": "#fbf5e4",
         "#22357a": "#33257a", "#14204f": "#1c1347", "#2a3f86": "#3a2b86", "#16235a": "#1e154c", "#0a1232": "#0f0928", "#18255a": "#21174f",
         "#0e1a4a": "#1c1347", "#16245c": "#1f164e", "#3a54a8": "#5a48b8", "#16245a": "#1e154c", "#26366e": "#33277a", "#2a3d84": "#3a2c88",
         "#22346f": "#2f2374", "#1b2a5e": "#261c62", "#0e1844": "#120b34", "#1f2f6e": "#35287c", "#1a2862": "#2b2068", "#142052": "#20174f",
         "#0a1440": "#110b2e", "#3d4f8e": "#4d3f9a", "#2e3f78": "#3c3084", "#223163": "#2d236a", "#0a1030": INK}


FINAL = {c for v in INKS.values() for c in v}  # already an ink colour: never swapped again


# --------------------------------------------------------------------------- redrawn whole: the window (header band + body)
def window(c):
    top, mid, bot, lipc = INKS[c]

    def body(x, y):
        w, h, hh = 200, 200, 64
        sh = lambda i: cut(x + i, y + i, w - 2 * i, h - 2 * i, 24 - i * 0.6)
        inner = sh(9.5)
        band = f'<g clip-path="url(#{clip(inner)})">'
        band += f'<path d="{inner}" fill="{grad([(0, "#33277a", 1), (1, "#1c1347", 1)])}"/>'
        band += f'<path d="M{x},{y} H{x + w} V{y + hh - 2} H{x} Z" fill="{lipc}"/>'
        band += f'<path d="M{x},{y} H{x + w} V{y + hh - 8} H{x} Z" fill="{grad([(0, top, 1), (0.5, mid, 1), (1, bot, 1)])}"/>'
        band += halftone(x + w - 9, y + hh - 8, 30, lipc, 0.55, f"M{x},{y} H{x + w} V{y + hh - 8} H{x} Z")
        band += f'<path d="M{x},{y + 12} H{x + w} V{y + 16} H{x} Z" fill="#fff" fill-opacity="0.55"/>'
        band += f'<path d="M{x},{y + hh - 2} H{x + w} V{y + hh + 3} H{x} Z" fill="{INK}"/>'
        band += halftone(x + w - 9, y + h - 9, 34, "#7a62d8", 0.55, inner) + "</g>"
        return (f'<path d="{cut(x + 2, y + 5, w, h, 24)}" fill="{INK}" fill-opacity="0.6"/><path d="{ink_outline(cut, x, y, w, h, 24)}" fill="{INK}"/>'
                f'<path d="{sh(4)}" fill="{PAPER}"/><path d="{sh(7.5)}" fill="{INK}"/>' + band)
    return body


for c_ in comps:
    key = {"WindowGold": "YELLOW", "WindowSky": "SKY", "WindowGrape": "GRAPE", "WindowRed": "CHERRY", "WindowLime": "LIME",
           "WindowNavy": "NAVYB"}.get(c_["name"])
    if key:
        c_["body"] = window(ns[key])


# ------------------------------------------------------------------------------------------------ new comic pieces
def spikes(cx, cy, rx, ry, n, depth, seed):
    r, pts = random.Random(seed), []
    for i in range(n * 2):
        a = math.pi * i / n + r.uniform(-0.045, 0.045)
        f = r.uniform(0.9, 1.06) if i % 2 == 0 else depth * r.uniform(0.94, 1.06)
        pts.append(f"{cx + rx * f * math.cos(a):.1f},{cy + ry * f * math.sin(a):.1f}")
    return "M" + " L".join(pts) + " Z"


def burst(cols, seed, n=17, at=(0.93, 0.83, 0.7)):
    def body(x, y):
        cx, cy = x + 120, y + 70
        out = f'<path d="{spikes(cx + 3, cy + 5, 114, 64, n, 0.77, seed)}" fill="{INK}" fill-opacity="0.6"/>'
        out += f'<path d="{spikes(cx, cy, 116, 66, n, 0.78, seed)}" fill="{INK}" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>'
        for f, c in zip(at, cols):
            out += f'<path d="{spikes(cx, cy, 116 * f, 66 * f, n, 0.79, seed)}" fill="{c}"/>'
        return out
    return body


comp("BurstTitle", 240, 140, burst(("#ff5a1f", "#ffd21a", "#ffffff"), 7, at=(0.955, 0.91, 0.855)), None, "behind a window title (paper)")
comp("BurstPick", 240, 140, burst(("#ff4a12", "#ff9d14", "#ffe14a"), 11, 15), None, "behind the selected choice (fire)")


def page(x, y):
    """Cream comic page for the tilted panels: paper, uneven ink frame, halftone in two corners, small ink drops."""
    w, h = 188, 188
    sh = lambda i, j=0: rpoly([(x + 9 + i, y + 3 + i), (x + w - 4 - i, y + i), (x + w - 1 - i, y + h * 0.4), (x + w - 5 - i, y + h - 11 - i),
                               (x + w - 16 - i, y + h - 2 - i), (x + 5 + i, y + h - i), (x + i, y + h * 0.6), (x + 3 + i, y + 10 + i)], 2)
    s = f'<path d="{sh(0)}" fill="{INK}" fill-opacity="0.55" transform="translate(4 6)"/><path d="{sh(0)}" fill="{INK}"/>'
    s += f'<path d="{sh(3)}" fill="#ffffff"/><path d="{sh(8)}" fill="{INK}"/><path d="{sh(11.5)}" fill="{grad([(0, "#ffffff", 1), (1, "#eeecea", 1)])}"/>'
    s += halftone(x + w - 13, y + h - 13, 42, "#8a8a94", 0.55, sh(11.5))
    for dx, dy, r in ((w - 3, 16, 3.4), (w + 1, 25, 1.7), (6, h - 6, 3.8), (15, h + 1, 1.8), (-1, h - 17, 2)):
        s += f'<path d="{circle(x + dx, y + dy, r)}" fill="{INK}"/>'
    return s


comp("Page", 200, 200, page, (52, 40, 52, 60), "cream comic page: the tilted panels")


def splat(x, y):
    r, s = random.Random(5), ""
    pts = [(x + 60 + (34 + 20 * r.random() * (i % 2)) * math.cos(i * math.pi / 11), y + 60 + (30 + 22 * r.random() * (i % 2)) * math.sin(i * math.pi / 11)) for i in range(22)]
    s = f'<path d="{rpoly(pts, 6)}" fill="#fff"/>'
    for _ in range(13):
        a, d = r.uniform(0, 6.28), r.uniform(44, 58)
        s += f'<path d="{circle(x + 60 + d * math.cos(a), y + 60 + d * math.sin(a), r.uniform(1, 4))}" fill="#fff"/>'
    return s


comp("Splat", 124, 124, splat, None, "ink splat (white, tinted)")


def speed(x, y):
    r, cx, cy, s = random.Random(3), x + 120, y + 120, ""
    for i in range(46):
        a, w0 = i * math.tau / 46 + r.uniform(-0.05, 0.05), r.uniform(0.008, 0.03)
        i0 = r.uniform(62, 88)
        s += (f"M{cx + i0 * math.cos(a):.1f},{cy + i0 * math.sin(a):.1f} L{cx + 120 * math.cos(a - w0):.1f},{cy + 120 * math.sin(a - w0):.1f} "
              f"L{cx + 120 * math.cos(a + w0):.1f},{cy + 120 * math.sin(a + w0):.1f} Z ")
    return f'<path d="{s}" fill="#fff"/>'


comp("SpeedLines", 240, 240, speed, None, "speed lines (white, tinted) behind a reveal")


def card_back(x, y):
    """The card the crate roll spins: paper gutter, night purple, a padlock in neon tube (the signs' look)."""
    w, h = 144, 187
    sh = lambda i: cut(x + i, y + i, w - 2 * i, h - 2 * i, 20 - i * 0.7)
    s = f'<path d="{ink_outline(cut, x, y, w, h, 20)}" fill="{INK}"/><path d="{sh(4)}" fill="{PAPER}"/><path d="{sh(8.5)}" fill="{INK}"/>'
    s += f'<path d="{sh(11)}" fill="{grad([(0, "#4a37a8", 1), (1, "#1d1358", 1)])}"/>'
    s += halftone(x + w - 11, y + h - 11, 90, "#150c40", 0.7, sh(11), 7)
    cx, cy = x + w / 2, y + h / 2
    lock = (f"M{cx - 31},{cy - 4} h62 a7,7 0 0 1 7,7 v40 a7,7 0 0 1 -7,7 h-62 a7,7 0 0 1 -7,-7 v-40 a7,7 0 0 1 7,-7 Z "
            f"M{cx - 21},{cy - 4} v-20 a21,21 0 0 1 42,0 v20 M{cx},{cy + 17} v13")
    tube = lambda c, t, o=1: f'<path d="{lock}" fill="none" stroke="{c}" stroke-opacity="{o}" stroke-width="{t}" stroke-linecap="round" stroke-linejoin="round"/>'
    return s + "".join(tube("#ff3fb4", t, 0.1) for t in (30, 25, 20)) + tube(INK, 15) + tube("#ff3fb4", 9) + tube("#ffe3f5", 3.6)


comp("CardBack", 156, 199, card_back, None, "card back of the crate roll")
def hex_badge(x, y):
    """Dark badge with a rim in the rarity's colour (white here, tinted: the ink stays ink)."""
    sh = lambda i: ns["hexa"](x + i, y + i, 50 - 2 * i, 54 - 2 * i, 3)
    return f'<path d="{sh(0)}" fill="{INK}"/><path d="{sh(3.2)}" fill="#ffffff"/><path d="{sh(6.6)}" fill="{INK}"/><path d="{sh(8.6)}" fill="#24243a"/>'


comp("HexBadge", 60, 64, hex_badge, None, "rarity badge (rim tinted)")


def burst_close(x, y):
    s = f'<path d="{spikes(x + 48, y + 48, 46, 46, 15, 0.74, 3)}" fill="{INK}" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>'
    for f, c in ((0.92, "#ff4a5c"), (0.84, "#d3122f")):
        s += f'<path d="{spikes(x + 48, y + 48, 46 * f, 46 * f, 15, 0.74, 3)}" fill="{c}"/>'
    return s


comp("BurstClose", 100, 100, burst_close, None, "behind the X (red)")
comp("ChipInk", 152, 60, lambda x, y: f'<path d="{ink_outline(cut, x, y, 140, 46, 9)}" fill="{INK}"/>', (20, 16, 20, 16), "plain ink chip: cash and keys on a comic screen")
comp("ButtonRoll", 176, 106, lambda x, y: chunky(cut, x, y, 164, 92, ("#ffd94a", "#ffb327", "#f2741a", "#b23a08"), 17, ow=5, lip=9), (30, 30, 34, 34), "the one big action of a comic page")


def fan(ring):
    def body(x, y):
        rr_ = lambda i: old_rrect(x + i, y + i, 90 - 2 * i, 112 - 2 * i, max(2, 10 - i))
        if ring:
            return (f'<path d="{rr_(0)} {rr_(3.2)}" fill-rule="evenodd" fill="{INK}"/><path d="{rr_(3)} {rr_(8)}" fill-rule="evenodd" fill="#ffffff"/>'
                    f'<path d="{rr_(7.6)} {rr_(9.6)}" fill-rule="evenodd" fill="{INK}"/>')
        s = f'<path d="{rr_(5)}" fill="{grad([(0, "#ffffff", 1), (0.5, "#f1f1f4", 1), (1, "#b9b9c6", 1)])}"/>'
        return s + halftone(x + 80, y + 102, 40, "#5a5a70", 0.45, rr_(9))
    return body


comp("FanCard", 98, 120, fan(True), (24, 24, 24, 24), "card frame: ink, white, ink; empty inside")
comp("FanFill", 98, 120, fan(False), (24, 24, 46, 46), "the card's face, tinted by rarity")


def frame(x, y):
    """The screen as a comic panel: paper border, ink line, speed lines and splats in the corners (the corner slices)."""
    r, n, c = random.Random(12), 240, 100
    m = lambda i: f"M{x + i},{y + i} H{x + n - i} V{y + n - i} H{x + i} Z"
    s = ""
    for sx, sy in ((0, 0), (1, 0), (0, 1), (1, 1)):  # speed lines from the two edges of each corner toward the middle
        for k in range(26):
            along, deep = r.uniform(14, c - 6), r.uniform(18, 74) * (1 if k % 3 else 1.15)
            px, py = (along, 14) if k % 2 else (14, along)
            ang = math.atan2(150 - py, 190 - px) + r.uniform(-0.08, 0.08)
            ex, ey = min(px + deep * math.cos(ang), c - 1), min(py + deep * math.sin(ang), c - 1)
            t = r.uniform(0.7, 2.0)
            q = [(px - t * math.sin(ang), py + t * math.cos(ang)), (ex, ey), (px + t * math.sin(ang), py - t * math.cos(ang))]
            q = [(x + (n - a if sx else a), y + (n - b_ if sy else b_)) for a, b_ in q]
            s += "<path d=\"M" + " L".join(f"{a:.1f},{b_:.1f}" for a, b_ in q) + f' Z" fill="{INK}" fill-opacity="0.9"/>'
    s += f'<path d="{m(0)} {m(12)}" fill-rule="evenodd" fill="#f4f1ea"/><path d="{m(11)} {m(15)}" fill-rule="evenodd" fill="{INK}"/>'
    for sx, sy in ((0, 0), (1, 0), (0, 1), (1, 1)):
        for k in range(15):
            a, b_, rad = r.uniform(2, 78), r.uniform(1, 13), abs(r.gauss(0, 1.5)) + 0.5
            if k % 2:
                a, b_ = b_, a
            if k < 2:
                a, b_, rad = r.uniform(9, 20), r.uniform(9, 20), r.uniform(4, 6.5)
            s += f'<path d="{circle(x + (n - a if sx else a), y + (n - b_ if sy else b_), min(rad, 6.5))}" fill="{INK}"/>'
    return s


comp("PageFrame", 252, 252, frame, (100, 100, 100, 100), "the whole screen as a comic panel")


def shadow_dots(x, y):
    s, cx, cy, step = [], x + 115, y + 115, 7.5
    for i in range(-16, 17):
        for j in range(-18, 19):
            px, py = cx + i * step + (step / 2 if j % 2 else 0), cy + j * step * 0.87
            d = math.hypot(px - cx, py - cy) / 114
            rad = 5.4 * min(1, (1 - d) * 1.9)
            if rad > 0.5:
                s.append(circle(px, py, rad))
    return f'<path d="{" ".join(s)}" fill="{INK}" fill-opacity="0.92"/>'


comp("ShadowDots", 240, 240, shadow_dots, None, "a thing's shadow on the ground, in halftone")


def paper(x, y):
    """A window's body in the same box and slices as Panel: ink, white gutter, ink line, paper, dots in one corner."""
    w, h = 92, 90
    sh = lambda i: cut(x + i, y + i, w - 2 * i, h - 2 * i, 20 - i * 0.6)
    s = f'<path d="{cut(x + 2, y + 5, w, h, 20)}" fill="{INK}" fill-opacity="0.6"/><path d="{ink_outline(cut, x, y, w, h, 20)}" fill="{INK}"/>'
    s += f'<path d="{sh(3.5)}" fill="#ffffff"/><path d="{sh(7)}" fill="{INK}"/><path d="{sh(9.3)}" fill="#f6f4ef"/>'
    return s + halftone(x + w - 9, y + h - 9, 26, "#8a8a94", 0.5, sh(9.3))


comp("Paper", 104, 104, paper, (30, 30, 30, 32), "a window's body: a straight comic page")


def sun(x, y):
    """The clock's sun: a small comic burst with a round face."""
    s = f'<path d="{spikes(x + 40, y + 40, 38, 38, 11, 0.7, 5)}" fill="{INK}" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>'
    s += f'<path d="{spikes(x + 40, y + 40, 34, 34, 11, 0.7, 5)}" fill="#ff8f0f"/><path d="{circle(x + 40, y + 40, 21)}" fill="{INK}"/>'
    return s + f'<path d="{circle(x + 40, y + 40, 17.5)}" fill="#ffd21a"/><path d="{circle(x + 35, y + 34, 5.5)}" fill="#fff6a8"/>'


def moon(x, y):
    """The clock's moon: an inked crescent."""
    c = lambda r0, r1, dx: (f"M{x + 40 + dx * 0.55:.1f},{y + 40 - r0:.1f} A{r0},{r0} 0 1 0 {x + 40 + r0:.1f},{y + 40 + dx * 0.55:.1f} "
                            f"A{r1},{r1} 0 0 1 {x + 40 + dx * 0.55:.1f},{y + 40 - r0:.1f} Z")
    s = f'<path d="{c(33, 24, 10)}" fill="{INK}" stroke="{INK}" stroke-width="9" stroke-linejoin="round"/><path d="{c(33, 24, 10)}" fill="#dfe6ff"/>'
    return s + "".join(f'<path d="{circle(x + a, y + b, r)}" fill="#9aa6e0"/>' for a, b, r in ((21, 44, 4.5), (33, 60, 3.5), (24, 30, 2.8)))


comp("Sun", 84, 84, sun, None, "the clock by day")
comp("Moon", 84, 84, moon, None, "the clock by night")


# ---- the city signs (2026-12-23, developer: "Not really a big fan of the explosion kind of GUI where the text lies on it. I wanted it
# to be more grounded city vibe"; pick "Neon sign"). They take the place of BurstTitle, BurstPick and BurstClose.
def soften(d, colour, blur, op=1.0, width=0):
    f = uid("f")
    defs.append(f'<filter id="{f}" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="{blur}"/></filter>')
    paint = f'fill="none" stroke="{colour}" stroke-width="{width}"' if width else f'fill="{colour}"'
    return f'<path d="{d}" {paint} opacity="{op}" filter="url(#{f})"/>'


def bolt(x, y, r=2.6):
    return (f'<path d="{circle(x, y, r + 1.4)}" fill="{INK}"/><path d="{circle(x, y, r)}" fill="#a9aec0"/>'
            f'<path d="{circle(x - 0.7, y - 0.8, r * 0.42)}" fill="#f2f4fa"/>')


SIGN = (190, 86)


def neon_sign(x, y):
    """A shop sign: dark box, four bolts, the neon tube's pale core. NeonGlow lies over it in the menu's colour."""
    w, h = SIGN
    r = lambda i, k=13: old_rrect(x + i, y + i, w - 2 * i, h - 2 * i, max(2, k - i * 0.6))
    s = f'<path d="{old_rrect(x + 3, y + 6, w, h, 13)}" fill="{INK}" fill-opacity="0.55"/><path d="{r(0)}" fill="{INK}"/>'
    s += f'<path d="{r(3.6)}" fill="#3a2c6e"/><path d="{old_rrect(x + 3.6, y + 5.6, w - 7.2, h - 9.2, 10)}" fill="{grad([(0, "#20164a", 1), (1, "#130c30", 1)])}"/>'
    s += f'<path d="{r(12.5)} {r(17.5)}" fill-rule="evenodd" fill="{INK}" fill-opacity="0.75"/><path d="{r(13.6)} {r(16.4)}" fill-rule="evenodd" fill="#ffffff"/>'
    return s + "".join(bolt(x + a, y + b) for a in (9.2, w - 9.2) for b in (9.2, h - 9.2))


def neon_glow(x, y):
    """The tube's light, white (tinted in the game): 16 past the sign on every side, a breath of it on the box behind the words."""
    w, h = SIGN
    x, y = x + 16, y + 16
    ring = lambda i: old_rrect(x + i, y + i, w - 2 * i, h - 2 * i, max(2, 13 - i * 0.6))
    s = "".join(f'<path d="M{a},{b} h1 v1 h-1 Z" fill="#ffffff" fill-opacity="0.012"/>' for a in (x - 16, x + w + 15) for b in (y - 16, y + h + 15))
    s += f'<path d="{ring(17)}" fill="#ffffff" fill-opacity="0.09"/>'
    return s + soften(ring(15), "#ffffff", 7, 0.8, 9) + soften(ring(15), "#ffffff", 2.2, 0.95, 5) + f'<path d="{ring(13.2)} {ring(16.8)}" fill-rule="evenodd" fill="#ffffff" fill-opacity="0.5"/>'


def sign_chain(x, y):
    """What a sign hangs from: three links, seen flat and on edge."""
    s = ""
    for i, b in enumerate((0, 15, 30, 45)):
        if i % 2:
            s += f'<path d="{old_rrect(x + 5, y + b - 3, 6, 20, 3)}" fill="{INK}"/><path d="{old_rrect(x + 6.8, y + b - 1.2, 2.4, 16.4, 1.2)}" fill="#a9aec0"/>'
        else:
            s += (f'<path d="{old_rrect(x, y + b, 16, 19, 8)} {old_rrect(x + 5.6, y + b + 5.6, 4.8, 7.8, 2.4)}" fill-rule="evenodd" fill="{INK}"/>'
                  f'<path d="{old_rrect(x + 1.7, y + b + 1.7, 12.6, 15.6, 6.3)} {old_rrect(x + 4, y + b + 4, 8, 11, 4)}" fill-rule="evenodd" fill="#8d93a8"/>')
    return s


def sign_tag(x, y):
    """A small yellow road plate for a word: BEST VALUE, FREE."""
    w, h = 116, 52
    r = lambda i: old_rrect(x + i, y + i, w - 2 * i, h - 2 * i, max(2, 9 - i * 0.7))
    s = f'<path d="{old_rrect(x + 2, y + 4, w, h, 9)}" fill="{INK}" fill-opacity="0.55"/><path d="{r(0)}" fill="{INK}"/><path d="{r(3.4)}" fill="{grad([(0, "#ffd83a", 1), (1, "#ffab14", 1)])}"/>'
    s += f'<path d="{r(6)} {r(8)}" fill-rule="evenodd" fill="{INK}"/>'
    return s


def lamp_glow(x, y):
    """Street lamp light behind the picked thing (in the place of the fire burst)."""
    g = uid("g")
    stops = ((0, 1), (0.5, 0.95), (0.68, 0.6), (0.84, 0.2), (1, 0))
    defs.append(f'<radialGradient id="{g}">' + "".join(f'<stop offset="{o}" stop-color="#ffd564" stop-opacity="{a}"/>' for o, a in stops) + "</radialGradient>")
    return f'<ellipse cx="{x + 118}" cy="{y + 69}" rx="118" ry="69" fill="url(#{g})"/>'


def road_sign(x, y):
    """The X: a red eight sided road sign."""
    c, oct_ = 46, lambda r, dx=0, dy=0: "M" + " L".join(f"{x + 46 + dx + r * math.cos(math.pi / 8 + i * math.pi / 4):.1f},{y + 46 + dy + r * math.sin(math.pi / 8 + i * math.pi / 4):.1f}" for i in range(8)) + " Z"
    s = f'<path d="{oct_(44, 2, 5)}" fill="{INK}" fill-opacity="0.55"/><path d="{oct_(46)}" fill="{INK}" stroke="{INK}" stroke-width="2" stroke-linejoin="round"/>'
    s += f'<path d="{oct_(41.5)}" fill="#ffffff"/><path d="{oct_(36.8)}" fill="{grad([(0, "#f0384c", 1), (1, "#c30f2b", 1)])}"/>'
    cross = f"M{x + 32},{y + 32} L{x + 60},{y + 60} M{x + 60},{y + 32} L{x + 32},{y + 60}"
    return s + f'<path d="{cross}" stroke="{INK}" stroke-width="16.5" stroke-linecap="round"/><path d="{cross}" stroke="#ffffff" stroke-width="8.6" stroke-linecap="round"/>'


comp("NeonSign", 204, 104, neon_sign, (34, 30, 34, 30), "behind a title: a dark shop sign")
comp("NeonGlow", 230, 126, neon_glow, (52, 48, 52, 48), "over NeonSign, tinted: its tube's light")
comp("SignChain", 24, 72, sign_chain, None, "a street screen's title hangs from two of these")
comp("SignTag", 128, 66, sign_tag, (22, 20, 22, 20), "a word on a yellow plate")
comp("LampGlow", 240, 142, lamp_glow, None, "behind the selected choice")
comp("RoadSign", 100, 104, road_sign, None, "the X")


def build():
    PAD, W = ns["PAD"], 1200
    cells, x, y, rowh = [], 0, 0, 0
    for c in comps:
        cw, ch = c["w"] + 2 * PAD, c["h"] + 2 * PAD
        if x + cw > W:
            x, y, rowh = 0, y + rowh, 0
        cells.append((c, x, y, cw, ch)); x += cw; rowh = max(rowh, ch)
    H = y + rowh
    bodies = "".join(f'<g>{c["body"](cx + PAD, cy + PAD)}</g>' for c, cx, cy, _, _ in cells)
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{"".join(defs)}</defs>{bodies}</svg>'
    swap = {o.lower(): n for old, new in INKS.items() for o, n in zip(old, new) if o.startswith("#")} | NIGHT
    svg = re.sub(r"#[0-9a-fA-F]{6}", lambda m: swap.get(m[0].lower(), m[0]) if m[0] not in FINAL else m[0], svg)
    open("ui3_sheet.html", "w").write(f"<!doctype html><html><head><style>html,body{{margin:0;background:transparent}}</style></head><body>{svg}</body></html>")
    meta = [{"name": c["name"], "x": cx, "y": cy, "w": cw, "h": ch, "slice": c["slice"], "note": c["note"]} for c, cx, cy, cw, ch in cells]
    json.dump({"width": W, "height": H, "scale": 4, "pad": PAD, "slices": meta}, open("ui3_slices.json", "w"), indent=1)
    old = {s["name"]: (s["w"], s["h"], s["slice"]) for s in json.load(open("ui2_slices.json"))["slices"]}
    new = {s["name"]: (s["w"], s["h"], s["slice"]) for s in meta}
    assert all(json.loads(json.dumps(new[n])) == list(v) for n, v in old.items()), "a piece changed its name, size or slice"
    print(W, H, len(meta), "pieces;", sorted(set(new) - set(old)), "are new")


build()
