# Blender -b --factory-startup -P build.py -- <out dir> KEY [KEY ...]          mesh + UVs + skeleton -> <out>/<KEY>/clothes.blend, uv.json
# Blender -b --factory-startup -P build.py -- --shape <out dir> KEY [KEY ...]   before painting: preview.png in the plain cloth colours
# Blender -b --factory-startup -P build.py -- --export <out dir> KEY [KEY ...]  after paint.py: <KEY>.fbx and preview.png (front, back three-quarter, side)
import bpy, bmesh, sys, os, math, json
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import kit as K, specs
a = sys.argv[sys.argv.index('--')+1:]; MODE = a[0] if a[0][:2] == '--' else ''; a = a[bool(MODE):]; OUT, KEYS = a[0], a[1:]
# The crew's body (BodyTypeScale .3, ProportionScale 1; measured on EnemyTemplates.Offender 2026-12-23): part centres, up measured from the UpperTorso
AT = dict(Hand=(1.472, -1.115), LowerArm=(1.472, -.451), UpperArm=(1.472, .179), Foot=(.498, -3.286), LowerLeg=(.498, -2.583), UpperLeg=(.498, -1.721), UpperTorso=(0, 0), LowerTorso=(0, -1.049), Head=(0, 1.425))
SIZE = dict(Hand=(.984, 1.028, .316), LowerArm=(1.001, 1.002, 1.118), UpperArm=(1.001, 1.002, 1.242), Foot=(1.009, 1.001, .312), LowerLeg=(.993, .973, 1.301), UpperLeg=(.993, .973, 1.363), UpperTorso=(1.943, 1.004, 1.698), LowerTorso=(1.991, 1.004, .401), Head=(1.161, 1.163, 1.181))
# Humanoid:AddAccessory scales an accessory by the body's own scale, which for this body is not 1 (measured: x .9716, up 1.0613,
# depth 1.0040; times look.width / height). Dividing it out here makes the worn size exactly the drawn size on every crew member.
WORN = Vector((.97161, 1.0040, 1.06127))
HEAD_LIFT = .66                                                        # Roblox hangs a skin's Head bone at the neck, not at the head's centre (measured in the lab 2026-12-23): hoods and masks go up by this
def pw(t, x):                                                          # piecewise straight, slope 1 outside
    if x <= t[0][0]: return x+t[0][1]-t[0][0]
    for (p, b), (c, d) in zip(t, t[1:]):
        if x <= c: return b+(d-b)*(x-p)/(c-p)
    return x+t[-1][1]-t[-1][0]
BODY_Z = [(-2.003, -2.245), (-1.703, -1.933), (-1.033, -1.206), (-.004, -.053), (.397, .348), (1.997, 2.046)]
ARM_Z = [(-.004, -.076), (.27, .21), (1.04, 1.03), (1.95, 1.997)]
def fit(p, w):                                                         # plain block body -> crew body
    k = sum(x for b, x in w.items() if 'Arm' in b)/max(1e-6, sum(w.values())); s = 1 if p[0] >= 0 else -1; z = p[2]
    m = .9715+.024*(1 if z <= 0 else sum(x for q, x in w.items() if q == 'LowerTorso' or 'Leg' in q))   # the hips are a little wider than the chest
    return Vector((p[0]*m*(1-k)+s*(1.472+(abs(p[0])-1.5))*k, p[1], pw(BODY_Z, z)*(1-k)+pw(ARM_Z, z)*k))
