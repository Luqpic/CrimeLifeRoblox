"""CrimeLife heist gadget art (2026-12-01): the puzzles as drawn devices in the kit style (dark outline, bevels, gloss).
Shares the kit's helpers (kit.py up to its component list). usage: python gadgets.py -> sheet.html, slices.json"""
import json, math
src = open("../guikit/kit.py").read().split("comps = []")[0]
exec(src)
comps = []
def comp(name, w, h, body, slice_=None, note=""):
    comps.append({"name": name, "w": w, "h": h, "body": body, "slice": slice_, "note": note})
PAD = 6
STEEL = ("#a9b9da", "#7486b0", "#4b5a85", "#222b48")
BRASS = ("#ffe9a3", "#e6b54a", "#b07a1c", "#5a3a06")
WHITE = ("#ffffff", "#eef0f6", "#c3c8d8", "#3a3f52")
DARK = ("#3a4673", "#26305a", "#1a2246", "#0e1430")

def screw(cx, cy, r=5):
    return (f'<path d="{circle(cx, cy, r + 1.5)}" fill="{OUT}"/>'
            f'<path d="{circle(cx, cy, r)}" fill="{grad([(0, "#ffe27a", 1), (1, "#c98410", 1)])}"/>'
            f'<path d="M{cx - r * 0.7},{cy + r * 0.7} L{cx + r * 0.7},{cy - r * 0.7}" stroke="{OUT}" stroke-width="1.6"/>')

# 1 faceplate: brushed steel, gold screws in the corners (junction box, keypad, safe panel)
def plate(x, y):
    w, h = 120, 118
    s = beveled(rr, x, y, w, h, STEEL, 16, lip=6, gloss=0.18)
    # brushed lines (kept to the edges' bands so the 9-slice centre stays clean)
    for i in range(3):
        s += f'<path d="M{x + 30},{y + 12 + i * 4} H{x + w - 30}" stroke="#ffffff" stroke-opacity="0.12" stroke-width="1"/>'
    for cx, cy in ((x + 15, y + 15), (x + w - 15, y + 15), (x + 15, y + h - 20), (x + w - 15, y + h - 20)):
        s += screw(cx, cy)
    return s
comp("GadgetPlate", 132, 132, plate, (30, 30, 30, 34), "metal faceplate, screws in the corners")

# 2 terminal screen: dark bezel, teal glass with a glare (scanner, hack terminal, scramble)
def screen(x, y):
    w, h = 120, 100
    s = beveled(rr, x, y, w, h, DARK, 14, lip=5, gloss=0.1)
    ix, iy, iw, ih = x + 10, y + 10, w - 20, h - 26
    s += f'<path d="{rrect(ix, iy, iw, ih, 8)}" fill="{OUT}"/>'
    s += f'<path d="{rrect(ix + 2, iy + 2, iw - 4, ih - 4, 7)}" fill="{grad([(0, "#14535c", 1), (1, "#07242a", 1)])}"/>'
    s += f'<path d="{rrect(ix + 4, iy + 4, iw - 8, 10, 5)}" fill="#ffffff" fill-opacity="0.10"/>'
    s += f'<path d="{circle(x + w - 16, y + h - 9, 3)}" fill="#b7f03a"/>'
    return s
comp("GadgetScreen", 132, 112, screen, (24, 24, 24, 30), "terminal screen with bezel and power light")

# 3 padlock body with shackle (lockpick backdrop; the dial sits on the body)
def padlock(x, y):
    w = 220
    s = ""
    # shackle
    sx, sw, top = x + 50, w - 100, y + 6
    s += f'<path d="M{sx},{y + 110} V{top + 60} A{sw / 2},{sw / 2} 0 0 1 {sx + sw},{top + 60} V{y + 110}" fill="none" stroke="{OUT}" stroke-width="34" stroke-linecap="round"/>'
    s += f'<path d="M{sx},{y + 110} V{top + 60} A{sw / 2},{sw / 2} 0 0 1 {sx + sw},{top + 60} V{y + 110}" fill="none" stroke="{grad([(0, "#dfe7f7", 1), (1, "#6f7fa6", 1)], vertical=False)}" stroke-width="24" stroke-linecap="round"/>'
    s += f'<path d="M{sx - 6},{top + 50} V{y + 100}" stroke="#ffffff" stroke-opacity="0.45" stroke-width="4" stroke-linecap="round"/>'
    s += beveled(rr, x, y + 96, w, 150, BRASS, 26, lip=8, gloss=0.3)
    return s
