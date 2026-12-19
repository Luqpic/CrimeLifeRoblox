"""CrimeLife UI 2.0 (2026-12-19 overhaul): "Midnight Candy". Midnight navy surfaces, candy colours with one job each
(yellow = cash and the main action, lime = confirm, cherry = danger and police, sky = info and navigation, grape =
premium and rare), thick ink outlines, a chunky bottom lip, a gloss band and a corner glint. Buttons and tags lean
forward (a rounded parallelogram): the heist-in-motion shape that sets CrimeLife apart. Drawn as SVG, rendered at 4x
by headless Chrome (render2.sh), cut into PNG slices by crop.py (ui2 mode). Piece names match UI.Kit.PIECES, so every
GUI the kit already skins takes the new look; new pieces are added to the same table.
usage: python ui2.py -> ui2_sheet.html, ui2_slices.json
"""
import json
import math

INK = "#0a1030"        # outline
OW = 5                 # outline weight at 1x (the developer's "thicker outlines", 2026-12-01)

# (top, mid, bottom, lip)
YELLOW = ("#fff48a", "#ffd22e", "#ffa21a", "#b35500")
LIME = ("#ecff8c", "#a4ec3c", "#4fc12a", "#1d6a10")
CHERRY = ("#ffa3b1", "#ff4f6b", "#df1f42", "#760a24")
SKY = ("#a6e8ff", "#3fb9ff", "#1a7cf0", "#0a3a8c")
GRAPE = ("#e6b0ff", "#b45cff", "#7a2ce4", "#390d7e")
NAVYB = ("#6683e0", "#4363c2", "#2c4596", "#122258")
GREY = ("#e6eaf3", "#b8c0d3", "#8890a9", "#3a4058")
WHITE = ("#ffffff", "#f0f2f8", "#c6cbdb", "#3a3f58")
PANEL = ("#2d4390", "#22357a", "#182866", "#0c1644")
CARD = ("#34509e", "#2b448d", "#22397a", "#10204f")
CYAN = SKY

defs = []
_id = [0]


def uid(p):
    _id[0] += 1
    return f"{p}{_id[0]}"


def grad(stops, vertical=True):
    gid = uid("g")
    x2, y2 = ("0", "1") if vertical else ("1", "0")
    s = "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)
    defs.append(f'<linearGradient id="{gid}" x1="0" y1="0" x2="{x2}" y2="{y2}">{s}</linearGradient>')
    return f"url(#{gid})"


def rgrad(stops):
    gid = uid("r")
    s = "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops)
    defs.append(f'<radialGradient id="{gid}" cx="0.5" cy="0.5" r="0.5">{s}</radialGradient>')
    return f"url(#{gid})"


def rpoly(pts, r):
    """A closed polygon with every corner rounded by r (quadratic corners)."""
    n = len(pts)
    out = []
    for i in range(n):
        p0, p1, p2 = pts[i - 1], pts[i], pts[(i + 1) % n]
        def toward(a, b):
            dx, dy = b[0] - a[0], b[1] - a[1]
            d = math.hypot(dx, dy) or 1
            t = min(r / d, 0.5)
            return (a[0] + dx * t, a[1] + dy * t)
        a, b = toward(p1, p0), toward(p1, p2)
        out.append(("L" if out else "M") + f"{a[0]:.2f},{a[1]:.2f} Q{p1[0]:.2f},{p1[1]:.2f} {b[0]:.2f},{b[1]:.2f}")
    return " ".join(out) + " Z"


def rrect(x, y, w, h, r):
    r = max(0, min(r, w / 2, h / 2))
    return (f"M{x+r},{y} H{x+w-r} A{r},{r} 0 0 1 {x+w},{y+r} V{y+h-r} A{r},{r} 0 0 1 {x+w-r},{y+h} "
            f"H{x+r} A{r},{r} 0 0 1 {x},{y+h-r} V{y+r} A{r},{r} 0 0 1 {x+r},{y} Z")


def circle(cx, cy, r):
    return f"M{cx-r},{cy} A{r},{r} 0 1 0 {cx+r},{cy} A{r},{r} 0 1 0 {cx-r},{cy} Z"


# shape functions: (x, y, w, h, k) -> path
def rr(x, y, w, h, k):
    return rrect(x, y, w, h, k)


def lean(x, y, w, h, k):
    """The CrimeLife cut: diagonal cuts on the top-left and bottom-right corners (27 % of the height), the other two
    rounded. Every cut sits inside a 9-slice corner, so the piece stretches to any size without bending."""
    c = h * 0.36
    r = min(k, 5)
    return rpoly([(x + c, y), (x + w, y), (x + w, y + h - c), (x + w - c, y + h), (x, y + h), (x, y + c)], r)


