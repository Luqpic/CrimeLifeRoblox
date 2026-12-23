# python paint.py <out dir> KEY [KEY ...]  -> <KEY>/color.png (1024): cloth per island, drawings from specs, light on edges that stick
# out, shade in the folds, stitches; and <KEY>/shirt.png, pants.png: the classic 585x559 clothes worn under it.
import json, sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import specs
OUT, KEYS = sys.argv[1], sys.argv[2:]; N = 2048; yy, xx = np.mgrid[0:N, 0:N].astype('f'); rng = np.random.default_rng(7); TAU = 2*np.pi
def noise(cell, fx=1, fy=1):
    a, b = max(2, int(N/cell/fy)), max(2, int(N/cell/fx)); return np.asarray(Image.fromarray((rng.random((a, b))*255).astype('u1')).resize((N, N), Image.BICUBIC), 'f')/255-.5
def blur(a, r): return np.asarray(Image.fromarray(np.clip(a*255, 0, 255).astype('u1')).filter(ImageFilter.GaussianBlur(r)), 'f')/255
big, mid, fine = noise(260), noise(70), noise(5)
def herring(w, p, m): x, y = xx[m], yy[m]; return np.sin((y+np.where(np.floor(x/w) % 2 == 0, 1, -1)*(x % w))*TAU/p)
def cells(size, m):                                                    # scales: distance to the nearest jittered point
    x, y = xx[m]/size, yy[m]/size; best = np.full(x.shape, 9., 'f'); two = best.copy(); jit = np.random.default_rng(3).random((64, 64, 2)).astype('f')
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            a, b = np.floor(x)+i, np.floor(y)+j; q = jit[b.astype(int) % 64, a.astype(int) % 64]; d = np.hypot(a+.2+.6*q[:, 0]-x, b+.2+.6*q[:, 1]-y); two = np.where(d < best, best, np.minimum(two, d)); best = np.minimum(best, d)
    return best, two-best
FAB = {                                                                # name: (pattern over the island's pixels, how much the big noise shows)
 'plain': (None, .08), 'cotton': (lambda m: np.sin(xx[m]*TAU/5)*np.sin(yy[m]*TAU/5)*.04, .07), 'herring': (lambda m: herring(20, 9, m)*.10, .10), 'tweed': (lambda m: herring(16, 9, m)*.13+noise(7)[m]*.28, .08),
 'suit': (lambda m: np.sin((xx[m]+yy[m])*TAU/7)*.045, .06), 'pin': (lambda m: np.sin((xx[m]+yy[m])*TAU/7)*.04+.75*(np.abs((xx[m] % 46)-23) < 1.7), .06), 'denim': (lambda m: np.sin((xx[m]-yy[m]*2)*TAU/8)*.10+noise(40)[m]*.10, .09),
 'cord': (lambda m: np.sin(xx[m]*TAU/15)*.14, .10), 'knit': (lambda m: np.sin(xx[m]*TAU/13)*.13+np.sin(yy[m]*TAU/9)*.05, .08), 'leather': (lambda m: noise(18)[m]*.13+np.clip(noise(90, 1, .5)[m]-.2, 0, 1)*.5, .10),
 'satin': (lambda m: np.sin(xx[m]/46+yy[m]/90+4*big[m])*.15, .14), 'velvet': (lambda m: noise(7)[m]*.16+np.sin(xx[m]/60+3*big[m])*.05, .14), 'fur': (lambda m: noise(5, 1, 3)[m]*.75+noise(11, 1.6, 1)[m]*.55+noise(48)[m]*.5, .15),
 'snake': (lambda m: (lambda d, e: np.where(e < .10, -.62, .10-.35*d))(*cells(30, m))+np.where(noise(75)[m] > .15, -.36, 0), .10), 'leafy': (lambda m: (lambda d, e: np.where(e < .07, -.35, .16-.3*d))(*cells(58, m)), .2),
 'check': (lambda m: .16*(np.abs((xx[m] % 92)-46) < 9)+.16*(np.abs((yy[m] % 92)-46) < 9)+np.sin((xx[m]+yy[m])*TAU/7)*.05, .06), 'metal': (lambda m: np.sin(yy[m]*TAU/18)*.25, .1), 'silk': (lambda m: np.sin((xx[m]+yy[m])*TAU/26)*.10, .1)}
