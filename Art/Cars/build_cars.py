# The CrimeLife cars, built in Blender (2026-12-10; developer: "creating car models. Search through the internet about Car
# models for references, use this skill to connect to blender and build teh cars ... Build a variety of cars including
# the police cars as well. Ensure the wheels and body is separated form each otehr so teh wheels can roll on its own. The
# windows have low opacity so we can see players and crew members inside of the car"; pickers "Hand-built in Blender",
# Everyday / Fast / Work, police cruiser, SUV and SWAT truck, "Replace the pack, clean stylized").
#
# Runs INSIDE the live Blender (Blender MCP): exec(open(<this file>).read()); build(["Sedan"]) or build() for all.
# Units: 1 Blender unit = 1 stud (the export writes FBX at 0.01, which Roblox reads as 1:1). Front = +Y (FBX forward,
# Roblox -Z), up = +Z, the car's left (the driver) = -X.
#
# Each car, in its own collection COL_<Key>:
#   <Key>_Body    the shell (a lofted cage of cross-sections, subdivided, wheel wells cut, given an inner wall), the
#                 interior (seats, dash, steering wheel, floor) and its trim; one mesh, one material at export: every face
#                 a flat cell of the shared palette (PALETTE), so the garage's paint is a swap of the palette image
#   <Key>_Glass   the windows, one mesh (Roblox: Glass, transparent)
#   <Key>_Wheel_FL/FR/RL/RR  one shared wheel mesh (tyre + dished rim facing -X; the right ones turned 180 degrees)
#   <Key>_LightRed / _LightBlue  police light bar lenses (Roblox: Neon, flashed by VehicleFX)
#   M_* markers   tiny cubes the Studio rig builder reads and removes: M_Front (nose), M_Seat_D (driver), M_Seat_P1..P3
# Dimensions come from real cars (references in the vault batch note) at 4.2 studs a metre lengthwise and 4.6 across
# (the current Cruiser's chunky scale), wheels x1.1.
import bpy, bmesh, math, json, os
from mathutils import Vector, Matrix

HERE = "/Users/luqpic/Documents/Roblox/CrimeLifeRoblox/Art/Cars"
SL, SW = 4.2, 4.6
PALETTE = ["Paint", "Paint2", "Trim", "Chrome", "Grille", "HeadLight", "TailLight", "Indicator",
           "Interior", "Seat", "Tyre", "Rim", "Plate", "LightRed", "LightBlue", "Accent"]
PREVIEW = {  # sRGB 0-255, the preview look (the palette images carry the real colours)
    "Paint": (40, 110, 200), "Paint2": (40, 110, 200), "Trim": (32, 33, 38), "Chrome": (205, 210, 216),
    "Grille": (18, 18, 22), "HeadLight": (250, 244, 214), "TailLight": (200, 28, 34), "Indicator": (255, 150, 32),
    "Interior": (44, 42, 42), "Seat": (78, 60, 48), "Tyre": (26, 26, 28), "Rim": (186, 190, 196), "Plate": (232, 232, 222),
    "LightRed": (255, 40, 40), "LightBlue": (40, 90, 255), "Accent": (255, 196, 40), "Glass": (120, 160, 190),
}

# ------------------------------------------------------------------------------------------------ the cars (metres)
# L W H: overall; WB wheelbase; R tyre radius; gc body bottom; hood belt deck roof: heights (front, waist, rear, roof);
# ws rf rr rw: windshield base, roof front, roof rear, rear-window base as fractions of the length from the front;
# pillars: fractions of B/C pillars; seats: 4 or 2; extras: what is added.
# Real references (m): sedan Crown Victoria / Volvo S90 (4.9-5.1 x 1.87 x 1.45, WB 2.9); hatch Golf class (4.26 x 1.79 x
# 1.45, WB 2.62); SUV Volvo XC90 / Ford Police Interceptor Utility (4.95-5.05 x 2.0 x 1.76, WB 2.98-3.03); pickup
# F-150 class (5.9 x 2.03 x 1.96, WB 3.7); coupe Jaguar F-Type / GR86 (4.26-4.47 x 1.8-1.88 x 1.31, WB 2.58-2.62);
# muscle Challenger / Mustang (4.78-5.03 x 1.91-1.93 x 1.37-1.42, WB 2.72-2.94); supercar Venom F5 (4.67 x 1.96 x 1.13);
# cargo van (5.3 x 2.0 x 2.1, WB 3.3); 16 ft box truck (7.4 x 2.4 x 3.2); SWAT Lenco BearCat (6.4 x 2.5 x 2.7, WB 3.33).
# Windows a little bigger than real (belt lower, roof a touch higher) so whoever sits inside shows.
_SEDAN = dict(L=4.9, W=1.87, WB=2.9, R=0.34, gc=0.22, hood=0.84, belt=0.88, deck=0.92, roof=1.5, tumble=0.8,
              ws=0.32, rf=0.44, rr=0.70, rw=0.81, pillars=[0.575], extras=["mirrors", "plates", "handles"])
_SUV = dict(L=4.95, W=1.98, WB=2.95, R=0.4, gc=0.34, hood=1.08, belt=1.1, deck=1.14, roof=1.82, tumble=0.86,
            crown=0.08, ws=0.28, rf=0.39, rr=0.95, rw=1.0, pillars=[0.56, 0.77],
            extras=["mirrors", "plates", "handles", "rails", "flares"])
