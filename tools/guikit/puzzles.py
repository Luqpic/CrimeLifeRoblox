"""CrimeLife puzzle art, round 2 (2026-12-01; developer: "their GUI are cropped out and have their edges trimmed. I want
individual elements added on top of each other. Rework ... especially the lockpick").
Every piece is drawn INSIDE its own canvas with a margin and exported at the full canvas size (no tight bbox crop), so
nothing is ever cut and pieces that share a canvas size line up exactly when stacked: the lock dial, the zone arcs and
the pick hand all share one 216 box with the dial's centre at its centre.
usage: python puzzles.py -> sheet.html, slices.json; render at 4x; python cut.py (exact cells)."""
import json, math
src = open("../guikit/kit.py").read().split("comps = []")[0]
exec(src)
comps = []
def comp(name, w, h, body, slice_=None, note=""):
    comps.append({"name": name, "w": w, "h": h, "body": body, "slice": slice_, "note": note})
PAD = 12
STEEL = ("#c9d5ee", "#8796bd", "#56658f", "#262f4f")
BRASS = ("#ffe9a3", "#f0bf4f", "#b9821f", "#5a3a06")
DARK = ("#3a4673", "#26305a", "#1a2246", "#0e1430")
GOLD = grad([(0, "#ffe27a", 1), (1, "#c98410", 1)])

D = 216                 # the dial box: dial, zone arcs and pick hand share it
C = D / 2               # centre
ZONE_R, ZONE_W = 77, 15 # the groove and the zone arcs
TIP_R = 86              # the pick's tip

def dial(x, y):
    cx, cy = x + C, y + C
    s = f'<path d="{circle(cx, cy, 104)}" fill="{OUT}"/>'
    s += f'<path d="{circle(cx, cy, 100)}" fill="{grad([(0, "#eef3fd", 1), (1, "#5b6a92", 1)])}"/>'
    s += f'<path d="{circle(cx, cy, 99)}" fill="none" stroke="#ffffff" stroke-opacity="0.5" stroke-width="2"/>'
    s += f'<path d="{circle(cx, cy, 90)}" fill="{OUT}"/>'
    s += f'<path d="{circle(cx, cy, 87)}" fill="{grad([(0, "#2e3a6e", 1), (1, "#121836", 1)])}"/>'
    # the groove the sweet zone runs in
    s += f'<path d="{circle(cx, cy, ZONE_R)}" fill="none" stroke="#0a0f24" stroke-width="{ZONE_W + 4}"/>'
    s += f'<path d="{circle(cx, cy, ZONE_R)}" fill="none" stroke="#1b2350" stroke-width="{ZONE_W - 2}"/>'
    for i in range(24):
        a = i * math.tau / 24
        major = i % 6 == 0
        r1, r2 = 60, (46 if major else 52)
        s += (f'<path d="M{cx + r1 * math.sin(a)},{cy - r1 * math.cos(a)} L{cx + r2 * math.sin(a)},{cy - r2 * math.cos(a)}" '
              f'stroke="#c9d3ee" stroke-opacity="{0.9 if major else 0.55}" stroke-width="{3.2 if major else 2}" stroke-linecap="round"/>')
    # gloss across the top of the face
    s += f'<path d="M{cx - 70},{cy - 40} A80,80 0 0 1 {cx + 70},{cy - 40} A120,120 0 0 0 {cx - 70},{cy - 40} Z" fill="#ffffff" fill-opacity="0.07"/>'
    return s
comp("LockDial2", D, D, dial, None, "lock dial: steel rim, navy face, zone groove, ticks (shares the 216 box)")

def zone_arc(deg):
    def f(x, y):
        cx, cy = x + C, y + C
        half = math.radians(deg) / 2
        a0, a1 = -math.pi / 2 - half, -math.pi / 2 + half
        p0 = (cx + ZONE_R * math.cos(a0), cy + ZONE_R * math.sin(a0))
        p1 = (cx + ZONE_R * math.cos(a1), cy + ZONE_R * math.sin(a1))
        d = f"M{p0[0]},{p0[1]} A{ZONE_R},{ZONE_R} 0 0 1 {p1[0]},{p1[1]}"
        s = f'<path d="{d}" fill="none" stroke="{OUT}" stroke-width="{ZONE_W + 6}" stroke-linecap="round"/>'
        s += f'<path d="{d}" fill="none" stroke="#ffffff" stroke-width="{ZONE_W}" stroke-linecap="round"/>'
        # a lighter core line, still white so the tint keeps its hue
        s += f'<path d="{d}" fill="none" stroke="#ffffff" stroke-opacity="0.65" stroke-width="{ZONE_W * 0.35}" stroke-linecap="round" transform="translate(0 -1)"/>'
        return s
    return f