class Sheet:                                                           # drawings in studs on an island (front islands: x to the character's left, z up)
    def __init__(s, J, col): s.J, s.S, s.col = J, N/J['W'], col
    def at(s, n, u, v): i = s.J['isl'][n]; return ((u*i['d']-i['box'][0]+i['pos'][0])*s.S, (i['box'][3]-v*i['d']+i['pos'][1])*s.S)
    def mask(s, n): return Image.fromarray(((s.ID == s.J['names'].index(n))*255).astype('u1'))
    def on(s, n, f):                                                   # f(draw, at) draws on a copy; only the island's own pixels are kept
        if n not in s.J['isl']: return
        c = s.col.copy(); f(ImageDraw.Draw(c), lambda u, v: s.at(n, u, v)); s.col.paste(c, (0, 0), s.mask(n))
    def poly(s, n, pts, c): s.on(n, lambda d, at: d.polygon([at(*p) for p in pts], fill=c))
    def box(s, n, x0, z0, x1, z1, c): s.poly(n, [(x0, z0), (x1, z0), (x1, z1), (x0, z1)], c)
    def line(s, n, pts, c, w=.03): s.on(n, lambda d, at: d.line([at(*p) for p in pts], fill=c, width=max(2, int(w*s.J['isl'][n]['d']*s.S)), joint='curve'))
    def dots(s, n, step, r, c, x=(-3.4, 3.4), z=(-1.3, 2.3), shift=True):
        def f(d, at):
            k = 0; b = z[0]
            while b < z[1]:
                a = x[0]+(step/2 if shift and k % 2 else 0)
                while a < x[1]: p, q = at(a-r, b+r), at(a+r, b-r); d.ellipse([*p, *q], fill=c); a += step
                b += step*(.87 if shift else 1); k += 1
        s.on(n, f)
    def hexes(s, n, r, c, w=.012):
        def f(d, at):
            for j in range(-14, 26):
                for i in range(-26, 27):
                    a, b = i*r*1.75+(r*.875 if j % 2 else 0), j*r*1.52
                    if abs(a) < 3.3 and -1.2 < b < 2.3: d.line([at(a+r*np.sin(k*np.pi/3), b+r*np.cos(k*np.pi/3)) for k in range(7)], fill=c, width=max(2, int(w*s.S)))
        s.on(n, f)
    def palms(s, n, c, count=16, size=.30, seed=1, x=(-1.6, 1.6), z=(-.3, 2.1)):
        r = np.random.default_rng(seed)
        def f(d, at):
            P = []
            for _ in range(count*30):
                a, b = r.uniform(*x), r.uniform(*z)
                if len(P) < count and all(np.hypot(a-p, b-q) > size*1.05 for p, q in P): P.append((a, b))
            for a, b in P:
                t = r.uniform(-.35, .35); d.line([at(a, b), at(a+t*size*.6, b-size*.75)], fill=c, width=int(.035*s.S))
                for k in range(7):
                    g = -.2+k*np.pi/5.2; e = (a+np.cos(g)*size*.62, b+np.sin(g)*size*.42-.05*size); m = (a+np.cos(g)*size*.34, b+np.sin(g)*size*.42+.10*size); d.polygon([at(a, b), at(*m), at(*e), at(m[0], m[1]-.13*size)], fill=c)
        s.on(n, f)
