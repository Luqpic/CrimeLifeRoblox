# The crew's 3D clothes: garments as functions, drawn on the plain R15 block body and moved to the crew body at the end.
# 1 unit = 1 stud, front = -y, up = z, the character's left = +x. Torso x +-1, z 0..2 (waist .4); arms x 1..2; legs below 0.
# Every piece names its island (one box on the texture sheet); mirrored pairs share one island. Front islands use u = x, v = z,
# so paint.py can draw in studs on the chest. Used by build.py (Blender); one character = one entry in specs.py.
import math
from mathutils import Vector
import mathutils.geometry as geo
V, F, UVS, ISL, WGT, GRP, LOOK = [], [], [], [], [], [], {}
DENS = {}
lerp = lambda a, b, t: a+(b-a)*t
def reset():
    for l in (V, F, UVS, ISL, WGT, GRP): l.clear()
    LOOK.clear(); DENS.clear(); VEST.clear()
def smooth(a, b, x):
    t = max(0, min(1, (x-a)/(b-a))); return t*t*(3-2*t)
def tab(t, z):                                                         # table lookup, z going down
    for (z0, a), (z1, b) in zip(t, t[1:]):
        if z <= z0 and z >= z1: return lerp(a, b, (z0-z)/(z0-z1))
    return t[0][1] if z > t[0][0] else t[-1][1]

# ---------- weights: which body part carries a point (waist bends at z .397, elbow at 1.03) ----------
WAIST = .397                                                             # the cloth bends where the body does: blended softer, its hard corners come through on every twist (2026-12-24)
def w_body(p):                                                         # below the hip the cloth goes with the thigh, all of it, as the trousers do: less, and the thigh comes through (2026-12-24)
    z, x = p[2], p[0]; up = float(z > WAIST); leg = smooth(0, 1, (.04-z)/.2); left = smooth(-.07, -.05, x); low = 1-up   # what sits on the centre line (buttons) goes with the left half
    return {'UpperTorso': up, 'LowerTorso': low*(1-leg), 'LeftUpperLeg': low*leg*left, 'RightUpperLeg': low*leg*(1-left)}
def half(w, sg): return lambda p: w((max(p[0], .1) if sg > 0 else min(p[0], -.1), p[1], p[2]))   # one half of a garment, up to its centre line, goes with its own leg
def w_arm(side):
    def f(p):
        u = smooth(.9, 1.16, p[2]); return {side+'UpperArm': u, side+'LowerArm': 1-u}
    return f
w_top = lambda p: {'UpperTorso': 1.0}
w_hip = lambda p: {'LowerTorso': 1.0}

# ---------- primitives ----------
def group(look): g = len(LOOK); LOOK[g] = look; return g             # look: which way the faces must point (see outward)
def vert(p, w): V.append(Vector(p)); WGT.append(w(p)); return len(V)-1
def face(ids, uv, isl, g): F.append(ids); UVS.append(uv); ISL.append(isl); GRP.append(g)
def grid(rows, w, isl, look='out', uv=None):
    g = group(look); R, C = len(rows), len(rows[0]); ids = [[vert(p, w) for p in row] for row in rows]; D = lambda a, b: (Vector(a)-Vector(b)).length
    if uv is None:
        us = []
        for r in rows:
            a = [0]
            for c in range(C-1): a.append(a[-1]+D(r[c+1], r[c]))
            us.append([x-a[-1]/2 for x in a])
        vs = [0]
        for r in range(R-1): vs.append(vs[-1]-sum(D(rows[r+1][c], rows[r][c]) for c in range(C))/C)
        uv = [[(us[r][c], vs[r]) for c in range(C)] for r in range(R)]
    for r in range(R-1):
        for c in range(C-1):
            q = [(r, c), (r, c+1), (r+1, c+1), (r+1, c)]; face([ids[a][b] for a, b in q], [uv[a][b] for a, b in q], isl, g)
def slab(outline, at, w, isl, thick=.05, bev=.018, look='front', uv=None):  # flat shape with thickness and a rounded rim; at(a, b, height) -> point
    g = group(look); n = len(outline)
    if sum(outline[i][0]*outline[(i+1) % n][1]-outline[(i+1) % n][0]*outline[i][1] for i in range(n)) < 0: outline = outline[::-1]
    def inset(k):
        res = []
        for i in range(n):
            a, b, c = Vector(outline[i-1]), Vector(outline[i]), Vector(outline[(i+1) % n])
            d1, d2 = (b-a).normalized(), (c-b).normalized(); n1, n2 = Vector((-d1.y, d1.x)), Vector((-d2.y, d2.x))
            m = n1+n2; m = m/max(.35, m.dot(n1)) if m.length > 1e-6 else n1; res.append(tuple(b+m*k))
        return res
    uvr = [inset(bev), outline, inset(-(thick-bev))]
    ids = [[vert(at(a, b, h), w) for a, b in ring] for ring, h in ((uvr[0], thick), (outline, thick-bev), (outline, -.01))]
    for r in range(2):
        for i in range(n):
            j = (i+1) % n; q = [(r, i), (r+1, i), (r+1, j), (r, j)]; face([ids[a][b] for a, b in q], [uvr[a][b] for a, b in q], isl, g)
    for t in geo.tessellate_polygon([[Vector((p[0], p[1], 0)) for p in uvr[0]]]):
        a, b, c = [Vector(uvr[0][k]) for k in t]
        if (b-a).cross(c-a) < 0: t = (t[0], t[2], t[1])
        face([ids[0][k] for k in t], [uvr[0][k] for k in t], isl, g)
def tube(pts, rad, w, isl, sides=5, closed=False):
    pts = [Vector(p) for p in pts]; pts += [pts[0]] if closed else []; L = 0; rows, uv = [], []; a = None
    for i, p in enumerate(pts):
        t = (pts[min(i+1, len(pts)-1)]-pts[max(i-1, 0)]).normalized()
        if a is None: a = t.cross(Vector((0, 1, 0))); a = a if a.length > .3 else t.cross(Vector((1, 0, 0)))
        a = (a-t*a.dot(t)).normalized(); b = t.cross(a)                # carried along the curve, so the ring never flips
        if i: L += (p-pts[i-1]).length
        r = rad(i/(len(pts)-1)) if callable(rad) else rad
        rows.append([tuple(p+(a*math.cos(k*math.tau/sides)+b*math.sin(k*math.tau/sides))*r) for k in range(sides+1)]); uv.append([(k*math.tau*r/sides, L) for k in range(sides+1)])
    grid(rows, w, isl, lambda c: c-min(pts, key=lambda p: (p-c).length), uv)