def ci(x, y, w, h, k):
    return circle(x + w / 2, y + h / 2, min(w, h) / 2)


def hexa(x, y, w, h, k):
    cx, cy = x + w / 2, y + h / 2
    pts = [(cx + w / 2 * math.cos(math.radians(a)), cy + h / 2 * math.sin(math.radians(a))) for a in range(-90, 270, 60)]
    return rpoly(pts, k)


def chunky(shape, x, y, w, h, colors, k, ow=OW, lip=5, gloss=0.3, shadow=True, glint=True, outline=INK):
    """A candy body: soft drop shadow, ink outline, darker lip at the bottom, 3-stop body gradient, a gloss band on the
    top half, a light inner rim and a small corner glint (top left)."""
    top, mid, bot, lipc = colors
    p = []
    if shadow:
        p.append(f'<path d="{shape(x, y + 3.5, w, h, k)}" fill="#000" fill-opacity="0.32"/>')
    p.append(f'<path d="{shape(x, y, w, h, k)}" fill="{outline}"/>')
    ix, iy, iw, ih, ik = x + ow, y + ow, w - 2 * ow, h - 2 * ow, max(0, k - ow * 0.75)
    p.append(f'<path d="{shape(ix, iy, iw, ih, ik)}" fill="{lipc}"/>')
    p.append(f'<path d="{shape(ix, iy, iw, ih - lip, ik)}" fill="{grad([(0, top, 1), (0.5, mid, 1), (1, bot, 1)])}"/>')
    if gloss:
        gl = grad([(0, "#ffffff", gloss), (0.6, "#ffffff", gloss * 0.25), (1, "#ffffff", 0)])
        p.append(f'<path d="{shape(ix + 2.5, iy + 2, iw - 5, (ih - lip) * 0.5, max(0, ik - 2))}" fill="{gl}"/>')
    rim = grad([(0, "#ffffff", 0.6), (0.4, "#ffffff", 0.12), (1, "#ffffff", 0)])
    p.append(f'<path d="{shape(ix + 1, iy + 1, iw - 2, ih - lip - 2, max(0, ik - 1))}" fill="none" stroke="{rim}" stroke-width="1.6"/>')
    if glint and iw > 26 and ih > 22:
        gx, gy = ix + max(7, ik * 0.55) + (ih * 0.36 if shape in (lean, tabshape) else 0) * 0.8, iy + 4.5
        p.append(f'<path d="{rrect(gx, gy, 9, 3.4, 1.7)}" fill="#fff" fill-opacity="0.9"/>'
                 f'<path d="{circle(gx + 12.5, gy + 1.7, 1.7)}" fill="#fff" fill-opacity="0.9"/>')
    return "".join(p)


comps = []
PAD = 6


def comp(name, w, h, body, slice_=None, note=""):
    comps.append({"name": name, "w": w, "h": h, "body": body, "slice": slice_, "note": note})


# ---------------------------------------------------------------------------------------------------- surfaces
def panel(x, y):
    s = chunky(rr, x, y, 92, 90, PANEL, 22, lip=6, gloss=0.08, glint=False)
    # an inner hairline frame: the "inset glass" edge of a premium window
    s += f'<path d="{rrect(x + 10, y + 10, 72, 64, 13)}" fill="none" stroke="#5f7fe0" stroke-opacity="0.35" stroke-width="1.2"/>'
    return s


comp("Panel", 104, 104, panel, (30, 30, 30, 32), "window and modal body")
comp("Card", 72, 72, lambda x, y: chunky(rr, x, y, 60, 58, CARD, 14, ow=4, lip=4, gloss=0.07, shadow=False, glint=False),
     (20, 20, 20, 22), "rows, list items and tiles inside a window")


def well(x, y):
    return (f'<path d="{rrect(x, y, 48, 48, 12)}" fill="{INK}"/>'
            f'<path d="{rrect(x + 4.5, y + 4.5, 39, 39, 8)}" fill="{grad([(0, "#0c1538", 1), (1, "#172456", 1)])}"/>'
            f'<path d="{rrect(x + 4.5, y + 4.5, 39, 9, 8)}" fill="#000" fill-opacity="0.28"/>'
            f'<path d="{rrect(x + 4.5, y + 4.5, 39, 39, 8)}" fill="none" stroke="#4a64b8" stroke-opacity="0.5" stroke-width="1"/>')


comp("Well", 60, 60, well, (16, 16, 16, 16), "recessed: inputs, bar tracks, value boxes, previews")


