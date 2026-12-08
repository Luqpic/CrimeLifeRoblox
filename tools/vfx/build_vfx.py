# CrimeLife anime VFX flipbooks (2026-12-08; developer: "Connect to Blender, find references ... of explosion, particles,
# anime VFX ... use and adjust to your judgement in blender then export it to roblox").
# Each effect is rendered frame by frame (orthographic, transparent, no tone mapping) into 16 PNGs of 256 px, then tiled
# 4x4 into one 1024 px sheet for a Roblox ParticleEmitter (FlipbookLayout Grid4x4, FlipbookMode OneShot).
# Style from the references: a white flash frame, a fast-growing fireball in 2 to 3 hard cel steps with a dark rim, smoke
# that billows and breaks up (noise dissolve), radial ink lines for impacts, rings and sparkles for heals.
# Everything but Explosion is white / grey so the emitter's Color tints it per ability.
#
#   B=/Applications/Blender.app/Contents/MacOS/Blender
#   $B -b --python build_vfx.py -- <out_dir> [Effect ...]
import math
import os
import random
import subprocess
import sys

import bmesh
import bpy
from mathutils import Vector

FRAMES = 16
RES = 256
ALL = ["Explosion", "Puff", "Impact", "Sparkle", "Slash", "Flame", "Ring"]

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = os.path.abspath(argv[0] if argv else "vfx_out")
WHICH = argv[1:] or ALL


def ease_out(t, p=3):
    return 1 - (1 - min(max(t, 0), 1)) ** p


def reset(ortho=4.0):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            sc.render.engine = engine
            break
        except TypeError:
            pass
    sc.render.resolution_x = sc.render.resolution_y = RES
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho
    cam = bpy.data.objects.new("cam", cam_data)
    sc.collection.objects.link(cam)
    cam.location = (0, -10, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)  # looks along +Y, +Z up
    sc.camera = cam
    return sc


def ramp_node(nodes, stops):
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    els = ramp.color_ramp.elements
    while len(els) < len(stops):
        els.new(0.5)
    for el, (pos, rgb) in zip(els, stops):
        el.position = pos
        el.color = (*rgb, 1)
    return ramp


