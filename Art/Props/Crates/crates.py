"""Loot crates, the Blender half (headless; see build.sh):
  Blender -b --factory-startup -P crates.py -- geo  <name> <tmpdir>   Sculta parts -> Body + Lid, UVs, AO bake
  Blender -b --factory-startup -P crates.py -- out  <name> <tmpdir>   texture on, GLB out, renders
  Blender -b --factory-startup -P crates.py -- check <name> <tmpdir>  reads the GLB back and asserts the numbers
paint.py runs between the two and writes <name>.png."""
import bpy, bmesh, sys, os, math, json
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
HERE = os.path.dirname(os.path.abspath(__file__))
STAGE, NAME, TMP = sys.argv[sys.argv.index('--') + 1:][:3]   # a 4th word, quick: the reference angle only
GLB = {'standard': 'StageCrateStandard', 'premium': 'StageCratePremium'}[NAME]
RES = 1024
SEAM = {'standard': 2.93, 'premium': 2.635}[NAME]
CAVITY = {'standard': (1.79, 1.53, 3.56), 'premium': (1.83, 1.31, 4.12)}[NAME]   # half x, half y, top of the hollow

# chamfers Sculta cannot do per edge: part -> (width, which edges, by midpoint (outward: |x|, |y|), z)
def foot_edge(m, n):  # the outside edges of a foot's top and of its slanted corner
    ax, ay = abs(m.x), abs(m.y)
    return m.z > 0.55 and (ay > 1.84 or ax > 2.39) and not (ay > 1.84 and ax > 2.39)
BEVEL = {
    'Body_feet': (0.09, foot_edge),
    'Body_railX': (0.09, lambda m, n: abs(m.y) > 1.66 and m.z > 0.5),
    'Body_railY': (0.09, lambda m, n: abs(m.x) > 2.23 and m.z > 0.5),
    'Lid_plate': (0.10, lambda m, n: m.y < -2.35 and m.z > 3.3),
} if NAME == 'premium' else {}

def load():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f'{TMP}/{NAME}.glb')
    parts = {}
    for o in [o for o in bpy.data.objects if o.type == 'MESH']:
        key = next((p for p in (o.name.split('.')[0], o.parent.name if o.parent else '') if p.startswith(('Body_', 'Lid_'))), o.name)
        me = o.data; me.transform(o.matrix_world); o.parent = None; o.matrix_world.identity()
        bm = bmesh.new(); bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
        bmesh.ops.dissolve_limit(bm, angle_limit=0.002, verts=bm.verts, edges=bm.edges)
        if key in BEVEL:
            w, pick = BEVEL[key]
            es = [e for e in bm.edges if pick((e.verts[0].co + e.verts[1].co) / 2, None)]
            r = bmesh.ops.bevel(bm, geom=es, offset=w, segments=1, affect='EDGES', clamp_overlap=True)
            print('bevel', key, len(es), 'edges ->', len(r['faces']), 'faces')
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me); bm.free()
        parts[key] = o
    return parts

def union(objs, names, out):
    base = objs[0]
    for i, o in enumerate(objs):
        o.data.materials.clear()
        for n in names: o.data.materials.append(bpy.data.materials.get(n) or bpy.data.materials.new(n))
        idx = names.index(o['part'])
        o.data.polygons.foreach_set('material_index', [idx] * len(o.data.polygons))
    bpy.context.view_layer.objects.active = base
    for o in objs[1:]:
        m = base.modifiers.new('u', 'BOOLEAN'); m.operation = 'UNION'; m.object = o
        m.solver = 'EXACT'; m.material_mode = 'INDEX'; m.use_self = False
        bpy.ops.object.modifier_apply(modifier=m.name)
        bpy.data.objects.remove(o)
    base.name = base.data.name = out
    bm = bmesh.new(); bm.from_mesh(base.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=5e-4)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=5e-4)
    bmesh.ops.dissolve_limit(bm, angle_limit=0.004, verts=bm.verts, edges=bm.edges, delimit={'MATERIAL'})
    bmesh.ops.triangulate(bm, faces=bm.faces, quad_method='BEAUTY', ngon_method='BEAUTY')
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=2e-4)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    bad = [e for e in bm.edges if len(e.link_faces) != 2]
    print(out, 'tris', len(bm.faces), 'non-manifold edges', len(bad), 'volume %.2f' % bm.calc_volume())
    bm.to_mesh(base.data); bm.free()
    return base