def hudcard(x, y):
    return (f'<path d="{rrect(x, y + 3, 92, 76, 18)}" fill="#000" fill-opacity="0.25"/>'
            f'<path d="{rrect(x, y, 92, 76, 18)}" fill="{INK}" fill-opacity="0.92"/>'
            f'<path d="{rrect(x + 4.5, y + 4.5, 83, 67, 13.5)}" fill="{grad([(0, "#24387e", 0.94), (1, "#142152", 0.94)])}"/>'
            f'<path d="{rrect(x + 5.5, y + 5.5, 81, 30, 12)}" fill="#fff" fill-opacity="0.05"/>'
            f'<path d="{rrect(x + 4.5, y + 4.5, 83, 67, 13.5)}" fill="none" stroke="#5f7fe0" stroke-opacity="0.55" stroke-width="1.4"/>')


comp("HudCard", 104, 88, hudcard, (24, 24, 24, 24), "HUD card: quest tracker, toasts, heist widgets")


def chip(x, y):
    # resource chip (cash, XP): ink pill with a darker well, room for an icon disc on the left
    return (f'<path d="{lean(x, y + 3, 140, 44, 16)}" fill="#000" fill-opacity="0.3"/>'
            f'<path d="{lean(x, y, 140, 44, 16)}" fill="{INK}"/>'
            f'<path d="{lean(x + 4.5, y + 4.5, 131, 35, 12)}" fill="{grad([(0, "#22357a", 1), (1, "#14204f", 1)])}"/>'
            f'<path d="{lean(x + 5.5, y + 5.5, 129, 14, 10)}" fill="#fff" fill-opacity="0.07"/>')


comp("Chip", 152, 56, chip, (30, 20, 30, 22), "resource chip: cash, XP, keys")

# ---------------------------------------------------------------------------------------------------- buttons
BTN = (("ButtonGold", YELLOW), ("ButtonLime", LIME), ("ButtonRed", CHERRY), ("ButtonNavy", NAVYB), ("ButtonGrey", GREY),
       ("ButtonSky", SKY), ("ButtonGrape", GRAPE), ("ButtonWhite", WHITE))
for nm, col in BTN:
    comp(nm, 172, 64, (lambda c: lambda x, y: chunky(lean, x, y, 160, 52, c, 13, lip=6))(col), (30, 25, 30, 28),
         "main button (leaning)")
PILL = (("PillGold", YELLOW), ("PillLime", LIME), ("PillRed", CHERRY), ("PillNavy", NAVYB), ("PillSky", SKY),
        ("PillGrape", GRAPE), ("PillWhite", WHITE))
for nm, col in PILL:
    comp(nm, 132, 56, (lambda c: lambda x, y: chunky(rr, x, y, 120, 44, c, 22, lip=5))(col), (26, 20, 26, 24),
         "rounded secondary button")
SQ = (("SquareNavy", NAVYB), ("SquareGold", YELLOW), ("SquareSky", SKY), ("SquareGrape", GRAPE), ("SquareRed", CHERRY),
      ("SquareLime", LIME))
for nm, col in SQ:
    comp(nm, 88, 88, (lambda c: lambda x, y: chunky(rr, x, y, 76, 74, c, 22, lip=6))(col), (26, 26, 26, 28),
         "icon button (HUD and menu)")
comp("Slot", 76, 76, lambda x, y: chunky(rr, x, y, 64, 62, CARD, 15, lip=5, gloss=0.1, glint=False), (20, 20, 20, 22), "hotbar slot")
comp("SlotSelected", 76, 76, lambda x, y: chunky(rr, x, y, 64, 62, CARD, 15, lip=5, gloss=0.1, glint=False, outline="#ffc21f", ow=5.5),
     (20, 20, 20, 22), "hotbar slot, selected (yellow rim)")
comp("SlotWhite", 76, 76, lambda x, y: chunky(rr, x, y, 64, 62, WHITE, 15, lip=5, gloss=0.14, glint=False), (20, 20, 20, 22), "tintable tile")
for nm, col in (("RoundRed", CHERRY), ("RoundLime", LIME), ("RoundNavy", NAVYB), ("RoundSky", SKY), ("RoundGold", YELLOW)):
    comp(nm, 60, 60, (lambda c: lambda x, y: chunky(ci, x, y, 48, 48, c, 0, lip=4, glint=False))(col), None, "round button base")


def close_btn(x, y):
    s = chunky(ci, x, y, 48, 48, CHERRY, 0, lip=4, glint=False)
    cx, cy, d = x + 24, y + 22, 6
    xs = f"M{cx-d},{cy-d} L{cx+d},{cy+d} M{cx+d},{cy-d} L{cx-d},{cy+d}"
    return s + (f'<path d="{xs}" stroke="{INK}" stroke-width="9" stroke-linecap="round"/>'
                f'<path d="{xs}" stroke="#fff" stroke-width="4" stroke-linecap="round"/>')


comp("Close", 60, 60, close_btn, None, "close button (X)")


