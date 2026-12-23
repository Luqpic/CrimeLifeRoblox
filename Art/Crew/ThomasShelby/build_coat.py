# Thomas Shelby's outer layers (overcoat, waistcoat, club collar, tie, watch chain) as ONE layered-clothing mesh for the
# crew's blocky R15 body. Run: Blender -b --factory-startup -P build_coat.py -- <templates dir> <out dir>
# 1 Blender unit = 1 stud, front = -y, up = z, the character's left = +x. Every island gets its UVs from real lengths
# (studs), so the paint is not stretched; mirrored pairs (sleeves, lapels, flaps, collar leaves) share one island.
import bpy, sys, os, math, json
from mathutils import Vector
TPL, OUT = sys.argv[sys.argv.index('--')+1:][:2]
V, F, UVS, ISL, WGT, GRP = [], [], [], [], [], []
group = [0]          # verts, faces, per-face uv lists, per-face island, per-vert weights
lerp = lambda a, b, t: a+(b-a)*t
def smooth(a, b, x):
    t = max(0, min(1, (x-a)/(b-a))); return t*t*(3-2*t)

# ---------- weights (the crew rig bends at z 0.35 waist, 1.03 elbow) ----------
def w_body(p):
    z, x = p[2], p[0]
    up = smooth(.22, .52, z); leg = .8*smooth(0, 1, (.02-z)/.75); left = smooth(-.35, .35, x)
    low = 1-up
    return {'UpperTorso': up, 'LowerTorso': low*(1-leg), 'LeftUpperLeg': low*leg*left, 'RightUpperLeg': low*leg*(1-left)}
def w_arm(side):
    def f(p):
        u = smooth(.9, 1.16, p[2]); return {side+'UpperArm': u, side+'LowerArm': 1-u}
    return f
w_top = lambda p: {'UpperTorso': 1.0}

def vert(p, w): V.append(Vector(p)); WGT.append(w(p)); return len(V)-1
def face(ids, uv, isl): F.append(ids); UVS.append(uv); ISL.append(isl); GRP.append(group[0])

# a grid of points: rows[r][c]; uv from accumulated lengths; flip turns the faces round
def grid(rows, w, isl, flip=False, uvrows=None, closed=False):
    group[0] += 1; R, C = len(rows), len(rows[0]); ids = [[vert(p, w) for p in row] for row in rows]
    if uvrows is None:
        mid = max(range(R), key=lambda r: sum((Vector(rows[r][c+1])-Vector(rows[r][c])).length for c in range(C-1)))
        us = []
        for r in range(R):
            a = [0]
            for c in range(C-1): a.append(a[-1]+(Vector(rows[r][c+1])-Vector(rows[r][c])).length)
            us.append([x-a[-1]/2 for x in a])
        vs = [0]
        for r in range(R-1): vs.append(vs[-1]-sum((Vector(rows[r+1][c])-Vector(rows[r][c])).length for c in range(C))/C)
        uvrows = [[(us[r][c], vs[r]) for c in range(C)] for r in range(R)]
    for r in range(R-1):
        for c in range(C-1):
            q = [(r, c), (r, c+1), (r+1, c+1), (r+1, c)]
            if flip: q = q[::-1]
            face([ids[a][b] for a, b in q], [uvrows[a][b] for a, b in q], isl)
    return ids, uvrows