def toon_material(name, ramps, rim=None, dissolve_scale=1.4):
    """Cel-shaded emission: a lambert term from a fixed light through constant ramps. `ramps` maps a Value node name to
    its ramp (the first is the base, each next one mixed over it by its Value); `rim` darkens the silhouette; a noise
    dissolve (Value "dissolve", 0 whole, 1 gone) breaks it up with a hard edge."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    try:
        m.surface_render_method = "DITHERED"
    except AttributeError:
        m.blend_method = "CLIP"
    nt = m.node_tree
    N, L = nt.nodes, nt.links
    N.clear()
    out = N.new("ShaderNodeOutputMaterial")
    geo = N.new("ShaderNodeNewGeometry")
    dot = N.new("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    dot.inputs[1].default_value = Vector((0.55, -0.75, 0.65)).normalized()
    L.new(geo.outputs["Normal"], dot.inputs[0])
    lam = N.new("ShaderNodeMapRange")
    lam.inputs["From Min"].default_value = -1
    lam.inputs["From Max"].default_value = 1
    L.new(dot.outputs["Value"], lam.inputs["Value"])
    colour = None
    for value_name, stops in ramps:
        ramp = ramp_node(N, stops)
        L.new(lam.outputs["Result"], ramp.inputs["Fac"])
        if colour is None:
            colour = ramp.outputs["Color"]
            continue
        val = N.new("ShaderNodeValue")
        val.name = value_name
        val.outputs[0].default_value = 0
        mix = N.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        L.new(val.outputs[0], mix.inputs["Factor"])
        L.new(colour, mix.inputs["A"])
        L.new(ramp.outputs["Color"], mix.inputs["B"])
        colour = mix.outputs["Result"]
    if rim:
        lw = N.new("ShaderNodeLayerWeight")
        lw.inputs["Blend"].default_value = 0.5
        step = N.new("ShaderNodeMath")
        step.operation = "GREATER_THAN"
        step.inputs[1].default_value = rim[0]
        L.new(lw.outputs["Facing"], step.inputs[0])
        mix = N.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.inputs["B"].default_value = (*rim[1], 1)
        L.new(step.outputs[0], mix.inputs["Factor"])
        L.new(colour, mix.inputs["A"])
        colour = mix.outputs["Result"]
    emis = N.new("ShaderNodeEmission")
    L.new(colour, emis.inputs["Color"])
    coord = N.new("ShaderNodeTexCoord")
    noise = N.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = dissolve_scale
    noise.inputs["Detail"].default_value = 0.5
    L.new(coord.outputs["Object"], noise.inputs["Vector"])
    thr = N.new("ShaderNodeValue")
    thr.name = "dissolve"
    thr.outputs[0].default_value = 0
    keep = N.new("ShaderNodeMath")
    keep.operation = "GREATER_THAN"
    L.new(noise.outputs["Fac"], keep.inputs[0])
    L.new(thr.outputs[0], keep.inputs[1])
    transp = N.new("ShaderNodeBsdfTransparent")
    mix = N.new("ShaderNodeMixShader")
    L.new(keep.outputs[0], mix.inputs["Fac"])
    L.new(transp.outputs[0], mix.inputs[1])
    L.new(emis.outputs[0], mix.inputs[2])
    L.new(mix.outputs[0], out.inputs["Surface"])
    return m


def flat_material(name, rgb=(1, 1, 1)):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    emis = nt.nodes.new("ShaderNodeEmission")
    emis.inputs["Color"].default_value = (*rgb, 1)
    nt.links.new(emis.outputs[0], out.inputs["Surface"])
    return m


def set_value(m, name, v):
    node = m.node_tree.nodes.get(name)
    if node:
        node.outputs[0].default_value = v


def blob(sc, mat, radius, seed):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=4, radius=1)
    ob = bpy.context.active_object
    tex = bpy.data.textures.new(f"clouds{seed}", "CLOUDS")
    tex.noise_scale = 0.55
    mod = ob.modifiers.new("disp", "DISPLACE")
    mod.texture = tex
    mod.strength = 0.28
    mod.texture_coords = "LOCAL"
    ob.data.materials.append(mat)
    ob["r"] = radius
    return ob


def render_frames(sc, name, step):
    folder = os.path.join(OUT, name)
    os.makedirs(folder, exist_ok=True)
    for f in range(FRAMES):
        t = f / (FRAMES - 1)
        step(f, t)
        sc.render.filepath = os.path.join(folder, f"f{f:02d}.png")
        bpy.ops.render.render(write_still=True)
    sheet = os.path.join(OUT, f"{name}.png")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", os.path.join(folder, "f%02d.png"),
                    "-vf", "tile=4x4", "-pix_fmt", "rgba", "-frames:v", "1", sheet], check=True)
    print("sheet", sheet)


def cluster(name, ramps, rim, plan):
    """Billowing blobs: `plan(t)` gives (spread, scale, rise, flash, smoke, dissolve)."""
    sc = reset(ortho=4.4)
    mat = toon_material(name, ramps, rim)
    rng = random.Random(7)
    blobs = []
    dirs = [Vector((0, 0, 0))] + [Vector((math.cos(a), 0.3 * rng.uniform(-1, 1), math.sin(a) * 0.85)).normalized()
                                  for a in [i * 2 * math.pi / 6 + rng.uniform(-0.3, 0.3) for i in range(6)]]
    for i, d in enumerate(dirs):
        ob = blob(sc, mat, 0.62 if i == 0 else rng.uniform(0.42, 0.58), i)
        ob["dir"] = d
        blobs.append(ob)

    def step(f, t):
        spread, scale, rise, flash, smoke, dissolve = plan(t)
        for ob in blobs:
            d = Vector(ob["dir"])
            ob.location = d * spread + Vector((0, 0, rise))
            s = ob["r"] * scale
            ob.scale = (s, s, s)
            ob.rotation_euler = (t * 0.6, t * 0.4, 0)
        set_value(mat, "flash", flash)
        set_value(mat, "smoke", smoke)
        set_value(mat, "dissolve", dissolve)

    render_frames(sc, name, step)


def explosion():
    fire = [(0, (0.55, 0.08, 0.04)), (0.4, (0.95, 0.3, 0.05)), (0.58, (1, 0.62, 0.1)), (0.76, (1, 0.93, 0.6))]
    smoke = [(0, (0.1, 0.09, 0.1)), (0.45, (0.2, 0.18, 0.19)), (0.68, (0.3, 0.28, 0.28))]
    flash = [(0, (1, 0.93, 0.7)), (0.4, (1, 1, 0.92))]

    def plan(t):
        grow = ease_out(t / 0.45)
        return (0.25 + 0.75 * grow, 0.35 + 0.9 * grow, 0.45 * max(0, t - 0.4),
                1.0 if t < 0.1 else 0.0, min(1, max(0, (t - 0.42) / 0.2)), max(0, (t - 0.55) / 0.45) * 1.05)

    cluster("Explosion", [("base", fire), ("smoke", smoke), ("flash", flash)], (0.62, (0.2, 0.08, 0.06)), plan)


def puff():
    grey = [(0, (0.62, 0.62, 0.62)), (0.42, (0.82, 0.82, 0.82)), (0.66, (1, 1, 1))]

    def plan(t):
        grow = ease_out(t / 0.55)
        return (0.2 + 0.6 * grow, 0.3 + 0.75 * grow, 0.25 * t, 0, 0, max(0, (t - 0.35) / 0.65) * 1.05)

    cluster("Puff", [("base", grey)], (0.66, (0.5, 0.5, 0.5)), plan)


def poly_object(sc, mat):
    me = bpy.data.meshes.new("poly")
    ob = bpy.data.objects.new("poly", me)
    sc.collection.objects.link(ob)
    me.materials.append(mat)
    return ob


def fill(ob, polys):
    """Replace `ob`'s mesh with flat polygons (lists of (x, z)) facing the camera."""
    bm = bmesh.new()
    for poly in polys:
        verts = [bm.verts.new((x, 0, z)) for x, z in poly]
        bm.faces.new(verts)
    bm.to_mesh(ob.data)
    bm.free()