CARS = {
    "Sedan": dict(_SEDAN),
    "Hatchback": dict(L=4.2, W=1.8, WB=2.62, R=0.33, gc=0.2, hood=0.86, belt=0.9, deck=0.98, roof=1.52, tumble=0.8,
                      ws=0.3, rf=0.43, rr=0.88, rw=1.0, pillars=[0.63], extras=["mirrors", "plates", "handles", "lip"]),
    "SUV": dict(_SUV),
    "Pickup": dict(L=5.8, W=2.02, WB=3.6, R=0.42, gc=0.4, hood=1.2, belt=1.22, deck=1.22, roof=1.96, tumble=0.84,
                   crown=0.08, ws=0.24, rf=0.33, rr=0.53, rw=0.56, pillars=[0.43], bed=(0.58, 0.985),
                   extras=["mirrors", "plates", "handles", "flares", "grillebar"]),
    "Coupe": dict(L=4.45, W=1.9, WB=2.62, R=0.35, gc=0.15, hood=0.76, belt=0.84, deck=0.9, roof=1.34, tumble=0.74,
                  ws=0.33, rf=0.47, rr=0.62, rw=0.88, pillars=[], extras=["mirrors", "plates", "lip", "ducktail"]),
    "Muscle": dict(L=5.0, W=1.95, WB=2.94, R=0.37, gc=0.17, hood=0.9, belt=0.92, deck=0.94, roof=1.4, tumble=0.76,
                   ws=0.4, rf=0.53, rr=0.7, rw=0.8, pillars=[], extras=["mirrors", "plates", "scoop", "spoiler", "stripes"]),
    "Supercar": dict(L=4.65, W=2.0, WB=2.7, R=0.36, gc=0.12, hood=0.66, belt=0.76, deck=0.86, roof=1.16, tumble=0.66,
                     crown=0.06, ws=0.22, rf=0.4, rr=0.55, rw=0.9, pillars=[], seats=2,
                     extras=["mirrors", "plates", "wing", "intakes", "lip"]),
    "Van": dict(L=5.3, W=2.0, WB=3.3, R=0.38, gc=0.3, hood=1.06, belt=1.1, deck=1.1, roof=2.15, tumble=0.9,
                crown=0.06, ws=0.11, rf=0.22, rr=0.965, rw=1.0, pillars=[0.38, 0.6, 0.8],
                extras=["mirrors", "plates", "handles"]),
    "Taxi": dict(_SEDAN, L=5.1, extras=["mirrors", "plates", "handles", "taxisign", "checker"]),
    "BoxTruck": dict(L=7.4, W=2.3, WB=4.3, R=0.46, gc=0.42, hood=1.45, belt=1.5, deck=1.5, roof=2.5, tumble=0.86,
                     crown=0.05, ws=0.05, rf=0.12, rr=0.27, rw=0.29, pillars=[], axles=(0.15, 0.76), seats=3,
                     box=(0.3, 1.0, 3.25), extras=["mirrors", "plates", "flares", "grillebar"]),
    "PoliceCruiser": dict(_SEDAN, police=True, extras=["mirrors", "plates", "handles", "lightbar", "pushbar", "spot"]),
    "PoliceSUV": dict(_SUV, L=5.05, police=True,
                      extras=["mirrors", "plates", "handles", "lightbar", "pushbar", "flares"]),
    "SWAT": dict(L=6.4, W=2.45, WB=3.33, R=0.5, gc=0.46, hood=1.5, belt=1.9, deck=1.9, roof=2.75, tumble=0.9,
                 crown=0.04, ws=0.22, rf=0.3, rr=0.97, rw=1.0, pillars=[0.47, 0.72], subsurf=1, crisp=1.0, police=True,
                 extras=["mirrors", "plates", "bullbar", "hatch", "steps", "lightbar", "flares"]),
}


def mat(name):
    m = bpy.data.materials.get("CL_" + name)
    if not m:
        m = bpy.data.materials.new("CL_" + name)
        c = PREVIEW[name]
        lin = [((v / 255) ** 2.2) for v in c]
        m.diffuse_color = (*lin, 1.0)
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Base Color"].default_value = (*lin, 1.0)
            bsdf.inputs["Roughness"].default_value = 0.35 if name in ("Paint", "Paint2", "Chrome", "Rim") else 0.7
            if name in ("Chrome", "Rim"):
                bsdf.inputs["Metallic"].default_value = 0.9
    return m


def slots(ob, names):
    """Set the material slots, keeping each face's index (materials.clear() resets them all to 0)."""
    keep = [p.material_index for p in ob.data.polygons]
    ob.data.materials.clear()
    for n in names:
        ob.data.materials.append(mat(n))
    for p, i in zip(ob.data.polygons, keep):
        p.material_index = i


