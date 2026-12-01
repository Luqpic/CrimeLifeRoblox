"""CrimeLife GUI kit (2026-11-30 revamp): dark navy + gold, chunky beveled game UI in the style of the developer's
reference sheet, drawn fresh as SVG. One sheet is rendered at 4x by headless Chrome, then cut into PNG slices.
usage: python kit.py   -> sheet.html, slices.json ; render.sh renders and crops
"""
import json

OUT = "#0b0e1c"        # outline, near-black navy
# 2026-12-01 (developer: "it needs more thicker outlines around teh frame, the pills, the buttons, teh bars and all that.
# To signify the cartoonishness"): every outline is thicker; OW is the bevelled bodies' outline (was 3)
OW = 5
NAVY_T, NAVY_B = "#2e3a6e", "#1f2750"   # panel fill
RIM = "#5b6cb3"        # inner rim highlight
CARD_T, CARD_B = "#25305e", "#1a2246"
WELL_T, WELL_B = "#0f1430", "#161d3c"
GOLD = ("#ffe27a", "#ffbe2e", "#e08a12", "#7a4300")   # top, mid, bottom, outline-ish lip
LIME = ("#e6ff8a", "#b7f03a", "#6fb81c", "#2f5a07")
RED = ("#ff9a8a", "#ff5a52", "#d0263a", "#5c0a14")
NAVYB = ("#5466b0", "#3b4a8f", "#28336a", "#121838")
GREY = ("#d9dde8", "#aab1c6", "#7b839c", "#2c3040")
CYAN = ("#a8f4ff", "#45d6f2", "#1f93c8", "#0b3d57")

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


def rrect(x, y, w, h, r):
    r = max(0, min(r, w / 2, h / 2))
    return (f"M{x+r},{y} H{x+w-r} A{r},{r} 0 0 1 {x+w},{y+r} V{y+h-r} A{r},{r} 0 0 1 {x+w-r},{y+h} "
            f"H{x+r} A{r},{r} 0 0 1 {x},{y+h-r} V{y+r} A{r},{r} 0 0 1 {x+r},{y} Z")


def chamfer(x, y, w, h, c):
    """A pill with pointed (chamfered) ends, like the reference's TEXT buttons."""
    c = min(c, h / 2)
    m = y + h / 2
    return (f"M{x+c},{y} H{x+w-c} L{x+w},{m} L{x+w-c},{y+h} H{x+c} L{x},{m} Z")


def shield(x, y, w, h):
    return (f"M{x+w/2},{y} L{x+w},{y+h*0.16} V{y+h*0.56} C{x+w},{y+h*0.8} {x+w*0.72},{y+h*0.92} {x+w/2},{y+h} "
            f"C{x+w*0.28},{y+h*0.92} {x},{y+h*0.8} {x},{y+h*0.56} V{y+h*0.16} Z")


def circle(cx, cy, r):
    return f"M{cx-r},{cy} A{r},{r} 0 1 0 {cx+r},{cy} A{r},{r} 0 1 0 {cx-r},{cy} Z"


def beveled(shape_fn, x, y, w, h, colors, k, outline=OUT, ow=OW, lip=4, gloss=0.22, shadow=True):
    """A chunky game-UI body: drop shadow, dark outline, colour gradient, a darker bottom lip, a glossy top and a light
    inner rim. shape_fn(x, y, w, h, k) -> path. colors = (top, mid, bottom, lipColor)."""
    top, mid, bot, lipc = colors
    parts = []
    if shadow:
        parts.append(f'<path d="{shape_fn(x, y + 3, w, h, k)}" fill="#000" fill-opacity="0.35"/>')
    parts.append(f'<path d="{shape_fn(x, y, w, h, k)}" fill="{outline}"/>')
    ix, iy, iw, ih, ik = x + ow, y + ow, w - 2 * ow, h - 2 * ow, max(0, k - ow * 0.7)
    parts.append(f'<path d="{shape_fn(ix, iy, iw, ih, ik)}" fill="{lipc}"/>')
    body = grad([(0, top, 1), (0.45, mid, 1), (1, bot, 1)])
    parts.append(f'<path d="{shape_fn(ix, iy, iw, ih - lip, ik)}" fill="{body}"/>')
    if gloss:
        gl = grad([(0, "#ffffff", gloss), (0.5, "#ffffff", gloss * 0.35), (0.55, "#ffffff", 0), (1, "#ffffff", 0)])
        parts.append(f'<path d="{shape_fn(ix + 2, iy + 2, iw - 4, (ih - lip) * 0.62, max(0, ik - 2))}" fill="{gl}"/>')
    rim = grad([(0, "#ffffff", 0.55), (0.35, "#ffffff", 0.12), (1, "#ffffff", 0)])
    parts.append(f'<path d="{shape_fn(ix + 1, iy + 1, iw - 2, ih - lip - 2, max(0, ik - 1))}" fill="none" stroke="{rim}" stroke-width="1.6"/>')
    return "".join(parts)