def hollow(ob, c, n):
    """a face of the hollow: inside its box and looking at its middle"""
    hx, hy, top = CAVITY; lid = ob.name == 'Lid'
    return abs(c.x) < hx and abs(c.y) < hy and (c.z < top if lid else c.z > 0.2) and n.dot(Vector((0, 0, SEAM + (.3 if lid else -1.0))) - c) > 0

def klass(ob, f):
    """0 outside, 1 inside or underneath (dark, half texel density), 2 the rim you see when the lid is off"""
    c, n = f.calc_center_median(), f.normal
    lid = ob.name == 'Lid'
    if hollow(ob, c, n): return 1
    if n.z < -0.9 and (not lid or c.z < 3.1) and not (lid and c.y < -2.07): return 1
    if not lid and n.z > 0.9 and c.z > 2.55: return 2
    return 0

# ---- UVs: unfold the triangles like paper (no stretch at all); a fold that would overlap or waste space is cut
def overlap(A, B):
    """any triangle of A (n,3,2) overlapping any of B: separating axes, a hair of tolerance"""
    if not len(A) or not len(B): return False
    a0, a1, b0, b1 = A.min(1), A.max(1), B.min(1), B.max(1)
    e = 2e-3
    hit = ((a0[:, None] < b1[None] - e) & (b0[None] < a1[:, None] - e)).all(2)
    i, j = np.nonzero(hit)
    if not len(i): return False
    P, Q = A[i], B[j]; sep = np.zeros(len(i), bool)
    for T in (P, Q):
        for k in range(3):
            d = T[:, (k + 1) % 3] - T[:, k]; n = np.stack([-d[:, 1], d[:, 0]], 1)
            n /= np.linalg.norm(n, axis=1)[:, None] + 1e-12
            p = np.einsum('nij,nj->ni', P, n); q = np.einsum('nij,nj->ni', Q, n)
            sep |= (p.max(1) < q.min(1) + e) | (q.max(1) < p.min(1) + e)
    return bool((~sep).any())

def fill(T, area):
    """area over the tightest box, box sides along the chart's longest edges"""
    P = T.reshape(-1, 2); E = (np.roll(T, -1, 1) - T).reshape(-1, 2); L = np.linalg.norm(E, axis=1)
    best = 9e9; dims = None
    for k in np.argsort(-L)[:4]:
        c, s = E[k] / L[k]; R = P @ np.array([[c, -s], [s, c]]); d = np.ptp(R, axis=0)
        if d[0] * d[1] < best: best = d[0] * d[1]; dims = d
    return area / best, max(dims)

def unfold(ob):
    bm = bmesh.new(); bm.from_mesh(ob.data); bm.faces.ensure_lookup_table(); bm.verts.index_update()
    F = len(bm.faces); kl = [klass(ob, f) for f in bm.faces]
    T = np.zeros((F, 3, 2)); area = np.zeros(F)
    for f in bm.faces:
        p = [l.vert.co for l in f.loops]; u = (p[1] - p[0]).normalized(); v = f.normal.cross(u)
        T[f.index] = [((q - p[0]).dot(u), (q - p[0]).dot(v)) for q in p]; area[f.index] = f.calc_area()
    chart = {i: [i] for i in range(F)}; of = list(range(F)); ar = dict(enumerate(area))
    cand = []
    for e in bm.edges:
        if len(e.link_faces) != 2: continue
        a, b = e.link_faces
        if kl[a.index] != kl[b.index]: continue
        ang = a.normal.angle(b.normal, 0); L = e.calc_length()
        cand.append((0 if ang < 0.01 else 1, -L * (1 if ang < 1.0 else 0.7), e, a, b))
    cand.sort(key=lambda c: c[:2])
    for rnd in range(2):
        for flat, _, e, a, b in cand:
            A, B = of[a.index], of[b.index]
            if A == B: continue
            if len(chart[A]) < len(chart[B]): A, B, a, b = B, A, b, a
            def uv(f, v): return T[f.index][[l.vert for l in f.loops].index(v)]
            v0, v1 = e.verts
            p0, p1, q0, q1 = uv(a, v0), uv(a, v1), uv(b, v0), uv(b, v1)
            dp, dq = p1 - p0, q1 - q0
            t = math.atan2(dp[1], dp[0]) - math.atan2(dq[1], dq[0]); c, s = math.cos(t), math.sin(t)
            R = np.array([[c, s], [-s, c]])
            Bn = (T[chart[B]] - (q0 + q1) / 2) @ R + (p0 + p1) / 2
            if flat:
                if overlap(T[chart[A]], Bn): continue
                small = min(ar[A], ar[B])
                fr, dim = fill(np.concatenate([T[chart[A]], Bn]), ar[A] + ar[B])
                if dim > 6.5 or (small > 0.12 and fr < 0.72) or fr < 0.3: continue
            T[chart[B]] = Bn
            for i in chart[B]: of[i] = A
            chart[A] += chart.pop(B); ar[A] += ar.pop(B)
    for i in range(F):
        if kl[i] == 1: T[i] *= 0.45
        if kl[i] == 2: T[i] *= 0.7
    print(ob.name, 'charts', len(chart), 'area', round(float(sum(ar.values())), 1))
    cid = {c: i for i, c in enumerate(chart)}
    bm.free()
    return T, np.array([cid[o] for o in of]), np.array(kl)