def collection(key):
    name = "COL_" + key
    col = bpy.data.collections.get(name)
    if not col:
        col = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(col)
    for o in list(col.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    return col


def new_object(name, bm, col):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    col.objects.link(ob)
    return ob


def apply_modifiers(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    old = ob.data
    ob.modifiers.clear()
    ob.data = me
    if old.users == 0:
        bpy.data.meshes.remove(old)


# ------------------------------------------------------------------------------------------------ the shell
def lerp2(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def loop_points(st):
    hw, zb, zs, zr, c = st["hw"], st["zb"], st["zs"], st["zr"], st["c"]
    p1 = (hw * 0.88, zb)
    p2 = (hw, zb + 0.4 * (zs - zb))
    p3 = (hw * 0.985, zs)
    d4, d5, d6 = (hw * 0.9, zs + 0.08), (hw * 0.58, zs + 0.2), (0.0, zs + 0.26)
    k4, k5, k6 = (hw * 0.92, zs + 0.12), (hw * st["tumble"], zr), (0.0, zr + st["crown"])
    p4, p5, p6 = lerp2(d4, k4, c), lerp2(d5, k5, c), lerp2(d6, k6, c)
    right = [p1, p2, p3, p4, p5]
    return [(0.0, zb)] + right + [p6] + [(-x, z) for (x, z) in reversed(right)]


def stations(spec):
    L, hw = spec["L"], spec["W"] / 2
    fs = {0.0, 0.035, 0.13, spec["ws"], spec["rf"], spec["rr"], spec["rw"], 0.87, 0.965, 1.0}
    for p in spec.get("pillars", []):
        fs |= {p - 0.012, p + 0.012}
    fs = sorted(f for f in fs if 0 <= f <= 1)
    out = []
    for f in fs:
        ws, rf, rr, rw = spec["ws"], spec["rf"], spec["rr"], spec["rw"]
        if f <= ws:
            zs = spec["hood"] + (spec["belt"] - spec["hood"]) * (f / ws)
        elif f <= rw:
            zs = spec["belt"]
        else:
            zs = spec["belt"] + (spec["deck"] - spec["belt"]) * ((f - rw) / max(1e-6, 1 - rw))
        if f < ws or f > rw:
            c = 0.0
        elif f <= rf:
            c = (f - ws) / max(1e-6, rf - ws)
        elif f <= rr:
            c = 1.0
        else:
            c = 1.0 - (f - rr) / max(1e-6, rw - rr)
        st = dict(f=f, y=L / 2 - f * L, hw=hw, zb=spec["gc"], zs=zs, zr=spec["roof"], c=round(c, 4),
                  tumble=spec.get("tumble", 0.76), crown=spec["crown"])
        if f in (0.0, 1.0):  # the tips: drawn in, to round the ends
            st["hw"] = hw * 0.84
            st["zb"] = spec["gc"] + 0.12
            st["zs"] = zs - 0.1
            st["zr"] = spec["roof"] - 0.08
        st["pillar"] = any(abs(f - (p - 0.012)) < 1e-6 for p in spec.get("pillars", []))
        out.append(st)
    return out


def face_material(A, B, k, spec):
    top, side = k in (5, 6), k in (4, 7)
    if k in (0, 11):
        return "Trim"
    if A["f"] == 0.0 and k in (2, 9):
        return "HeadLight"
    if B["f"] == 1.0 and k in (2, 9):
        return "TailLight"
    if k in (1, 10) and (A["f"] < 0.05 or B["f"] > 0.95):
        return "Trim"
    if A["c"] < 0.5 and B["c"] > 0.5 and A["f"] >= spec["ws"] - 1e-6:  # windshield
        return "Glass" if top else ("Paint" if side else "Paint")
    if A["c"] > 0.5 and B["c"] < 0.5 and B["f"] <= spec["rw"] + 1e-6:  # rear window
        return "Glass" if top else "Paint"
    if A["c"] > 0.5 and B["c"] > 0.5:
        if top:
            return "Glass" if B["f"] == 1.0 else "Paint"
        if side:
            return "Paint" if (A["pillar"] or B["f"] == 1.0 or A["f"] == 0.0) else "Glass"
    if k in (2, 9) and A["f"] >= spec["ws"] - 1e-6 and B["f"] <= spec["rw"] + 1e-6:
        return "Paint2"
    return "Paint"


SHELL_SLOTS = ["Paint", "Paint2", "Trim", "Grille", "HeadLight", "TailLight", "Glass"]


def build_shell(key, spec, col):
    sts = stations(spec)
    bm = bmesh.new()
    rings = []
    for st in sts:
        ring = [bm.verts.new((x, st["y"], z)) for (x, z) in loop_points(st)]
        rings.append(ring)
    n = len(rings[0])
    for i in range(len(rings) - 1):
        A, B = sts[i], sts[i + 1]
        for k in range(n):
            a0, a1 = rings[i][k], rings[i][(k + 1) % n]
            b0, b1 = rings[i + 1][k], rings[i + 1][(k + 1) % n]
            f = bm.faces.new((a0, a1, b1, b0))
            f.material_index = SHELL_SLOTS.index(face_material(A, B, k, spec))
    front = bm.faces.new(list(reversed(rings[0])))
    front.material_index = SHELL_SLOTS.index("Grille")
    rear = bm.faces.new(rings[-1])
    rear.material_index = SHELL_SLOTS.index("Paint")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # creases keep the car's lines through the subdivision: the shoulder, the sill, the roof edge, the lower edge
    # (lengthwise), every window's outline, the ends' outlines
    crease = bm.edges.layers.float.get("crease_edge") or bm.edges.layers.float.new("crease_edge")
    along = {3: 0.75, 9: 0.75, 4: 0.9, 8: 0.9, 5: 0.8, 7: 0.8, 1: 0.6, 11: 0.6, 2: 0.35, 10: 0.35}
    for i in range(len(rings) - 1):
        for k, c in along.items():
            e = bm.edges.get((rings[i][k], rings[i + 1][k]))
            if e:
                e[crease] = c * spec.get("crisp", 1.0)
    glass_i = SHELL_SLOTS.index("Glass")
    for e in bm.edges:
        mats = {f.material_index for f in e.link_faces}
        if len(e.link_faces) == 2 and len(mats) == 2 and glass_i in mats:
            e[crease] = 1.0
        elif len(e.link_faces) == 2 and len(mats) == 2:
            e[crease] = max(e[crease], 0.5)
    for ring in (rings[0], rings[-1]):
        for k in range(n):
            e = bm.edges.get((ring[k], ring[(k + 1) % n]))
            if e:
                e[crease] = max(e[crease], 0.55 * spec.get("crisp", 1.0))
    ob = new_object(key + "_Body", bm, col)
    slots(ob, SHELL_SLOTS)
    sub = ob.modifiers.new("Subsurf", "SUBSURF")
    sub.levels = sub.render_levels = spec.get("subsurf", 2)
    apply_modifiers(ob)
    return ob, sts


def cut_wells(ob, spec, wheels, col):
    """Wheel wells: a short cylinder per wheel from outside the body to just inside the tyre (closed pockets)."""
    for name, (x, y, z) in wheels.items():
        bm = bmesh.new()
        r = spec["R"] + 0.32
        depth = spec["W"] / 2 - abs(x) + spec["tyre_w"] / 2 + 0.5 + 1.5
        bmesh.ops.create_cone(bm, cap_ends=True, segments=32, radius1=r, radius2=r, depth=depth)
        bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "Y"))
        inner = abs(x) - spec["tyre_w"] / 2 - 0.35
        cx = math.copysign(inner + depth / 2, x)
        bmesh.ops.translate(bm, verts=bm.verts, vec=(cx, y, z))
        cutter = new_object("Cut_" + name, bm, col)
        slots(cutter, ["Trim"])
        m = ob.modifiers.new("Well_" + name, "BOOLEAN")
        m.operation = "DIFFERENCE"
        m.object = cutter
        m.solver = "EXACT"
        m.material_mode = "TRANSFER"
        cutter.hide_set(True)
        cutter.hide_render = True
    apply_modifiers(ob)
    for o in list(col.objects):
        if o.name.startswith("Cut_"):
            bpy.data.objects.remove(o, do_unlink=True)


def split_glass(ob, key, col):
    me = ob.data
    gi = [i for i, m in enumerate(me.materials) if m and m.name == "CL_Glass"]
    bm = bmesh.new()
    bm.from_mesh(me)
    glass_faces = [f for f in bm.faces if f.material_index in gi]
    gbm = bmesh.new()
    vmap = {}
    for f in glass_faces:
        vs = []
        for v in f.verts:
            if v.index not in vmap:
                vmap[v.index] = gbm.verts.new(v.co)
            vs.append(vmap[v.index])
        gbm.faces.new(vs)
    bmesh.ops.delete(bm, geom=glass_faces, context="FACES_ONLY")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(me)
    bm.free()
    glass = new_object(key + "_Glass", gbm, col)
    slots(glass, ["Glass"])
    for p in glass.data.polygons:
        p.use_smooth = True
    return glass


def thicken(ob):
    """An inner wall (dark interior) so the cabin reads from outside through the glass: Solidify inward, the new
    shell and rims on the Interior slots (slot index + offset)."""
    base = [m.name[3:] for m in ob.data.materials]
    slots(ob, base + ["Interior"] * len(base))
    s = ob.modifiers.new("Wall", "SOLIDIFY")
    s.thickness = 0.14
    s.offset = -1
    s.use_rim = True
    s.material_offset = len(base)
    s.material_offset_rim = len(base)
    apply_modifiers(ob)


# ------------------------------------------------------------------------------------------------ parts
def box(bm, centre, size, bevel=0.0):
    """A box; returns its verts (after a bevel, the bevelled cube's own verts)."""
    before = set(bm.verts)
    r = bmesh.ops.create_cube(bm, size=1.0)
    vs = r["verts"]
    bmesh.ops.scale(bm, verts=vs, vec=size)
    bmesh.ops.translate(bm, verts=vs, vec=centre)
    if bevel > 0:
        es = list({e for v in vs for e in v.link_edges})
        bmesh.ops.bevel(bm, geom=es, offset=bevel, segments=2, profile=0.5, affect="EDGES")
        vs = [v for v in bm.verts if v not in before]
    return vs


def add_part(parts, name, builder):
    bm = bmesh.new()
    builder(bm)
    parts.append((name, bm))


def interior(key, spec, sts, seats, col):
    """Seats, dash, steering wheel, floor: one object per palette cell, joined into the body later."""
    objs = []
    hw = spec["W"] / 2
    floor_z = seats["D"][2] - 0.65
    cab_front = spec["L"] / 2 - spec["ws"] * spec["L"]
    cab_rear = spec["L"] / 2 - spec["rw"] * spec["L"]
    bm = bmesh.new()  # floor
    box(bm, (0, (cab_front + cab_rear) / 2, floor_z), (hw * 1.7, abs(cab_front - cab_rear) + 0.6, 0.12))
    o = new_object(key + "_IntFloor", bm, col); slots(o, ["Interior"]); objs.append(o)
    bm = bmesh.new()  # dash, under the windshield
    box(bm, (0, cab_front - 0.55, spec["belt"] - 0.25), (hw * 1.75, 1.1, 0.55), bevel=0.12)
    o = new_object(key + "_IntDash", bm, col); slots(o, ["Trim"]); objs.append(o)
    bm = bmesh.new()  # seats: cushion + back
    for (sx, sy, sz) in seats.values():
        box(bm, (sx, sy, sz - 0.05), (1.55, 1.5, 0.45), bevel=0.14)
        box(bm, (sx, sy - 0.72, sz + 1.05), (1.5, 0.38, 2.0), bevel=0.14)
        box(bm, (sx, sy - 0.75, sz + 2.2), (0.9, 0.34, 0.5), bevel=0.12)  # headrest
    o = new_object(key + "_IntSeats", bm, col); slots(o, ["Seat"]); objs.append(o)
    dx, dy, dz = seats["D"]
    bpy.ops.mesh.primitive_torus_add(  # steering wheel, tilted toward the drivermajor_radius=0.6, minor_radius=0.09, major_segments=20, minor_segments=6,
                                      location=(dx, cab_front - 1.25, dz + 1.25), rotation=(math.radians(70), 0, 0))
    o2 = bpy.context.active_object
    for c in o2.users_collection:
        c.objects.unlink(o2)
    col.objects.link(o2)
    o2.name = key + "_IntWheel"
    slots(o2, ["Trim"])
    objs.append(o2)
    return objs


def yf(spec, f):
    return spec["L"] / 2 - f * spec["L"]


def torus_arch(bm, major, minor):
    """Half a torus over a wheel well (a fender flare): a small circle spun 180 degrees about X, top half."""
    r = bmesh.ops.create_circle(bm, cap_ends=False, segments=8, radius=minor)
    prof = r["verts"]
    bmesh.ops.rotate(bm, verts=prof, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "Y"))
    bmesh.ops.translate(bm, verts=prof, vec=(0, major, 0))
    edges = list({e for v in prof for e in v.link_edges})
    bmesh.ops.spin(bm, geom=prof + edges, cent=(0, 0, 0), axis=(1, 0, 0), angle=math.pi, steps=12)


