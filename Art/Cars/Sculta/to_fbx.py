# Runs INSIDE Blender (Blender MCP): a Sculta car GLB (Art/Cars/Sculta/<name>.glb) -> Art/Cars/Export/SC_<Key>.fbx for the
# Studio rig builder (Art/Cars/rig_cars.luau), and its entry in Export/cars.json. Blender only converts here (2026-12-10:
# the cars are modelled in Sculta): every part but the glass, the wheel and the markers joins into Body; each face goes
# to its palette cell (build_cars._palette_uvs), one material; the wheel prototype stays at the origin, rim facing -X.
# usage: exec(open(<this>).read()); convert("Sedan", belt=3.95, stock_own=True)
import bpy, os, json, math
from mathutils import Vector

CARS_DIR = "/Users/luqpic/Documents/Roblox/CrimeLifeRoblox/Art/Cars"
_ns = {}
exec(open(os.path.join(CARS_DIR, "build_cars.py")).read(), _ns)


CHAMFER = 0.08  # studs: the one soft chamfer on every car's body
DOORS = True  # 2026-12-19: the front doors cut out to swing (developer: "Add aniamtion to open doors and get in and get out
#               from teh vehicles"; picker "Cut real front doors that swing")
DOOR_IN = 2.4  # studs from the centre line: the cut takes the side wall outside this (the seats end at about 2.35)
# 2026-12-21 night: the rear doors too, on every body with room for one (developer: "make crew members have the animation
# to enter the vehicle and exit"; picker "Cut rear doors too": every seat its own door), DoorRearL / DoorRearR beside the
# back seats (P2 left, P3 right): from the B pillar (PILLAR behind the front door) or REAR_REACH ahead of the seat, back to
# the rear wheel arch (ARCH_GAP in front of it) or 1.4 behind the seat; none shorter than REAR_MIN (the coupes, the
# Hatchback, the Offroad, the Ambulance: a 2-door side or a box at the back)
REAR_DOORS = True
PILLAR, REAR_REACH, ARCH_GAP, REAR_MIN = 0.2, 2.2, 0.35, 1.5


def _shells(o):
    """Connected face groups of `o` as lists of face indices, each with its world bounds (min, max)."""
    import bmesh
    bm = bmesh.new(); bm.from_mesh(o.data)
    bm.faces.ensure_lookup_table()
    seen, out = set(), []
    for f in bm.faces:
        if f.index in seen:
            continue
        st, fs = [f], []
        seen.add(f.index)
        while st:
            g = st.pop(); fs.append(g.index)
            for e in g.edges:
                for h in e.link_faces:
                    if h.index not in seen:
                        seen.add(h.index); st.append(h)
        vs = [v.co for i in fs for v in bm.faces[i].verts]
        out.append((fs, Vector([min(v[k] for v in vs) for k in range(3)]), Vector([max(v[k] for v in vs) for k in range(3)])))
    bm.free()
    return out