# a flat shape with thickness lying on a surface: outline [(a,b)] mapped by at(a,b,out) -> point; a small rounded edge
def slab(outline, at, w, isl, thick=.05, bev=.018, mirror=False):
    group[0] += 1; n = len(outline); cx = sum(p[0] for p in outline)/n; cy = sum(p[1] for p in outline)/n
    area = sum(outline[i][0]*outline[(i+1) % n][1]-outline[(i+1) % n][0]*outline[i][1] for i in range(n))
    if area < 0: outline = outline[::-1]
    def inset(k):
        res = []
        for i in range(n):
            a, b, c = Vector(outline[i-1]), Vector(outline[i]), Vector(outline[(i+1) % n])
            d1, d2 = (b-a).normalized(), (c-b).normalized(); n1, n2 = Vector((-d1.y, d1.x)), Vector((-d2.y, d2.x))
            m = n1+n2; m = m/max(.35, m.dot(n1)) if m.length > 1e-6 else n1
            res.append(tuple(b+m*k))
        return res
    rings = [(inset(bev), thick, 0), (outline, thick-bev, bev*1.4), (outline, -.01, bev*1.4+thick-bev)]
    uvr = [inset(bev), outline, inset(-(thick-bev))]
    ids = [[vert(at(a, b, h), w) for a, b in ring] for ring, h, _ in rings]
    for r in range(2):
        for i in range(n):
            j = (i+1) % n; q = [(r, i), (r+1, i), (r+1, j), (r, j)]
            if mirror: q = q[::-1]
            face([ids[a][b] for a, b in q], [uvr[a][b] for a, b in q], isl)
    import mathutils.geometry as g
    tri = g.tessellate_polygon([[Vector((p[0], p[1], 0)) for p in uvr[0]]])
    for t in tri:
        a, b, c = [Vector(uvr[0][k]) for k in t]
        if (b-a).cross(c-a) < 0: t = (t[0], t[2], t[1])
        if mirror: t = (t[0], t[2], t[1])
        face([ids[0][k] for k in t], [uvr[0][k] for k in t], isl)

def tube(pts, rad, w, isl, sides=5):
    L = 0; prev = None; rows = []; uv = []
    for i, p in enumerate(pts):
        p = Vector(p); t = (Vector(pts[min(i+1, len(pts)-1)])-Vector(pts[max(i-1, 0)])).normalized()
        a = t.cross(Vector((0, 1, 0))).normalized(); b = t.cross(a)
        if prev is not None: L += (p-prev).length
        prev = p; rows.append([tuple(p+(a*math.cos(k*math.tau/sides)+b*math.sin(k*math.tau/sides))*rad) for k in range(sides+1)])
        uv.append([(k*math.tau*rad/sides, L) for k in range(sides+1)])
    grid(rows, w, isl, True, uv)

def disc(c, rad, w, isl, h=.03, n=8, normal=Vector((0, -1, 0))):
    group[0] += 1; c = Vector(c); a = Vector((1, 0, 0)); b = normal.cross(a).normalized(); a = b.cross(normal).normalized()
    ring = lambda r, d: [vert(c+normal*d+(a*math.cos(k*math.tau/n)+b*math.sin(k*math.tau/n))*r, w) for k in range(n)]
    uvc = lambda r: [(math.cos(k*math.tau/n)*r, math.sin(k*math.tau/n)*r) for k in range(n)]
    o, i = ring(rad, 0), ring(rad*.72, h); uo, ui = uvc(rad*1.25), uvc(rad*.72)
    for k in range(n):
        j = (k+1) % n; face([o[k], o[j], i[j], i[k]], [uo[k], uo[j], ui[j], ui[k]], isl)
    face(i, ui, isl)

def tab(t, z):                                                       # linear table lookup, z going down
    for (z0, a), (z1, b) in zip(t, t[1:]):
        if z <= z0 and z >= z1: return lerp(a, b, (z0-z)/(z0-z1))
    return t[0][1] if z > t[0][0] else t[-1][1]