def disc(c, rad, w, isl, h=.03, n=8):
    g = group('front'); c = Vector(c); f = Vector((0, -1, 0))
    ring = lambda r, d: [vert(c+f*d+Vector((math.cos(k*math.tau/n), 0, math.sin(k*math.tau/n)))*r, w) for k in range(n)]
    uv = lambda r: [(math.cos(k*math.tau/n)*r, math.sin(k*math.tau/n)*r) for k in range(n)]
    o, i, uo, ui = ring(rad, 0), ring(rad*.72, h), uv(rad*1.25), uv(rad*.72)
    for k in range(n): j = (k+1) % n; face([o[k], o[j], i[j], i[k]], [uo[k], uo[j], ui[j], ui[k]], isl, g)
    face(i, ui, isl, g)

# ---------- cuts: how wide (half), how far out in front and behind, per height ----------
CUT = {
 'coat':   dict(half=[(2, 1), (0, 1.02), (-.5, 1.035), (-1.2, 1.06)], front=[(2, .57), (1.6, .62), (1, .62), (.4, .61), (0, .62), (-.5, .635), (-1.2, .67)],
                back=[(2, .56), (1.5, .58), (.6, .56), (.3, .57), (0, .59), (-.5, .61), (-1.2, .66)], hem=-1.2, fold=.028),
 'jacket': dict(half=[(2, 1), (.9, 1.01), (.4, 1.014), (-.42, 1.045)], front=[(2, .555), (1.6, .59), (1, .59), (.4, .575), (-.42, .60)],
                back=[(2, .55), (1.5, .57), (.5, .545), (-.42, .59)], hem=-.42, fold=.02),
 'bomber': dict(half=[(2, 1.01), (1, 1.035), (.34, 1.05), (.22, 1.02), (.03, 1.015)], front=[(2, .555), (1.5, .60), (.9, .63), (.36, .645), (.22, .585), (.03, .565)],
                back=[(2, .55), (1.5, .59), (.9, .61), (.36, .63), (.22, .575), (.03, .56)], hem=.03, fold=0),
 'shirt':  dict(half=[(2, 1.008), (1, 1.02), (-.3, 1.035)], front=[(2, .54), (1.5, .565), (.5, .575), (-.3, .59)], back=[(2, .54), (1.5, .56), (.5, .55), (-.3, .58)], hem=-.3, fold=.02),
 'tight':  dict(half=[(2, 1.006), (.4, 1.014), (-.05, 1.018)], front=[(2, .53), (1.4, .55), (.8, .53), (-.05, .54)], back=[(2, .53), (.8, .53), (-.05, .54)], hem=-.05, fold=0),
}
class Cut:
    def __init__(s, base, **k):
        d = {**CUT[base], **k}; s.half, s.front, s.back, s.hem, s.fold = d['half'], d['front'], d['back'], d['hem'], d['fold']
        s.open = d.get('open', [(2, 0)]); s.slit = d.get('slit', [(2, 0)]); s.top = d.get('top', 2.0)
        s.round = d.get('round', [(2, .13), (1.6, .09), (.5, .03 if base == 'tight' else .05)])   # the corners: rounder than this below the chest, and the body's square corner comes through
    def yf(s, z): return -tab(s.front, z)
    def rows(s):
        z = {round(a, 3) for t in (s.half, s.front, s.back, s.open, s.slit) for a, _ in t} | {1.72, 1.4, 1.1, .8, .5, .3, .08, -.18, -.46, -.8, s.hem, s.top, WAIST+.005, WAIST-.005}
        z = sorted((a for a in z if s.hem <= a <= s.top), reverse=True); return [a for i, a in enumerate(z) if i == 0 or i == len(z)-1 or z[i-1]-a > .03 or abs(a-WAIST) < .0051 or any(abs(a-b) < 1e-6 for b, _ in s.open)]
    def path(s, z, side, off=0.0, nf=4, ns=3, nb=4):                   # front edge -> side -> centre back (one half)
        w, f, b, e, l = tab(s.half, z)+(.02*smooth(.95, .7, z) if z > WAIST else 0), tab(s.front, z), tab(s.back, z), tab(s.open, z), tab(s.slit, z); r = min(tab(s.round, z), w*.2)
        p = [(lerp(e, w-r, i/(nf-1)), -f) for i in range(nf)]+[(w-r*.3, -f+r*.3)]+[(w, lerp(-f+r, b-r, i/(ns-1))) for i in range(ns)]+[(w-r*.3, b-r*.3)]+[(lerp(w-r, l, i/(nb-1)), b) for i in range(nb)]
        k = max(0, .3-z)*s.fold; n = len(p)
        p = [(side*x, y*(1+k*math.sin(i*2.25+.6)*(0 if i in (0, n-1) else 1)), z) for i, (x, y) in enumerate(p)]
        if not off: return p
        q = []
        for i in range(n):
            a, c = p[max(0, i-1)], p[min(n-1, i+1)]; d = Vector((c[0]-a[0], c[1]-a[1])).normalized(); q.append((p[i][0]-side*d.y*off, p[i][1]+side*d.x*off, z))
        return q