def exterior_parts(key, spec, col):
    objs = []
    L, hw = spec["L"], spec["W"] / 2
    ex = spec.get("extras", [])
    roof_top = spec["roof"] + spec["crown"]
    y_ws, y_rf, y_rr, y_rw = yf(spec, spec["ws"]), yf(spec, spec["rf"]), yf(spec, spec["rr"]), yf(spec, spec["rw"])

    def part(name, cell, build_fn):
        bm = bmesh.new()
        build_fn(bm)
        if bm.verts:
            o = new_object(f"{key}_{name}", bm, col)
            slots(o, [cell])
            objs.append(o)
        else:
            bm.free()

    if "handles" in ex:
        def fn(bm):
            if spec.get("pillars"):
                doors = [yf(spec, spec["pillars"][0]) + 0.9, yf(spec, spec["pillars"][0]) - 2.6]
            else:
                doors = [(y_rf + y_rr) / 2 - 1.0]
            for y in doors:
                for sx in (-1, 1):
                    box(bm, (sx * (hw + 0.03), y, spec["belt"] - 0.45), (0.12, 0.7, 0.18), bevel=0.04)
        part("Handles", "Chrome", fn)
    if "rails" in ex:
        part("Rails", "Trim", lambda bm: [box(bm, (sx * hw * 0.62, (y_rf + y_rr) / 2, roof_top - 0.1),
                                               (0.22, abs(y_rf - y_rr) * 0.9, 0.22), bevel=0.06) for sx in (-1, 1)])
    if "flares" in ex:
        for n, (x, y, z) in spec["_wheels"].items():
            bm = bmesh.new()
            torus_arch(bm, spec["R"] + 0.4, 0.2)
            bmesh.ops.translate(bm, verts=bm.verts, vec=(math.copysign(hw - 0.08, x), y, z))
            o = new_object(f"{key}_Flare{n}", bm, col)
            slots(o, ["Trim"])
            objs.append(o)
    if "lip" in ex:
        part("Lip", "Trim", lambda bm: box(bm, (0, L / 2 - 0.35, spec["gc"] + 0.06), (spec["W"] * 0.86, 0.8, 0.14), bevel=0.05))
    if "grillebar" in ex:
        part("GrilleBars", "Chrome", lambda bm: [box(bm, (0, L / 2 + 0.04, spec["hood"] - 0.5 - i * 0.45),
                                                      (hw * 1.05, 0.12, 0.16), bevel=0.04) for i in range(3)])
    if "ducktail" in ex:
        part("Ducktail", "Paint", lambda bm: box(bm, (0, -L / 2 + 0.55, spec["deck"] + 0.32), (spec["W"] * 0.7, 0.55, 0.22), bevel=0.08))
    if "scoop" in ex:
        z = spec["hood"] + (spec["belt"] - spec["hood"]) * 0.5 + 0.28
        part("Scoop", "Trim", lambda bm: box(bm, (0, (y_ws + L / 2) / 2 - 0.4, z), (1.8, 2.6, 0.5), bevel=0.15))
    if "spoiler" in ex:
        def fn(bm):
            box(bm, (0, -L / 2 + 0.5, spec["deck"] + 0.75), (spec["W"] * 0.82, 0.55, 0.14), bevel=0.05)
            for sx in (-1, 1):
                box(bm, (sx * hw * 0.62, -L / 2 + 0.55, spec["deck"] + 0.45), (0.18, 0.3, 0.5))
        part("Spoiler", "Paint", fn)
    if "wing" in ex:
        def fn(bm):
            box(bm, (0, -L / 2 + 0.9, spec["deck"] + 1.35), (spec["W"] * 0.94, 1.1, 0.16), bevel=0.06)
            for sx in (-1, 1):
                box(bm, (sx * hw * 0.55, -L / 2 + 1.0, spec["deck"] + 0.8), (0.16, 0.5, 1.1))
                box(bm, (sx * hw * 0.94, -L / 2 + 0.9, spec["deck"] + 1.45), (0.1, 1.2, 0.5))
        part("Wing", "Trim", fn)
    if "intakes" in ex:
        part("Intakes", "Grille", lambda bm: [box(bm, (sx * (hw + 0.02), y_rr - 1.2, spec["belt"] - 0.85),
                                                   (0.14, 2.2, 1.0), bevel=0.08) for sx in (-1, 1)])
    if "taxisign" in ex:
        def fn(bm):
            box(bm, (0, (y_rf + y_rr) / 2, roof_top + 0.5), (2.6, 0.9, 0.75), bevel=0.12)
        part("TaxiSign", "Accent", fn)
        part("TaxiSignBase", "Trim", lambda bm: box(bm, (0, (y_rf + y_rr) / 2, roof_top + 0.08), (2.2, 0.7, 0.2)))
    if "checker" in ex:
        part("Checker", "Trim", lambda bm: [box(bm, (sx * (hw + 0.005), (y_ws + y_rw) / 2, spec["belt"] - 1.0),
                                                 (0.06, abs(y_ws - y_rw) * 0.95, 0.32)) for sx in (-1, 1)])
    if "lightbar" in ex:
        y = y_rf - abs(y_rf - y_rr) * 0.22
        bw = spec["W"] * 0.56
        part("LightBarBase", "Trim", lambda bm: box(bm, (0, y, roof_top + 0.12), (bw, 0.95, 0.24), bevel=0.06))
        for cell, sx in (("LightRed", -1), ("LightBlue", 1)):
            bm = bmesh.new()
            box(bm, (sx * bw * 0.26, y, roof_top + 0.42), (bw * 0.46, 0.8, 0.38), bevel=0.1)
            o = new_object(f"{key}_{cell}", bm, col)
            slots(o, [cell])  # (kept separate: Neon in Roblox, flashed by VehicleFX)
    if "pushbar" in ex:
        def fn(bm):
            y = L / 2 + 0.45
            for sx in (-1, 1):
                box(bm, (sx * hw * 0.42, y, spec["gc"] + 1.5), (0.22, 0.22, 2.4), bevel=0.05)
            box(bm, (0, y, spec["gc"] + 0.9), (hw * 1.05, 0.22, 0.22), bevel=0.05)
            box(bm, (0, y, spec["gc"] + 2.4), (hw * 1.05, 0.22, 0.22), bevel=0.05)
            for sx in (-1, 1):
                box(bm, (sx * hw * 0.42, L / 2 + 0.05, spec["gc"] + 1.0), (0.18, 0.8, 0.18))
        part("PushBar", "Trim", fn)
    if "spot" in ex:
        part("Spotlight", "Chrome", lambda bm: box(bm, (-(hw - 0.1), y_ws - 0.35, spec["belt"] + 0.55), (0.32, 0.5, 0.32), bevel=0.1))
    if "bullbar" in ex:
        def fn(bm):
            y = L / 2 + 0.55
            for sx in (-1, 0, 1):
                box(bm, (sx * hw * 0.55, y, spec["gc"] + 1.8), (0.32, 0.32, 3.2), bevel=0.06)
            for z in (0.9, 2.2, 3.3):
                box(bm, (0, y, spec["gc"] + z), (hw * 1.5, 0.32, 0.32), bevel=0.06)
        part("BullBar", "Trim", fn)
    if "hatch" in ex:
        part("Hatch", "Trim", lambda bm: box(bm, (0, (y_rf + y_rr) / 2 + 2.0, roof_top + 0.25), (2.4, 2.4, 0.5), bevel=0.15))
    if "steps" in ex:
        part("Steps", "Trim", lambda bm: [box(bm, (sx * (hw + 0.2), (y_rf + y_rr) / 2, spec["gc"] + 0.15),
                                               (0.6, abs(y_rf - y_rr) * 0.6, 0.18)) for sx in (-1, 1)])
    if "mirrors" in ex:
        y = L / 2 - spec["ws"] * L - 0.35
        bm = bmesh.new()
        for s in (-1, 1):
            box(bm, (s * (hw + 0.28), y, spec["belt"] + 0.35), (0.5, 0.3, 0.38), bevel=0.08)
        o = new_object(key + "_Mirrors", bm, col); slots(o, ["Paint"]); objs.append(o)
    if "plates" in spec.get("extras", []):
        bm = bmesh.new()
        box(bm, (0, L / 2 + 0.02, spec["gc"] + 0.9), (1.6, 0.08, 0.5))
        box(bm, (0, -L / 2 - 0.02, spec["gc"] + 1.0), (1.6, 0.08, 0.5))
        o = new_object(key + "_Plates", bm, col); slots(o, ["Plate"]); objs.append(o)
    return objs