# ---------- the overcoat: open front, split back, flared hem, burgundy lining ----------
HALF = [(2.0, 1.0), (.0, 1.02), (-.2, 1.09), (-.5, 1.21), (-.8, 1.34), (-1.2, 1.5)]
FRONT = [(2.0, .57), (1.6, .62), (1.0, .62), (.4, .61), (0, .64), (-.5, .73), (-1.2, .9)]
BACK = [(2.0, .56), (1.5, .58), (.6, .56), (.3, .57), (0, .6), (-.5, .70), (-1.2, .9)]
OPEN = [(2.0, .40), (1.6, .46), (1.0, .47), (.4, .46), (0, .52), (-.5, .76), (-1.2, 1.16)]
ZS = [2.0, 1.72, 1.4, 1.1, .8, .5, .3, .08, -.18, -.46, -.8, -1.2]
def half(z, side, off=0.0):
    p = path(z, side)
    if not off: return p
    q = []
    for i in range(len(p)):
        a, b = p[max(0, i-1)], p[min(len(p)-1, i+1)]; d = Vector((b[0]-a[0], b[1]-a[1])).normalized()
        q.append((p[i][0]-side*d.y*off, p[i][1]+side*d.x*off, p[i][2]))
    return q
def path(z, side, nf=4, ns=3, nb=5):                       # front edge -> side -> centre back (one half)
    w, f, b, e, r = tab(HALF, z), tab(FRONT, z), tab(BACK, z), tab(OPEN, z), .13
    p = [(lerp(e, w-r, i/(nf-1)), -f) for i in range(nf)]
    p += [(w-r*.3, -f+r*.3)]+[(w, lerp(-f+r, b-r, i/(ns-1))) for i in range(ns)]+[(w-r*.3, b-r*.3)]
    slit = .055*max(0, min(1, (.05-z)/1.1))+.0
    p += [(lerp(w-r, slit, i/(nb-1)), b) for i in range(nb)]
    k = max(0, -z-.05)                                               # soft folds, growing to the hem
    return [(side*x, y*(1+.075*k*math.sin(i*2.25+.6)*(0 if i == len(p)-1 else 1)), z+.03*k*math.cos(i*2.25)) for i, (x, y) in enumerate(p)]
for side in (1, -1):
    rows = [half(z, side) for z in ZS]
    top = [(side*lerp(.46, min(.93, abs(x)), .93), y*.82, 2.055) for x, y, z in rows[0]]   # over the shoulder
    neck = [(side*min(.47, max(.0, abs(x)*.55)), max(-.40, min(.46, y*.78)), 2.075) for x, y, z in rows[0]]
    grid([neck, top]+rows, w_body, 'coat'+('L' if side > 0 else 'R'), flip=side < 0)
    inner = [half(z, side, .045) for z in ZS[5:]]
    grid(inner, w_body, 'lining', flip=side > 0)
    # edges: front edge and hem, back slit
    fr = [[r[0] for r in rows], [half(z, side, .045)[0] for z in ZS]]
    grid(fr, w_body, 'edge', flip=side < 0)
    grid([rows[-1], inner[-1]], w_body, 'hem')
    sl = ZS[7:]; grid([[half(z, side)[-1] for z in sl], [half(z, side, .045)[-1] for z in sl]], w_body, 'edge', flip=side > 0)

yf = lambda z: -tab(FRONT, z)
# lapels (notched) and pocket flaps lie on the coat's front
LAPEL = [(.44, 1.0), (.62, 1.24), (.77, 1.52), (.80, 1.63), (.66, 1.67), (.56, 1.80), (.42, 1.98), (.37, 1.80), (.405, 1.5), (.42, 1.2)]
COLLAR_LEAF = [(.63, 1.705), (.80, 1.70), (.79, 1.83), (.70, 2.0), (.50, 2.04), (.44, 1.99), (.56, 1.83)]
FLAP = [(.62, .16), (.96, .16), (.965, .0), (.94, -.02), (.64, -.02), (.62, .0)]
for s in (1, -1):
    m = s < 0
    slab(LAPEL, lambda a, b, h: (s*a, yf(b)-h-.02*math.sin(max(0, min(1, (b-1.0)/.7))*math.pi), b), w_body, 'lapel', .055, .018, not m)
    slab(COLLAR_LEAF, lambda a, b, h: (s*a, yf(b)-h-.02+.10*smooth(1.88, 2.05, b), b+.02), w_body, 'velvet', .065, .02, not m)
    slab(FLAP, lambda a, b, h: (s*a, yf(b)-h, b), w_body, 'flap', .035, .012, not m)