def pack(obs, info):
    """own shelf-free packer: rasterised bottom-left at 4 px cells, big charts first, 90 degree turns"""
    items = []
    for oi, (T, ch, _) in enumerate(info):
        for c in range(ch.max() + 1):
            ix = np.nonzero(ch == c)[0]; P = T[ix]
            E = (np.roll(P, -1, 1) - P).reshape(-1, 2); L = np.linalg.norm(E, axis=1); best = None
            for k in np.argsort(-L)[:4]:
                co, s = E[k] / L[k]; R = np.array([[co, -s], [s, co]]); Q = P @ R; d = np.ptp(Q.reshape(-1, 2), axis=0)
                if best is None or d[0] * d[1] < best[0]: best = (d[0] * d[1], Q - Q.reshape(-1, 2).min(0))
            items.append((oi, ix, best[1]))
    items.sort(key=lambda it: -np.ptp(it[2].reshape(-1, 2), axis=0).max() - 0.3 * np.ptp(it[2].reshape(-1, 2), axis=0).min())
    CELL = 4; N = RES // CELL; PAD = 9.0
    def cells(Q, dens):
        """cells whose centre is within PAD px of the chart"""
        q = Q * dens; w, h = np.ceil((q.reshape(-1, 2).max(0) + 2 * PAD) / CELL).astype(int) + 1
        X, Y = np.meshgrid((np.arange(w) + .5) * CELL - PAD, (np.arange(h) + .5) * CELL - PAD)
        m = np.zeros((h, w), bool); g = np.stack([X, Y], -1)
        for t in q:
            d = np.full((h, w), -1e9); d2 = np.full((h, w), 1e9)
            for k in range(3):
                a, b = t[k], t[(k + 1) % 3]; e = b - a; L2 = e @ e + 1e-12
                s = np.clip(((g - a) @ e) / L2, 0, 1); d2 = np.minimum(d2, np.linalg.norm(g - a - s[..., None] * e, axis=-1))
                d = np.maximum(d, ((g - a) @ np.array([e[1], -e[0]])) / math.sqrt(L2))
            m |= (d < 0) | (d2 < PAD / 2 + CELL * .75)
        return m
    def attempt(dens):
        from numpy.fft import rfft2, irfft2
        occ = np.zeros((N, N)); place = []
        for oi, ix, Q in items:
            best = None
            occf = rfft2(occ, (2 * N, 2 * N))
            for turn in range(2):
                q = Q if not turn else np.stack([Q[..., 1].max() - Q[..., 1], Q[..., 0]], -1)
                m = cells(q, dens); h, w = m.shape
                if h > N or w > N: continue
                hit = irfft2(occf * np.conj(rfft2(m, (2 * N, 2 * N))), (2 * N, 2 * N))[:N - h + 1, :N - w + 1]
                y, x = np.nonzero(hit < 0.5)
                if not len(y): continue
                k = np.argmin(y * 1.0 + h + 0.001 * x) if h <= w or True else 0
                sc = y[k] + h + .001 * x[k]
                if best is None or sc < best[0]: best = (sc, y[k], x[k], q, m)
            if best is None: return None
            _, y, x, q, m = best; occ[y:y + m.shape[0], x:x + m.shape[1]] += m
            place.append((oi, ix, (q * dens + PAD + np.array([x, y]) * CELL) / RES))
        return place
    lo, hi, got = 25., 110., None
    for _ in range(7):
        mid = (lo + hi) / 2; r = attempt(mid)
        if r: lo, got = mid, r
        else: hi = mid
    print('texels per stud %.1f, charts %d' % (lo, len(items)))
    for ob in obs:
        while ob.data.uv_layers: ob.data.uv_layers.remove(ob.data.uv_layers[0])
        ob.data.uv_layers.new(name='UVMap')
    for oi, ix, q in got:
        uvl = obs[oi].data.uv_layers[0].data
        for i, t in zip(ix, q):
            for k, li in enumerate(obs[oi].data.polygons[i].loop_indices): uvl[li].uv = t[k]
    return lo

