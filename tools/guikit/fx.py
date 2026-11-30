"""CrimeLife gacha VFX art (2026-12-01): card back and drawn particles (twinkle, soft glow, confetti, shockwave, coin),
kit style. White pieces are tinted by rarity in game. usage: python fx.py -> sheet.html, slices.json"""
import json, math
src = open("../guikit/kit.py").read().split("comps = []")[0]
exec(src)
comps = []
def comp(name, w, h, body, slice_=None, note=""):
    comps.append({"name": name, "w": w, "h": h, "body": body, "slice": slice_, "note": note})
PAD = 8
NAVY = ("#3b4a8f", "#2a3570", "#1c2452", "#0e1430")

def cardback(x, y):
    w, h = 156, 196
    s = beveled(rr, x, y, w, h, NAVY, 18, lip=7, gloss=0.18)
    ix, iy, iw, ih = x + 14, y + 14, w - 28, h - 36
    s += f'<path d="{rrect(ix, iy, iw, ih, 10)}" fill="none" stroke="#ffbe2e" stroke-width="3"/>'
    s += f'<path d="{rrect(ix + 7, iy + 7, iw - 14, ih - 14, 7)}" fill="none" stroke="#ffbe2e" stroke-opacity="0.45" stroke-width="1.5"/>'
    cx, cy = x + w / 2, y + h / 2 - 8
    # diamond emblem with a star
    d = f"M{cx},{cy - 34} L{cx + 26},{cy} L{cx},{cy + 34} L{cx - 26},{cy} Z"
    s += f'<path d="{d}" fill="{OUT}"/>'
    s += f'<path d="M{cx},{cy - 29} L{cx + 21},{cy} L{cx},{cy + 29} L{cx - 21},{cy} Z" fill="{grad([(0, "#ffe27a", 1), (1, "#e08a12", 1)])}"/>'
    pts = []
    for i in range(10):
        a = i * math.pi / 5 - math.pi / 2
        r = 11 if i % 2 == 0 else 4.5
        pts.append(f"{cx + r * math.cos(a)},{cy + r * math.sin(a)}")
    s += f'<path d="M{" L".join(pts)} Z" fill="#ffffff"/>'
    for (px, py) in ((ix + 16, iy + 16), (ix + iw - 16, iy + 16), (ix + 16, iy + ih - 16), (ix + iw - 16, iy + ih - 16)):
        s += f'<path d="{circle(px, py, 4)}" fill="#ffbe2e"/>'
    return s
comp("CardBack", 156, 196, cardback, None, "face-down gacha card")

def twinkle(x, y):
    cx, cy = x + 32, y + 32
    gid = uid("rg")
    defs.append(f'<radialGradient id="{gid}"><stop offset="0" stop-color="#ffffff" stop-opacity="0.9"/><stop offset="1" stop-color="#ffffff" stop-opacity="0"/></radialGradient>')
    s = f'<path d="{circle(cx, cy, 22)}" fill="url(#{gid})"/>'
    d = f"M{cx},{cy - 30} C{cx + 3},{cy - 4} {cx + 4},{cy - 3} {cx + 30},{cy} C{cx + 4},{cy + 3} {cx + 3},{cy + 4} {cx},{cy + 30} C{cx - 3},{cy + 4} {cx - 4},{cy + 3} {cx - 30},{cy} C{cx - 4},{cy - 3} {cx - 3},{cy - 4} {cx},{cy - 30} Z"
    s += f'<path d="{d}" fill="#ffffff"/>'
    return s
comp("Twinkle", 64, 64, twinkle, None, "sparkle particle (tint)")

def glow(x, y):
    gid = uid("rg")
    defs.append(f'<radialGradient id="{gid}"><stop offset="0" stop-color="#ffffff" stop-opacity="1"/><stop offset="0.35" stop-color="#ffffff" stop-opacity="0.55"/><stop offset="1" stop-color="#ffffff" stop-opacity="0"/></radialGradient>')
    return f'<path d="{circle(x + 64, y + 64, 64)}" fill="url(#{gid})"/>'
comp("GlowSoft", 128, 128, glow, None, "soft light (tint)")

def confetti(kind):
    def f(x, y):
        if kind == 0:
            p = rrect(x + 4, y + 10, 24, 12, 3)
        elif kind == 1:
            p = f"M{x + 4},{y + 26} C{x + 10},{y + 4} {x + 22},{y + 28} {x + 28},{y + 6}"
            return f'<path d="{p}" fill="none" stroke="{OUT}" stroke-width="8" stroke-linecap="round"/><path d="{p}" fill="none" stroke="#ffffff" stroke-width="4.5" stroke-linecap="round"/>'
        else:
            p = f"M{x + 16},{y + 3} L{x + 29},{y + 27} L{x + 3},{y + 27} Z"
        return f'<path d="{p}" fill="{OUT}"/><path d="{p}" fill="#ffffff" transform="translate({x + 16} {y + 16}) scale(0.72) translate({-(x + 16)} {-(y + 16)})"/>'
    return f
for k in range(3):
    comp(f"Confetti{k + 1}", 32, 32, confetti(k), None, "confetti (tint)")

def shock(x, y):
    cx, cy = x + 64, y + 64
    gid = uid("rg")
    defs.append(f'<radialGradient id="{gid}"><stop offset="0.62" stop-color="#ffffff" stop-opacity="0"/><stop offset="0.8" stop-color="#ffffff" stop-opacity="1"/><stop offset="1" stop-color="#ffffff" stop-opacity="0"/></radialGradient>')
    return f'<path d="{circle(cx, cy, 64)}" fill="url(#{gid})"/>'
comp("Shockwave", 128, 128, shock, None, "expanding ring (tint)")

def coin(x, y):
    cx, cy = x + 24, y + 24
    s = f'<path d="{circle(cx, cy, 22)}" fill="{OUT}"/>'
    s += f'<path d="{circle(cx, cy, 19)}" fill="{grad([(0, "#ffe27a", 1), (1, "#d98a10", 1)])}"/>'
    s += f'<path d="{circle(cx, cy, 13)}" fill="none" stroke="#a85f00" stroke-width="2"/>'
    s += f'<text x="{cx}" y="{cy + 7}" font-family="Arial Black, Arial" font-weight="900" font-size="20" text-anchor="middle" fill="#a85f00">$</text>'
    s += f'<path d="M{cx - 12},{cy - 10} A16,16 0 0 1 {cx + 4},{cy - 16}" fill="none" stroke="#ffffff" stroke-opacity="0.8" stroke-width="3" stroke-linecap="round"/>'
    return s
comp("Coin", 48, 48, coin, None, "gold coin (legendary rain)")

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