def tabshape(x, y, w, h, k):
    """A tab: the top-left cut only, open flat bottom (it stands on its window)."""
    c = h * 0.3
    return rpoly([(x + c, y), (x + w, y), (x + w, y + h), (x, y + h), (x, y + c)], min(k, 7))


comp("TabOn", 140, 52, lambda x, y: chunky(tabshape, x, y, 128, 46, SKY, 12, lip=4, gloss=0.3, shadow=False), (24, 20, 24, 8), "selected tab")
comp("TabOff", 140, 52, lambda x, y: chunky(tabshape, x, y, 128, 46, ("#2a3d84", "#22346f", "#1b2a5e", "#0e1844"), 12, lip=4,
                                            gloss=0.12, shadow=False, glint=False), (24, 20, 24, 8), "tab")

# ---------------------------------------------------------------------------------------------------- bars


def track(x, y):
    return (f'<path d="{rrect(x, y, 192, 24, 12)}" fill="{INK}"/>'
            f'<path d="{rrect(x + 4.5, y + 4.5, 183, 15, 7.5)}" fill="{grad([(0, "#0a1232", 1), (1, "#18255a", 1)])}"/>'
            f'<path d="{rrect(x + 4.5, y + 4.5, 183, 5, 2.5)}" fill="#000" fill-opacity="0.32"/>')


comp("BarTrack", 204, 36, track, (14, 11, 14, 12), "bar track")


def fill(c):
    top, mid, bot, lipc = c

    def body(x, y):
        return (f'<path d="{rrect(x, y, 188, 20, 10)}" fill="{INK}"/>'
                f'<path d="{rrect(x + 3, y + 3, 182, 14, 7)}" fill="{grad([(0, top, 1), (0.5, mid, 1), (1, bot, 1)])}"/>'
                f'<path d="{rrect(x + 6, y + 4.5, 176, 4.5, 2.2)}" fill="#fff" fill-opacity="0.5"/>'
                f'<path d="{rrect(x + 3, y + 12.5, 182, 4.5, 2.2)}" fill="{lipc}" fill-opacity="0.4"/>')
    return body


for nm, col in (("FillGold", YELLOW), ("FillLime", LIME), ("FillRed", CHERRY), ("FillCyan", SKY), ("FillGrape", GRAPE),
                ("FillWhite", GREY)):
    comp(nm, 200, 32, fill(col), (12, 9, 12, 10), "bar fill")

# ---------------------------------------------------------------------------------------------------- badges, tags


def level_badge(x, y):
    # the level badge: a sky hexagon in a yellow rim (number on top)
    s = chunky(hexa, x, y, 54, 60, YELLOW, 8, lip=0, gloss=0.3, glint=False)
    s += f'<path d="{hexa(x + 8, y + 8.5, 38, 43, 6)}" fill="{grad([(0, "#59c7ff", 1), (0.55, "#1f86ef", 1), (1, "#1456c2", 1)])}" stroke="{INK}" stroke-width="3.5"/>'
    s += f'<path d="{hexa(x + 12, y + 12, 30, 17, 5)}" fill="#fff" fill-opacity="0.18"/>'
    return s


comp("ShieldBadge", 66, 72, level_badge, None, "level badge (number on top)")
comp("Tag", 128, 36, lambda x, y: chunky(lean, x, y, 120, 28, WHITE, 8, ow=4, lip=3, gloss=0.25, shadow=False, glint=False),
     (18, 12, 18, 14), "rarity tag, tinted per rarity")


def plate(x, y):
    return (f'<path d="{rrect(x, y, 120, 36, 18)}" fill="{INK}" fill-opacity="0.92"/>'
            f'<path d="{rrect(x + 4.5, y + 4.5, 111, 27, 13.5)}" fill="{grad([(0, "#2a3f86", 0.96), (1, "#16235a", 0.96)])}"/>'
            f'<path d="{rrect(x + 5.5, y + 5.5, 109, 11, 6)}" fill="#fff" fill-opacity="0.08"/>')


comp("Plate", 132, 48, plate, (22, 17, 22, 18), "overhead name plate, small value pill")


def ring(colors):
    def body(x, y):
        return (chunky(ci, x, y, 52, 52, YELLOW, 0, lip=0, gloss=0.25, glint=False) +
                f'<path d="{circle(x + 26, y + 25.5, 18.5)}" fill="{grad([(0, colors[0], 1), (1, colors[1], 1)])}" stroke="{INK}" stroke-width="3.5"/>'
                f'<path d="{circle(x + 26, y + 19, 10)}" fill="#fff" fill-opacity="0.14"/>')
    return body


comp("RingOpen", 64, 64, ring(("#4fc0ff", "#1a62d0")), None, "robbery badge: open")
comp("RingActive", 64, 64, ring(("#ff6f84", "#c4173a")), None, "robbery badge: being robbed")
comp("RingSealed", 64, 64, ring(("#6a7290", "#323a56")), None, "robbery badge: sealed")