# ---------- the shell: body of a coat, jacket, shirt, tee, tank ----------
def shell(c, name='coat', lining=False, lap=0, shoulders=True, rim=False, edges=True, w=w_body, neck=.555):
    zs = c.rows(); g = group('out'); mid = 6; L = []                   # mid: column of the side seam in path()
    for z in zs:
        a, b = c.path(z, 1), c.path(z, -1); shut = tab(c.open, z) < 1e-6; own = w is w_body and z < .04
        if lap and shut: a[0] = (-lap, a[0][1]-.016, z); a[1] = (a[1][0], a[1][1]-.008, z)
        for k in (0,)*(own and shut and not lap)+(-1,)*(own and tab(c.slit, z) < 1e-6): a[k], b[k] = (.012, *a[k][1:]), (-.012, *b[k][1:])
        L.append((z, a, b, shut, tab(c.slit, z) < 1e-6))
    if shoulders:
        z, a, b, _, k = L[0]; x = lambda p: abs(p[0])
        top = [[(s*lerp(neck-.01, min(.93, x(p)), .93), p[1]*.82, 2.055) for p in q] for q, s in ((a, 1), (b, -1))]
        nk = [[(s*min(neck, x(p)), max(-neck*.85, min(neck, p[1]*.98)), 2.075) for p in q] for q, s in ((a, 1), (b, -1))]
        L = [(2.24, *nk, False, False), (2.08, *top, False, False)]+L
    elif rim:
        z, a, b, k, l = L[0]; L = [(z+.06, [(p[0]*.97, p[1]*.91, z-.002) for p in a], [(p[0]*.97, p[1]*.91, z-.002) for p in b], k, l)]+L
    ids = []
    for z, a, b, shut, joined in L:
        ia, ib = [vert(p, half(w, 1)) for p in a], [vert(p, half(w, -1)) for p in b]
        if shut and not lap and a[0][0] != .012: ib[0] = ia[0]
        if joined and a[-1][0] != .012: ib[-1] = ia[-1]
        ids.append((ia, ib))
    def run(p): 
        d = [0]
        for i in range(len(p)-1): d.append(d[-1]+(Vector(p[i+1])-Vector(p[i])).length)
        return d
    for r in range(len(L)-1):
        for s in (0, 1):
            sg = 1-2*s; P, Q = L[r][1+s], L[r+1][1+s]; dp, dq = run(P), run(Q); I, K = ids[r][s], ids[r+1][s]
            for i in range(len(P)-1):
                q = [(I[i], P, dp, i, L[r][0]), (I[i+1], P, dp, i+1, L[r][0]), (K[i+1], Q, dq, i+1, L[r+1][0]), (K[i], Q, dq, i, L[r+1][0])]; fr = i < mid
                uv = [((sg*(abs(pt[0][0])*(1 if pt[0][0]*sg >= 0 else -1)+d[j]) if fr else -sg*(d[-1]-d[j]+abs(pt[-1][0]))), v) for _, pt, d, j, v in q]
                if s: q, uv = q[::-1], uv[::-1]                         # the other half runs the other way round
                face([a for a, *_ in q], uv, name+('F' if fr else 'B'), g)
        for k, t in ((0, 'F'), (-1, 'B')):                              # the strip
            A, B, z, y = ids[r][0][k], ids[r][1][k], L[r][0], L[r+1][0]; C, D = ids[r+1][0][k], ids[r+1][1][k]; u = .012 if k == 0 else -.012
            if L[r+1][1][k][0] != .012 or (A != B and L[r][1][k][0] != .012): continue
            q = [(B, (-u, z)), (A, (u, z)), (C, (u, y)), (D, (-u, y))]; q = q[1:] if A == B else q; q = q if k == 0 else q[::-1]; face([a for a, _ in q], [e for _, e in q], name+t, g)
    if edges:
        whole = w; body = L[2:] if shoulders else L[1:] if rim else L
        for s, sg in ((0, 1), (1, -1)):
            w = half(whole, sg); op = [z for z, _, _, shut, _ in body if not shut or tab(c.open, z) > 1e-6 or lap]
            if len(op) > 1: grid([[c.path(z, sg)[0] for z in op], [c.path(z, sg, .045)[0] for z in op]], w, 'edge', 'mid')
            sl = [z for z in zs if tab(c.slit, z) > 1e-6]
            if len(sl) > 1 and not rim and shoulders: grid([[c.path(z, sg)[-1] for z in sl], [c.path(z, sg, .045)[-1] for z in sl]], w, 'edge', 'mid')
            grid([c.path(zs[-1], sg), c.path(zs[-1], sg, .05)], w, 'hem', 'down')
            if lining: grid([c.path(z, sg, .045) for z in zs if z <= .55], w, 'lining', 'in')
    DENS.update(edge=.5, hem=.5, lining=.5)
def strap(c, x0, x1, name='coatF'):                                    # over the shoulder of a tank
    for s in (1, -1):
        rows = [[(s*x, y, z) for x in (x0, x1)] for y, z in ((c.yf(2.0), 2.0), (c.yf(2)*.93, 2.045), (0, 2.06), (tab(c.back, 2)*.93, 2.045), (tab(c.back, 2), 2.0))]; grid(rows, w_top, 'strap', 'up')

# ---------- sleeves ----------
def ring(cx, hx, hy, z, r=.14, k=4):
    pts = []
    for (sx, sy), a0 in zip(((1, -1), (1, 1), (-1, 1), (-1, -1)), (-90, 0, 90, 180)):
        for i in range(k): a = math.radians(a0+90*i/(k-1)); pts.append((cx+sx*(hx-r)+r*math.cos(a), sy*(hy-r)+r*math.sin(a), z))
    pts.append(pts[0]); return pts
def sleeves(end=.36, loose=0.0, name='sleeve', flare=0.0, rib=False, two=False):
    base = [(2.0, .55, .555), (1.75, .575, .58), (1.4, .565, .57), (1.16, .555, .56), (1.03, .56, .565), (.9, .55, .56), (.6, .56, .565), (.36, .575, .575)]
    for s, side in ((1, 'Left'), (-1, 'Right')):
        w = w_arm(side); n = name+(side[0] if two else ''); prof = [(2.085, .38, .38, .1), (2.075, .505, .505, .12)]   # above the arm's square top corner
        for z, a, b in base:
            if z < end-1e-6: break
            k = loose*(1 if z < 1.9 else .3)+flare*max(0, (1.7-z)/(1.7-end)); prof.append((z, a+k, b+k, .14))
        if prof[-1][0] > end+.03: z, a, b, r = prof[-1]; prof.append((end, a+flare*.15, b+flare*.15, r))
        if rib: z, a, b, r = prof[-1]; prof[-1] = (end+.17, a+.015, b+.015, r); prof += [(end+.15, .55, .55, r), (end, .54, .54, r)]
        look = lambda c, s=s: Vector((c.x-s*1.505, c.y, .0)); rows = [[(s*x, y, z) for x, y, z in ring(1.505, a, b, z, r)] for z, a, b, r in prof]
        zz = [2.0+.14, 2.0+.07]+[p[0] for p in prof[2:]]; us = []
        for q in rows:
            d = [0]
            for i in range(len(q)-1): d.append(d[-1]+(Vector(q[i+1])-Vector(q[i])).length)
            us.append([x-d[-1]/2 for x in d])
        grid(rows, w, n, look, [[(u, v) for u in us[r]] for r, v in enumerate(zz)])
        g = group('up'); cap = rows[0][:-1]; ids = [vert(p, w) for p in cap]; face(ids, [(p[0]*s-1.5, p[1]) for p in cap], 'sleevetop', g)
        z, a, b, r = prof[-1]; mk = lambda h, k, zz: [(s*x, y, q) for x, y, q in ring(1.505, h, k, zz, .12)]
        grid([mk(a, b, z), mk(.507, .507, z+.02)], w, 'hem', 'down')
        if end < .7:                                                   # the two arm blocks overlap at the elbow, and bent far their corners come through the cloth: a lining round them in the same cloth (2026-12-24)
            for part, z0, z1 in (('UpperArm', .77, 1.2), ('LowerArm', 1.311, .86)):
                box = lambda z: [(s*(1.5+x*.512), y*.512, z) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))]; k = lambda p, part=part: {side+part: 1.0}
                grid([box(z0), box(z1)], k, 'sleevetop', look, [[(i % 2-.5, 0) for i in range(5)], [(i % 2-.5, .45) for i in range(5)]])
                g = group('down' if part == 'UpperArm' else 'up'); q = box(z0)[:-1]; face([vert(p, k) for p in q], [(p[0]*s-1.5, p[1]) for p in q], 'sleevetop', g)
    DENS.update(sleevetop=.8, hem=.5)
