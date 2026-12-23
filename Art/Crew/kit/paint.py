# python paint.py <out dir> KEY [KEY ...]  -> <KEY>/color.png (1024): cloth per island, drawings from specs, light on edges that stick
# out, shade in the folds, stitches. The shirt front, trousers and shoes under the coat are islands like the rest.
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
 'satin': (lambda m: np.sin(xx[m]/46+yy[m]/90+4*big[m])*.15, .14), 'velvet': (lambda m: noise(7)[m]*.16+np.sin(xx[m]/60+3*big[m])*.05, .14), 'fur': (lambda m: noise(5, 1, 3)[m]*.20+noise(12, 1.6, 1)[m]*.13+noise(48)[m]*.07, .05),
 'spots': (lambda m: noise(12, 1.6, 1)[m]*.05+np.where(cells(74, m)[0]+noise(16)[m]*.10 < .25, -.86, 0), .04),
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
    d = {'edge': 'coat', 'hem': 'coat', 'solebase': 'sole', 'sleevetop': 'sleeve', 'sleeve': 'coat', 'lapel': 'coat', 'flap': 'coat', 'strap': 'coat', 'edge2': 'vest', 'knot': 'tie', 'rib': 'coat', 'hood': 'coat', 'back': 'coat', 'roll': 'sleeve', 'stem': None, 'pendant': 'chain', 'glovepalm': 'glove'}
    std = {'button': ('plain', (40, 38, 40)), 'buckle': ('metal', (196, 176, 120)), 'stem': ('plain', (44, 92, 44)), 'rose': ('velvet', (176, 18, 34)), 'chain': ('metal', (226, 172, 62)), 'zip': ('metal', (150, 150, 155)), 'belt': ('leather', (44, 32, 26)), 'collar': ('cotton', (236, 234, 226)), 'shirtcuff': ('cotton', (236, 234, 226)), 'lining': ('satin', (60, 58, 64))}
    k = n[:-1] if n[-1] in 'FBLR' and n[:-1] in d else n
    if d.get(k): return base(d[k], cloth)
    assert k in std, f'no cloth for {n}'; return std[k]
def sheet(key):
    D = os.path.join(OUT, key); J = json.load(open(D+'/uv.json')); sp = specs.CREW[key]; cloth = {**specs.under(sp), **sp['cloth']}; names = J['names']; px = lambda u, v: (u*N, (1-v)*N)
    ids = Image.new('L', (N, N), 255); d = ImageDraw.Draw(ids)
    for uv, k in J['T']: q = [px(*p) for p in uv]; d.polygon(q, fill=k); d.line(q+[q[0]], fill=k, width=3)
    ID = np.asarray(ids); inside = ID < 255; col = np.zeros((N, N, 3), 'u1'); f = np.ones((N, N), 'f')
    for k, n in enumerate(names):
        fab, c = base(n, cloth); pat, var = FAB[fab]; m = ID == k; col[m] = c; f[m] = 1+var*big[m]+.07*mid[m]+.05*fine[m]+(pat(m) if pat else 0)
    S = Sheet(J, Image.fromarray(col)); S.ID = ID
    under(S, sp, names)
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
        elif n.startswith('leg'): img[m] *= (1+.09*np.exp(-((v+1.02)/.17)**2)*np.sin(v*38+u*3+2*b)+.09*np.exp(-((v+1.62)/.12)**2)*np.sin(v*46+u*2)+.05*np.exp(-((v+.05)/.2)**2)*np.sin(u*9+v*20)-.10*np.clip(-v-.9, 0, 1))[:, None]
        elif n == 'vest': img[m] *= (1+.05*np.sin(v*9+u*4)*np.clip(1.4-v, 0, 1)+.04*(v-.9))[:, None]
    for n, c in sp.get('stitch', {}).items():
        for q in (n, n+'F', n+'B'):
            if q not in names: continue
            m = ID == names.index(q); a = blur(m.astype('f'), 13); line = (np.abs(a-.80) < .035)*(np.floor((xx+yy)/9) % 2 == 0)*m; img[line] = img[line]*.45+np.array(c, 'f')*.55
    out = np.clip(img, 0, 255).astype('u1'); have = inside.copy()      # bleed the paint past every piece so no seam shows from afar
    for _ in range(14):
        for ax, s in ((0, 1), (0, -1), (1, 1), (1, -1)): r, h = np.roll(out, s, ax), np.roll(have, s, ax); m = h & ~have; out[m] = r[m]; have |= m
    Image.fromarray(out).resize((1024, 1024), Image.LANCZOS).save(D+'/color.png')