def bake(obs):
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 48
    sc.world = bpy.data.worlds.new('w'); sc.world.light_settings.distance = 1.1
    out = {}
    for tag in ('closed', 'open'):
        img = bpy.data.images.new(tag, RES, RES, float_buffer=True); img.generated_color = (1, 1, 1, 1)
        for m in {s.material for o in obs for s in o.material_slots}:
            nt = m.node_tree
            n = nt.nodes.get('bake') or nt.nodes.new('ShaderNodeTexImage'); n.name = 'bake'; n.image = img; nt.nodes.active = n
        for i, o in enumerate(obs):
            for q in obs: q.hide_render = tag == 'open' and q is not o; q.select_set(q is o)
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.bake(type='AO', margin=4, use_clear=False)
        a = np.empty(RES * RES * 4, np.float32); img.pixels.foreach_get(a); out[tag] = a.reshape(RES, RES, 4)[::-1, :, 0].copy()
        for q in obs: q.hide_render = False
    return out

# ---- the ink line: inverted hulls, the outside of Body or Lid pushed out and turned inside out. Two weights, measured on
# the pictures: a thick contour round the whole crate and thinner lines round the pieces inside it.
INKW = 0.12      # the contour: 23 px in both pictures
INKIN = 0.06     # beside the straps, under the band, round the lock: 10 to 15 px
STEP = 0.07      # pieces that stand out less than this do not make a step in the contour
INKTHIN = 0.035  # the padlock's shackle and staple, which a thicker line fills in
def push(bm, width):
    """every corner moves out along its averaged normal, further at sharp corners so the line keeps its width: the shortest
    move that clears every face round it, not more than 1.75 times the width; slivers that turn over are dropped"""
    bm.normal_update(); mv = {}
    for v in bm.verts:
        ns = np.array([f.normal[:] for f in v.link_faces if f.calc_area() > 1e-7])
        if not len(ns): continue
        w = np.array([width(v, f) for f in v.link_faces if f.calc_area() > 1e-7])
        d = np.linalg.lstsq(ns, w, rcond=.15)[0]; a = np.array(v.normal[:]) * w.max()
        if not np.isfinite(d).all() or d @ a < .3 * w.max() ** 2: d = a
        mv[v] = Vector(d * min(1, 1.75 * w.max() / np.linalg.norm(d)))
    was = {f: f.normal.copy() for f in bm.faces}
    for v, d in mv.items(): v.co += d
    bm.normal_update(); return [f for f, n in was.items() if f.normal.dot(n) < -.2]