def rr(x, y, w, h, k):
    return rrect(x, y, w, h, k)


def ch(x, y, w, h, k):
    return chamfer(x, y, w, h, k)


def sh(x, y, w, h, k):
    return shield(x, y, w, h)


def ci(x, y, w, h, k):
    return circle(x + w / 2, y + h / 2, min(w, h) / 2)


# ------------------------------------------------------------------------------------------------ components
# name: (w, h, svg-body-fn, slice center (l, t, r, b) in 1x px or None for fixed images)
comps = []


def comp(name, w, h, body, slice_=None, note=""):
    comps.append({"name": name, "w": w, "h": h, "body": body, "slice": slice_, "note": note})


PAD = 6  # room for the drop shadow and anti-aliasing inside each cell

# Panel: the main window body. 9-slice corners 26.
comp("Panel", 104, 104, lambda x, y: beveled(rr, x, y, 92, 90, (NAVY_T, NAVY_T, NAVY_B, "#141a3a"), 20, lip=5, gloss=0.10),
     (28, 28, 28, 30), "panels and modals")
# Card: rows, list items, chips inside a panel.
comp("Card", 72, 72, lambda x, y: beveled(rr, x, y, 60, 58, (CARD_T, CARD_T, CARD_B, "#121836"), 14, ow=4, lip=3, gloss=0.08, shadow=False),
     (20, 20, 20, 22), "rows and cards inside panels")


def well(x, y):
    parts = [f'<path d="{rrect(x, y, 48, 48, 12)}" fill="{OUT}"/>']
    parts.append(f'<path d="{rrect(x+4.5, y+4.5, 39, 39, 8)}" fill="{grad([(0, WELL_T, 1), (1, WELL_B, 1)])}"/>')
    parts.append(f'<path d="{rrect(x+4.5, y+4.5, 39, 10, 8)}" fill="#000" fill-opacity="0.25"/>')
    parts.append(f'<path d="{rrect(x+4.5, y+4.5, 39, 39, 8)}" fill="none" stroke="#3a477f" stroke-opacity="0.6" stroke-width="1"/>')
    return "".join(parts)


comp("Well", 60, 60, well, (16, 16, 16, 16), "recessed: inputs, bar tracks, value boxes")
for nm, col in (("ButtonGold", GOLD), ("ButtonLime", LIME), ("ButtonRed", RED), ("ButtonNavy", NAVYB), ("ButtonGrey", GREY)):
    comp(nm, 172, 64, (lambda c: lambda x, y: beveled(ch, x, y, 160, 52, c, 18, lip=5, gloss=0.28))(col),
         (30, 25, 30, 28), "chamfered button")
for nm, col in (("PillGold", GOLD), ("PillLime", LIME), ("PillRed", RED), ("PillNavy", NAVYB)):
    comp(nm, 132, 56, (lambda c: lambda x, y: beveled(rr, x, y, 120, 44, c, 22, lip=4, gloss=0.28))(col),
         (26, 20, 26, 24), "rounded button")
comp("SquareNavy", 88, 88, lambda x, y: beveled(rr, x, y, 76, 74, NAVYB, 20, lip=5, gloss=0.2), (26, 26, 26, 28), "HUD column, icon buttons")
comp("SquareGold", 88, 88, lambda x, y: beveled(rr, x, y, 76, 74, GOLD, 20, lip=5, gloss=0.28), (26, 26, 26, 28), "selected icon button")
comp("Slot", 76, 76, lambda x, y: beveled(rr, x, y, 64, 62, (CARD_T, CARD_T, CARD_B, "#121836"), 14, lip=4, gloss=0.1), (20, 20, 20, 22), "hotbar slot")