def star(points, outer, inner, rot=0.0, cx=0.0, cz=0.0):
    pts = []
    for i in range(points * 2):
        a = rot + i * math.pi / points
        r = outer if i % 2 == 0 else inner
        pts.append((cx + r * math.cos(a), cz + r * math.sin(a)))
    return pts


def ring_polys(r_out, r_in, segments=64):
    polys = []
    for i in range(segments):
        a0, a1 = i * 2 * math.pi / segments, (i + 1) * 2 * math.pi / segments
        polys.append([(r_in * math.cos(a0), r_in * math.sin(a0)), (r_out * math.cos(a0), r_out * math.sin(a0)),
                      (r_out * math.cos(a1), r_out * math.sin(a1)), (r_in * math.cos(a1), r_in * math.sin(a1))])
    return polys


def impact():
    sc = reset(ortho=4.2)
    ob = poly_object(sc, flat_material("Impact"))
    rng = random.Random(3)
    lines = [(i * 2 * math.pi / 14 + rng.uniform(-0.12, 0.12), rng.uniform(0.75, 1.0), rng.uniform(0.05, 0.09))
             for i in range(14)]

    def step(f, t):
        polys = []
        burst = ease_out(t / 0.25)
        if t < 0.55:  # the star: pops, then hollows out from the middle
            outer = 0.4 + 1.1 * burst
            hollow = max(0, (t - 0.18) / 0.37)
            s = star(8, outer, outer * 0.42, rot=0.2)
            if hollow <= 0:
                polys.append(s)
            else:
                inner = star(8, outer * hollow, outer * 0.42 * hollow, rot=0.2)
                for i in range(len(s)):
                    j = (i + 1) % len(s)
                    polys.append([inner[i], s[i], s[j], inner[j]])
        for a, length, width in lines:  # ink lines fly out and shorten
            r0 = 0.6 + 1.3 * ease_out(t / 0.7)
            r1 = r0 + length * (1 - t) ** 1.5
            if r1 - r0 < 0.03:
                continue
            w = width * (1 - t)
            c, s_ = math.cos(a), math.sin(a)
            px, pz = -s_ * w, c * w
            polys.append([(c * r0, s_ * r0), (c * r1 + px, s_ * r1 + pz), (c * (r1 + 0.12), s_ * (r1 + 0.12)),
                          (c * r1 - px, s_ * r1 - pz)])
        fill(ob, polys)

    render_frames(sc, "Impact", step)