# ---------- the under layer's own drawings ----------
class Wide:                                                            # the shirts' drawings give line widths for 64 pixels a stud
    def __init__(s, d, k): s.d, s.k = d, k
    def line(s, xy, fill=None, width=1): s.d.line(xy, fill=fill, width=max(2, round(width*s.k)), joint='curve')
    def __getattr__(s, n): return getattr(s.d, n)
def under(S, sp, names):
    q, t = sp['pants'], sp['shirt']; tone = lambda c, k: tuple(int(max(0, min(255, v*k+(14 if k > 1 else 0)))) for v in c); shoe = q.get('shoe', (30, 28, 28)); lace = q.get('lace', tone(shoe, 1.8))
    if t.get('draw'): S.on('under', lambda d, at: t['draw'](Wide(d, S.S/64), at))
    for n in ('hipF', 'hipB'):
        if q.get('belt'): S.box(n, -3, .27, 3, .40, q['belt']); S.line(n, [(-3, .285), (3, .285)], tone(q['belt'], 1.5), .012); S.line(n, [(-3, .385), (3, .385)], tone(q['belt'], 1.5), .012)
    if q.get('belt'): b = q.get('buckle', (190, 170, 110)); S.box('hipF', -.12, .255, .12, .415, b); S.box('hipF', -.075, .295, .075, .375, q['belt']); S.box('hipF', -.01, .32, .075, .35, b)
    S.line('hipF', [(0, .26), (0, -.1)], tone(q['c'], .6), .02)
    for n in ('leg', 'legL', 'legR'):
        c = q.get('c2', q['c']) if n == 'legL' else q['c']
        if q.get('crease'): S.line(n, [(.018, .1), (.018, -1.7)], tone(c, .72), .03); S.line(n, [(-.014, .1), (-.014, -1.7)], tone(c, 1.22), .03)
        if q.get('stripe'): S.box(n, .92, -1.75, 1.05, .1, q['stripe'])
        elif q.get('fab') in ('denim', 'cord', 'cotton'):               # work trousers: outer seam, front and back pockets
            st = tone(c, 1.45); S.line(n, [(.98, .1), (.98, -1.7)], tone(c, .6), .02); S.line(n, [(1.01, .1), (1.01, -1.7)], st, .012); S.line(n, [(.34, .05), (.42, -.12), (.62, -.22), (.95, -.24)], st, .016); S.line(n, [(1.74, -.12), (2.2, -.12), (2.2, -.46), (1.97, -.54), (1.74, -.46), (1.74, -.12)], st, .016); S.line(n, [(-3, -1.60), (3, -1.60)], st, .012)
        else: S.line(n, [(.98, .1), (.98, -1.7)], tone(c, .7), .018)
    if q.get('boot', 104) > 72:
        for z in (-1.66, -1.72, -1.78): S.line('shoe', [(-.17, z), (.17, z-.02)], lace, .022)
        for z in (-1.44, -1.50, -1.56, -1.62): S.line('shaft', [(-.17, z), (.17, z-.02)], lace, .022)
    S.line('shoe', [(-3, -1.885), (3, -1.885)], tone(shoe, .6), .02)
if __name__ == '__main__':
    for key in KEYS: sheet(key); print('PAINTED', key, flush=True)