for deg in (60, 45, 32, 22):
    comp(f"ZoneArc{deg}", D, D, zone_arc(deg), None, f"sweet zone arc, {deg} degrees, centred at 12 o'clock (white, tinted)")

def hand(x, y):
    cx, cy = x + C, y + C
    tip = cy - TIP_R
    # shaft from the hub to the tip, then a short hook to the right
    path = f"M{cx},{cy - 6} L{cx},{tip + 10} Q{cx},{tip} {cx + 9},{tip - 2}"
    s = f'<path d="{path}" fill="none" stroke="{OUT}" stroke-width="11" stroke-linecap="round" stroke-linejoin="round"/>'
    s += f'<path d="{path}" fill="none" stroke="{grad([(0, "#ffffff", 1), (1, "#9fb0d6", 1)], vertical=False)}" stroke-width="5.5" stroke-linecap="round" stroke-linejoin="round"/>'
    # a gold grip along the lower shaft
    s += beveled(rr, cx - 7, cy - 52, 14, 34, BRASS, 6, ow=2.5, lip=2, gloss=0.35, shadow=False)
    return s
comp("PickHand", D, D, hand, None, "lock pick as a dial hand: rotates about the box centre (shares the 216 box)")

def hub(x, y):
    cx, cy = x + 24, y + 24
    s = f'<path d="{circle(cx, cy, 22)}" fill="{OUT}"/>'
    s += f'<path d="{circle(cx, cy, 19)}" fill="{GOLD}"/>'
    s += f'<path d="{circle(cx - 5, cy - 6, 6)}" fill="#ffffff" fill-opacity="0.45"/>'
    s += f'<path d="{circle(cx, cy - 3, 5)}" fill="{OUT}"/><path d="M{cx - 3},{cy} L{cx + 3},{cy} L{cx + 2},{cy + 10} L{cx - 2},{cy + 10} Z" fill="{OUT}"/>'
    return s
comp("DialHub", 48, 48, hub, None, "gold hub with a keyhole, over the pick's base")

def shackle(x, y):
    w, h = 170, 160
    sx, sw = x + 24, w - 48
    legs = y + h - 4
    top = y + 4 + 17
    d = f"M{sx},{legs} V{top + sw / 2} A{sw / 2},{sw / 2} 0 0 1 {sx + sw},{top + sw / 2} V{legs}"
    s = f'<path d="{d}" fill="none" stroke="{OUT}" stroke-width="34"/>'
    s += f'<path d="{d}" fill="none" stroke="{grad([(0, "#f3f7ff", 1), (0.5, "#a8b6d8", 1), (1, "#5f6e98", 1)], vertical=False)}" stroke-width="24"/>'
    s += f'<path d="M{sx - 5},{legs - 6} V{top + sw / 2}" stroke="#ffffff" stroke-opacity="0.55" stroke-width="4" stroke-linecap="round"/>'
    return s
comp("Shackle", 170, 160, shackle, None, "padlock shackle, its own piece (lifts when the lock opens)")

def body(x, y):
    w, h = 300, 236
    s = beveled(rr, x, y, w, h - 4, BRASS, 34, lip=10, gloss=0.32)
    cx, cy = x + w / 2, y + (h - 14) / 2
    s += f'<path d="{circle(cx, cy + 2, 112)}" fill="#5a3a06" fill-opacity="0.55"/>'
    s += f'<path d="{circle(cx, cy, 110)}" fill="none" stroke="#fff4c8" stroke-opacity="0.5" stroke-width="2"/>'
    for (px, py) in ((x + 26, y + 26), (x + w - 26, y + 26), (x + 26, y + h - 40), (x + w - 26, y + h - 40)):
        s += f'<path d="{circle(px, py, 6.5)}" fill="{OUT}"/><path d="{circle(px, py, 5)}" fill="{GOLD}"/>'
    return s
comp("PadlockBody2", 300, 236, body, None, "brass padlock body with the dial's recess")

