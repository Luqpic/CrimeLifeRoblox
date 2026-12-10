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
    # the delivery: palette UVs, flat shading everywhere (the review), FBX at 1 unit = 1 stud
    for o in (body_o, wheel_o):
        _ns["_palette_uvs"](o)
    for o in [body_o, wheel_o, glass_o] + ([lens_o] if lens_o else []) + list(lights.values()):
        for p in o.data.polygons:
            p.use_smooth = False
    for o in markers:
        o.name = o.name.split(".")[0]
    made = [body_o, glass_o, wheel_o] + ([lens_o] if lens_o else []) + list(lights.values()) + markers
    path = os.path.join(CARS_DIR, "Export", "SC_" + key + ".fbx")
    with bpy.context.temp_override(selected_objects=made, active_object=body_o):
        bpy.ops.export_scene.fbx(filepath=path, use_selection=True, global_scale=0.01, apply_unit_scale=True,
                                 apply_scale_options="FBX_SCALE_ALL", object_types={"MESH"}, mesh_smooth_type="FACE",
                                 use_mesh_modifiers=True, add_leaf_bones=False, axis_forward="-Z", axis_up="Y")
    tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in [body_o, glass_o, wheel_o] + ([lens_o] if lens_o else []) + list(lights.values())}
    return path, tris, entry