def base(n, cloth):
    for k in (n, n[:-1] if n[-1] in 'FBLR' else n): 
        if k in cloth: return cloth[k]
    d = {'edge': 'coat', 'hem': 'coat', 'sleevetop': 'sleeve', 'sleeve': 'coat', 'lapel': 'coat', 'flap': 'coat', 'strap': 'coat', 'edge2': 'vest', 'knot': 'tie', 'rib': 'coat', 'hood': 'coat', 'back': 'coat', 'roll': 'sleeve', 'stem': None, 'pendant': 'chain'}
    std = {'button': ('plain', (40, 38, 40)), 'buckle': ('metal', (196, 176, 120)), 'stem': ('plain', (44, 92, 44)), 'rose': ('velvet', (176, 18, 34)), 'chain': ('metal', (226, 172, 62)), 'zip': ('metal', (150, 150, 155)), 'belt': ('leather', (44, 32, 26)), 'collar': ('cotton', (236, 234, 226)), 'shirtcuff': ('cotton', (236, 234, 226)), 'lining': ('satin', (60, 58, 64))}
    k = n[:-1] if n[-1] in 'FBLR' and n[:-1] in d else n
    if d.get(k): return base(d[k], cloth)
    assert k in std, f'no cloth for {n}'; return std[k]
def sheet(key):
    D = os.path.join(OUT, key); J = json.load(open(D+'/uv.json')); sp = specs.CREW[key]; cloth = sp['cloth']; names = J['names']; px = lambda u, v: (u*N, (1-v)*N)
    ids = Image.new('L', (N, N), 255); d = ImageDraw.Draw(ids)
    for uv, k in J['T']: q = [px(*p) for p in uv]; d.polygon(q, fill=k); d.line(q+[q[0]], fill=k, width=3)
    ID = np.asarray(ids); inside = ID < 255; col = np.zeros((N, N, 3), 'u1'); f = np.ones((N, N), 'f')
    for k, n in enumerate(names):
        fab, c = base(n, cloth); pat, var = FAB[fab]; m = ID == k; col[m] = c; f[m] = 1+var*big[m]+.07*mid[m]+.05*fine[m]+(pat(m) if pat else 0)
    S = Sheet(J, Image.fromarray(col)); S.ID = ID
    if sp.get('draw'): sp['draw'](S)
    img = np.asarray(S.col, 'f')*f[..., None]; rim = blur(inside.astype('f'), 16); img *= (.80+.20*np.clip((rim-.5)*2.2, 0, 1))[..., None]
    hi, lo = Image.new('L', (N, N)), Image.new('L', (N, N)); dh, dl = ImageDraw.Draw(hi), ImageDraw.Draw(lo)
    for u0, v0, u1, v1, convex, a in J['E']: (dh if convex else dl).line([px(u0, v0), px(u1, v1)], fill=255, width=9 if a > .8 else 6)
    press = np.clip(.75+1.5*mid+.8*noise(28), .15, 1.3); H, L = blur(np.asarray(hi, 'f')/255, 4)*press, blur(np.asarray(lo, 'f')/255, 9)
    img += (np.where(img.mean(-1) < 170, 26, 8)*H)[..., None]*np.array((1, .98, .94), 'f'); img *= (1-.38*L)[..., None]
    for k, n in enumerate(names):                                      # soft folds: skirts, chest, elbows; a little darker towards the hem
        i = J['isl'][n]; m = ID == k; u = (xx[m]/S.S-i['pos'][0]+i['box'][0])/i['d']; v = (i['box'][3]-yy[m]/S.S+i['pos'][1])/i['d']; b = big[m]
        if n in ('coatF', 'coatB', 'lining'): img[m] *= (1+.11*np.clip((.5-v)/1.4, 0, 1)*np.sin(u*9+2*b)+.045*np.sin(v*9+u*4+3*b)*np.clip(1.5-v, 0, 1)+.05*np.clip(v-.8, -1, 1))[:, None]
        elif n.startswith('sleeve') and n != 'sleevetop': img[m] *= (1+.10*np.exp(-((v-1.02)/.16)**2)*np.sin(v*42+u*3)+.05*np.clip(v-1.1, -1, 1))[:, None]
        elif n == 'vest': img[m] *= (1+.05*np.sin(v*9+u*4)*np.clip(1.4-v, 0, 1)+.04*(v-.9))[:, None]
    for n, c in sp.get('stitch', {}).items():
        for q in (n, n+'F', n+'B'):
            if q not in names: continue
            m = ID == names.index(q); a = blur(m.astype('f'), 13); line = (np.abs(a-.80) < .035)*(np.floor((xx+yy)/9) % 2 == 0)*m; img[line] = img[line]*.45+np.array(c, 'f')*.55
    out = np.clip(img, 0, 255).astype('u1'); have = inside.copy()      # bleed the paint past every piece so no seam shows from afar
    for _ in range(14):
        for ax, s in ((0, 1), (0, -1), (1, 1), (1, -1)): r, h = np.roll(out, s, ax), np.roll(have, s, ax); m = h & ~have; out[m] = r[m]; have |= m
    Image.fromarray(out).resize((1024, 1024), Image.LANCZOS).save(D+'/color.png')