def star(filled):
    def body(x, y):
        pts = []
        cx, cy, R, r = x + 16, y + 17, 15, 7
        for i in range(10):
            a = -math.pi / 2 + i * math.pi / 5
            rad = R if i % 2 == 0 else r
            pts.append((cx + rad * math.cos(a), cy + rad * math.sin(a)))
        d = rpoly(pts, 1.6)
        fillc = grad([(0, "#fff5a8", 1), (0.5, "#ffcf2e", 1), (1, "#ff9a12", 1)]) if filled else "#26366e"
        return (f'<path d="{d}" fill="{INK}" stroke="{INK}" stroke-width="8" stroke-linejoin="round"/>'
                f'<path d="{d}" fill="{fillc}"/>' + (f'<path d="{circle(cx - 3, cy - 4, 2.2)}" fill="#fff" fill-opacity="0.85"/>' if filled else ""))
    return body


comp("StarOn", 40, 40, star(True), None, "wanted star")
comp("StarOff", 40, 40, star(False), None, "wanted star, empty")


def tooltip(x, y):
    return (f'<path d="{rrect(x, y, 96, 72, 14)}" fill="{INK}"/>'
            f'<path d="{rrect(x + 4.5, y + 4.5, 87, 63, 9.5)}" fill="{grad([(0, "#ffffff", 1), (1, "#dfe5f6", 1)])}"/>')


comp("Tooltip", 104, 80, tooltip, (20, 20, 20, 20), "light tooltip")


def toggle(on):
    def body(x, y):
        c = LIME if on else ("#3d4f8e", "#2e3f78", "#223163", "#0e1844")
        base = chunky(rr, x, y, 88, 40, c, 20, lip=4, gloss=0.25, glint=False)
        kx = x + (68 if on else 20)
        return base + chunky(ci, kx - 17, y + 1.5, 34, 34, WHITE, 0, ow=4, lip=3, gloss=0.4, shadow=False, glint=False)
    return body


comp("ToggleOn", 100, 52, toggle(True), None, "toggle on")
comp("ToggleOff", 100, 52, toggle(False), None, "toggle off")
comp("Knob", 48, 48, lambda x, y: chunky(ci, x, y, 36, 36, WHITE, 0, ow=4, lip=3, gloss=0.4, glint=False), None, "slider knob")


