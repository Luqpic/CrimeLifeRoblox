# Blender -b coat.blend -P render.py -- <out.png> [texture.png]   (six views on one sheet, on the crew body)
import bpy, sys, os, math, json
from mathutils import Vector
a = sys.argv[sys.argv.index('--')+1:]; out = a[0]; tex = a[1] if len(a) > 1 else None
here = os.path.dirname(bpy.data.filepath); J = json.load(open(os.path.join(here, 'islands.json')))
ob = bpy.data.objects['TommyCoat']; sc = bpy.context.scene
COL = dict(coat=(.03,.032,.04), lining=(.2,.012,.03), edge=(.03,.032,.04), hem=(.03,.032,.04), edge2=(.07,.07,.08), lapel=(.045,.047,.055), velvet=(.008,.008,.012), flap=(.05,.05,.06),
  sleeve=(.03,.032,.04), sleevetop=(.03,.032,.04), jacketcuff=(.1,.1,.11), shirtcuff=(.8,.8,.78), waistcoat=(.1,.1,.115), shirt=(.8,.8,.78), club=(.9,.9,.88),
  knot=(.16,.015,.03), tie=(.16,.015,.03), button=(.02,.02,.02), coatbutton=(.01,.01,.01), chain=(.75,.48,.1), welt=(.07,.07,.08), velvetback=(.008,.008,.012))
def mat(n, c, image=None):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = .85
    if image:
        t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(image); m.node_tree.links.new(t.outputs[0], b.inputs['Base Color'])
    m.use_backface_culling = True; return m
if tex: ob.data.materials.append(mat('T', (1, 1, 1), tex))
else:
    for n in J['names']:
        k = n if n in COL else n[:-1]; ob.data.materials.append(mat(n, COL[k]))
    at = ob.data.attributes['island'].data
    for p in ob.data.polygons: p.material_index = at[p.index].value
skin, pants, shoe = mat('skin', (.75, .5, .37)), mat('pants', (.06, .06, .07)), mat('shoe', (.01, .01, .01))
for o in list(bpy.data.objects):
    if o.type != 'MESH' or o is ob: continue
    if not o.name.endswith('_Geo'): o.hide_render = True; continue
    o.data.materials.clear(); o.data.materials.append(shoe if 'Foot' in o.name else pants if 'Leg' in o.name or o.name.startswith('LowerT') else skin)
sc.render.engine = 'BLENDER_EEVEE'; sc.eevee.taa_render_samples = 16
sc.world = bpy.data.worlds.new('w'); sc.world.use_nodes = True; sc.world.node_tree.nodes['Background'].inputs[0].default_value = (.36, .4, .45, 1); sc.world.node_tree.nodes['Background'].inputs[1].default_value = 1.1
for rot, e in (((50, 0, 35), 3.2), ((60, 0, 215), 1.6)):
    l = bpy.data.lights.new('s', 'SUN'); l.energy = e; o = bpy.data.objects.new('s', l); o.rotation_euler = [math.radians(x) for x in rot]; sc.collection.objects.link(o)
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 60
sc.render.resolution_x, sc.render.resolution_y = 520, 640; sc.view_settings.view_transform = 'Standard'
tmp = []
for i, (ang, el, dist, tz) in enumerate([(0, 6, 9.5, .55), (38, 8, 9.5, .55), (90, 6, 9.5, .55), (180, 8, 9.5, .55), (18, 4, 4.3, 1.35), (150, 30, 5.6, 1.5)]):
    t = Vector((0, 0, tz)); r = math.radians(ang); q = math.radians(el)
    cam.location = t+Vector((math.sin(r)*math.cos(q), -math.cos(r)*math.cos(q), math.sin(q)))*dist
    cam.rotation_euler = (t-cam.location).to_track_quat('-Z', 'Y').to_euler(); f = f'{out}.{i}.png'; sc.render.filepath = f; bpy.ops.render.render(write_still=True); tmp.append(f)
import numpy as np
A = []
for f in tmp:
    im = bpy.data.images.load(f); x = np.empty(520*640*4, 'f'); im.pixels.foreach_get(x); A.append(x.reshape(640, 520, 4)); os.remove(f)
S = np.vstack([np.hstack(A[3:]), np.hstack(A[:3])]); im = bpy.data.images.new('S', S.shape[1], S.shape[0]); im.pixels.foreach_set(S.ravel()); im.filepath_raw = out; im.file_format = 'PNG'; im.save()
sys.stdout.flush(); os._exit(0)