# velvet collar round the back of the neck: rises behind the head, falls on the shoulders
def neckpath(rx, ry, z0, z1, n=13):
    out = []
    for i in range(n):
        a = math.pi*(i/(n-1)); x = math.cos(a); y = math.sin(a)
        q = 2/3.2; out.append((rx*abs(x)**q*(1 if x > 0 else -1), -.40+(ry+.40)*abs(y)**q, lerp(z0, z1, y**.7)))
    return out
grid([neckpath(.60, .60, 2.0, 2.06), neckpath(.625, .625, 2.05, 2.24), neckpath(.66, .665, 2.06, 2.265),
      neckpath(.70, .71, 2.045, 2.235), neckpath(.80, .73, 1.99, 2.02)], w_top, 'velvetback', flip=True)

# ---------- sleeves ----------
def ring(cx, hx, hy, z, r=.14, k=4):
    pts = []
    for (sx, sy), a0 in zip(((1, -1), (1, 1), (-1, 1), (-1, -1)), (-90, 0, 90, 180)):
        for i in range(k):
            a = math.radians(a0+90*i/(k-1)); pts.append((cx+sx*(hx-r)+r*math.cos(a), sy*(hy-r)+r*math.sin(a), z))
    pts.append(pts[0]); return pts
for s, name in ((1, 'Left'), (-1, 'Right')):
    prof = [(2.075, .36, .36, .1), (2.065, .47, .47, .13), (2.0, .55, .555, .15), (1.75, .575, .58, .15), (1.4, .565, .57, .14),
            (1.16, .555, .56, .14), (1.03, .56, .565, .14), (.9, .55, .56, .14), (.6, .56, .565, .13), (.36, .575, .575, .13)]
    rows = [[(s*x, y, z) for x, y, z in ring(1.5+(0.005), a, b, z, r)] for z, a, b, r in prof]
    grid(rows, w_arm(name), 'sleeve', flip=s < 0)
    group[0] += 1; cap = rows[0][:-1]; ids = [vert(p, w_arm(name)) for p in cap]; uv = [(p[0]*s-1.5, p[1]) for p in cap]
    if s < 0: ids, uv = ids[::-1], uv[::-1]
    face(ids, uv, 'sleevetop')
    mk = lambda h, z: [(s*x, y, z) for x, y, z in ring(1.505, h, h, z, .12)]
    grid([mk(.575, .36), mk(.54, .365)], w_arm(name), 'hem')
    grid([mk(.545, .40), mk(.545, .30), mk(.53, .30)], w_arm(name), 'jacketcuff', flip=s < 0)
    grid([mk(.533, .33), mk(.533, .235), mk(.51, .235)], w_arm(name), 'shirtcuff', flip=s < 0)

# ---------- waistcoat, shirt front, club collar, tie ----------
def yw(x, z): return -.535-.02*math.cos(min(1, abs(x)/.6)*math.pi/2)-.01*smooth(.2, .7, z)
def wrow(z, side):
    inner = -.035 if z <= 1.36 else lerp(-.035, .235, (z-1.36)/.64)
    zz = lambda x: z if z > .4 else z-.0
    return [(side*lerp(inner, .66, i/4), 0, z) for i in range(5)]