def cuff(z0, z1, out, name, inner=None, sides=((1, 'Left'), (-1, 'Right'))):                               # a band round the wrist or arm: shirt cuff, turned back coat cuff, glove rim, roll
    for s, side in sides:
        mk = lambda h, z: [(s*x, y, q) for x, y, q in ring(1.505, h, h, z, min(.13, max(.02, (out-.508)/.293)))]; a = inner or .505   # the arm's square corner stays inside
        grid([mk(a, z0-.004), mk(out, z0), mk(out, z1), mk(a, z1+.004)], w_arm(side), name, lambda c, s=s: Vector((c.x-s*1.505, c.y, 0)))
    DENS.setdefault(name, .7)

# ---------- collars and neckwear ----------
def neckpath(rx, ry, z0, z1, n=13):                                    # from one side round the back of the neck to the other
    out = []
    for i in range(n):
        a = math.pi*(i/(n-1)); x, y = math.cos(a), math.sin(a); q = 2/3.2; out.append((rx*abs(x)**q*(1 if x > 0 else -1), -.40+(ry+.40)*abs(y)**q, lerp(z0, z1, y**.7)))
    return out
def band(name='collar'):                                               # shirt stand round the neck: closes the gap behind the head
    grid([neckpath(.44, .44, 2.02, 2.05), neckpath(.50, .50, 2.05, 2.17), neckpath(.545, .55, 2.055, 2.18), neckpath(.59, .60, 2.0, 2.04)], w_top, name, 'up')
def collar_back(name, h=1.0, fall=.73):                                # a coat's collar behind the head, falling on the shoulders
    grid([neckpath(.58, .585, 2.02, 2.06), neckpath(.625, .625, 2.05, 2.06+.18*h), neckpath(.66, .665, 2.06, 2.065+.20*h), neckpath(.70, .71, 2.045, 2.055+.18*h),
          neckpath(.80, fall, 1.99, 2.03-.01*h)], w_top, name, 'up')
def leaves(c, outline, name, lift=.0, thick=.05, bev=.016, lean=.0, w=w_top):
    for s in (1, -1): slab(outline, lambda a, b, h: (s*a, c.yf(min(b, 2))-h-lift+(.07+lean)*smooth(1.88, 2.06, b), b), w, name, thick, bev)
POINT = [(.035, 2.05), (.05, 1.95), (.27, 1.70), (.40, 1.82), (.44, 2.05)]
CLUB = [(.045, 2.05), (.07, 1.90), (.13, 1.805), (.215, 1.78), (.295, 1.815), (.34, 1.89), (.38, 2.05)]
OPEN = [(.17, 2.06), (.15, 1.93), (.29, 1.66), (.45, 1.80), (.48, 2.06)]    # top button undone
WING = [(.03, 2.06), (.05, 1.97), (.17, 1.86), (.21, 1.95), (.36, 2.06)]
SPREAD = [(.30, 2.06), (.27, 1.88), (.50, 1.60), (.70, 1.77), (.56, 2.06)]   # open shirt collar, laid over the jacket
CAMP = [(.31, 2.06), (.24, 1.80), (.44, 1.60), (.68, 1.74), (.58, 2.06)]
FOLD = [(.05, 2.07), (.03, 1.95), (.24, 1.70), (.60, 1.78), (.60, 2.07)]     # a jacket's turned down collar
VEST = []
def shirt_collar(kind='POINT', name='collar', c=None, lift=.0, bandname=None):
    lean = 0
    if VEST and not lift: lift, lean = .04-VEST[-1], -.055
    band(bandname or name); c = c or Cut('tight'); leaves(c, globals()[kind], name, lift, .045, .015, lean); DENS[name] = 1.5
def tie(end=1.30, name='tie', y=-.548, wide=.095, knot=True):
    if VEST: y = VEST[-1]-.514
    if knot: slab([(-.062, 1.95), (.062, 1.95), (.088, 1.91), (.052, 1.79), (-.052, 1.79), (-.088, 1.91)], lambda a, b, h: (a, y-h, b), w_top, 'knot', .085, .02)
    pts = [(-.05, 1.80), (.05, 1.80), (wide, end+.10), (0, end-.03) if end < 1.2 else (wide, end), (-wide, end+.10)] if end < 1.2 else [(-.05, 1.80), (.05, 1.80), (wide, end), (-wide, end)]
    slab(pts, lambda a, b, h: (a, y+.012-h, b), w_top, name, .04, .014); DENS.update({name: 1.6, 'knot': 1.8})
def bow(name='tie', y=-.56, z=1.88):
    for s in (1, -1): slab([(.02, z+.03), (.20, z+.095), (.235, z), (.20, z-.095), (.02, z-.03)], lambda a, b, h: (s*a, y-h, b), w_top, name, .06, .02)
    slab([(-.045, z+.05), (.045, z+.05), (.045, z-.05), (-.045, z-.05)], lambda a, b, h: (a, y-h, b), w_top, 'knot', .085, .02); DENS.update({name: 1.8, 'knot': 1.8})
def scarf(name='scarf', drop=.9, fat=.10):                             # wound round the neck, one end hanging
    pts = [(.50*math.cos(a), .06+.52*math.sin(a), 2.0+.05*math.sin(a)) for a in [i*math.tau/16 for i in range(16)]]; tube(pts, fat, w_top, name, 7, True)
    slab([(.05, 1.98), (.30, 1.98), (.33, 2-drop), (.08, 2-drop)], lambda a, b, h: (a, -.60-h, b), w_top, name, .06, .02)
def kerchief(name='scarf'):                                            # neckerchief: roll and a hanging triangle
    pts = [(.46*math.cos(a), .02+.54*math.sin(a), 1.98+.06*math.sin(a)) for a in [i*math.tau/16 for i in range(16)]]; tube(pts, .075, w_top, name, 6, True)
    slab([(-.36, 1.97), (.36, 1.97), (.20, 1.74), (0, 1.56), (-.20, 1.74)], lambda a, b, h: (a, -.575-h-.03*math.cos(a*4), b), w_top, name, .05, .018)