def build(key):
    d = os.path.join(OUT, key); os.makedirs(d, exist_ok=True); K.reset(); specs.CREW[key]['make'](K); K.under(specs.CREW[key]); K.turn(); W, box, pos, place = K.pack()
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath=os.path.join(HERE, '../templates/blocky/b.fbx'))
    me = bpy.data.meshes.new(key); me.from_pydata([fit(p, w) for p, w in zip(K.V, K.WGT)], [], K.F); ul = me.uv_layers.new(name='UVMap'); i = 0
    for uv, n in zip(K.UVS, K.ISL):
        for q in uv: ul.data[i].uv = place(n, *q); i += 1
    names = sorted(box); at = me.attributes.new('island', 'INT', 'FACE')
    for k, n in enumerate(K.ISL): at.data[k].value = names.index(n)
    ob = bpy.data.objects.new(key, me); bpy.context.scene.collection.objects.link(ob)
    for k, w in enumerate(K.WGT):
        for b, x in w.items():
            if x > .001: (ob.vertex_groups.get(b) or ob.vertex_groups.new(name=b)).add([k], x, 'REPLACE')
    for p in me.polygons: p.use_smooth = True
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-5); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bm.to_mesh(me); bm.free()
    me.set_sharp_from_angle(angle=math.radians(42)); arm = bpy.data.objects['Armature']; bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT'); mw = arm.matrix_world.copy(); mi = mw.inverted()
    for b in arm.data.edit_bones: b.use_connect = False
    where = {b.name: (mw@b.head, mw@b.tail) for b in arm.data.edit_bones}
    for b in arm.data.edit_bones:                                      # each bone at its part's CENTRE: Roblox moves the skin by the parts themselves (no WrapLayer)
        part = b.name.replace('Left', '').replace('Right', '')
        if part in AT: h, t = where[b.name]; x, z = AT[part]; q = Vector(((1 if b.name.startswith('Left') else -1)*x, 0, 1.197+z)); b.head = mi@q; b.tail = mi@(q+t-h)
    bpy.ops.object.mode_set(mode='OBJECT'); ob.parent = arm; ob.matrix_parent_inverse = arm.matrix_world.inverted(); m = ob.modifiers.new('Armature', 'ARMATURE'); m.object = arm
    bm = bmesh.new(); bm.from_mesh(me); ly = bm.loops.layers.uv[0]; il = bm.faces.layers.int['island']; T = [([tuple(l[ly].uv) for l in f.loops], f[il]) for f in bm.faces]; E = []
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    for e in bm.edges:
        if len(e.link_faces) == 2 and (e.calc_face_angle(0) or 0) > math.radians(24):
            for l in e.link_loops: E.append((*l[ly].uv, *l.link_loop_next[ly].uv, 1 if e.is_convex else 0, e.calc_face_angle(0)))
    bm.free(); tris = sum(len(p.vertices)-2 for p in me.polygons); used = sum((b[2]-b[0])*(b[3]-b[1]) for b in box.values())/W/W
    json.dump({'names': names, 'W': W, 'tris': tris, 'T': T, 'E': E, 'isl': {n: dict(d=K.DENS.get(n, 1), box=box[n], pos=pos[n]) for n in names}}, open(os.path.join(d, 'uv.json'), 'w'))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(d, 'clothes.blend'), compress=True); v = [x.co for x in me.vertices]
    print(f"BUILT {key} tris {tris} px/stud {1024/W:.0f} sheet {used:.0%} x {min(c.x for c in v):.2f}..{max(c.x for c in v):.2f} z {min(c.z for c in v):.2f}..{max(c.z for c in v):.2f}", flush=True); assert tris < 8000, key
def mat(n, c, image=None):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*[(x/255)**2.2 for x in c], 1); b.inputs['Roughness'].default_value = .85
    if image: t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(image); m.node_tree.links.new(t.outputs[0], b.inputs['Base Color'])
    m.use_backface_culling = True; return m