comp("PadlockBody", 220, 254, padlock, None, "brass padlock (lockpick)")

# 4 lock dial: navy face, steel rim, 24 ticks, hub (replaces the ring track; the zone arcs draw on top)
def dial(x, y):
    cx, cy, r = x + 100, y + 100, 98
    s = f'<path d="{circle(cx, cy + 3, r)}" fill="#000" fill-opacity="0.35"/>'
    s += f'<path d="{circle(cx, cy, r)}" fill="{OUT}"/>'
    s += f'<path d="{circle(cx, cy, r - 4)}" fill="{grad([(0, "#dfe7f7", 1), (1, "#5b6a92", 1)])}"/>'
    s += f'<path d="{circle(cx, cy, r - 14)}" fill="{OUT}"/>'
    s += f'<path d="{circle(cx, cy, r - 17)}" fill="{grad([(0, "#2e3a6e", 1), (1, "#141a3a", 1)])}"/>'
    for i in range(24):
        a = i * math.tau / 24
        r1, r2 = r - 22, r - (32 if i % 6 == 0 else 27)
        s += f'<path d="M{cx + r1 * math.sin(a)},{cy - r1 * math.cos(a)} L{cx + r2 * math.sin(a)},{cy - r2 * math.cos(a)}" stroke="#c9d3ee" stroke-opacity="0.8" stroke-width="{3 if i % 6 == 0 else 2}" stroke-linecap="round"/>'
    s += f'<path d="{circle(cx, cy, 16)}" fill="{OUT}"/><path d="{circle(cx, cy, 13)}" fill="{grad([(0, "#ffe27a", 1), (1, "#c98410", 1)])}"/>'
    s += f'<path d="{rrect(cx - 3, cy - 8, 6, 16, 3)}" fill="{OUT}"/>'
    return s
comp("LockDial", 200, 200, dial, None, "lock dial face (lockpick ring)")

# 5 lock pick: gold handle at the bottom, steel shaft, hooked tip at the top (the needle)
def pick(x, y):
    w, h = 20, 48
    cx = x + w / 2
    s = f'<path d="M{cx},{y + 30} V{y + 6} L{cx + 5},{y + 2}" fill="none" stroke="{OUT}" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>'
    s += f'<path d="M{cx},{y + 30} V{y + 6} L{cx + 5},{y + 2}" fill="none" stroke="#e6ecfa" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>'
    s += beveled(rr, x + 2, y + 28, w - 4, 20, BRASS, 6, ow=2, lip=2, gloss=0.3, shadow=False)
    return s
comp("LockPick", 20, 48, pick, None, "lock pick (lockpick needle)")

# 6 plug: round glossy cap, white for tinting (wire ends)
comp("PlugWhite", 44, 44, lambda x, y: beveled(ci, x, y, 44, 44, WHITE, 0, lip=4, gloss=0.4), None, "wire plug, tinted per wire")

# 7 cable: tube, white for tinting, stretches along its length (drawn wires)
def cable(x, y):
    w, h = 120, 18
    s = f'<path d="{rrect(x, y, w, h, 9)}" fill="{OUT}"/>'
    s += f'<path d="{rrect(x + 3, y + 3, w - 6, h - 6, 6)}" fill="{grad([(0, "#ffffff", 1), (1, "#c3c8d8", 1)])}"/>'
    s += f'<path d="M{x + 8},{y + 6} H{x + w - 8}" stroke="#ffffff" stroke-opacity="0.9" stroke-width="2" stroke-linecap="round"/>'
    return s
comp("CableWhite", 120, 18, cable, (12, 8, 12, 8), "cable, tinted per wire")

# 8 key cap: chunky key with a deep lip, white for tinting (memory pads, keypad keys, scramble tiles)
comp("KeyCapWhite", 76, 76, lambda x, y: beveled(rr, x, y, 76, 76, WHITE, 16, lip=9, gloss=0.35), (22, 20, 22, 30), "key cap, tinted")