# ---------- fronts ----------
def lapels(c, zb, kind='notch', name='lapel', wide=.80, collar=None, lift=0.0, satin=None):  # zb: height of the closing button
    o = lambda z: tab(c.open, z)-.02; top = [(.42, 1.98)]; W = wide
    if kind == 'shawl': outer = [(o(zb)+.02, zb)]+[(lerp(o(zb)+.02, W-.10, math.sin(t*math.pi/2)), lerp(zb, 1.62, t)) for t in (.25, .5, .75, 1)]+[(W-.13, 1.80), (.55, 1.96)]
    elif kind == 'peak': outer = [(o(zb)+.02, zb)]+[(lerp(o(zb)+.02, W-.02, t**.8), lerp(zb, 1.50, t)) for t in (.33, .66, 1)]+[(W+.06, 1.72), (W-.14, 1.66), (.56, 1.80)]
    else: outer = [(o(zb)+.02, zb)]+[(lerp(o(zb)+.02, W-.03, t**.8), lerp(zb, 1.52, t)) for t in (.33, .66, 1)]+[(W, 1.63), (W-.14, 1.67), (.56, 1.80)]
    pts = outer+top+[(o(z), z) for z in (1.8, 1.6, 1.4, 1.2, 1.0) if z > zb+.06]
    for s in (1, -1): slab(pts, lambda a, b, h: (s*a, c.yf(b)-h-lift-.02*math.sin(max(0, min(1, (b-zb)/.7))*math.pi), b), w_body, name, .05, .017)
    if kind != 'shawl': leaves(c, [(.63, 1.705), (W, 1.70), (W-.01, 1.83), (.70, 2.0), (.50, 2.04), (.44, 1.99), (.56, 1.83)], collar or name, .02+lift, .06, .018, .03, w_body)
    DENS[name] = 1.3; DENS.setdefault(collar or name, 1.3)
def flaps(c, z=.16, x0=.60, x1=.95, h=.18, name='flap', w=w_body):
    for s in (1, -1): slab([(x0, z), (x1, z), (x1+.005, z-h+.02), (x1-.02, z-h), (x0+.02, z-h), (x0, z-h+.02)], lambda a, b, q: (s*a, c.yf(b)-q, b), w, name, .035, .012)
def patch(c, x0, x1, z0, z1, name='flap', thick=.03, w=w_body, point=0.0):  # one pocket or badge at studs on the front
    slab([(x0, z1), (x1, z1), (x1, z0+point), ((x0+x1)/2, z0), (x0, z0+point)] if point else [(x0, z1), (x1, z1), (x1, z0), (x0, z0)], lambda a, b, q: (a, c.yf(b)-q, b), w, name, thick, .01)
def buttons(c, zs, x=.0, r=.038, name='button', lift=.012, w=w_body):
    for z in zs: disc((x(z) if callable(x) else x, c.yf(z)-lift, z), r, w, name, .024)
    DENS[name] = 2.4
def zipper(c, z0, z1, name='zip', x=0.0, wide=.028, side=0):
    n = max(2, int((z1-z0)/.25)+1); zs = [lerp(z1, z0, i/(n-1)) for i in range(n)]
    for s in ((1, -1) if side else (1,)): grid([[(s*((tab(c.open, z) if side else 0)+k), c.yf(z)-(.03 if j else .012), z) for z in zs] for j, k in ((0, x-wide), (1, x-wide*.7), (1, x+wide*.7), (0, x+wide))], w_body, name, 'front')
    DENS[name] = 1.2
def waistcoat(name='vest', v=1.36, hem=.24, y=0.0, back=False, points=True):  # before shirt_collar and tie
    VEST.append(y)
    yw = lambda x, z: y-.535-.02*math.cos(min(1, abs(x)/.6)*math.pi/2)-.01*smooth(.2, .7, z); zs = [2.0, 1.8, 1.58, v, 1.1, .85, .6, .4]; zs = sorted({z for z in zs if z == v or z > v+.05 or z < v-.05}, reverse=True)
    for s in (1, -1):
        rows = [[(s*lerp(-.035 if z <= v else lerp(-.035, .235, (z-v)/(2-v)), .72, i/4), 0, z) for i in range(5)] for z in zs]
        rows = [[(x, yw(x, z)-(.012 if s > 0 and z <= v else 0), z) for x, _, z in r] for r in rows]; p = [0, -.09, -.07, -.025, .01] if points else [0]*5
        rows.append([(s*lerp(.075, .72, i/4), yw(0, .3)-.012*(s > 0), hem+p[i]) for i in range(5)]); grid(rows, w_body, name, 'front', [[(q[0]*s, q[2]) for q in r] for r in rows])
        lip = [r[0] for r in rows]; grid([lip, [(a, b+.05, z) for a, b, z in lip]], w_body, 'edge2', 'mid'); grid([rows[-1], [(a, b+.05, z) for a, b, z in rows[-1]]], w_body, 'hem', 'down')
    n = 6; [disc((.0, yw(0, z)-.012, z), .034, w_body, 'button', .022) for z in [lerp(v-.08, hem+.19, i/(n-1)) for i in range(n)]]; DENS.update({name: 1.5, 'button': 2.4, 'edge2': .6}); return yw
def watchchain(yw):
    pts = [(lerp(.05, .40, i/9), yw(lerp(.05, .40, i/9), .9)-.045, lerp(.95, .86, i/9)-.8*(i/9)*(1-i/9)) for i in range(10)]; tube(pts, .017, w_body, 'chain')
    tube([(-.02-.30*t, yw(.3*t, .9)-.04, .95-.08*t-.52*t*(1-t)) for t in [i/7 for i in range(8)]], .015, w_body, 'chain'); DENS['chain'] = 1.6
def rib_neck(c, name='rib', rad=.035):                                 # knitted edge round a tee's neck opening
    top = c.top; zs = [z for z in c.rows() if tab(c.open, z) > 1e-6]; low = max((z for z in c.rows() if tab(c.open, z) <= 1e-6), default=1.8)
    a = [(tab(c.open, z), c.yf(z)-.004, z) for z in zs]; tube(a+[(0, c.yf(low)-.004, low)]+[(-x, y, z) for x, y, z in a[::-1]], rad, w_top, name, 6)

# ---------- extras ----------
def loop(c, z, off=0.0):                                               # closed ring round the body at height z
    a, b = c.path(z, 1, -off), c.path(z, -1, -off); return a+b[::-1][1:]
def belt(c, z=.30, h=.17, name='belt', buckle='buckle', out=.03, w=w_hip, bw=.15):
    c = Cut('tight', half=[(2, 1.004)], front=[(2, .505)], back=[(2, .505)]) if c is None else c; q = lambda zz, o: loop(c, z, o)
    lift = lambda r, zz: [(x, y, zz) for x, y, _ in r]; grid([lift(q(z, 0), z+h/2), lift(q(z, out), z+h/2-.01), lift(q(z, out), z-h/2+.01), lift(q(z, 0), z-h/2)], w, name)
    if buckle: slab([(-bw, z+h/2+.02), (bw, z+h/2+.02), (bw, z-h/2-.02), (-bw, z-h/2-.02)], lambda a, b, k: (a, c.yf(z)-out-k, b), w, buckle, .04, .015); DENS[buckle] = 1.8