def ribbon(c):
    top, mid, bot, lipc = c

    def body(x, y):
        tail = lipc
        tails = (f'<path d="M{x},{y + 14} H{x + 34} V{y + 48} H{x} L{x + 11},{y + 31} Z" fill="{tail}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
                 f'<path d="M{x + 250},{y + 14} H{x + 216} V{y + 48} H{x + 250} L{x + 239},{y + 31} Z" fill="{tail}" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
        return tails + chunky(lean, x + 18, y, 214, 50, c, 12, lip=6, gloss=0.34)
    return body


for nm, col in (("Ribbon", YELLOW), ("RibbonGrape", GRAPE), ("RibbonRed", CHERRY), ("RibbonSky", SKY), ("RibbonLime", LIME)):
    comp(nm, 262, 62, ribbon(col), (62, 24, 62, 28), "title ribbon (window header)")


def divider(x, y):
    g = grad([(0, "#ffd22e", 0.1), (0.5, "#fff48a", 1), (1, "#ffd22e", 0.1)], vertical=False)
    return (f'<path d="M{x},{y + 4} H{x + 200}" stroke="{INK}" stroke-opacity="0.9" stroke-width="9" stroke-linecap="round"/>'
            f'<path d="M{x + 1},{y + 4} H{x + 199}" stroke="{g}" stroke-width="3.5" stroke-linecap="round"/>')


comp("Divider", 212, 14, divider, (20, 2, 20, 2), "divider")


def burst(x, y):
    # reward sunburst: 16 soft rays, white so it tints per rarity
    cx, cy, R = x + 120, y + 120, 120
    s = f'<path d="{circle(cx, cy, R)}" fill="{rgrad([(0, "#fff", 0.55), (0.45, "#fff", 0.18), (1, "#fff", 0)])}"/>'
    for i in range(16):
        a0, a1 = math.radians(i * 22.5 - 4.5), math.radians(i * 22.5 + 4.5)
        s += (f'<path d="M{cx},{cy} L{cx + R * math.cos(a0):.1f},{cy + R * math.sin(a0):.1f} '
              f'L{cx + R * math.cos(a1):.1f},{cy + R * math.sin(a1):.1f} Z" fill="{rgrad([(0, "#fff", 0.7), (1, "#fff", 0)])}"/>')
    return s


comp("Burst", 252, 252, burst, None, "reward sunburst (white, tinted)")


# ---------------------------------------------------------------------------------------------------- UI 2.1 (2026-12-20)
# The developer's full redesign: windows with a header bar (icon, title, square close), big labelled top buttons, labelled
# icon tiles, a ticket promo card, round medallions, a + square, chevron banners. Style from the four sheets.
def header(c):
    top, mid, bot, lipc = c
    def body(x, y):
        w, h = 228, 60  # (UI 2.1 fix: 240 wide so the 4x png stays under Roblox's 1024 px, or its slice shifts)
        s = f'<path d="{rrect(x, y + 4, w, h, 14)}" fill="#000" fill-opacity="0.3"/>'
        s += f'<path d="{rrect(x, y, w, h, 14)}" fill="{INK}"/>'
        rimc = "#fff1a6" if c is YELLOW else "#ffd22e"
        s += f'<path d="{rrect(x + 4.5, y + 4.5, w - 9, h - 9, 10)}" fill="{rimc}"/>'
        s += f'<path d="{rrect(x + 8, y + 8, w - 16, h - 16, 7)}" fill="{lipc}"/>'
        s += f'<path d="{rrect(x + 8, y + 8, w - 16, h - 21, 7)}" fill="{grad([(0, top, 1), (0.5, mid, 1), (1, bot, 1)])}"/>'
        s += f'<path d="{rrect(x + 10, y + 10, w - 20, (h - 21) * 0.45, 5)}" fill="#fff" fill-opacity="0.28"/>'
        return s
    return body


for nm, col in (("HeaderGold", YELLOW), ("HeaderSky", SKY), ("HeaderGrape", GRAPE), ("HeaderRed", CHERRY), ("HeaderLime", LIME),
                ("HeaderNavy", NAVYB)):
    comp(nm, 240, 72, header(col), (30, 26, 30, 30), "window header bar (gold rim)")


def close_square(x, y):
    s = chunky(rr, x, y, 50, 50, CHERRY, 11, lip=5, glint=False)
    cx, cy, d = x + 25, y + 22, 8
    xs = f"M{cx-d},{cy-d} L{cx+d},{cy+d} M{cx+d},{cy-d} L{cx-d},{cy+d}"
    return s + (f'<path d="{xs}" stroke="{INK}" stroke-width="10" stroke-linecap="round"/>'
                f'<path d="{xs}" stroke="#fff" stroke-width="4.5" stroke-linecap="round"/>')


comp("CloseSquare", 62, 62, close_square, None, "square close (header bar)")


def trap(x, y, w, h, k):
    """Sheet 1's chunky top-bar button: the top edge a little wider than the bottom."""
    s = h * 0.09
    return rpoly([(x, y), (x + w, y), (x + w - s, y + h), (x + s, y + h)], min(k, 9))


for nm, col in (("TopGold", YELLOW), ("TopSky", SKY), ("TopGrape", GRAPE), ("TopLime", LIME), ("TopRed", CHERRY)):
    comp(nm, 232, 80, (lambda c: lambda x, y: chunky(trap, x, y, 220, 68, c, 10, lip=8, gloss=0.32))(col), (34, 28, 34, 32),
         "big top-bar button")


def tile(c):
    top, mid, bot, lipc = c
    def body(x, y):
        w, h = 84, 84
        s = chunky(rr, x, y, w, h, c, 16, lip=6, gloss=0.22)
        # the word band: a darker strip across the bottom inside the rim
        s += f'<path d="M{x + 5},{y + h - 30} H{x + w - 5} V{y + h - 17} A12,12 0 0 1 {x + w - 17},{y + h - 6} H{x + 17} A12,12 0 0 1 {x + 5},{y + h - 17} Z" fill="#000" fill-opacity="0.28"/>'
        return s
    return body


for nm, col in (("TileNavy", NAVYB), ("TileGold", YELLOW), ("TileSky", SKY), ("TileGrape", GRAPE), ("TileRed", CHERRY),
                ("TileLime", LIME)):
    comp(nm, 96, 96, tile(col), (26, 24, 26, 34), "labelled icon tile")


def ticket(c):
    top, mid, bot, lipc = c
    def body(x, y):
        w, h, n = 238, 88, 12  # (UI 2.1 fix: under 1024 px at 4x)
        d = (f"M{x + 12},{y} H{x + w - 12} A12,12 0 0 1 {x + w},{y + 12} V{y + h / 2 - n} A{n},{n} 0 0 0 {x + w},{y + h / 2 + n} "
             f"V{y + h - 12} A12,12 0 0 1 {x + w - 12},{y + h} H{x + 12} A12,12 0 0 1 {x},{y + h - 12} V{y + h / 2 + n} "
             f"A{n},{n} 0 0 0 {x},{y + h / 2 - n} V{y + 12} A12,12 0 0 1 {x + 12},{y} Z")
        s = f'<path d="{d}" fill="#000" fill-opacity="0.3" transform="translate(0 4)"/>'
        s += f'<path d="{d}" fill="{INK}"/>'
        s += f'<path d="{d}" fill="{grad([(0, top, 1), (0.55, mid, 1), (1, bot, 1)])}" transform="translate({x + w / 2} {y + h / 2}) scale(0.955 0.9) translate({-x - w / 2} {-y - h / 2})"/>'
        s += f'<path d="M{x + 78},{y + 14} V{y + h - 14}" stroke="{INK}" stroke-opacity="0.35" stroke-width="3" stroke-dasharray="7 6"/>'
        s += f'<path d="{rrect(x + 14, y + 10, w - 28, 20, 9)}" fill="#fff" fill-opacity="0.25"/>'
        return s
    return body


comp("TicketGold", 250, 100, ticket(YELLOW), None, "promo ticket (featured pass)")
comp("TicketGrape", 250, 100, ticket(GRAPE), None, "promo ticket, premium")


def medallion(c):
    top, mid, bot, lipc = c
    def body(x, y):
        cx, cy = x + 38, y + 38
        s = f'<path d="{circle(cx, cy + 3, 38)}" fill="#000" fill-opacity="0.3"/>'
        s += f'<path d="{circle(cx, cy, 38)}" fill="{INK}"/>'
        s += f'<path d="{circle(cx, cy, 33.5)}" fill="{grad([(0, "#3a54a8", 1), (1, "#16245a", 1)])}"/>'
        s += f'<path d="{circle(cx, cy, 26)}" fill="{INK}"/>'
        s += f'<path d="{circle(cx, cy, 23)}" fill="{grad([(0, top, 1), (0.5, mid, 1), (1, bot, 1)])}"/>'
        s += f'<path d="{circle(cx - 5, cy - 9, 11)}" fill="#fff" fill-opacity="0.3"/>'
        return s
    return body


for nm, col in (("MedalGrape", GRAPE), ("MedalGold", YELLOW), ("MedalSky", SKY), ("MedalRed", CHERRY), ("MedalLime", LIME)):
    comp(nm, 88, 88, medallion(col), None, "round medallion (crate button, boosts)")


def plus_square(x, y):
    s = chunky(rr, x, y, 40, 40, LIME, 9, lip=4, glint=False)
    cx, cy, d = x + 20, y + 18, 8
    pl = f"M{cx-d},{cy} H{cx+d} M{cx},{cy-d} V{cy+d}"
    return s + (f'<path d="{pl}" stroke="{INK}" stroke-width="9" stroke-linecap="round"/>'
                f'<path d="{pl}" stroke="#fff" stroke-width="4" stroke-linecap="round"/>')


comp("PlusSquare", 52, 52, plus_square, None, "lime + (buy more)")


def chevron(c):
    top, mid, bot, lipc = c
    def body(x, y):
        w, h, v = 200, 58, 12
        d = f"M{x + 8},{y} H{x + w - 8} Q{x + w},{y} {x + w},{y + 8} V{y + h - v} L{x + w / 2},{y + h} L{x},{y + h - v} V{y + 8} Q{x},{y} {x + 8},{y} Z"
        s = f'<path d="{d}" fill="#000" fill-opacity="0.3" transform="translate(0 4)"/>'
        s += f'<path d="{d}" fill="{INK}"/>'
        inner = f"M{x + 10},{y + 5} H{x + w - 10} Q{x + w - 5},{y + 5} {x + w - 5},{y + 10} V{y + h - v - 3} L{x + w / 2},{y + h - 6} L{x + 5},{y + h - v - 3} V{y + 10} Q{x + 5},{y + 5} {x + 10},{y + 5} Z"
        s += f'<path d="{inner}" fill="{grad([(0, top, 1), (0.55, mid, 1), (1, bot, 1)])}"/>'
        s += f'<path d="{rrect(x + 9, y + 7, w - 18, 14, 6)}" fill="#fff" fill-opacity="0.25"/>'
        return s
    return body


for nm, col in (("ChevronGold", YELLOW), ("ChevronRed", CHERRY), ("ChevronSky", SKY), ("ChevronGrape", GRAPE), ("ChevronLime", LIME),
                ("ChevronNavy", NAVYB)):
    comp(nm, 212, 70, chevron(col), None, "chevron banner (overhead titles, section heads)")


def body_panel(x, y):
    # a window body under a header bar: square-ish top, deep navy, a faint inner frame
    s = chunky(rr, x, y, 92, 90, ("#1f2f6e", "#1a2862", "#142052", "#0a1440"), 16, lip=6, gloss=0.0, glint=False)
    s += f'<path d="{rrect(x + 10, y + 10, 72, 64, 9)}" fill="none" stroke="#5f7fe0" stroke-opacity="0.22" stroke-width="1.2"/>'
    return s


comp("WindowBody", 104, 104, body_panel, (30, 30, 30, 32), "window body (under a header bar)")


def window(c):
    """A whole window in one 9-slice: a coloured header band (64 px with its outline, the title and close sit on it) over
    a midnight navy body. The header lives in the top slice row, so it stretches sideways only and keeps its height."""
    top, mid, bot, lipc = c
    def body(x, y):
        w, h, hh, r = 200, 200, 64, 20
        s = f'<path d="{rrect(x, y + 5, w, h, r)}" fill="#000" fill-opacity="0.32"/>'
        s += f'<path d="{rrect(x, y, w, h, r)}" fill="{INK}"/>'
        # body
        s += f'<path d="{rrect(x + 5, y + 5, w - 10, h - 10, r - 4)}" fill="#0e1a4a"/>'
        s += f'<path d="M{x + 5},{y + hh} H{x + w - 5} V{y + h - 5 - (r - 4)} A{r - 4},{r - 4} 0 0 1 {x + w - 5 - (r - 4)},{y + h - 5} H{x + 5 + (r - 4)} A{r - 4},{r - 4} 0 0 1 {x + 5},{y + h - 5 - (r - 4)} Z" fill="{grad([(0, "#22357a", 1), (1, "#16245c", 1)])}"/>'
        # header band: coloured, a darker lip at its foot, gloss on its top half
        band = f"M{x + 5},{y + hh - 4} V{y + 5 + (r - 4)} A{r - 4},{r - 4} 0 0 1 {x + 5 + (r - 4)},{y + 5} H{x + w - 5 - (r - 4)} A{r - 4},{r - 4} 0 0 1 {x + w - 5},{y + 5 + (r - 4)} V{y + hh - 4} Z"
        s += f'<path d="{band}" fill="{lipc}"/>'
        band2 = f"M{x + 5},{y + hh - 11} V{y + 5 + (r - 4)} A{r - 4},{r - 4} 0 0 1 {x + 5 + (r - 4)},{y + 5} H{x + w - 5 - (r - 4)} A{r - 4},{r - 4} 0 0 1 {x + w - 5},{y + 5 + (r - 4)} V{y + hh - 11} Z"
        s += f'<path d="{band2}" fill="{grad([(0, top, 1), (0.55, mid, 1), (1, bot, 1)])}"/>'
        s += f'<path d="{rrect(x + 9, y + 9, w - 18, 20, 10)}" fill="#fff" fill-opacity="0.25"/>'
        s += f'<path d="M{x + 5},{y + hh - 2} H{x + w - 5}" stroke="{INK}" stroke-width="5"/>'
        # a faint inner frame on the body
        s += f'<path d="{rrect(x + 12, y + hh + 8, w - 24, h - hh - 20, 10)}" fill="none" stroke="#5f7fe0" stroke-opacity="0.2" stroke-width="1.2"/>'
        return s
    return body


for nm, col in (("WindowGold", YELLOW), ("WindowSky", SKY), ("WindowGrape", GRAPE), ("WindowRed", CHERRY), ("WindowLime", LIME),
                ("WindowNavy", NAVYB)):
    # slice margins (1x, from the cell's corner incl. PAD 6): the header band and the rounded corners stay whole
    comp(nm, 212, 212, window(col), (36, 84, 36, 40), "window: header band + body (fixed slice scale)")


def build():
    cells, x, y, rowh, W = [], 0, 0, 0, 1200
    for c in comps:
        cw, chh = c["w"] + 2 * PAD, c["h"] + 2 * PAD
        if x + cw > W:
            x, y, rowh = 0, y + rowh, 0
        cells.append((c, x, y, cw, chh))
        x += cw
        rowh = max(rowh, chh)
    H = y + rowh
    bodies = "".join(f'<g>{c["body"](cx + PAD, cy + PAD)}</g>' for c, cx, cy, cw, chh in cells)
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{"".join(defs)}</defs>{bodies}</svg>'
    open("ui2_sheet.html", "w").write(f'<!doctype html><html><head><style>html,body{{margin:0;background:transparent}}</style></head><body>{svg}</body></html>')
    meta = [{"name": c["name"], "x": cx, "y": cy, "w": cw, "h": chh, "slice": c["slice"], "note": c["note"]} for c, cx, cy, cw, chh in cells]
    json.dump({"width": W, "height": H, "scale": 4, "pad": PAD, "slices": meta}, open("ui2_slices.json", "w"), indent=1)
    print(W, H, len(meta))


build()