def sparkle():
    sc = reset(ortho=3.0)
    ob = poly_object(sc, flat_material("Sparkle"))
    small = [(0.85, 0.7, 0.25), (-0.9, -0.6, 0.45), (0.7, -0.95, 0.6)]

    def step(f, t):
        polys = []
        size = math.sin(math.pi * min(1, t / 0.8)) * 1.15
        if size > 0.02:
            polys.append(star(4, size, size * 0.16, rot=math.pi / 2 + t * 0.9))
        for x, z, start in small:
            u = (t - start) / 0.35
            if 0 < u < 1:
                s = math.sin(math.pi * u) * 0.35
                polys.append(star(4, s, s * 0.18, rot=math.pi / 2, cx=x, cz=z))
        fill(ob, polys)

    render_frames(sc, "Sparkle", step)


def slash():
    sc = reset(ortho=4.0)
    ob = poly_object(sc, flat_material("Slash"))

    def step(f, t):
        head = -2.0 + 4.0 * ease_out(t / 0.4, 2)  # radians, sweeping bottom-left to top-right
        tail = -2.0 + 4.0 * ease_out(max(0, t - 0.2) / 0.6, 2)
        thin = max(0.0, 1 - max(0, t - 0.35) / 0.65)
        polys = []
        n = 40
        if head - tail > 0.02 and thin > 0.02:
            for i in range(n):
                a0 = tail + (head - tail) * i / n
                a1 = tail + (head - tail) * (i + 1) / n
                def w(a):  # thickest in the middle of the drawn arc
                    u = (a - tail) / max(1e-4, head - tail)
                    return 0.32 * math.sin(math.pi * u) * thin
                r = 1.55
                polys.append([(math.cos(a0) * (r - w(a0)), math.sin(a0) * (r - w(a0))), (math.cos(a0) * r, math.sin(a0) * r),
                              (math.cos(a1) * r, math.sin(a1) * r), (math.cos(a1) * (r - w(a1)), math.sin(a1) * (r - w(a1)))])
        fill(ob, polys)

    render_frames(sc, "Slash", step)


def ring():
    sc = reset(ortho=4.2)
    ob = poly_object(sc, flat_material("Ring"))

    def step(f, t):
        r = 0.25 + 1.75 * ease_out(t, 2.5)
        width = 0.42 * (1 - t) ** 1.3 + 0.015
        fill(ob, ring_polys(r, max(0.0, r - width)) if t < 0.97 else [])

    render_frames(sc, "Ring", step)


def tongue(cx, base, height, width, phase, n=48):
    """A flat flame tongue: a teardrop (round base, pointed tip) with a wavy edge."""
    pts = []
    for i in range(n):
        u = i * 2 * math.pi / n
        x = math.sin(u) * math.sin(u / 2) ** 1.6
        z = -math.cos(u)  # -1 at the tip... flipped below so the tip points up
        zz = base + height * (0.5 - 0.5 * z)  # u=0: base; u=pi: tip
        wob = 0.07 * width * math.sin(7 * (zz - base) / max(height, 1e-3) + phase)
        pts.append((cx + width * x + wob, zz))
    return pts


def flame():
    sc = reset(ortho=3.2)
    ob = poly_object(sc, flat_material("Flame"))

    def step(f, t):
        grow = ease_out(t / 0.3)
        fade = 1 - max(0, (t - 0.55) / 0.45)
        polys = []
        h = 2.2 * grow * (0.6 + 0.4 * fade)
        w = 0.62 * grow * fade
        if w > 0.02:
            polys.append(tongue(0.05 * math.sin(t * 9), -1.4 + 0.5 * t, h, w, t * 14))
        lt = (t - 0.25) / 0.6  # a small tongue licks off the top and rises away
        if 0 < lt < 1:
            s = math.sin(math.pi * lt)
            polys.append(tongue(-0.2 + 0.15 * math.sin(lt * 6), -0.2 + 1.5 * lt, 0.9 * s, 0.24 * s, lt * 10))
        fill(ob, polys)

    render_frames(sc, "Flame", step)


BUILDERS = {"Explosion": explosion, "Puff": puff, "Impact": impact, "Sparkle": sparkle, "Slash": slash,
            "Flame": flame, "Ring": ring}

for effect in WHICH:
    BUILDERS[effect]()