def necklace(r=.022, drop=.55, wide=.40, name='chain', y=-.60, pend=None):
    pts = [(wide*math.cos(math.pi*i/16), 2.05-(drop+.02)*math.sin(math.pi*i/16)**.8) for i in range(17)]; pts = [(x, y+.16*smooth(1.93, 2.07, z), z) for x, z in pts]; tube(pts, r, w_top, name); DENS[name] = 1.6; z = 2.03-drop
    if pend == 'cross':
        for a, b in (((-.03, z+.03), (.03, z-.27)), ((-.10, z-.05), (.10, z-.11))): slab([(a[0], a[1]), (b[0], a[1]), (b[0], b[1]), (a[0], b[1])], lambda p, q, h: (p, y-.01-h, q), w_top, 'pendant', .035, .01)
    if pend == 'tag': slab([(-.055, z+.0), (.055, z), (.055, z-.17), (0, z-.2), (-.055, z-.17)], lambda p, q, h: (p, y-.01-h, q), w_top, 'pendant', .025, .01)
def hood(name='hood', big=1.0):                                        # a hood lying on the back
    prof = [(.56, .56, 2.02, 2.05), (.62, .66, 2.07, 2.22), (.74, .80, 2.08, 2.27), (.84, .95, 2.03, 2.14), (.84, 1.00*big, 1.97, 1.90), (.78, .92*big, 1.93, 1.66), (.70, .60, 1.93, 1.56)]
    grid([neckpath(*p, n=15) for p in prof], w_top, name, 'up'); DENS[name] = .9
    for s in (1, -1): slab([(.10, 2.05), (.16, 1.84), (.40, 1.74), (.72, 1.90), (.66, 2.06)], lambda a, b, h: (s*a, -.60-h+.09*smooth(1.88, 2.06, b), b), w_top, name, .06, .02)
def fur(name='fur', fat=.20, down=.95):                                # a fat fur collar: round the neck and down both fronts
    back = [(.62*math.cos(math.pi*i/10), .10+.55*math.sin(math.pi*i/10), 2.06+.04*math.sin(math.pi*i/10)) for i in range(11)]
    pts = [(.24, -.64, down), (.36, -.66, down+.35), (.50, -.62, 1.72), (.60, -.42, 1.98)]+back[1:-1]+[(-.60, -.42, 1.98), (-.50, -.62, 1.72), (-.36, -.66, down+.35), (-.24, -.64, down)]
    tube(pts, lambda t: fat*(.55+.45*min(1, 6*min(t, 1-t))), w_top, name, 8); DENS[name] = .8
def baldric(c, name='belt', h=.10, frm=(.62, 1.98), to=(-.88, .32), out=.03, back=True):
    n = 7
    for f in (1, -1) if back else (1,):
        rows = [[], [], [], []]
        for i in range(n):
            t = i/(n-1); x, z = lerp(frm[0], to[0], t), lerp(frm[1], to[1], t); y = c.yf(z) if f > 0 else tab(c.back, z); d = Vector((to[0]-frm[0], to[1]-frm[1])).normalized(); m = Vector((-d.y, d.x))*h/2
            for r, (k, o) in enumerate(((1, 0), (.85, out), (-.85, out), (-1, 0))): rows[r].append((x+m.x*k, y-f*o, z+m.y*k))
        grid(rows, w_body, name, 'front' if f > 0 else (lambda c: Vector((0, 1, 0))))
def sash(c, name='sash', tails=True):
    for i, (z, h, o) in enumerate(((.40, .17, .035), (.27, .17, .05))): belt(c, z, h, name, None, o, w_body)
    if tails:
        for x0, x1, e in ((.42, .60, -.55), (.56, .74, -.38)): slab([(x0, .30), (x1, .30), (x1+.05, e), (x0+.02, e+.03)], lambda a, b, h: (a, -.60-h, b), w_body, name, .035, .012)
def rose(x=.50, z=1.42, y=-.665):
    for k, (r, h) in enumerate(((.085, .03), (.062, .06), (.036, .085))): disc((x, y, z), r, w_body, 'rose', h, 7)
    slab([(x-.02, z-.05), (x+.10, z-.09), (x+.05, z-.17)], lambda a, b, h: (a, y+.01-h, b), w_body, 'stem', .02, .006); DENS.update(rose=2.4, stem=2)
def leafs(spots, name='leaf', size=.17, y=None, w=w_body):              # spots: (x, z, angle, front?)
    c = Cut('tight')
    for x, z, a, fr in spots:
        ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a)); o = [(0, -1), (.42, -.45), (.5, .05), (.3, .55), (0, 1), (-.3, .55), (-.5, .05), (-.42, -.45)]
        slab([(p*size*ca-q*size*sa, p*size*sa+q*size*ca) for p, q in o], lambda p, q, h: (x+p, (c.yf(z+q)-h-.02) if fr else (tab(c.back, z+q)+h+.02), z+q), w, name, .035, .012, 'front' if fr else (lambda c: Vector((0, 1, 0))))
    DENS[name] = 1.2

w_head = lambda p: {'Head': 1.0}
def hood_up(name='hood', rx=.71):                                       # a hood worn up, open at the face; moves with the head
    A = [(.80, 2.02), (.98, 2.24), (1, 2.72), (.88, 3.06), (.50, 3.23), (0, 3.27)]; arc = lambda k, y, dz=-.08: [(x*rx*k*sx, y, 2.62+(z-2.62)*(k if z > 2.62 else 1)+dz) for sx, pts in ((-1, A), (1, A[-2::-1])) for x, z in pts]
    grid([arc(.95, -.50), arc(.965, -.63), arc(1, -.61), arc(1.03, -.30), arc(1.03, .20), arc(1.0, .50), arc(.88, .72), arc(.50, .80), arc(0, .81)], w_head, name, lambda c: c-Vector((0, 0, 2.6)))
    grid([arc(.95, -.50), arc(.95, .1)], w_head, 'lining', lambda c: Vector((0, 0, 2.6))-c); DENS.setdefault('lining', .5); DENS[name] = .9