WZ = [2.0, 1.8, 1.58, 1.36, 1.1, .85, .6, .4]
for s in (1, -1):
    rows = [[(x, yw(x, z)-(.012 if s > 0 and z <= 1.36 else 0), z) for x, _, z in wrow(z, s)] for z in WZ]
    hem = [.24, .15, .17, .215, .25]                                  # the notched points
    rows.append([(s*lerp(.075, .66, i/4), yw(0, .3)-.012*(s > 0), hem[i]) for i in range(5)])
    grid(rows, w_body, 'waistcoat'+('L' if s > 0 else 'R'), flip=s < 0)
    lip = [r[0] for r in rows]; grid([lip, [(x, y+.05, z) for x, y, z in lip]], w_body, 'edge2', flip=s < 0)
    grid([rows[-1], [(x, y+.05, z) for x, y, z in rows[-1]]], w_body, 'hem')
    slab([(.27, .86), (.53, .89), (.53, .83), (.27, .80)], lambda a, b, h: (s*a, yw(a, b)-h, b), w_body, 'welt', .022, .008, s > 0)
grid([[(x, -.522, z) for x in (-.27, 0, .27)] for z in (2.0, 1.7, 1.3)], w_top, 'shirt')
CLUB = [(.045, 2.03), (.07, 1.90), (.13, 1.805), (.215, 1.78), (.295, 1.815), (.34, 1.89), (.36, 2.03)]
for s in (1, -1): slab(CLUB, lambda a, b, h: (s*a, -.545-h+.012*smooth(1.95, 2.04, b), b), w_top, 'club', .045, .015, s > 0)
slab([(-.062, 1.93), (.062, 1.93), (.088, 1.90), (.052, 1.79), (-.052, 1.79), (-.088, 1.90)], lambda a, b, h: (a, -.545-h, b), w_top, 'knot', .085, .02, True)
slab([(-.05, 1.80), (.05, 1.80), (.095, 1.30), (-.095, 1.30)], lambda a, b, h: (a, -.532-h+.05*smooth(1.62, 1.40, b), b), w_top, 'tie', .045, .015, True)
for i, z in enumerate((1.29, 1.12, .95, .78, .61, .45)): disc((.05, yw(.05, z)-.012, z), .034, w_body, 'button', .022)
for z in (.93, .62, .31): disc((tab(OPEN, z)+.075, yf(z), z), .05, w_body, 'coatbutton', .028)
A, B = Vector((.05, 0, .95)), Vector((.40, 0, .86)); pts = []
for i in range(10):
    t = i/9; x = lerp(A.x, B.x, t); z = lerp(A.z, B.z, t)-.20*4*t*(1-t); pts.append((x, yw(x, z)-.045, z))
tube(pts, .017, w_body, 'chain')
tube([(-.02-.30*t, yw(.3*t, .9)-.04, .95-.08*t-.13*4*t*(1-t)) for t in [i/7 for i in range(8)]], .015, w_body, 'chain')

# ---------- turn every group so it faces out (the area-weighted vote of its faces) ----------
FRONTAL = {'lapel', 'velvet', 'flap', 'waistcoatL', 'waistcoatR', 'welt', 'shirt', 'club', 'knot', 'tie', 'button', 'coatbutton'}
def outward(n, c):
    if n in FRONTAL: return Vector((0, -1, 0))
    if n == 'hem': return Vector((0, 0, -1))
    if n in ('edge', 'edge2'): return Vector((-c.x, 0, 0))            # the open front and the back slit look to the middle
    if n == 'sleevetop': return Vector((0, 0, 1))
    if n in ('sleeve', 'jacketcuff', 'shirtcuff'): return Vector((c.x-math.copysign(1.505, c.x), c.y, 0))
    if n == 'chain': return None
    return Vector((c.x, c.y, .25))*(-1 if n == 'lining' else 1)
vote = {}
for f, n, g in zip(F, ISL, GRP):
    P = [V[i] for i in f]; c = sum(P, Vector())/len(P); nr = Vector()
    for i in range(1, len(P)-1): nr += (P[i]-P[0]).cross(P[i+1]-P[0])
    o = outward(n, c); vote[g] = vote.get(g, 0)+(nr.dot(o.normalized()) if o and o.length > 1e-6 else 1e-9)
