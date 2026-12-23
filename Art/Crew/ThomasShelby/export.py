# Blender -b coat.blend -P export.py -- <out.fbx>   (coat + R15 skeleton, colour map embedded; no cages: every crew member has the same body)
import bpy, sys, os
out = sys.argv[-1]; here = os.path.dirname(bpy.data.filepath); keep = {'TommyCoat', 'Armature'}
for o in list(bpy.data.objects):
    if o.name not in keep: bpy.data.objects.remove(o)
ob = bpy.data.objects['TommyCoat']; m = bpy.data.materials.new('TommyCoat'); m.use_nodes = True
t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(os.path.join(here, 'color.png')); m.node_tree.links.new(t.outputs[0], m.node_tree.nodes['Principled BSDF'].inputs['Base Color'])
ob.data.materials.clear(); ob.data.materials.append(m); arm = bpy.data.objects['Armature']
R15 = {'Root', 'HumanoidRootNode', 'LowerTorso', 'UpperTorso', 'Head'} | {s+p for s in ('Left', 'Right') for p in ('UpperArm', 'LowerArm', 'Hand', 'UpperLeg', 'LowerLeg', 'Foot')}
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
for b in list(arm.data.edit_bones):
    if b.name not in R15: arm.data.edit_bones.remove(b)
bpy.ops.object.mode_set(mode='OBJECT'); arm.animation_data_clear()
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
bpy.ops.export_scene.fbx(filepath=out, apply_scale_options='FBX_SCALE_UNITS', object_types={'ARMATURE', 'MESH'}, add_leaf_bones=False, bake_anim=False, path_mode='COPY', embed_textures=True, mesh_smooth_type='FACE', use_mesh_modifiers=False)
print('EXPORTED', os.path.getsize(out)//1024, 'KB', [o.name for o in bpy.data.objects], len(arm.data.bones), 'bones'); sys.stdout.flush(); os._exit(0)