def wheel_object(key, spec, col):
    R, w = spec["R"], spec["tyre_w"]
    ri = R * 0.64
    b = min(0.22, w * 0.25)
    bm = bmesh.new()
    prof = [(-w / 2, ri), (-w / 2, R - b), (-w / 2 + b * 0.35, R - b * 0.3), (-w / 2 + b, R),
            (w / 2 - b, R), (w / 2 - b * 0.35, R - b * 0.3), (w / 2, R - b), (w / 2, ri)]
    vs = [bm.verts.new((x, 0.0, r)) for (x, r) in prof]
    es = [bm.edges.new((vs[i], vs[i + 1])) for i in range(len(vs) - 1)]
    bmesh.ops.spin(bm, geom=vs + es, cent=(0, 0, 0), axis=(1, 0, 0), angle=math.tau, steps=28, use_merge=True)
    for f in bm.faces:
        f.material_index = 0  # Tyre
    # the rim: a cylinder in the tyre's hole, its outer (-X) face dished in, a hub
    r = bmesh.ops.create_cone(bm, cap_ends=True, segments=28, radius1=ri + 0.01, radius2=ri + 0.01, depth=w * 0.86)
    rv = r["verts"]
    bmesh.ops.rotate(bm, verts=rv, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "Y"))
    rim_faces = list({f for v in rv for f in v.link_faces})
    for f in rim_faces:
        f.material_index = 1  # Rim
    outer = min((f for f in rim_faces if len(f.verts) > 4), key=lambda f: f.calc_center_median().x)
    lip = bmesh.ops.inset_region(bm, faces=[outer], thickness=ri * 0.14, depth=0.0)
    bmesh.ops.translate(bm, verts=list(outer.verts), vec=(0.16, 0, 0))  # dish
    hub = bmesh.ops.inset_region(bm, faces=[outer], thickness=ri * 0.58, depth=0.0)
    bmesh.ops.translate(bm, verts=list(outer.verts), vec=(-0.1, 0, 0))
    outer.material_index = 2  # Chrome hub
    # five spokes across the dish
    for i in range(5):
        a = i * math.tau / 5
        sv = box(bm, (-w * 0.43 + 0.12, 0, ri * 0.55), (0.1, ri * 0.22, ri * 0.75), bevel=0.0)
        bmesh.ops.rotate(bm, verts=sv, cent=(0, 0, 0), matrix=Matrix.Rotation(a, 3, "X"))
        for f in {f for v in sv for f in v.link_faces}:
            f.material_index = 1
    obj = new_object(key + "_Wheel_FL", bm, col)
    slots(obj, ["Tyre", "Rim", "Chrome"])
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