turned = sum(v < 0 for v in vote.values())
for i, g in enumerate(GRP):
    if vote[g] < 0: F[i] = F[i][::-1]; UVS[i] = UVS[i][::-1]
print('GROUPS', len(vote), 'turned', turned)

# ---------- pack the islands (studs -> 0..1), denser where the camera looks ----------
DENS = dict(lining=.5, edge=.5, hem=.5, edge2=.7, waistcoatL=1.55, waistcoatR=1.55, club=1.8, tie=1.8, knot=1.8, shirt=.9, lapel=1.4,
            velvet=1.3, button=3, coatbutton=2.4, chain=1.6, welt=1.6, flap=1.1, sleevetop=.8, jacketcuff=.7, shirtcuff=.7)
STACK = {}                                                            # islands drawn on top of each other: one box per name
box = {}
for f, uv, n in zip(F, UVS, ISL):
    d = DENS.get(n, 1)
    for u, v in uv:
        b = box.setdefault(n, [9, 9, -9, -9]); b[0] = min(b[0], u*d); b[1] = min(b[1], v*d); b[2] = max(b[2], u*d); b[3] = max(b[3], v*d)
def pack(W, pad):
    pos = {}; x = y = pad; shelf = 0
    for n in sorted(box, key=lambda n: -(box[n][3]-box[n][1])):
        w, h = box[n][2]-box[n][0], box[n][3]-box[n][1]
        if x+w+pad > W: x = pad; y += shelf+pad; shelf = 0
        pos[n] = (x, y); x += w+pad; shelf = max(shelf, h)
    return pos, y+shelf+pad
lo, hi = 2.0, 20.0
for _ in range(40):
    mid = (lo+hi)/2; pos, H = pack(mid, .012*mid); fits = H <= mid and max(box[n][2]-box[n][0] for n in box) < mid*.97
    lo, hi = (lo, mid) if fits else (mid, hi)
W = hi; pos, H = pack(W, .012*W)
def place(n, uv):
    d = DENS.get(n, 1); return ((uv[0]*d-box[n][0]+pos[n][0])/W, 1-(box[n][3]-uv[1]*d+pos[n][1])/W)

# ---------- the Blender objects: mesh, armature, cages ----------
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=os.path.join(TPL, 'blocky/b.fbx'))
# The crew's body is not the plain block body: BodyTypeScale .3 / ProportionScale 1 stretch it (measured on EnemyTemplates.Offender
# 2026-12-23: size, position from the UpperTorso). Coat and bones move to it: no cages, no WrapLayer.
CREW = dict(Hand=((.984, 1.028, .316), (1.472, -1.115)), LowerArm=((1.001, 1.002, 1.118), (1.472, -.451)), UpperArm=((1.001, 1.002, 1.242), (1.472, .179)),
    Foot=((1.009, 1.001, .312), (.498, -3.286)), LowerLeg=((.993, .973, 1.301), (.498, -2.583)), UpperLeg=((.993, .973, 1.363), (.498, -1.721)),
    UpperTorso=((1.943, 1.004, 1.698), (0, 0)), LowerTorso=((1.991, 1.004, .401), (0, -1.049)), Head=((1.161, 1.163, 1.181), (0, 1.425)))
def pw(t, x):                                                          # piecewise straight, slope 1 outside
    if x <= t[0][0]: return x+t[0][1]-t[0][0]
    for (a, b), (c, d) in zip(t, t[1:]):
        if x <= c: return b+(d-b)*(x-a)/(c-a)
    return x+t[-1][1]-t[-1][0]