def slot_on(x, y):
    return beveled(rr, x, y, 64, 62, (CARD_T, CARD_T, CARD_B, "#121836"), 14, outline="#ffbe2e", ow=5.5, lip=4, gloss=0.1)


comp("SlotSelected", 76, 76, slot_on, (20, 20, 20, 22), "hotbar slot, selected (gold rim)")
comp("RoundRed", 60, 60, lambda x, y: beveled(ci, x, y, 48, 48, RED, 0, lip=3, gloss=0.32), None, "round base for close")
comp("RoundLime", 60, 60, lambda x, y: beveled(ci, x, y, 48, 48, LIME, 0, lip=3, gloss=0.32), None, "round base for confirm")
comp("RoundNavy", 60, 60, lambda x, y: beveled(ci, x, y, 48, 48, NAVYB, 0, lip=3, gloss=0.28), None, "round base for icon buttons")


def close_btn(x, y):
    base = beveled(ci, x, y, 48, 48, RED, 0, lip=3, gloss=0.32)
    cx, cy = x + 24, y + 22.5
    d = 6  # 2026-12-01: room inside the disc ("The x is too big inside of the circle, please ensure there's some space")
    xs = (f'<path d="M{cx-d},{cy-d} L{cx+d},{cy+d} M{cx+d},{cy-d} L{cx-d},{cy+d}" stroke="{OUT}" stroke-width="8.5" stroke-linecap="round"/>'
          f'<path d="M{cx-d},{cy-d} L{cx+d},{cy+d} M{cx+d},{cy-d} L{cx-d},{cy+d}" stroke="#ffffff" stroke-width="3.8" stroke-linecap="round"/>')
    return base + xs


comp("Close", 60, 60, close_btn, None, "close button (X)")


def tab(colors, outline=OUT):
    def body(x, y):
        def tabshape(x, y, w, h, k):
            r = k
            return (f"M{x},{y+h} V{y+r} A{r},{r} 0 0 1 {x+r},{y} H{x+w-r} A{r},{r} 0 0 1 {x+w},{y+r} V{y+h} Z")
        return beveled(tabshape, x, y, 128, 46, colors, 14, outline=outline, lip=0, gloss=0.2, shadow=False)
    return body


comp("TabOn", 140, 52, tab(("#6d7fd0", "#5164b8", "#3d4c94", "#2a3570")), (22, 20, 22, 6), "selected tab")
comp("TabOff", 140, 52, tab(("#2b3566", "#243060", "#1c254d", "#141a3a")), (22, 20, 22, 6), "tab")


def track(x, y):
    parts = [f'<path d="{rrect(x, y, 192, 24, 12)}" fill="{OUT}"/>',
             f'<path d="{rrect(x+4.5, y+4.5, 183, 15, 7.5)}" fill="{grad([(0, "#0c1027", 1), (1, "#1a2246", 1)])}"/>',
             f'<path d="{rrect(x+4.5, y+4.5, 183, 5, 2.5)}" fill="#000" fill-opacity="0.3"/>']
    return "".join(parts)


comp("BarTrack", 204, 36, track, (14, 11, 14, 12), "bar track")


def fill(c):
    top, mid, bot, lipc = c

    def body(x, y):
        return (f'<path d="{rrect(x, y, 188, 20, 10)}" fill="{OUT}"/>'
                f'<path d="{rrect(x+3, y+3, 182, 14, 7)}" fill="{grad([(0, top, 1), (0.5, mid, 1), (1, bot, 1)])}"/>'
                f'<path d="{rrect(x+5, y+4, 178, 5, 2.5)}" fill="#ffffff" fill-opacity="0.35"/>'
                f'<path d="{rrect(x+3, y+12, 182, 5, 2.5)}" fill="{lipc}" fill-opacity="0.35"/>')
    return body


for nm, col in (("FillGold", GOLD), ("FillLime", LIME), ("FillRed", RED), ("FillCyan", CYAN), ("FillWhite", GREY)):
    comp(nm, 200, 32, fill(col), (12, 9, 12, 10), "bar fill")


def shield_badge(x, y):
    return beveled(sh, x, y, 52, 60, GOLD, 0, lip=0, gloss=0.25) + \
        f'<path d="{shield(x+7, y+7, 38, 45)}" fill="{grad([(0, NAVY_T, 1), (1, "#18204a", 1)])}" stroke="{OUT}" stroke-width="3.5"/>'