def ink_shell(ob, obs):
    """No cavity, no rim, so no line inside the open box. Welded first, so no gaps at hard edges. The premium's seam is a
    drawn line in the picture, so its shells are capped there; the standard's band runs on unbroken, so its shells stay
    open at the seam."""
    names = [m.name for m in ob.data.materials]; lid = ob.name == 'Lid'
    LOCK = {names.index(n) for n in ('Lid_plate', 'Lid_lock', 'Lid_staple', 'Lid_shackle', 'Lid_gem') if n in names}
    pts = np.array([o.data.vertices[i].co[:] for o in obs for q in o.data.polygons if q.material_index not in LOCK for i in q.vertices])
    out = bmesh.new()
    for contour in (False, True):
        bm = bmesh.new(); bm.from_mesh(ob.data); bm.faces.ensure_lookup_table(); kill = []
        for f in bm.faces:
            c, n = f.calc_center_median(), f.normal
            seam = abs(c.z - SEAM) < .14 and (n.x * c.x + n.y * c.y < -1e-3 or (n.z < -.9 if lid else n.z > .9)) and abs(c.y) < {'standard': 2.07, 'premium': 1.86}[NAME]   # not the plate's back
            edge = NAME == 'standard' and not contour and f.material_index not in LOCK and abs(n.z) < .1 and any(abs(v.co.z - SEAM) < .02 for v in f.verts)   # the contour alone ends at the open seam
            if hollow(ob, c, n) or seam or edge or (contour and f.material_index in LOCK): kill.append(f)
        bmesh.ops.delete(bm, geom=kill, context='FACES')
        small = [n for n in ('Lid_staple', 'Lid_shackle') if n in names]
        lay = bm.verts.layers.float.new('w')
        thin = {v for f in bm.faces if names[f.material_index] in small for v in f.verts}
        for v in bm.verts: v[lay] = INKW if contour else INKTHIN if v in thin else INKIN
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.004)
        bmesh.ops.dissolve_limit(bm, angle_limit=.02, verts=bm.verts, edges=bm.edges)
        if NAME == 'premium' and not contour: bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
        bmesh.ops.triangulate(bm, faces=bm.faces); bm.normal_update()
        # the contour keeps the crate's outermost faces only: turned over, those of the far side lie behind the crate and
        # show past its edge, never in front of it. The rest goes before the push, so that each piece moves straight out.
        ends, slide, window = [], [], []
        if contour:
            tree = BVHTree.FromBMesh(bm)
            inner = {f for f in bm.faces if (pts @ np.array(f.normal[:])).max() - f.normal.dot(f.calc_center_median()) > .35}
            for e in bm.edges:   # where a piece ends at an outward corner its line gets a solid end, back down to the crate
                keep = [l for l in e.link_loops if l.face not in inner]
                if len(keep) != 1 or not (e.is_manifold and e.is_convex): continue
                a, b, n = keep[0].vert, keep[0].link_loop_next.vert, keep[0].face.normal; m = (a.co + b.co) / 2; o = (b.co - a.co).normalized().cross(n)
                if NAME == 'premium' and abs(m.x) > 2 and abs(m.y) < 1.45 and 2.8 < m.z < 4.3 and abs(n.x) > .9: window.append(e); continue
                if o.z > .95: continue   # only seen from below
                low = tree.ray_cast(m + o * .2 + n * .02, -n)[0]
                step = 9 if low is None else (m - low).dot(n)
                (ends if step > STEP else slide).append((a, b, a.co.copy(), b.co.copy(), n.copy(), o, step))
            big = {v for e in ends for v in e[:2]}; ends += [e for e in slide if big & set(e[:2])]; slide = [e for e in slide if not big & set(e[:2])]
            bmesh.ops.delete(bm, geom=list(inner), context='FACES')
            if window:               # the contour runs straight over the side windows
                for f in bmesh.ops.holes_fill(bm, edges=window, sides=0)['faces']:
                    f.normal_update()
                    if f.normal.x * f.calc_center_median().x < 0: f.normal_flip()
                    print('window filled', f.calc_area())
        drop = {(v, tuple(round(q, 1) for q in e[4])): e[6] for e in slide for v in e[:2]}   # a small step: this piece's line runs down to its neighbour's
        fold = push(bm, lambda v, f: v[lay] - drop.get((v, tuple(round(q, 1) for q in f.normal)), 0))
        print(ob.name, 'contour' if contour else 'inner lines', 'folded slivers dropped', len(fold), 'area %.3f' % sum(f.calc_area() for f in fold))
        bmesh.ops.delete(bm, geom=fold, context='FACES_ONLY')
        if contour and NAME == 'premium':
            for v in bm.verts:
                if abs(v.co.z - SEAM) < .12: v.co.z = SEAM   # no notch in the contour where lid and body meet
        for v, o in {(v, tuple(round(q, 2) for q in e[5])) for e in slide for v in e[:2]}: v.co += Vector(o) * .08
        for v, o in {(v, tuple(round(q, 2) for q in e[5])) for e in ends if .1 < e[5].z for v in e[:2]}: v.co -= Vector(o) * .02   # leans back, or it shows as a hair line on the near feet
        for a, b, a0, b0, *_ in ends:
            a1, b1 = a.co.copy(), b.co.copy(); cuts = [(0, 1)]
            if NAME == 'premium' and a0.y < -1.6 and b0.y < -1.6 and a0.x * b0.x < 0 or (NAME == 'premium' and a0.y < -1.6 and min(abs(a0.x), abs(b0.x)) < .86 < max(abs(a0.x), abs(b0.x))):
                t = sorted(q for q in ((g * .86 - a0.x) / (b0.x - a0.x) for g in (-1, 1)) if 0 < q < 1)   # not across the gem plate's sides
                cuts = [(0, t[0]), (t[1], 1)] if len(t) == 2 else [(0, t[0])] if abs(a0.x) > .86 else [(t[0], 1)]
            for p, q in cuts: bm.faces.new([bm.verts.new(k) for k in (a1.lerp(b1, q), a1.lerp(b1, p), a0.lerp(b0, p), a0.lerp(b0, q))])
        bmesh.ops.triangulate(bm, faces=bm.faces); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
        t = bpy.data.meshes.new('t'); bm.to_mesh(t); bm.free(); out.from_mesh(t); bpy.data.meshes.remove(t)
    me = bpy.data.meshes.new(ob.name + 'Ink'); out.to_mesh(me); print(ob.name + 'Ink', 'tris', len(out.faces)); out.free()
    o = bpy.data.objects.new(ob.name + 'Ink', me); bpy.context.scene.collection.objects.link(o)