def marker(name, at, col):
    bm = bmesh.new()
    box(bm, at, (0.2, 0.2, 0.2))
    o = new_object(name, bm, col)
    slots(o, ["Accent"])
    return o


def join(objs, into):
    for o in objs:
        o.select_set(False)
    with bpy.context.temp_override(active_object=into, selected_editable_objects=[into] + objs, object=into):
        bpy.ops.object.join()


# ------------------------------------------------------------------------------------------------ one car
def to_studs(spec):
    s = dict(spec)
    for k in ("L", "WB"):
        s[k] = spec[k] * SL
    s["W"] = spec["W"] * SW
    for k in ("gc", "hood", "belt", "deck", "roof"):
        s[k] = spec[k] * SL
    s["crown"] = spec.get("crown", 0.12) * SL
    s["R"] = spec["R"] * SL * 1.1
    s["tyre_w"] = spec.get("tyre_w", 0.24) * SW
    s["track"] = s["W"] / 2 - s["tyre_w"] / 2 - 0.05
    return s


def build_car(key, raw, x_offset=0.0):
    spec = to_studs(raw)
    col = collection(key)
    R, tw = spec["R"], spec["tyre_w"]
    ax = spec["track"]
    if raw.get("axles"):
        fy_, ry_ = yf(spec, raw["axles"][0]), yf(spec, raw["axles"][1])
    else:
        fy_, ry_ = spec["WB"] / 2, -spec["WB"] / 2
    wheels = {"FL": (-ax, fy_, R), "FR": (ax, fy_, R), "RL": (-ax, ry_, R), "RR": (ax, ry_, R)}
    spec["_wheels"] = wheels
    if raw.get("box"):  # a cab-only loft, moved to the front; the box built after
        cut = raw["box"][0] - 0.01
        cab = dict(spec)
        cab["L"] = spec["L"] * cut
        for k in ("ws", "rf", "rr", "rw"):
            cab[k] = min(1.0, spec[k] / cut)
        cab["pillars"] = [p / cut for p in spec.get("pillars", [])]
        body, sts = build_shell(key, cab, col)
        body.data.transform(Matrix.Translation((0, spec["L"] / 2 - cab["L"] / 2, 0)))
    else:
        body, sts = build_shell(key, spec, col)
    if raw.get("bed"):
        bm = bmesh.new()
        y0, y1 = yf(spec, raw["bed"][0]), yf(spec, raw["bed"][1])
        box(bm, (0, (y0 + y1) / 2, spec["deck"] + 1.0), (spec["W"] - 0.7, abs(y0 - y1), (spec["deck"] - spec["gc"]) * 0.75 + 2.0))
        cutter = new_object("Cut_Bed", bm, col)
        slots(cutter, ["Trim"])
        m = body.modifiers.new("Bed", "BOOLEAN")
        m.operation, m.object, m.solver, m.material_mode = "DIFFERENCE", cutter, "EXACT", "TRANSFER"
        apply_modifiers(body)
        bpy.data.objects.remove(cutter, do_unlink=True)
    cut_wells(body, spec, wheels, col)
    glass = split_glass(body, key, col)
    thicken(body)
    # seats: front pair just behind the windshield base, rear pair ahead of the rear window
    # whoever sits shows through the windows: a seated R15's head top is about 3.1 studs over the cushion, so on a tall
    # cab the seats rise until it is about 1.2 over the waist line (measured in Studio, 2026-12-10)
    low = spec["gc"] + 0.9
    raise_by = (spec["belt"] - 2.0) - low
    seat_z = low + (raise_by if raise_by > 0.1 else 0.0)
    sx = spec["W"] * 0.2
    fy = spec["L"] / 2 - spec["ws"] * spec["L"] - 2.0
    ry = fy - 3.3
    seats = {"D": (-sx, fy, seat_z), "P1": (sx, fy, seat_z)}
    if raw.get("seats", 4) == 3:
        seats = {"D": (-sx * 1.15, fy, seat_z), "P1": (sx * 1.15, fy, seat_z), "P2": (0.0, fy - 0.2, seat_z)}
    if raw.get("seats", 4) >= 4:
        seats["P2"] = (-sx, ry, seat_z)
        seats["P3"] = (sx, ry, seat_z)
    parts = interior(key, spec, sts, seats, col) + exterior_parts(key, spec, col)
    if raw.get("box"):  # the box truck's cargo box, on rails behind the cab
        y0, y1 = yf(spec, raw["box"][0]), yf(spec, raw["box"][1])
        top = raw["box"][2] * SL
        bot = spec["gc"] + 1.2
        bm = bmesh.new()
        box(bm, (0, (y0 + y1) / 2, (top + bot) / 2), (spec["W"] + 0.3, abs(y0 - y1), top - bot), bevel=0.25)
        o = new_object(key + "_CargoBox", bm, col); slots(o, ["Paint2"]); parts.append(o)
        bm = bmesh.new()
        for sx in (-1, 1):
            box(bm, (sx * spec["W"] * 0.28, (spec["L"] / 2 + y1) / 2, spec["gc"] + 0.9), (0.4, spec["L"] * 0.8, 0.6))
        box(bm, (0, y1 + 0.2, spec["gc"] + 0.5), (spec["W"] * 0.95, 0.4, 0.5))
        o = new_object(key + "_Frame", bm, col); slots(o, ["Trim"]); parts.append(o)
    join(parts, body)
    for p in body.data.polygons:
        p.use_smooth = True
    wheel = wheel_object(key, spec, col)
    wobjs = {"FL": wheel}
    for n in ("FR", "RL", "RR"):
        w = bpy.data.objects.new(f"{key}_Wheel_{n}", wheel.data)
        col.objects.link(w)
        wobjs[n] = w
    for n, (x, y, z) in wheels.items():
        wobjs[n].location = (x, y, z)
        wobjs[n].rotation_euler = (0, 0, math.pi if x > 0 else 0)
    marker("M_Front_" + key, (0, spec["L"] / 2 - 0.2, spec["hood"]), col)
    for n, (x, y, z) in seats.items():
        marker(f"M_Seat_{n}_" + key, (x, y, z + 0.25), col)
    for o in col.objects:
        o.location.x += x_offset
    sidecar = dict(key=key, L=spec["L"], W=spec["W"], H=spec["roof"], R=R, tyre_w=tw, track=ax, WB=spec["WB"],
                   wheels=wheels, seats=seats)
    return sidecar