def tube(x, y):
    w, h = 48, 240
    s = f'<path d="{rrect(x, y, w, h, 24)}" fill="{OUT}"/>'
    s += f'<path d="{rrect(x + 4, y + 4, w - 8, h - 8, 20)}" fill="{grad([(0, "#141a3a", 1), (1, "#0a0f24", 1)], vertical=False)}"/>'
    s += f'<path d="{rrect(x + 9, y + 12, 7, h - 24, 4)}" fill="#ffffff" fill-opacity="0.12"/>'
    return s
comp("GlassTube", 48, 240, tube, (22, 26, 22, 26), "progress tube, vertical (9-slice)")

def screen_plain(x, y):
    w, h = 120, 100
    s = beveled(rr, x, y, w, h, DARK, 14, lip=5, gloss=0.1)
    ix, iy, iw, ih = x + 10, y + 10, w - 20, h - 26
    s += f'<path d="{rrect(ix, iy, iw, ih, 8)}" fill="{OUT}"/>'
    s += f'<path d="{rrect(ix + 2, iy + 2, iw - 4, ih - 4, 7)}" fill="{grad([(0, "#14535c", 1), (1, "#07242a", 1)])}"/>'
    s += f'<path d="{rrect(ix + 4, iy + 4, iw - 8, 10, 5)}" fill="#ffffff" fill-opacity="0.10"/>'
    return s
comp("ScreenPlain", 120, 100, screen_plain, (24, 24, 24, 30), "terminal screen without the power light (it read as a stray dot when small)")

def wire_end(x, y):
    # a cable coming in from the left edge into a chunky plug, white for tinting
    w, h = 170, 52
    cy = y + h / 2
    s = f'<path d="M{x},{cy} H{x + 96}" stroke="{OUT}" stroke-width="20" stroke-linecap="butt"/>'
    s += f'<path d="M{x},{cy} H{x + 96}" stroke="{grad([(0, "#ffffff", 1), (1, "#c3c8d8", 1)])}" stroke-width="13"/>'
    s += f'<path d="M{x},{cy - 3} H{x + 92}" stroke="#ffffff" stroke-opacity="0.9" stroke-width="2.5"/>'
    s += beveled(rr, x + 86, y + 4, 62, h - 8, ("#ffffff", "#eef0f6", "#c3c8d8", "#3a3f52"), 12, lip=5, gloss=0.4)
    # brass pins
    for dy in (-8, 8):
        s += f'<path d="{rrect(x + 146, cy + dy - 3, 18, 6, 3)}" fill="{OUT}"/><path d="{rrect(x + 147, cy + dy - 2, 15, 4, 2)}" fill="{GOLD}"/>'
    return s
comp("WireEnd", 170, 52, wire_end, None, "wire with its plug, tinted per wire")

def socket(x, y):
    # a port in the panel: steel plate, dark hole with two pin slots at the left; the colour's name sits on the plate
    w, h = 200, 52
    s = beveled(rr, x, y, w, h - 2, STEEL, 14, lip=4, gloss=0.25)
    s += f'<path d="{rrect(x + 14, y + 10, 44, h - 22, 8)}" fill="{OUT}"/>'
    s += f'<path d="{rrect(x + 17, y + 13, 38, h - 28, 6)}" fill="#05081a"/>'
    for dy in (-7, 7):
        s += f'<path d="{rrect(x + 26, y + (h - 2) / 2 + dy - 2.5, 20, 5, 2.5)}" fill="#2a3360"/>'
    return s
comp("Socket", 200, 52, socket, None, "wire socket: port at the left, the colour name on the plate")

def build():
    cells, x, y, rowh, W = [], 0, 0, 0, 1200
    for c in comps:
        cw, chh = c["w"] + 2 * PAD, c["h"] + 2 * PAD
        if x + cw > W:
            x, y, rowh = 0, y + rowh, 0
        cells.append((c, x, y, cw, chh)); x += cw; rowh = max(rowh, chh)
    H = y + rowh
    bodies = "".join(f'<g>{c["body"](cx + PAD, cy + PAD)}</g>' for c, cx, cy, cw, chh in cells)
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{"".join(defs)}</defs>{bodies}</svg>'
    open("sheet.html", "w").write(f'<!doctype html><html><head><style>html,body{{margin:0;background:transparent}}</style></head><body>{svg}</body></html>')
    meta = [{"name": c["name"], "x": cx, "y": cy, "w": cw, "h": chh, "slice": c["slice"], "note": c["note"]} for c, cx, cy, cw, chh in cells]
    json.dump({"width": W, "height": H, "scale": 4, "pad": PAD, "slices": meta}, open("slices.json", "w"), indent=1)
    print(W, H, len(meta))
build()