comp("ShieldBadge", 64, 72, shield_badge, None, "level badge (number on top)")


def tag(x, y):
    return beveled(ch, x, y, 120, 28, ("#ffffff", "#e8ebf5", "#b9c0d6", "#6c738c"), 10, ow=4, lip=3, gloss=0.25, shadow=False)


comp("Tag", 128, 36, tag, (16, 12, 16, 14), "rarity tag, tinted per rarity with ImageColor3")


def plate(x, y):
    parts = [f'<path d="{rrect(x, y, 120, 36, 18)}" fill="{OUT}" fill-opacity="0.9"/>',
             f'<path d="{rrect(x+4.5, y+4.5, 111, 27, 13.5)}" fill="{grad([(0, "#2a3566", 0.95), (1, "#161d40", 0.95)])}"/>',
             f'<path d="{rrect(x+4.5, y+4.5, 111, 27, 13.5)}" fill="none" stroke="#ffbe2e" stroke-opacity="0.85" stroke-width="1.8"/>']
    return "".join(parts)


comp("Plate", 132, 48, plate, (22, 17, 22, 18), "overhead name plate, currency pill")


def ring(colors):
    def body(x, y):
        return beveled(ci, x, y, 52, 52, GOLD, 0, lip=0, gloss=0.2) + \
            f'<path d="{circle(x+26, y+25, 19)}" fill="{grad([(0, colors[0], 1), (1, colors[1], 1)])}" stroke="{OUT}" stroke-width="3.5"/>'
    return body


comp("RingOpen", 64, 64, ring(("#3d4c94", "#202a5c")), None, "robbery badge: open")
comp("RingActive", 64, 64, ring(("#ff6a5e", "#b31d33")), None, "robbery badge: being robbed")
comp("RingSealed", 64, 64, ring(("#59607a", "#2c3044")), None, "robbery badge: sealed")


def star(filled):
    def body(x, y):
        import math
        pts = []
        cx, cy, R, r = x + 16, y + 17, 15, 7
        for i in range(10):
            a = -math.pi / 2 + i * math.pi / 5
            rad = R if i % 2 == 0 else r
            pts.append(f"{cx + rad * math.cos(a):.2f},{cy + rad * math.sin(a):.2f}")
        d = "M" + " L".join(pts) + " Z"
        if filled:
            return (f'<path d="{d}" fill="{OUT}" stroke="{OUT}" stroke-width="8" stroke-linejoin="round"/>'
                    f'<path d="{d}" fill="{grad([(0, "#fff0a6", 1), (0.5, "#ffc83a", 1), (1, "#e68a10", 1)])}"/>')
        return (f'<path d="{d}" fill="{OUT}" stroke="{OUT}" stroke-width="8" stroke-linejoin="round"/>'
                f'<path d="{d}" fill="#2a3360"/>')
    return body


comp("StarOn", 40, 40, star(True), None, "wanted star")
comp("StarOff", 40, 40, star(False), None, "wanted star, empty")


def tooltip(x, y):
    parts = [f'<path d="{rrect(x, y, 96, 72, 14)}" fill="{OUT}"/>',
             f'<path d="{rrect(x+4.5, y+4.5, 87, 63, 9.5)}" fill="{grad([(0, "#f4f6ff", 1), (1, "#d9def2", 1)])}"/>']
    return "".join(parts)


comp("Tooltip", 104, 80, tooltip, (20, 20, 20, 20), "light tooltip")


def toggle(on):
    def body(x, y):
        c = LIME if on else ("#3a4470", "#2c355f", "#202848", "#121836")
        base = beveled(rr, x, y, 88, 40, c, 20, lip=3, gloss=0.25)
        kx = x + (68 if on else 20)
        knob = beveled(ci, kx - 17, y + 2, 34, 34, GREY, 0, ow=4, lip=2, gloss=0.35, shadow=False)
        return base + knob
    return body


comp("ToggleOn", 100, 52, toggle(True), None, "toggle on")
comp("ToggleOff", 100, 52, toggle(False), None, "toggle off")
comp("Knob", 48, 48, lambda x, y: beveled(ci, x, y, 36, 36, GREY, 0, ow=4, lip=2, gloss=0.35), None, "slider knob")