# ---------- the classic shirt and trousers ----------
W, H = 585, 559; ty, tx = np.mgrid[0:H, 0:W].astype('f'); grain = np.random.default_rng(5).random((H, W)).astype('f')-.5; soft = np.asarray(Image.fromarray((np.random.default_rng(6).random((40, 42))*255).astype('u1')).resize((W, H), Image.BICUBIC), 'f')/255-.5
TORSO = dict(F=(231, 74, 128), R=(165, 74, 64), L=(361, 74, 64), B=(427, 74, 128)); LIMB = {'F': (217, 308), 'B': (85, 440), 'S': (19, 151, 374, 506)}
def tcloth(kind):
    col = np.floor(tx/6); return {'denim': 1+.10*np.sin((tx-ty*2)*TAU/3)+.16*soft+.08*grain, 'herring': 1+.09*np.sin((ty+np.where(col % 2 == 0, 1, -1)*(tx % 6))*TAU/3.5)+.06*grain, 'pin': 1+.05*grain+.7*(tx % 11 < 1), 'suit': 1+.04*np.sin((tx+ty)*TAU/3)+.05*grain,
        'leather': 1+.5*np.clip(soft-.1, 0, 1)+.25*soft+.04*grain, 'cord': 1+.10*np.sin(tx*TAU/4)+.05*grain, 'leafy': 1+.5*soft+.14*np.sin(tx/3+ty/5)*np.sin(ty/4), 'satin': 1+.14*np.sin(tx/9+ty/22)+.03*grain}.get(kind, 1+.05*grain+.05*soft)
FACES = [(x, y, w, 128) for x, y, w in TORSO.values()]+[(231, 8, 128, 64), (231, 204, 128, 64)]+[(x, 355, 64, 128) for l in LIMB.values() for x in l]+[(x, y, 64, 64) for x in (217, 308) for y in (289, 485)]
def bleed(a, n=12):                                                    # paint runs on past the faces' edges, never into bare skin on a face: from afar Roblox blurs the edge with what lies beside it
    free = np.ones((H, W), bool); have = a[..., 3] > 0
    for x, y, w, h in FACES: free[y:y+h, x:x+w] = False
    for _ in range(n):
        for ax, s in ((0, 1), (0, -1), (1, 1), (1, -1)): m = np.roll(have, s, ax) & ~have & free; a[m] = np.roll(a, s, ax)[m]; have |= m
    return a
