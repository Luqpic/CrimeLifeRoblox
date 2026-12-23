# Blender -b --factory-startup -P cross.py -- <out dir> KEY ...   finds pieces that cut into each other: a front piece partly hidden by one
# lying less than .07 studs before it (a tie half under its waistcoat edge, a collar leaf sunk into a coat). Prints CROSS lines, or "clean".
import bpy, sys, os, json
from mathutils import Vector; from mathutils.bvhtree import BVHTree
a = sys.argv[sys.argv.index('--')+1:]
FINE = {('tie', 'knot'), ('chain', 'button'), ('lapel', 'velvet'), ('velvet', 'lapel'), ('button', 'chain')}   # made to overlap
for key in a[1:]:
    d = os.path.join(a[0], key); bpy.ops.wm.open_mainfile(filepath=os.path.join(d, 'clothes.blend')); me = bpy.data.objects[key].data; names = json.load(open(os.path.join(d, 'uv.json')))['names']
    at = me.attributes['island'].data; co = [v.co.copy() for v in me.vertices]; polys = [tuple(p.vertices) for p in me.polygons]; tree = BVHTree.FromPolygons(co, polys); seen = {}
    for p in me.polygons:
        n = names[at[p.index].value]
        if p.normal.y > -.6 or p.center.z < -.5 or n.startswith(('coat', 'sleeve', 'edge', 'lining', 'hem')): continue
        c = p.center; q = [co[v] for v in p.vertices]
        for w in [c]+[c.lerp(v, .6) for v in q]:
            hit, _, i, _ = tree.ray_cast(Vector((w.x, -5, w.z)), Vector((0, 1, 0))); s = seen.setdefault(n, [0, {}]); s[0] += 1
            if i is not None and at[i].value != at[p.index].value and .0005 < w.y-hit.y < .07: o = names[at[i].value]; s[1][o] = s[1].get(o, 0)+1
    bad = [f'{n} under {o} {k/t:.0%}' for n, (t, h) in seen.items() for o, k in h.items() if .04 < k/t and (n, o) not in FINE]
    print('CROSS', key, '; '.join(bad) or 'clean', flush=True)
os._exit(0)