def banner(x, y):
    # a title ribbon: gold chamfered band with darker tails
    tails = (f'<path d="M{x},{y+12} H{x+30} V{y+44} H{x} L{x+10},{y+28} Z" fill="#b86a0c" stroke="{OUT}" stroke-width="5" stroke-linejoin="round"/>'
             f'<path d="M{x+250},{y+12} H{x+220} V{y+44} H{x+250} L{x+240},{y+28} Z" fill="#b86a0c" stroke="{OUT}" stroke-width="5" stroke-linejoin="round"/>')
    return tails + beveled(ch, x + 18, y, 214, 48, GOLD, 14, lip=5, gloss=0.3)


comp("Ribbon", 262, 60, banner, (60, 24, 60, 26), "title ribbon")


def divider(x, y):
    g = grad([(0, "#ffbe2e", 0.15), (0.5, "#ffe27a", 1), (1, "#ffbe2e", 0.15)], vertical=False)
    return (f'<path d="M{x},{y+4} H{x+200}" stroke="{OUT}" stroke-opacity="0.9" stroke-width="9" stroke-linecap="round"/>'
            f'<path d="M{x+1},{y+4} H{x+199}" stroke="{g}" stroke-width="3.5" stroke-linecap="round"/>')


comp("Divider", 212, 14, divider, (20, 2, 20, 2), "gold divider")


def vignette_panel(x, y):
    # a translucent dark strip for HUD cards (quest card, notifications), gold edge
    return (f'<path d="{rrect(x, y, 92, 76, 16)}" fill="{OUT}" fill-opacity="0.85"/>'
            f'<path d="{rrect(x+4.5, y+4.5, 83, 67, 11.5)}" fill="{grad([(0, "#26305e", 0.92), (1, "#161d40", 0.92)])}"/>'
            f'<path d="{rrect(x+4.5, y+4.5, 83, 67, 11.5)}" fill="none" stroke="#ffbe2e" stroke-opacity="0.9" stroke-width="2.2"/>'
            f'<path d="{rrect(x+5, y+5, 82, 22, 10)}" fill="#ffffff" fill-opacity="0.05"/>')


comp("HudCard", 104, 88, vignette_panel, (24, 24, 24, 24), "HUD card: quest tracker, notifications, heist widgets")


# ------------------------------------------------------------------------------------------------ sheet layout
# Tintable white pieces (2026-11-30): elements whose colour carries meaning (wire colours, memory pads,
# rarity tags, active tabs) keep it: the skin is white and Kit tints it with the element's own colour.
WHITE = ("#ffffff", "#eef0f6", "#c3c8d8", "#3a3f52")
comp("ButtonWhite", 172, 64, lambda x, y: beveled(ch, x, y, 160, 52, WHITE, 18, lip=5, gloss=0.28), (30, 25, 30, 28), "tintable button")
comp("PillWhite", 132, 56, lambda x, y: beveled(rr, x, y, 120, 44, WHITE, 22, lip=4, gloss=0.28), (26, 20, 26, 24), "tintable pill")
comp("SlotWhite", 76, 76, lambda x, y: beveled(rr, x, y, 64, 62, WHITE, 14, lip=4, gloss=0.12), (20, 20, 20, 22), "tintable tile")


def build():
    cells, x, y, rowh, W = [], 0, 0, 0, 1100
    for c in comps:
        cw, chh = c["w"] + 2 * PAD, c["h"] + 2 * PAD
        if x + cw > W:
            x, y, rowh = 0, y + rowh, 0
        cells.append((c, x, y, cw, chh))
        x += cw
        rowh = max(rowh, chh)
    H = y + rowh
    bodies = "".join(f'<g>{c["body"](cx + PAD + (c["w"] - c["w"]) / 2 + 6 - 6, cy + PAD + 2)}</g>' for c, cx, cy, cw, chh in cells)
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{"".join(defs)}</defs>{bodies}</svg>'
    html = f'<!doctype html><html><head><style>html,body{{margin:0;background:transparent}}</style></head><body>{svg}</body></html>'
    open("sheet.html", "w").write(html)
    meta = [{"name": c["name"], "x": cx, "y": cy, "w": cw, "h": chh, "slice": c["slice"], "note": c["note"]} for c, cx, cy, cw, chh in cells]
    json.dump({"width": W, "height": H, "scale": 4, "pad": PAD, "slices": meta}, open("slices.json", "w"), indent=1)
    print(W, H, len(meta))


build()