def export(key):
    d = os.path.join(OUT, key); bpy.ops.wm.open_mainfile(filepath=os.path.join(d, 'clothes.blend')); ob = bpy.data.objects[key]; arm = bpy.data.objects['Armature']; sp = specs.CREW[key]
    ob.data.materials.clear()
    if MODE == '--shape':
        isl = json.load(open(os.path.join(d, 'uv.json')))['names']; at = ob.data.attributes['island'].data; import re
        cl = {**specs.under(sp), **sp['cloth']}
        for n in isl: c = cl.get(n) or cl.get(re.sub('[FBLR]$', '', n)) or ('', (120, 120, 126)); ob.data.materials.append(mat(n, c[1]))
        for p in ob.data.polygons: p.material_index = at[p.index].value
        preview(key, d, ob, sp); print('SHAPE', key, flush=True); return
    ob.data.materials.append(mat(key, (255, 255, 255), os.path.join(d, 'color.png'))); preview(key, d, ob, sp)
    for o in list(bpy.data.objects):
        if o not in (ob, arm): bpy.data.objects.remove(o)
    keep = {'Root', 'HumanoidRootNode', 'LowerTorso', 'UpperTorso', 'Head'} | {s+p for s in ('Left', 'Right') for p in ('UpperArm', 'LowerArm', 'Hand', 'UpperLeg', 'LowerLeg', 'Foot')}; un = lambda q: Vector([q[i]/WORN[i] for i in range(3)])
    bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT'); mw = arm.matrix_world.copy(); mi = mw.inverted()
    for b in list(arm.data.edit_bones):
        if b.name not in keep: arm.data.edit_bones.remove(b); continue
        h, t = mw@b.head, mw@b.tail; b.head = mi@un(h); b.tail = mi@(un(h)+t-h)
    bpy.ops.object.mode_set(mode='OBJECT'); arm.animation_data_clear()
    hd = ob.vertex_groups.get('Head')
    for v in ob.data.vertices:
        if hd and any(g.group == hd.index for g in v.groups): v.co.z += HEAD_LIFT
        v.co = un(v.co)
    for x in list(bpy.data.actions): bpy.data.actions.remove(x)
    f = os.path.join(d, key+'.fbx'); bpy.ops.export_scene.fbx(filepath=f, apply_scale_options='FBX_SCALE_UNITS', object_types={'ARMATURE', 'MESH'}, add_leaf_bones=False, bake_anim=False, path_mode='COPY', embed_textures=True, mesh_smooth_type='FACE', use_mesh_modifiers=False)
    print('EXPORTED', key, os.path.getsize(f)//1024, 'KB', flush=True)
def preview(key, d, ob, sp):                                           # with the body as plain blocks in its own colours
    sc = bpy.context.scene; tone = specs.body(sp); K = {}
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and o is not ob: bpy.data.objects.remove(o)
    for part, (x, z) in AT.items():
        for s in ((1, -1) if x else (1,)):
            me = bpy.data.meshes.new(part); bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, verts=bm.verts, vec=SIZE[part]); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(part, me); o.location = (s*x, 0, 1.197+z); sc.collection.objects.link(o)
            c = tone['Head' if part == 'Head' else 'Torso' if not x else ('Left' if s > 0 else 'Right')+('Leg' if 'Leg' in part or part == 'Foot' else 'Arm')]; K[c] = K.get(c) or mat('b', c); me.materials.append(K[c])
    sc.render.engine = 'BLENDER_EEVEE'; sc.eevee.taa_render_samples = 8; sc.world = bpy.data.worlds.new('w'); sc.world.use_nodes = True; bg = sc.world.node_tree.nodes['Background'].inputs; bg[0].default_value = (.36, .4, .45, 1); bg[1].default_value = 1.1
    for rot, e in (((50, 0, 35), 3.0), ((60, 0, 215), 1.6)):
        l = bpy.data.lights.new('s', 'SUN'); l.energy = e; o = bpy.data.objects.new('s', l); o.rotation_euler = [math.radians(x) for x in rot]; sc.collection.objects.link(o)
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 60; sc.render.resolution_x, sc.render.resolution_y = 330, 440; sc.view_settings.view_transform = 'Standard'; import numpy as np; A = []
    for ang, el, dist, tz in ((14, 6, 9.6, .45), (205, 14, 9.6, .45), (24, 14, 3.5, 1.72)):
        t = Vector((0, 0, tz)); r, q = math.radians(ang), math.radians(el); cam.location = t+Vector((math.sin(r)*math.cos(q), -math.cos(r)*math.cos(q), math.sin(q)))*dist; cam.rotation_euler = (t-cam.location).to_track_quat('-Z', 'Y').to_euler()
        f = os.path.join(d, '_v.png'); sc.render.filepath = f; bpy.ops.render.render(write_still=True); im = bpy.data.images.load(f); x = np.empty(330*440*4, 'f'); im.pixels.foreach_get(x); A.append(x.reshape(440, 330, 4)); bpy.data.images.remove(im); os.remove(f)
    S = np.hstack(A); im = bpy.data.images.new('S', S.shape[1], S.shape[0]); im.pixels.foreach_set(S.ravel()); im.filepath_raw = os.path.join(d, 'preview.png'); im.file_format = 'PNG'; im.save()
for key in KEYS: (export if MODE else build)(key)
sys.stdout.flush(); os._exit(0)                                        # Blender hangs on a normal exit here