# 9 scan pad: dark glass, faint grid, lime corner brackets (fingerprint target)
def scanpad(x, y):
    w, h = 200, 250
    s = beveled(rr, x, y, w, h, DARK, 18, lip=6, gloss=0.08)
    ix, iy, iw, ih = x + 14, y + 14, w - 28, h - 34
    s += f'<path d="{rrect(ix, iy, iw, ih, 10)}" fill="{grad([(0, "#103c44", 1), (1, "#06181d", 1)])}"/>'
    for gx in range(int(ix) + 16, int(ix + iw), 16):
        s += f'<path d="M{gx},{iy + 4} V{iy + ih - 4}" stroke="#45d6f2" stroke-opacity="0.10" stroke-width="1"/>'
    for gy in range(int(iy) + 16, int(iy + ih), 16):
        s += f'<path d="M{ix + 4},{gy} H{ix + iw - 4}" stroke="#45d6f2" stroke-opacity="0.10" stroke-width="1"/>'
    L = 22
    for (cx, cy, dx, dy) in ((ix + 6, iy + 6, 1, 1), (ix + iw - 6, iy + 6, -1, 1), (ix + 6, iy + ih - 6, 1, -1), (ix + iw - 6, iy + ih - 6, -1, -1)):
        s += f'<path d="M{cx},{cy + dy * L} V{cy} H{cx + dx * L}" fill="none" stroke="#b7f03a" stroke-width="4" stroke-linecap="round"/>'
    return s
comp("ScanPad", 200, 250, scanpad, None, "fingerprint scanner glass")

# 10 fingerprint: ridges as nested arcs, white for tinting (target and pieces)
def whorl(x, y):
    w, h = 100, 130
    cx, cy = x + w / 2, y + h / 2
    s = ""
    for i in range(9):
        rx, ry = 6 + i * 5.2, 8 + i * 6.6
        gap = 0.35 + (i % 3) * 0.25
        a0, a1 = -math.pi / 2 + gap, -math.pi / 2 + math.tau - gap
        p0 = (cx + rx * math.cos(a0), cy + ry * math.sin(a0))
        p1 = (cx + rx * math.cos(a1), cy + ry * math.sin(a1))
        d = f"M{p0[0]},{p0[1]} A{rx},{ry} 0 1 1 {p1[0]},{p1[1]}"
        s += f'<path d="{d}" fill="none" stroke="#ffffff" stroke-width="3.2" stroke-linecap="round"/>'
    return s
comp("PrintWhorl", 100, 130, whorl, None, "fingerprint ridges, tinted")

# 11 LEDs: lit (white, tinted) and off
def led(on):
    def f(x, y):
        s = f'<path d="{circle(x + 12, y + 12, 12)}" fill="{OUT}"/>'
        if on:
            s += f'<path d="{circle(x + 12, y + 12, 9)}" fill="{grad([(0, "#ffffff", 1), (1, "#d9dde8", 1)])}"/>'
            s += f'<path d="{circle(x + 9, y + 9, 3)}" fill="#ffffff"/>'
        else:
            s += f'<path d="{circle(x + 12, y + 12, 9)}" fill="{grad([(0, "#3a4673", 1), (1, "#1a2246", 1)])}"/>'
        return s
    return f
comp("LedWhite", 24, 24, led(True), None, "status light, lit (tint)")
comp("LedOff", 24, 24, led(False), None, "status light, off")

# 12 spark: eight-point burst, gold to white (success)
def spark(x, y):
    cx, cy, R, r = x + 64, y + 64, 62, 18
    pts = []
    for i in range(16):
        a = i * math.tau / 16 - math.pi / 2
        rad = R if i % 2 == 0 else r
        if i % 4 == 2:
            rad = R * 0.62
        pts.append(f"{cx + rad * math.cos(a)},{cy + rad * math.sin(a)}")
    d = "M" + " L".join(pts) + " Z"
    s = f'<path d="{d}" fill="{OUT}" transform="translate(0 0)"/>'
    s += f'<path d="{d}" fill="{grad([(0, "#ffffff", 1), (0.5, "#ffe27a", 1), (1, "#ffbe2e", 1)])}" transform="translate({cx} {cy}) scale(0.9) translate({-cx} {-cy})"/>'
    return s
comp("Spark", 128, 128, spark, None, "success burst")

def build():
    cells, x, y, rowh, W = [], 0, 0, 0, 1100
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