def build(keys=None, spacing=16.0):
    keys = keys or list(CARS)
    out = {}
    for i, key in enumerate(keys):
        out[key] = build_car(key, CARS[key], x_offset=i * spacing)
    return out


# ------------------------------------------------------------------------------------------------ export
def _palette_uvs(ob):
    """Every face to the centre of its palette cell (flat colour), then one material."""
    me = ob.data
    # (CL_Paint from this file's builds, Paint / Paint.001 from a Sculta GLB)
    names = [(m.name[3:] if m.name.startswith("CL_") else m.name).split(".")[0] if m else "Paint" for m in me.materials]
    uv = me.uv_layers.get("UVMap") or me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        cell = PALETTE.index(names[p.material_index]) if names[p.material_index] in PALETTE else PALETTE.index("Interior")
        u, v = ((cell % 4) + 0.5) / 4, 1 - ((cell // 4) + 0.5) / 4
        for li in p.loop_indices:
            uv.data[li].uv = (u, v)
    for p in me.polygons:
        p.material_index = 0
    me.materials.clear()
    me.materials.append(bpy.data.materials.get("CL_Export") or bpy.data.materials.new("CL_Export"))


def _sharp(ob, angle=38):
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    for e in bm.edges:
        if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(angle):
            e.smooth = False
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(ob.data)
    bm.free()


def export(key, out_dir=os.path.join(HERE, "Export")):
    """COL_<key> -> Export/<key>.fbx: Body, Glass, Wheel_FL/FR/RL/RR (one mesh), LightRed/LightBlue, M_* markers."""
    os.makedirs(out_dir, exist_ok=True)
    col = bpy.data.collections["COL_" + key]
    stage = bpy.data.collections.get("EXPORT") or bpy.data.collections.new("EXPORT")
    if stage.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(stage)
    for o in list(stage.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    made = []

    def copy(src, name, palette):
        me = src.data.copy()
        me.name = name
        o = bpy.data.objects.new(name, me)
        o.matrix_world = src.matrix_world.copy()
        stage.objects.link(o)
        if palette:
            _sharp(o)
            _palette_uvs(o)
        made.append(o)
        return o

    copy(bpy.data.objects[key + "_Body"], "Body", True)
    copy(bpy.data.objects[key + "_Glass"], "Glass", False)
    # one wheel prototype at the origin, rim facing -X (the left side); the rig builder places four (right ones
    # turned 180 degrees about the vertical, Motor6D attribute Offset): one mesh upload for the four
    w = copy(bpy.data.objects[f"{key}_Wheel_FL"], "Wheel", True)
    w.matrix_world = Matrix.Identity(4)
    for cell in ("LightRed", "LightBlue"):
        src = bpy.data.objects.get(f"{key}_{cell}")
        if src:
            copy(src, cell, False)
    for o in col.objects:
        if o.name.startswith("M_"):
            copy(o, o.name.rsplit("_", 1)[0], False)
    # centred on the collection's own x (the lineup spreads the cars along X)
    dx = -bpy.data.objects[key + "_Body"].matrix_world.translation.x
    for o in made:
        if o.name != "Wheel":
            o.location.x += dx
    for o in bpy.context.scene.objects:
        o.select_set(False)
    for o in made:
        o.select_set(True)
    path = os.path.join(out_dir, key + ".fbx")
    with bpy.context.temp_override(selected_objects=made, active_object=made[0]):
        bpy.ops.export_scene.fbx(filepath=path, use_selection=True, global_scale=0.01, apply_unit_scale=True,
                                 apply_scale_options="FBX_SCALE_ALL", object_types={"MESH"}, mesh_smooth_type="FACE",
                                 use_mesh_modifiers=True, add_leaf_bones=False, axis_forward="-Z", axis_up="Y",
                                 bake_space_transform=False, path_mode="AUTO", embed_textures=False)
    tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in made if o.name in ("Body", "Glass", "Wheel")}
    for o in made:
        bpy.data.objects.remove(o, do_unlink=True)
    return path, tris


# ------------------------------------------------------------------------------------------------ the rim pack
# Eight wheel styles, built at RIM_R / RIM_W and scaled to each car's wheel in Roblox (CarLook.setRims). Every car's
# stock wheel is one of them (STOCK); the garage's RIMS tab offers all eight. Rim faces -X here (Roblox: +X).
RIM_R, RIM_W = 1.5, 1.1
RIM_STYLES = {
    #            spokes  width  cell      dish  twist  extra
    "Classic": dict(n=5, sw=0.22, cell="Rim", dish=0.16),
    "Sport": dict(n=10, sw=0.09, cell="Rim", dish=0.06),
    "Deep": dict(n=6, sw=0.16, cell="Chrome", dish=0.34, lip="Chrome"),
    "Steel": dict(n=0, cell="Trim", dish=0.12, holes=6),
    "Turbine": dict(n=14, sw=0.12, cell="Rim", dish=0.1, twist=35),
    "Mesh": dict(n=10, sw=0.06, cell="Chrome", dish=0.12, cross=True),
    "Offroad": dict(n=8, sw=0.18, cell="Trim", dish=0.2, tread=True, bolts=True),
    "Gold": dict(n=3, sw=0.34, cell="Accent", dish=0.18),
}
STOCK = {"Sedan": "Classic", "Hatchback": "Sport", "SUV": "Deep", "Pickup": "Offroad", "Coupe": "Sport",
         "Muscle": "Deep", "Supercar": "Turbine", "Van": "Steel", "Taxi": "Steel", "BoxTruck": "Steel",
         "PoliceCruiser": "Steel", "PoliceSUV": "Steel", "SWAT": "Offroad"}
RIM_CELLS = ["Tyre", "Rim", "Chrome", "Trim", "Grille", "Accent"]


def rim_wheel(name, style, col, R=RIM_R, w=RIM_W):
    st = RIM_STYLES[style]
    ri = R * 0.64
    b = min(0.22, w * 0.25)
    cell = lambda c: RIM_CELLS.index(c)
    bm = bmesh.new()
    prof = [(-w / 2, ri), (-w / 2, R - b), (-w / 2 + b * 0.35, R - b * 0.3), (-w / 2 + b, R),
            (w / 2 - b, R), (w / 2 - b * 0.35, R - b * 0.3), (w / 2, R - b), (w / 2, ri)]
    vs = [bm.verts.new((x, 0.0, r)) for (x, r) in prof]
    es = [bm.edges.new((vs[i], vs[i + 1])) for i in range(len(vs) - 1)]
    bmesh.ops.spin(bm, geom=vs + es, cent=(0, 0, 0), axis=(1, 0, 0), angle=math.tau, steps=28, use_merge=True)
    for f in bm.faces:
        f.material_index = cell("Tyre")
    if st.get("tread"):  # chunky blocks around the tread
        for i in range(18):
            tv = box(bm, (0, 0, R + 0.06), (w * 0.8, 0.32, 0.16))
            bmesh.ops.rotate(bm, verts=tv, cent=(0, 0, 0), matrix=Matrix.Rotation(i * math.tau / 18, 3, "X"))
            for f in {f for v in tv for f in v.link_faces}:
                f.material_index = cell("Tyre")
    r = bmesh.ops.create_cone(bm, cap_ends=True, segments=28, radius1=ri + 0.01, radius2=ri + 0.01, depth=w * 0.86)
    rv = r["verts"]
    bmesh.ops.rotate(bm, verts=rv, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / 2, 3, "Y"))
    rim_faces = list({f for v in rv for f in v.link_faces})
    for f in rim_faces:
        f.material_index = cell(st.get("lip", st["cell"]) if st["cell"] != "Accent" else "Accent")
    outer = min((f for f in rim_faces if len(f.verts) > 4), key=lambda f: f.calc_center_median().x)
    bmesh.ops.inset_region(bm, faces=[outer], thickness=ri * 0.14, depth=0.0)
    bmesh.ops.translate(bm, verts=list(outer.verts), vec=(st["dish"], 0, 0))
    outer.material_index = cell("Grille") if st["n"] else cell(st["cell"])
    bmesh.ops.inset_region(bm, faces=[outer], thickness=ri * 0.6, depth=0.0)
    bmesh.ops.translate(bm, verts=list(outer.verts), vec=(-0.1, 0, 0))
    outer.material_index = cell("Chrome")
    face_x = -w * 0.43 + st["dish"]
    rings = [0.0]
    if st.get("cross"):
        rings = [0.0, math.pi / st["n"]]
    for k, a0 in enumerate(rings):
        for i in range(st["n"]):
            a = a0 + i * math.tau / st["n"]
            sv = box(bm, (face_x - 0.05 - 0.04 * k, 0, ri * 0.55), (0.1, st["sw"] * ri, ri * 0.78))
            if st.get("twist"):
                bmesh.ops.rotate(bm, verts=sv, cent=(face_x, 0, ri * 0.55), matrix=Matrix.Rotation(math.radians(st["twist"]), 3, "Z"))
            if st.get("cross"):
                bmesh.ops.rotate(bm, verts=sv, cent=(face_x, 0, ri * 0.55), matrix=Matrix.Rotation(math.radians(22 if k == 0 else -22), 3, "X"))
            bmesh.ops.rotate(bm, verts=sv, cent=(0, 0, 0), matrix=Matrix.Rotation(a, 3, "X"))
            for f in {f for v in sv for f in v.link_faces}:
                f.material_index = cell(st["cell"])
    for i in range(st.get("holes", 0)):  # a steel wheel's round-ish vent holes
        hv = box(bm, (face_x - 0.06, 0, ri * 0.62), (0.04, ri * 0.22, ri * 0.22), bevel=0.04)
        bmesh.ops.rotate(bm, verts=hv, cent=(0, 0, 0), matrix=Matrix.Rotation(i * math.tau / st["holes"], 3, "X"))
        for f in {f for v in hv for f in v.link_faces}:
            f.material_index = cell("Grille")
    if st.get("bolts"):  # a beadlock ring of bolts
        for i in range(12):
            bv = box(bm, (-w / 2 - 0.02, 0, ri * 0.93), (0.08, 0.12, 0.12))
            bmesh.ops.rotate(bm, verts=bv, cent=(0, 0, 0), matrix=Matrix.Rotation(i * math.tau / 12, 3, "X"))
            for f in {f for v in bv for f in v.link_faces}:
                f.material_index = cell("Chrome")
    o = new_object(name, bm, col)
    slots(o, RIM_CELLS)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def build_rims(spacing=4.0):
    col = collection("Rims")
    for i, style in enumerate(RIM_STYLES):
        o = rim_wheel("Rim_" + style, style, col)
        o.location = (0, i * spacing, RIM_R)
    return col


def export_rims(out_dir=os.path.join(HERE, "Export")):
    """COL_Rims -> Export/Rims.fbx: one object per style, each at the origin."""
    col = bpy.data.collections["COL_Rims"]
    stage = bpy.data.collections.get("EXPORT") or bpy.data.collections.new("EXPORT")
    if stage.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(stage)
    made = []
    for src in col.objects:
        me = src.data.copy()
        o = bpy.data.objects.new(src.name[4:], me)
        stage.objects.link(o)
        _sharp(o)
        _palette_uvs(o)
        made.append(o)
    path = os.path.join(out_dir, "Rims.fbx")
    with bpy.context.temp_override(selected_objects=made, active_object=made[0]):
        bpy.ops.export_scene.fbx(filepath=path, use_selection=True, global_scale=0.01, apply_unit_scale=True,
                                 apply_scale_options="FBX_SCALE_ALL", object_types={"MESH"}, mesh_smooth_type="FACE",
                                 use_mesh_modifiers=True, add_leaf_bones=False, axis_forward="-Z", axis_up="Y")
    tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in made}
    for o in made:
        bpy.data.objects.remove(o, do_unlink=True)
    return path, tris