def door_boxes(body_o, glass_o, seats, wheels=None, R=0.0):
    """Each front door's box (side, (x0, x1), (y0, y1), (z0, z1)) and its window shell: the door is the front side
    window's span along the car (clipped to the front seat: from 1.35 behind it to 2.3 ahead, and 0.45 short of the
    windscreen's foot), from just above the cabin floor (the seat marker 0.55 down: the sill stays) to the window's
    top, through the side wall outside DOOR_IN."""
    shells = _shells(glass_o)
    out = []
    for side, sign, seat in (("L", -1, seats.get("D")), ("R", 1, seats.get("P1"))):
        if not seat:
            continue
        sy, sz = seat[1], seat[2]
        outside = (lambda s: s[2].x < -(DOOR_IN - 0.1)) if sign < 0 else (lambda s: s[1].x > DOOR_IN - 0.1)
        side_glass = [s for s in shells if outside(s) and s[1].y < sy + 2.3 and s[2].y > sy - 1.0]
        # the windscreen: the shell crossing the centre line in front of the seat
        screen = [s for s in shells if s[1].x < 0 < s[2].x and s[1].y > sy]
        y1 = sy + 2.3
        if screen:
            y1 = min(y1, min(s[1].y for s in screen) + 0.45)
        y0 = sy - 1.35
        win = None
        if side_glass:
            win = min(side_glass, key=lambda s: abs((s[1].y + s[2].y) / 2 - (sy + 0.6)))
            y0 = max(y0, win[1].y - 0.05)
            y1 = min(y1, win[2].y + 0.5)
        z1 = (win[2].z + 0.02) if win else sz + 3.6
        z0 = sz - 0.55
        x0, x1 = (-50.0, -DOOR_IN) if sign < 0 else (DOOR_IN, 50.0)
        out.append((side, (x0, x1), (y0, y1), (z0, z1), win))
    if not (REAR_DOORS and wheels):
        return out
    roof = max(v.co.z for v in body_o.data.vertices)
    for side, sign, seat, wheel in (("RearL", -1, seats.get("P2"), wheels.get("RL")), ("RearR", 1, seats.get("P3"), wheels.get("RR"))):
        front = next((b for b in out if b[0] == side[-1]), None)
        if not (seat and wheel and front) or abs(seat[0]) < 1.0:  # (a middle seat has no side of its own)
            continue
        sy, sz = seat[1], seat[2]
        y1 = min(front[2][0] - PILLAR, sy + REAR_REACH)
        y0 = max(sy - 1.4, wheel[1] + R + ARCH_GAP)
        outside = (lambda s: s[2].x < -(DOOR_IN - 0.1)) if sign < 0 else (lambda s: s[1].x > DOOR_IN - 0.1)
        side_glass = [s for s in shells if outside(s) and s[1].y < y1 and s[2].y > y0]
        win = max(side_glass, key=lambda s: min(s[2].y, y1) - max(s[1].y, y0)) if side_glass else None
        if win:
            y0 = max(y0, win[1].y - 0.05)
            y1 = min(y1, win[2].y + 0.5)
        if y1 - y0 < REAR_MIN:
            print(f"no {side} door: {y1 - y0:.2f} studs between the pillar and the arch")
            continue
        z1 = (win[2].z + 0.02) if win else min(sz + 3.0, roof - 0.5)
        z0 = sz - 0.55
        x0, x1 = (-50.0, -DOOR_IN) if sign < 0 else (DOOR_IN, 50.0)
        out.append((side, (x0, x1), (y0, y1), (z0, z1), win))
    return out


def _box(x0, x1, y0, y1, z0, z1, mat=None):
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.active_object
    o.scale = (x1 - x0, y1 - y0, z1 - z0)
    o.location = ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=True)
    if mat is not None:
        o.data.materials.clear()
        o.data.materials.append(mat)
    return o


def _boolean(o, op, cutter, tolerant=False, self_=False):
    m = o.modifiers.new("cut", "BOOLEAN")
    m.operation, m.object, m.solver = op, cutter, "EXACT"
    m.material_mode = "TRANSFER"
    m.use_hole_tolerant = tolerant
    m.use_self = self_
    with bpy.context.temp_override(object=o, active_object=o):
        bpy.ops.object.modifier_apply(modifier=m.name)