def geo():
    parts = load(); names = sorted(parts)
    for k, o in parts.items(): o['part'] = k
    body = union([parts[n] for n in names if n.startswith('Body')], names, 'Body')
    lid = union([parts[n] for n in names if n.startswith('Lid')], names, 'Lid')
    obs = [body, lid]
    info = [unfold(o) for o in obs]; dens = pack(obs, info)
    tri, uv, nor, pid, kl, oid, edges = [], [], [], [], [], [], []
    for oi, o in enumerate(obs):
        bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table(); u = bm.loops.layers.uv[0]
        for f in bm.faces:
            tri.append([tuple(l.vert.co) for l in f.loops]); uv.append([tuple(l[u].uv) for l in f.loops])
            nor.append(tuple(f.normal)); pid.append(f.material_index); kl.append(info[oi][2][f.index]); oid.append(oi)
        for e in bm.edges:
            if len(e.link_faces) != 2: continue
            a, b = e.link_faces
            if a.material_index == b.material_index and a.normal.angle(b.normal, 0) < 0.3: continue
            edges.append([*e.verts[0].co, *e.verts[1].co, a.material_index, b.material_index, *a.normal, *b.normal, e.is_convex])
        bm.free()
    ao = bake(obs)
    for o in obs: ink_shell(o, obs)
    np.savez(f'{TMP}/{NAME}.npz', tri=tri, uv=uv, nor=nor, pid=pid, kl=kl, oid=oid, edges=edges, names=names, dens=dens, **ao)
    bpy.ops.wm.save_as_mainfile(filepath=f'{TMP}/{NAME}.blend')
    print('total tris', len(tri))


# ---- second half: texture, export, checks, renders
CAM = {   # the reference's camera, fitted on its corners: azimuth, elevation, distance, px per stud, centre, image size, supersize
    'standard': (-44.4, 31.0, 93.5, 160.2, 605, 893, 1220, 1260, 1),
    'premium': (30.7, 21.7, 43.1, 240.9, 1029, 1521, 2048, 2048, .6)}[NAME]