BODY_Z = [(-2.003, -2.245), (-1.703, -1.933), (-1.033, -1.206), (-.004, -.053), (.397, .348), (1.997, 2.046)]
ARM_Z = [(-.004, -.076), (.27, .21), (1.04, 1.03), (1.95, 1.997)]
def fit(p, a):                                                         # a: how much this point belongs to an arm
    s = 1 if p[0] >= 0 else -1; k = pw([(-.004, .9955), (.397, .9715)], p[2]) if -.004 < p[2] < .397 else (.9955 if p[2] <= 0 else .9715)
    return (p[0]*k*(1-a)+s*(1.472+(abs(p[0])-1.5))*a, p[1], pw(BODY_Z, p[2])*(1-a)+pw(ARM_Z, p[2])*a)
NAME = 'TommyCoat'
V = [fit(p, sum(x for b, x in w.items() if 'Arm' in b or 'Hand' in b)/max(1e-6, sum(w.values()))) for p, w in zip(V, WGT)]
me = bpy.data.meshes.new(NAME); me.from_pydata(V, [], F); ul = me.uv_layers.new(name='UVMap'); i = 0
for f, uv, n in zip(F, UVS, ISL):
    for q in uv: ul.data[i].uv = place(n, q); i += 1
at = me.attributes.new('island', 'INT', 'FACE'); names = sorted(box)
for k, n in enumerate(ISL): at.data[k].value = names.index(n)
ob = bpy.data.objects.new(NAME, me); bpy.context.scene.collection.objects.link(ob)
for k, w in enumerate(WGT):
    for b, x in w.items():
        if x > .001: (ob.vertex_groups.get(b) or ob.vertex_groups.new(name=b)).add([k], x, 'REPLACE')
for p in me.polygons: p.use_smooth = True
import bmesh
bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bm.to_mesh(me); bm.free()
me.set_sharp_from_angle(angle=math.radians(42))
arm = bpy.data.objects['Armature']; bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT'); mw = arm.matrix_world.copy(); mi = mw.inverted()
for b in arm.data.edit_bones: b.use_connect = False
where = {b.name: (mw@b.head, mw@b.tail) for b in arm.data.edit_bones}
for b in arm.data.edit_bones:
    # each bone sits at its body part's CENTRE: worn without a WrapLayer, Roblox moves the skin by the parts themselves
    part = b.name.replace('Left', '').replace('Right', '')
    if part in CREW:
        h, t = where[b.name]; (x, z) = CREW[part][1]; q = Vector(((1 if b.name.startswith('Left') else -1)*x, 0, 1.197+z)); b.head = mi@q; b.tail = mi@(q+t-h)
bpy.ops.object.mode_set(mode='OBJECT'); ob.parent = arm; ob.matrix_parent_inverse = arm.matrix_world.inverted(); m = ob.modifiers.new('Armature', 'ARMATURE'); m.object = arm
tris = sum(len(p.vertices)-2 for p in me.polygons)
json.dump({'names': names, 'W': W, 'tris': tris, 'pos': {n: [pos[n][0]/W, pos[n][1]/W, (box[n][2]-box[n][0])/W, (box[n][3]-box[n][1])/W] for n in names}}, open(os.path.join(OUT, 'islands.json'), 'w'), indent=1)
print('TRIS', tris, 'VERTS', len(me.vertices), 'SHEET', round(W, 2), 'studs; px/stud at 1024:', round(1024/W))
import numpy as np
bm = bmesh.new(); bm.from_mesh(me); ly = bm.loops.layers.uv[0]; il = bm.faces.layers.int['island']; T = []; E = []
for f in bm.faces: T.append(([tuple(l[ly].uv) for l in f.loops], f[il]))
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
for e in bm.edges:
    if len(e.link_faces) == 2 and (e.calc_face_angle(0) or 0) > math.radians(24):
        for l in e.link_loops: E.append((*l[ly].uv, *l.link_loop_next[ly].uv, 1 if e.is_convex else 0, e.calc_face_angle(0)))
json.dump({'T': T, 'E': E}, open(os.path.join(OUT, 'uv.json'), 'w')); bm.free()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, 'coat.blend'), compress=True)
sys.stdout.flush(); os._exit(0)