def cut_doors(key, body_o, glass_o, seats, col, wheels=None, R=0.0):
    """The front doors out of the body (and their windows out of the glass): DoorL / DoorR, DoorGlassL / DoorGlassR,
    and each hinge (the door's front edge at its belt, outside; Blender studs) for cars.json. Both doors come from the
    uncut body (the Offroad's right door came out empty from a body already cut on the left), an empty result is
    tried again hole tolerant; the cut faces take the body's darkest trim material. Returns (objects, hinges)."""
    made, hinges = [], {}
    mats = body_o.data.materials
    trim = next((i for i, m in enumerate(mats) if m and m.name.split(".")[0] in ("Trim", "Dark", "Black", "Tyre")), 0)
    mat = mats[trim] if len(mats) else None
    boxes = door_boxes(body_o, glass_o, seats, wheels, R)
    pristine, pristine_glass = body_o.data.copy(), glass_o.data.copy()
    def inside(o, x0, x1, y0, y1, z0, z1):
        m = 0.05
        return sum(1 for v in o.data.vertices if x0 + m < v.co.x < x1 - m and y0 + m < v.co.y < y1 - m
                   and z0 + m < v.co.z < z1 - m)

    for side, (x0, x1), (y0, y1), (z0, z1), win in boxes:
        door = body_o.copy(); door.data = pristine.copy(); door.name = door.data.name = "Door" + side
        col.objects.link(door)
        # (a cutter face lying on one of the body's own planes can make the exact solver give nothing, the Offroad's
        # right side: tried again nudged by a hundredth, then hole tolerant)
        tries = ((0.0, False, False), (0.013, False, False), (0.0, False, True), (0.027, True, True))
        for n, tolerant, self_ in tries:
            cutter = _box(x0 + n, x1, y0 - n, y1 + n, z0 + n, z1 - n, mat)
            door.data = pristine.copy(); door.data.name = "Door" + side
            _boolean(door, "INTERSECT", cutter, tolerant, self_)
            bpy.data.objects.remove(cutter, do_unlink=True)
            if len(door.data.polygons) > 0:
                break
        before = body_o.data.copy()
        faces = len(before.polygons)
        for n, tolerant, self_ in tries:
            cutter = _box(x0 + n, x1, y0 - n, y1 + n, z0 + n, z1 - n, mat)
            body_o.data = before.copy()
            _boolean(body_o, "DIFFERENCE", cutter, tolerant, self_)
            bpy.data.objects.remove(cutter, do_unlink=True)
            # (a hole-tolerant try once emptied the whole Offroad body: a result must keep most of it)
            if len(body_o.data.polygons) > faces * 0.6 and inside(body_o, x0, x1, y0, y1, z0, z1) == 0:
                break
        else:
            body_o.data = before.copy()
            print(f"{key}: the {side} opening could not be cut")
        bpy.data.meshes.remove(before)
        # its window goes with it: the same box through the glass (hole tolerant: the panes are open surfaces), so a
        # pane joined to its neighbours or one long side window is cut at the door's edge too
        gcut = _box(x0, x1, y0, y1, z0, z1 + 0.6)
        dg = glass_o.copy(); dg.data = pristine_glass.copy(); dg.name = dg.data.name = "DoorGlass" + side
        col.objects.link(dg)
        _boolean(dg, "INTERSECT", gcut, tolerant=True)
        _boolean(glass_o, "DIFFERENCE", gcut, tolerant=True)
        bpy.data.objects.remove(gcut, do_unlink=True)
        if len(dg.data.polygons) == 0:
            bpy.data.objects.remove(dg, do_unlink=True)
        else:
            made.append(dg)
        # the hinge: the door's front edge, at its widest point outside (it swings out about this vertical line)
        vs = [v.co for v in door.data.vertices]
        if not vs:
            print(f"{key}: Door{side} came out empty")
            bpy.data.objects.remove(door, do_unlink=True)
            continue
        front = max(v.y for v in vs)
        outer = (min if side[-1] == "L" else max)(v.x for v in vs)
        belt = sorted(v.z for v in vs)[len(vs) // 2]
        hinges[side] = [round(outer, 4), round(front, 4), round(belt, 4)]
        made.append(door)
        print(f"{key}: Door{side} {len(door.data.polygons)} faces, y {y0:.2f}..{y1:.2f} z {z0:.2f}..{z1:.2f}, hinge "
              f"({outer:.2f}, {front:.2f}, {belt:.2f})")
    bpy.data.meshes.remove(pristine)
    bpy.data.meshes.remove(pristine_glass)
    return made, hinges


def convert(key, belt, police=False, glb=None):
    glb = glb or os.path.join(CARS_DIR, "Sculta", key.lower() + ".glb")
    name = "SC_" + key
    col = bpy.data.collections.get(name) or bpy.data.collections.new(name)
    if col.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(col)
    for o in list(col.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=glb)
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        for c in o.users_collection:
            c.objects.unlink(o)
        col.objects.link(o)
    meshes = [o for o in new if o.type == "MESH"]
    for o in meshes:  # bake every transform into the mesh (world = local)
        o.data = o.data.copy()
        o.data.transform(o.matrix_world)
        o.parent = None
        o.matrix_world = o.matrix_world.Identity(4)
    for o in [o for o in new if o.type != "MESH"]:
        bpy.data.objects.remove(o, do_unlink=True)

    def join(parts, into_name):
        if not parts:
            return None
        main = parts[0]
        if len(parts) > 1:
            with bpy.context.temp_override(active_object=main, selected_editable_objects=parts, object=main):
                bpy.ops.object.join()
        main.name = main.data.name = into_name
        return main

    lower = lambda o: o.name.lower()
    markers = [o for o in meshes if o.name.startswith("M_")]
    glass = [o for o in meshes if lower(o).startswith("glass")]
    wheel = [o for o in meshes if lower(o).startswith("wheel_")]
    lights = {o.name: o for o in meshes if lower(o).startswith("lightred") or lower(o).startswith("lightblue")}
    lens = [o for o in meshes if lower(o).startswith("lens")]  # the lamp lenses: their own part (clear, see rig_cars)
    # the low-poly lamps (2026-12-11): the glowing head and tail panels, their own parts (Neon, see rig_cars)
    for n in ("LampHead", "LampTail"):
        lights.update({n: o for o in meshes if o.name.split(".")[0] == n})
    body = [o for o in meshes if o not in markers + glass + wheel + lens + list(lights.values()) and not lower(o).startswith("preview")]
    body_o, glass_o, wheel_o = join(body, "Body"), join(glass, "Glass"), join(wheel, "Wheel")
    lens_o = join(lens, "Lens")

    def centre(o):
        vs = [v.co for v in o.data.vertices]
        c = sum(vs, Vector()) / len(vs)
        return [round(c.x, 4), round(c.y, 4), round(c.z, 4)]
    mk = {o.name.split(".")[0]: centre(o) for o in markers}
    xs = [v.co.x for v in body_o.data.vertices]
    ys = [v.co.y for v in body_o.data.vertices]
    zs = [v.co.z for v in body_o.data.vertices]
    R = round(wheel_o.dimensions.z / 2, 4)
    entry = dict(front=mk["M_Front"], wheels={n: mk["M_Wheel_" + n] for n in ("FL", "FR", "RL", "RR")},
                 seats={k[7:]: v for k, v in mk.items() if k.startswith("M_Seat_")}, R=R, L=max(ys) - min(ys),
                 W=max(xs) - min(xs), gc=min(zs), belt=belt, roof=max(zs), police=police, stock="Stock_" + key, rimR=R,
                 fbx="SC_" + key)
    side = os.path.join(CARS_DIR, "Export", "cars.json")
    data = json.load(open(side)) if os.path.exists(side) else {}
    data[key] = entry
    json.dump(data, open(side, "w"), indent=1)

    # no floating parts (developer, 2026-12-10): a Sculta union of disjoint volumes keeps them as separate shells, so
    # every shell of the body but the largest is a piece that does not touch the car (a sliver of a panel, a bar that
    # missed the bumper): dropped here, the count reported
    import bmesh
    bm = bmesh.new(); bm.from_mesh(body_o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bm.faces.ensure_lookup_table()
    seen, shells = set(), []
    for f in bm.faces:
        if f.index in seen:
            continue
        st, fs = [f], []
        seen.add(f.index)
        while st:
            g = st.pop(); fs.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h.index not in seen:
                        seen.add(h.index); st.append(h)
        shells.append(fs)
    shells.sort(key=len, reverse=True)
    dropped = sum(len(fs) for fs in shells[1:])
    if len(shells) > 1:
        bmesh.ops.delete(bm, geom=[f for fs in shells[1:] for f in fs], context="FACES")
    print(f"{key}: dropped {len(shells) - 1} loose shells ({dropped} faces)")
    # the low-poly finish (developer's design review, 2026-12-11): the booleans' coplanar fans merged (colour borders
    # kept), then one soft chamfer on the body colour's own corners, the same on every car (Blender clamps it per edge:
    # Sculta clamped one width for the whole body), then triangles again
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(1.0), verts=bm.verts[:], edges=bm.edges[:], delimit={"MATERIAL"})
    mats = body_o.data.materials
    paint = {i for i, m in enumerate(mats) if m and m.name.split(".")[0] in ("Paint", "Paint2", "Accent")}
    edges = [e for e in bm.edges if len(e.link_faces) == 2 and all(f.material_index in paint for f in e.link_faces)
             and e.calc_face_angle(0) > math.radians(35)]
    bmesh.ops.bevel(bm, geom=edges, offset=CHAMFER, offset_type="OFFSET", segments=1, profile=0.5, affect="EDGES",
                    clamp_overlap=True)
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")
    bm.to_mesh(body_o.data); bm.free()

    # a lamp panel is one surface seen from its end: where two of its pieces cover the same spot in the front view (the
    # panel also lay on a bumper's sloping top in front of the lamp), only the bigger stays (developer, 2026-12-11, the
    # off-roader: "it has double lights")
    for n in ("LampHead", "LampTail"):
        o = lights.get(n)
        if not o:
            continue
        bm = bmesh.new(); bm.from_mesh(o.data)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
        bm.faces.ensure_lookup_table()
        seen, pieces = set(), []
        for f in bm.faces:
            if f.index in seen:
                continue
            st, fs = [f], []
            seen.add(f.index)
            while st:
                g = st.pop(); fs.append(g)
                for e in g.edges:
                    for h in e.link_faces:
                        if h.index not in seen:
                            seen.add(h.index); st.append(h)
            vs = [v.co for g in fs for v in g.verts]
            rect = (min(v.x for v in vs), min(v.z for v in vs), max(v.x for v in vs), max(v.z for v in vs))
            # (its area as seen from the end: a sloping piece is large but faces up more than out)
            pieces.append((sum(g.calc_area() * abs(g.normal.y) for g in fs), rect, fs))
        pieces.sort(key=lambda t: -t[0])
        kept, gone = [], []
        for area, r, fs in pieces:
            def overlap(q):
                w = min(r[2], q[2]) - max(r[0], q[0]); h = min(r[3], q[3]) - max(r[1], q[1])
                return max(w, 0) * max(h, 0) / max((r[2] - r[0]) * (r[3] - r[1]), 1e-6)
            if any(overlap(q) > 0.3 for q in kept):
                gone += fs
            else:
                kept.append(r)
        if gone:
            bmesh.ops.delete(bm, geom=gone, context="FACES")
            print(f"{key}: {n} lost {len(gone)} faces lying in front of / behind a lamp")
        bm.to_mesh(o.data); bm.free()
    # the other parts' coplanar fans merged too (a lamp panel, the glass, the wheel: hundreds of triangles each before)
    for o in [glass_o, wheel_o] + ([lens_o] if lens_o else []) + list(lights.values()):
        bm = bmesh.new(); bm.from_mesh(o.data)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
        bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(1.0), verts=bm.verts[:], edges=bm.edges[:], delimit={"MATERIAL"})
        bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")
        bm.to_mesh(o.data); bm.free()
    # the front doors (2026-12-19): cut after the chamfer, so a door's edges are the cut's own clean ones
    doors, hinges = cut_doors(key, body_o, glass_o, entry["seats"], col, entry["wheels"], entry["R"]) if DOORS else ([], {})
    if hinges:
        entry["hinges"] = hinges
        data = json.load(open(side))
        data[key] = entry
        json.dump(data, open(side, "w"), indent=1)
    door_bodies = [o for o in doors if o.name.startswith("Door") and not o.name.startswith("DoorGlass")]
    # the delivery: palette UVs, flat shading everywhere (the review), FBX at 1 unit = 1 stud
    for o in [body_o, wheel_o] + door_bodies:
        _ns["_palette_uvs"](o)
    for o in [body_o, wheel_o, glass_o] + ([lens_o] if lens_o else []) + list(lights.values()) + doors:
        for p in o.data.polygons:
            p.use_smooth = False
    for o in markers:
        o.name = o.name.split(".")[0]
    made = [body_o, glass_o, wheel_o] + ([lens_o] if lens_o else []) + list(lights.values()) + markers + doors
    path = os.path.join(CARS_DIR, "Export", "SC_" + key + ".fbx")
    with bpy.context.temp_override(selected_objects=made, active_object=body_o):
        bpy.ops.export_scene.fbx(filepath=path, use_selection=True, global_scale=0.01, apply_unit_scale=True,
                                 apply_scale_options="FBX_SCALE_ALL", object_types={"MESH"}, mesh_smooth_type="FACE",
                                 use_mesh_modifiers=True, add_leaf_bones=False, axis_forward="-Z", axis_up="Y")
    tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in [body_o, glass_o, wheel_o] + ([lens_o] if lens_o else []) + list(lights.values()) + doors}
    return path, tris, entry