def classic(key):
    sp = specs.CREW[key]; s, p = np.zeros((H, W, 4), 'f'), np.zeros((H, W, 4), 'f')
    def fill(a, x, y, w, h, c, f=None): r = np.s_[max(0, y):y+h, x:x+w]; a[r][..., :3] = np.array(c, 'f')*(f if f is not None else tcloth(''))[r][..., None]; a[r][..., 3] = 255
    q = sp['pants']; f = tcloth(q.get('fab', 'suit')); fall = f*(1.05-.16*np.clip(ty-355, 0, 128)/128); c = q['c']; cut = sp['shirt'].get('cut', 105); shoe = q.get('shoe', (30, 28, 28)); boot = q.get('boot', 104); short = q.get('short'); waist = cut if cut > 60 else 105   # a tank or bare chest has no classic shirt: the belt stays at the waist
    for x, y, w in TORSO.values():
        fill(p, x, y+waist-9, w, 137-waist, c, f)
        if q.get('belt'): fill(p, x, y+waist, w, 7, q['belt'])
    if q.get('belt'): fill(p, 288, 74+waist, 14, 7, q.get('buckle', (190, 170, 110)))
    fill(p, 231, 204, 128, 64, c, f)
    for side, spots in LIMB.items():
        for i, x in enumerate(spots):
            left = x > 290; cc = q.get('c2', c) if left else c; y = 355
            fill(p, x, y, 64, boot, cc, fall)
            if q.get('crease') and side != 'S': p[y:y+boot, x+31:x+33, :3] *= 1.18; p[y:y+boot, x+33:x+35, :3] *= .82
            if side == 'S': p[y:y+boot, x+32, :3] *= .75
            if q.get('stripe') and side == 'S': fill(p, x+28, y, 8, boot, q['stripe'])
            if short: p[y+short-3:y+short, x:x+64, :3] *= .7; p[y+short:y+boot, x:x+64] = 0
            else: p[y+boot-4:y+boot, x:x+64, :3] *= .68
            if q.get('sock'): fill(p, x, y+q['sock'][0], 64, boot-q['sock'][0], q['sock'][1])
            fill(p, x, y+boot, 64, 128-boot, shoe, tcloth('leather') if boot < 100 else None); p[y+124:y+128, x:x+64, :3] = np.array(q.get('sole', [v*.5 for v in shoe]), 'f')
            if side == 'F' and boot >= 100:
                for r in range(105, 113, 3): p[y+r:y+r+1, x+24:x+40, :3] = np.array(q.get('lace', [min(255, v*1.9+14) for v in shoe]), 'f')
            if boot < 100: p[y+boot:y+boot+5, x:x+64, :3] *= .7; p[y+104:y+107, x:x+64, :3] *= .65
    for i, x in enumerate((217, 308)): fill(p, x, 289, 64, 64, q.get('c2', c) if i else c, f); fill(p, x, 485, 64, 64, q.get('sole', (22, 21, 22)))
    t = sp['shirt']; top = t.get('top'); ff = tcloth(t.get('fab', ''))
    if top:
        for x, y, w in TORSO.values(): fill(s, x, y, w, cut, top, ff)
        fill(s, 231, 8, 128, 64, t.get('under', top))
    for x0 in [v for l in LIMB.values() for v in l]:
        y = 0
        for r, cc in t.get('arms', []):
            cc = t['arms2'][y] if t.get('arms2') and x0 > 290 and y in t['arms2'] else cc
            if cc: fill(s, x0, 355+y, 64, r-y, cc, tcloth(t.get('afab', '')))
            y = r
    if t.get('arms') and t['arms'][0][1]:
        for i, x in enumerate((217, 308)): fill(s, x, 289, 64, 64, t.get('arms2', {}).get(0, t['arms'][0][1]) if i else t['arms'][0][1])
    if t.get('hands'):
        for x0 in [v for l in LIMB.values() for v in l]: fill(s, x0, 355+100, 64, 28, t['hands'], tcloth('leather'))
        for x in (217, 308): fill(s, x, 485, 64, 64, t['hands'])
    a = [Image.fromarray(np.clip(k, 0, 255).astype('u1'), 'RGBA') for k in (s, p)]
    if t.get('neck'):                                                  # open collar: the bare chest shows through (studs: half width at the top, depth)
        w, dep = t['neck']; X = lambda u: 295+u*64; m = Image.new('L', (W, H), 0); ImageDraw.Draw(m).polygon([(X(-w), 74), (X(w), 74), (X(0), 74+dep*64)], fill=255); k = np.asarray(m); b = np.array(a[0]); b[k > 0] = 0; b[8:72, 231:359] = 0 if not t.get('under') else b[8:72, 231:359]; a[0] = Image.fromarray(b, 'RGBA')
    if t.get('draw'): t['draw'](ImageDraw.Draw(a[0]), lambda x, z: (295+x*64, 74+(2-z)*64))   # front in studs, x to the character's left
    for n, i in zip(('shirt', 'pants'), a): Image.fromarray(bleed(np.array(i))).save(f'{OUT}/{key}/{n}.png')
if __name__ == '__main__':
    for key in KEYS: sheet(key); classic(key); print('PAINTED', key, flush=True)