def sidecar(out=os.path.join(HERE, "Export", "cars.json")):
    """What the Studio rig builder needs and the FBX does not carry, in Blender studs (x right, y front, z up; the car's
    centre line at x 0, the ground at z 0): wheel centres, seats (cushion top), the nose marker, radius, heights."""
    data = {}
    for key, raw in CARS.items():
        s = to_studs(raw)
        body = bpy.data.objects[key + "_Body"]
        dx = body.matrix_world.translation.x

        def centre(name):
            o = bpy.data.objects[name]
            vs = [o.matrix_world @ v.co for v in o.data.vertices]
            c = sum(vs, Vector()) / len(vs)
            return [round(c.x - dx, 4), round(c.y, 4), round(c.z, 4)]
        wheels = {n: [round(bpy.data.objects[f"{key}_Wheel_{n}"].matrix_world.translation.x - dx, 4),
                      round(bpy.data.objects[f"{key}_Wheel_{n}"].matrix_world.translation.y, 4),
                      round(bpy.data.objects[f"{key}_Wheel_{n}"].matrix_world.translation.z, 4)] for n in ("FL", "FR", "RL", "RR")}
        seats = {o.name.split("_")[2]: centre(o.name) for o in bpy.data.collections["COL_" + key].objects
                 if o.name.startswith("M_Seat_")}
        data[key] = dict(front=centre("M_Front_" + key), wheels=wheels, seats=seats, R=s["R"], L=s["L"], W=s["W"],
                         gc=s["gc"], belt=s["belt"], roof=s["roof"], police=bool(raw.get("police")), stock=STOCK[key],
                         rimR=RIM_R)
    json.dump(data, open(out, "w"), indent=1)
    return data