def camera(az, el, dist, f, cx, cy, w, h, k):
    sc = bpy.context.scene; cam = sc.camera
    a, e = math.radians(az), math.radians(el); d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    cam.location = d * dist; cam.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    cam.data.sensor_fit = 'HORIZONTAL'; cam.data.sensor_width = 36; cam.data.lens = f * dist / w * 36; cam.data.clip_end = 500
    cam.data.shift_x = (w / 2 - cx) / w; cam.data.shift_y = (cy - h / 2) / w
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = w, h, int(100 * k)

def shot(name):
    bpy.context.scene.render.filepath = f'{TMP}/{NAME}_{name}.png'; bpy.ops.render.render(write_still=True)

def out():
    bpy.ops.wm.open_mainfile(filepath=f'{TMP}/{NAME}.blend')
    sc = bpy.context.scene; obs = [bpy.data.objects['Body'], bpy.data.objects['Lid']]
    img = bpy.data.images.load(f'{HERE}/{NAME}.png'); mat = bpy.data.materials.new('Crate' + NAME.title())
    nt = mat.node_tree; bs = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'); tx = nt.nodes.new('ShaderNodeTexImage'); tx.image = img
    nt.links.new(tx.outputs[0], bs.inputs['Base Color']); bs.inputs['Roughness'].default_value = .8; bs.inputs['Metallic'].default_value = 0
    for o in obs:
        o.data.materials.clear(); o.data.materials.append(mat); o.data.polygons.foreach_set('material_index', [0] * len(o.data.polygons))
        o.data.shade_flat()
    ink = bpy.data.materials.new('CrateInk'); ib = next(n for n in ink.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    ib.inputs['Base Color'].default_value = [*(((c / 255 + .055) / 1.055) ** 2.4 if c > 10 else c / 255 / 12.92 for c in (11, 10, 23)), 1]
    ib.inputs['Roughness'].default_value = 1; ib.inputs['Specular IOR Level'].default_value = 0
    shells = [bpy.data.objects['BodyInk'], bpy.data.objects['LidInk']]
    for o in shells: o.data.materials.clear(); o.data.materials.append(ink); o.data.shade_flat()
    for m in (mat, ink): m.use_backface_culling = True   # single sided in the GLB, as Roblox draws it
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs + shells: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f'{HERE}/{GLB}.glb', export_format='GLB', use_selection=True, export_image_format='AUTO', export_animations=False)
    # flat lit: the texture alone
    for m in (mat, ink):                                 # and back faces culled, as in the game
        t = m.node_tree; em, tr, mx, ge = (t.nodes.new('ShaderNode' + k) for k in ('Emission', 'BsdfTransparent', 'MixShader', 'NewGeometry'))
        if m is mat: t.links.new(tx.outputs[0], em.inputs[0])
        else: em.inputs[0].default_value = ib.inputs['Base Color'].default_value
        t.links.new(ge.outputs['Backfacing'], mx.inputs[0]); t.links.new(em.outputs[0], mx.inputs[1]); t.links.new(tr.outputs[0], mx.inputs[2])
        t.links.new(mx.outputs[0], next(n for n in t.nodes if n.type == 'OUTPUT_MATERIAL').inputs[0])
    sc.cycles.transparent_max_bounces = 64
    sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 12; sc.cycles.use_denoising = False; sc.cycles.max_bounces = 0
    sc.render.film_transparent = True; sc.view_settings.view_transform = 'Standard'
    sc.camera = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(sc.camera)
    camera(*CAM); shot('ref')
    if len(sys.argv) > 3 and sys.argv[-1] == 'quick': return
    for n, az, el in (('front', 0, 0), ('back', 180, 0), ('left', -90, 0), ('right', 90, 0), ('top', 0, 89.99)):
        camera(az, el, 60, 100, 300, 300 + (205 if el < 1 else 0), 600, 600, 1); shot(n)
    camera(-CAM[0], CAM[1], 40, 78, 300, 440, 600, 600, 1); shot('other')
    obs[1].location.z = shells[1].location.z = 1.9; camera(CAM[0], 34, 40, 72, 300, 520, 600, 640, 1); shot('open')
    for o in (obs[0], shells[0]): o.hide_render = True
    obs[1].location.z = shells[1].location.z = 0; camera(CAM[0], -32, 40, 85, 300, 520, 600, 600, 1); shot('lid_under')