def gloves(name='glove', z=.52):                                         # whole gloves on bare arms
    for s, side in ((1, 'Left'), (-1, 'Right')):
        mk = lambda h, q, r=.05: [(s*x, y, k) for x, y, k in ring(1.505, h, h, q, r)]; look = lambda c, s=s: Vector((c.x-s*1.505, c.y, 0)); w = lambda p, side=side: {side+'Hand': 1.0}
        grid([mk(.505, z), mk(.545, z-.005), mk(.535, .30)], w_arm(side), name, look); grid([mk(.505, .30), mk(.530, .295), mk(.528, .03), mk(.52, -.02)], w, name, look); g = group('down'); c = mk(.52, -.02)[:-1]; face([vert(p, w) for p in c], [(p[0]*s-1.5, p[1]) for p in c], 'glovepalm', g)
def split(*names):                                                     # mirrored pieces share one island; this gives the left one its own (nameL)
    for i, f in enumerate(F):
        if ISL[i] in names and sum(V[k].x for k in f) > 0: DENS[ISL[i]+'L'] = DENS.get(ISL[i], 1); ISL[i] += 'L'
def backpack(z0=.55, z1=1.62, x=.52, deep=.38, name='pack'):
    slab([(-x, z0), (x, z0), (x, z1-.12), (x-.14, z1), (-x+.14, z1), (-x, z1-.12)], lambda a, b, h: (a, .54+h, b), w_top, name, deep, .07, 'back')
    slab([(-x+.08, z0+.08), (x-.08, z0+.08), (x-.08, z0+.50), (-x+.08, z0+.50)], lambda a, b, h: (a, .54+deep-.01+h, b), w_top, name, .10, .03, 'back')
    for s in (1, -1): slab([(.46, 2.0), (.60, 2.0), (.60, .8), (.46, .8)], lambda a, b, h: (s*a, -.56-h, b), w_top, 'packstrap', .035, .012)
def stick(a, b, r, name, w=w_top, sides=6): tube([Vector(a).lerp(Vector(b), i/3) for i in range(4)], r, w, name, sides)
def epaulettes(name='flap'):
    for s in (1, -1): slab([(.60, -.13), (.96, -.13), (.96, .13), (.60, .13)], lambda a, b, h: (s*a, b, 2.075+h), w_top, name, .035, .012, 'up')
def thighholsters(name='holster'):                                     # two straps and a holster on the outside of each thigh
    for s, side in ((1, 'Left'), (-1, 'Right')):
        look = lambda c, s=s: Vector((c.x-s*.507, c.y, 0)); w = w_leg(side)
        for z in (-.52, -.80): grid([legring(s, a, b, q, .10) for a, b, q in ((.50, .50, z+.05), (.545, .56, z+.045), (.545, .56, z-.045), (.50, .50, z-.05))], w, name, look)
        slab([(-.19, -.22), (.19, -.22), (.17, -.94), (0, -1.0), (-.17, -.94)], lambda a, b, h, s=s: (s*(1.03+h), a, b), w, name, .16, .04, lambda c, s=s: Vector((s, 0, 0)))
    DENS[name] = 1.1
def scar():                                                            # Two-Face: the burnt half, laid over the left half of the head
    xs = (0, .15, .30, .42, .52, .592, .61, .61); ys = (-.602, -.602, -.60, -.585, -.535, -.44, -.25, .05); zs = (3.10, 3.0, 2.8, 2.6, 2.4, 2.2, 2.08, 2.02); u = (0, .15, .30, .425, .54, .66, .85, 1.15)
    pull = lambda z: 1-.16*smooth(2.95, 3.12, z)-.16*smooth(2.18, 2.02, z); grid([[(x*pull(z), y*pull(z), z) for x, y in zip(xs, ys)] for z in zs], w_head, 'scar', 'out', [[(a, z) for a in u] for z in zs]); DENS['scar'] = 1.5

# ---------- the under layer: trousers, shoes, shirt front (no classic clothes: Roblox bakes those down to a blur) ----------
def w_leg(side):
    def f(p):
        k = smooth(-1.14, -.92, p[2]); return {side+'UpperLeg': k, side+'LowerLeg': 1-k}
    return f
def w_foot(side):                                                      # a shoe's top edge stays in the trouser leg, the rest turns with the foot
    def f(p): k = smooth(-1.72, -1.60, p[2]); return {side+'LowerLeg': k, side+'Foot': 1-k}
    return f
def legring(s, hx, hy, z, r=.05, front=0.0, cx=.503):                  # starts behind on the inside, so the seam is hidden; then front, outside, back. r: hx-.293r must pass .5, or the leg's square corner shows
    q = ring(cx, hx, hy, z, r, 3)[:-1]; q = q[8:]+q[:8]; return [(s*x, y-(front if y < -.2 else 0), b) for x, y, b in q+q[:1]]
def legtube(prof, name, wf, two=False, lip=True, r=.05):                      # prof: (z, half width, half depth[, toe]); u = 0 on the front crease, .98 on the outer seam
    for s, side in ((1, 'Left'), (-1, 'Right')):
        rows = [legring(s, p[1], p[2], p[0], r, front=p[3] if len(p) > 3 else 0) for p in prof]; us = []
        for q in rows:
            d = [0]
            for i in range(len(q)-1): d.append(d[-1]+(Vector(q[i+1])-Vector(q[i])).length)
            us.append([x-(d[3]+d[4])/2 for x in d])
        look = lambda c, s=s: Vector((c.x-s*.507, c.y, 0)); grid(rows, wf(side), name+(side[0] if two else ''), look, [[(u, p[0]) for u in us[r]] for r, p in enumerate(prof)])
        if lip: z, a, b = prof[-1][:3]; grid([legring(s, a, b, z), legring(s, .503, .503, z+.02)], wf(side), 'hem', 'down')
def trousers(low=-1.66, two=False, flare=.0, short=False, loose=.0):
    c = Cut('tight', half=[(.42, 1.008), (-.06, 1.010)], front=[(.42, .514), (-.06, .519)], back=[(.42, .514), (-.06, .519)], hem=-.06, top=WAIST-.005, round=[(2, .03)]); shell(c, 'hip', shoulders=False, edges=False, w=w_hip)
    prof = [(.04, .495, .50), (-.06, .500, .516), (-.5, .506+loose, .522+loose), (-.94, .510+loose, .526+loose), (-1.04, .511+loose, .527+loose), (-1.14, .511+loose, .527+loose), (-1.42, .514+loose, .530+loose)]
    prof = [p for p in prof if p[0] > low+.06]+[(low, .530+loose+flare, .548+loose+flare)]; legtube(prof, 'leg', w_leg, two)
    DENS.update(hem=.5)