def check():
    """reads the finished GLB back and fails on anything the game would choke on"""
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f'{HERE}/{GLB}.glb')
    me = [o for o in bpy.data.objects if o.type == 'MESH']; assert sorted(o.name for o in me) == ['Body', 'BodyInk', 'Lid', 'LidInk'], [o.name for o in me]
    assert len(bpy.data.materials) == 2 and all(len(o.material_slots) == 1 for o in me) and all(m.use_backface_culling for m in bpy.data.materials)
    ink = [o for o in me if o.name.endswith('Ink')]; me = [o for o in me if o not in ink]; it = [sum(len(p.vertices) - 2 for p in o.data.polygons) for o in ink]
    print('check', NAME, 'ink shells', dict(zip([o.name for o in ink], it))); assert sum(it) <= 2500 and all(o.matrix_world.is_identity or o.matrix_world.to_translation().length < 1e-5 for o in ink)
    im = [i for i in bpy.data.images if i.size[0]]; assert len(im) == 1 and tuple(im[0].size) == (RES, RES), [(i.name, *i.size) for i in im]
    S = 2048; cnt = np.zeros((S, S), np.int16); lab = np.zeros((S, S), np.int32); tris = 0; P = []; isl = 0
    for o in me:
        assert (o.matrix_world.to_translation().length + sum(abs(s - 1) for s in o.matrix_world.to_scale())) < 1e-5, 'transform not applied'
        bm = bmesh.new(); bm.from_mesh(o.data); assert all(len(f.verts) == 3 for f in bm.faces); tris += len(bm.faces)
        u = bm.loops.layers.uv[0]; P += [tuple(v.co) for v in bm.verts]
        T = np.array([[tuple(l[u].uv) for l in f.loops] for f in bm.faces]); assert T.min() > 0 and T.max() < 1
        root = {}                                   # islands: triangles that share a UV corner
        def find(k):
            while root.setdefault(k, k) != k: k = root[k]
            return k
        keys = [[tuple(np.round(c * 1e5).astype(int)) for c in t] for t in T]
        for a, b, c in keys: root[find(a)] = find(b); root[find(b)] = find(c)
        ids = {}
        for t, k in zip(T * S, keys):
            i = ids.setdefault(find(k[0]), isl + len(ids) + 1); x0, y0 = np.floor(t.min(0)).astype(int); x1, y1 = np.ceil(t.max(0)).astype(int) + 1
            g = np.stack(np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5), -1); m = np.ones(g.shape[:2], bool)
            sg = np.sign((t[1, 0] - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[1, 1] - t[0, 1]) * (t[2, 0] - t[0, 0]))
            for q in range(3):
                e = t[(q + 1) % 3] - t[q]; m &= sg * (e[0] * (g[..., 1] - t[q, 1]) - e[1] * (g[..., 0] - t[q, 0])) > .02 * np.linalg.norm(e)
            cnt[y0:y1, x0:x1] += m; lab[y0:y1, x0:x1][m] = i
        isl += len(ids)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
        print('check', o.name, 'tris', len(bm.faces), 'open edges', sum(len(e.link_faces) != 2 for e in bm.edges), 'volume %.2f' % bm.calc_volume(signed=True)); assert bm.calc_volume(signed=True) > 0
        bm.free()
    gap = 99
    for d in range(1, 17):                          # closest pair of islands, by growing them a texel (half a pixel) at a time
        for ax in (0, 1):
            for k in range(-d, d + 1):
                a = lab[d:-d, d:-d]; b = np.roll(lab, (d, k) if ax == 0 else (k, d), (0, 1))[d:-d, d:-d]
                if ((a != b) & (a > 0) & (b > 0)).any(): gap = min(gap, math.hypot(d, k) / 2)
        if gap < 99: break
    P = np.array(P); lo, hi = P.min(0), P.max(0)
    print('check', NAME, 'tris', tris, 'size', np.round(hi - lo, 2), 'from', np.round(lo, 2), 'islands', isl, 'overlapping texels', int((cnt > 1).sum()), 'closest islands ' + ('%.1f px' % gap if gap < 99 else 'over 8 px'), 'image', im[0].size[:])
    assert tris < 4000 and abs(lo[2]) < .03 and (cnt > 1).sum() == 0 and gap >= 7.5

{'geo': geo, 'out': out, 'check': check}[STAGE]()