def shoes(boot=None):                                                  # boot: height of the shaft's top; a low shoe ends under the trouser hem
    legtube([(-1.60, .505, .508), (-1.70, .512, .520), (-1.80, .520, .532, .05), (-1.905, .524, .538, .07)], 'shoe', w_foot, lip=False)
    legtube([(-1.895, .515, .53, .06), (-1.90, .545, .56, .09), (-1.985, .545, .56, .09), (-2.025, .53, .545, .08)], 'sole', w_foot)
    for s, side in ((1, 'Left'), (-1, 'Right')): c = legring(s, .53, .545, -2.025, front=.08)[:-1]; w = w_foot(side); face([vert(p, w) for p in c], [(abs(p[0]), p[1]) for p in c], 'solebase', group('down')) # seen from behind on every step
    if boot: legtube([(boot, .505, .508), (boot, .538, .552), (boot-.07, .540, .554)]+[(z, .532, .546) for z in (-.94, -1.04, -1.14) if z < boot-.12]+[(-1.60, .528, .542), (-1.72, .522, .534)], 'shaft', w_leg, lip=False)
    DENS.update(sole=.6, shoe=1.1, solebase=.3)
def chest(neck=None, name='under', wide=.80, low=WAIST+.005):                 # the shirt in the opening of a coat; neck: bare V (half width at the top, depth)
    w, d = neck or (0, 1); e = lambda z: w*max(0, 1-(2.0-z)/d); zs = sorted({2.0, 1.7, 1.35, 1.0, .68, low}|({2-d, 2-d/2} if neck else set()), reverse=True)
    y = lambda x, z: -.509-.012*math.cos(min(1, abs(x)/wide)*math.pi/2)
    for s in (1, -1): rows = [[(s*lerp(e(z), wide, i/3), y(lerp(e(z), wide, i/3), z), z) for i in range(4)] for z in zs]; grid(rows, w_body, name, 'front', [[(q[0], q[2]) for q in r] for r in rows])
    if neck:                                                           # tucked in behind the trousers and moving with the chest: leaning back lifts the shirt off the belt, and a bare neck means a skin-coloured body (2026-12-24)
        for s in (1, -1): rows = [[(s*wide*i/3, q, z) for i in range(4)] for z, q in ((low, y(0, 0)), (WAIST-.01, -.506), (.2, -.504))]; grid(rows, w_top, name, 'front', [[(q[0], q[2]) for q in r] for r in rows])
def under(sp):                                                         # after make: everything the classic shirt and trousers used to be
    q, t, coat = sp['pants'], sp['shirt'], sp['cloth'].get('coat', ('', None))[1]; boot = q.get('boot', 104); H = lambda r: min(-r/64, -1.12) if r is boot else -r/64 # a boot ends under the knee: across the joint it tears
    cover = min([p[2] for i, p in zip(ISL, F) for p in [V[k] for k in p] if i.startswith('sleeve') and i != 'sleevetop'], default=2.1)
    trousers(H(q['short']) if q.get('short') else H(boot)-.05 if boot < 100 else -1.66, 'c2' in q, q.get('flare', .04 if q.get('short') else 0), loose=q.get('loose', 0))
    shoes(H(boot) if boot < 100 else None)
    if q.get('sock'): legtube([(H(q['sock'][0]), .505, .505), (H(q['sock'][0]), .512, .514), (-1.04, .512, .514), (-1.62, .511, .513)] if q['sock'][0] < 66 else [(H(q['sock'][0]), .505, .505), (H(q['sock'][0]), .512, .514), (-1.62, .511, .513)], 'sock', w_leg, lip=False, r=.05)
    if (t.get('top') and t['top'] != coat) or t.get('draw') or t.get('show'): chest(t.get('neck') if t.get('top') else None)
    y = 0
    for r, c in t.get('arms', []):                                     # a shirt's long sleeve or a long glove below a short 3D sleeve
        z0, z1 = 2-y/64, 2-r/64
        if c and z1 < cover-.12: cuff(min(z0, cover+.12), z1, .532, 'arm')
        y = r
    DENS['arm'] = .9

# ---------- finishing ----------
def outward(look, c):
    if callable(look): return look(c)
    return {'front': Vector((0, -1, 0)), 'up': Vector((0, 0, 1)), 'down': Vector((0, 0, -1)), 'back': Vector((0, 1, 0)), 'mid': Vector((-c.x, 0, 0)), 'in': -Vector((c.x, c.y, .25)), 'out': Vector((c.x, c.y, .25))}[look]
def turn():                                                            # every group faces the way it was made to look: area-weighted vote
    vote = {}
    for f, g in zip(F, GRP):
        P = [V[i] for i in f]; c = sum(P, Vector())/len(P); nr = Vector()
        for i in range(1, len(P)-1): nr += (P[i]-P[0]).cross(P[i+1]-P[0])
        o = outward(LOOK[g], c); vote[g] = vote.get(g, 0)+(nr.dot(o.normalized()) if o.length > 1e-6 else 0)
    for i, g in enumerate(GRP):
        if vote[g] < 0: F[i] = F[i][::-1]; UVS[i] = UVS[i][::-1]
def pack():                                                            # studs -> 0..1; dense islands get more of the sheet
    box = {}
    for uv, n in zip(UVS, ISL):
        d = DENS.get(n, 1)
        for u, v in uv: b = box.setdefault(n, [99, 99, -99, -99]); b[:] = [min(b[0], u*d), min(b[1], v*d), max(b[2], u*d), max(b[3], v*d)]
    order = sorted(box, key=lambda n: -(box[n][3]-box[n][1]))
    def lay(W, pad):
        pos = {}; sky = [(0, W, pad)]                                  # skyline: (x0, x1, height)
        for n in order:
            w, h = box[n][2]-box[n][0]+pad, box[n][3]-box[n][1]+pad; best = None
            for x0, _, _ in sky:
                if x0+w+pad > W: continue
                y = max(t for a, b, t in sky if a < x0+w and b > x0)
                if best is None or y < best[1]-1e-9: best = (x0, y)
            if not best: return None, 1e9
            x, y = best; pos[n] = (x+pad, y); new = [(x, x+w, y+h)]
            for a, b, t in sky:
                if b <= x or a >= x+w: new.append((a, b, t)); continue
                if a < x: new.append((a, x, t))
                if b > x+w: new.append((x+w, b, t))
            sky = sorted(new)
        return pos, max(t for _, _, t in sky)
    lo, hi = 1.0, 30.0
    for _ in range(34):
        m = (lo+hi)/2; pos, H = lay(m, .012*m); lo, hi = (lo, m) if H <= m else (m, hi)
    pos, _ = lay(hi, .012*hi); W = hi; place = lambda n, u, v: ((u*DENS.get(n, 1)-box[n][0]+pos[n][0])/W, 1-(box[n][3]-v*DENS.get(n, 1)+pos[n][1])/W)
    return W, box, pos, place
