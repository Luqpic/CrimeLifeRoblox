# CrimeLife anime VFX bake, run inside Unreal (2026-12-21; video DKJsMwCeQRM's pipeline, Unreal 5.9).
#
#   UnrealEditor-Cmd CrimeLifeVFX.uproject -run=pythonscript -script="ue_bake.py <effect> [<effect> ...]"
#     -AllowCommandletRendering -unattended -nosplash -nopause
#
# Each effect is a module in effects/ with:
#   FRAMES (16 per sheet, 48 for three sheets), WIDTH (world units the frame spans), SEED,
#   draw(f, t, rng) -> list of items for frame f at normalised time t (0..1), every item a dict:
#     kind "sphere" | "cone" | "cylinder" | "plane" | "glow"   (plane = M_Shape, glow = M_Glow additive, others = M_Toon)
#     pos (y, z, depth) in frame units (y right, z up; depth toward the camera is negative)
#     scale (sy, sz, sx) or a number; rot (roll, pitch, yaw) degrees; cpd {index: (a, b, c, d)}
# The particles are Python-simulated (seeded, deterministic) and drawn as real 3D meshes and shaped cards with
# the anime materials (ue_materials.py); a scene capture films every frame twice, on black and on white
# (the video's cut-out trick), as linear float EXR. pack.py turns those into the Roblox 4x4 sheets.
import importlib
import os
import random
import sys
import time

import unreal

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "effects"))
import ue_materials  # noqa: E402

RES = 1024
MESH = {
    "sphere": "/Engine/BasicShapes/Sphere",
    "cone": "/Engine/BasicShapes/Cone",
    "cylinder": "/Engine/BasicShapes/Cylinder",
    "plane": "/Engine/BasicShapes/Plane",
    "glow": "/Engine/BasicShapes/Plane",
}
MAT = {"sphere": "M_Toon", "cone": "M_Toon", "cylinder": "M_Toon", "plane": "M_Shape", "glow": "M_Glow"}


def log(msg):
    unreal.log_warning("BAKE: " + msg)


class Stage:
    def __init__(self):
        self.world = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world()
        self.actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
        self.mats = {k: unreal.load_asset(ue_materials.FOLDER + "/" + v) for k, v in MAT.items()}
        self.meshes = {k: unreal.load_asset(v) for k, v in MESH.items()}
        self.pool = {k: [] for k in MESH}
        self.used = {k: 0 for k in MESH}
        # backdrop far behind everything (+X), facing the camera
        self.back = self._spawn_mesh("/Engine/BasicShapes/Plane", unreal.load_asset(ue_materials.FOLDER + "/M_Back"))
        self.back.set_actor_location(unreal.Vector(4000, 0, 0), False, False)
        self.back.set_actor_rotation(unreal.Rotator(roll=0, pitch=90, yaw=0), False)
        self.back.set_actor_scale3d(unreal.Vector(400, 400, 1))
        cam = self.actors.spawn_actor_from_class(unreal.SceneCapture2D, unreal.Vector(-3000, 0, 0), unreal.Rotator(0, 0, 0))
        self.cap = cam.capture_component2d
        self.rt = unreal.RenderingLibrary.create_render_target2d(self.world, RES, RES, unreal.TextureRenderTargetFormat.RTF_RGBA16F,
                                                                  unreal.LinearColor(0, 0, 0, 1))
        c = self.cap
        c.set_editor_property("texture_target", self.rt)
        c.set_editor_property("projection_type", unreal.CameraProjectionMode.ORTHOGRAPHIC)
        c.set_editor_property("capture_source", unreal.SceneCaptureSource.SCS_SCENE_COLOR_HDR_NO_ALPHA)
        c.set_editor_property("capture_every_frame", False)
        c.set_editor_property("capture_on_movement", False)
        c.set_editor_property("primitive_render_mode", unreal.SceneCapturePrimitiveRenderMode.PRM_USE_SHOW_ONLY_LIST)
        c.show_only_actors = [self.back]
        self.show = [self.back]
        self.flush()
        for k, m in self.meshes.items():
            b = m.get_bounds()
            log("mesh %s origin %s extent %s" % (k, b.origin, b.box_extent))

    def flush(self):
        # (2026-12-21) a static mesh still compiling asynchronously has no render proxy: captures came back black until
        # these were finished before filming
        for cmd in ("Editor.AsyncStaticMeshCompilationFinishAll", "Editor.AsyncTextureCompilationFinishAll"):
            unreal.SystemLibrary.execute_console_command(self.world, cmd)

    def _spawn_mesh(self, mesh_path, mat):
        a = self.actors.spawn_actor_from_class(unreal.StaticMeshActor, unreal.Vector(0, 0, -100000), unreal.Rotator(0, 0, 0))
        smc = a.static_mesh_component
        smc.set_mobility(unreal.ComponentMobility.MOVABLE)
        smc.set_static_mesh(unreal.load_asset(mesh_path))
        smc.set_material(0, mat)
        smc.set_editor_property("cast_shadow", False)
        return a

    def get(self, kind):
        i = self.used[kind]
        self.used[kind] += 1
        pool = self.pool[kind]
        if i >= len(pool):
            a = self._spawn_mesh(MESH[kind], self.mats[kind])
            pool.append(a)
            self.show.append(a)
            self.cap.show_only_actors = self.show
            self.flush()
        a = pool[i]
        a.static_mesh_component.set_visibility(True)
        return a

    def begin(self):
        for k in self.used:
            self.used[k] = 0

    def end(self):
        for k, pool in self.pool.items():
            for a in pool[self.used[k]:]:
                a.static_mesh_component.set_visibility(False)

    def place(self, item, width):
        kind = item["kind"]
        a = self.get(kind)
        y, z, depth = item.get("pos", (0, 0, 0))
        s = item.get("scale", 1.0)
        if not isinstance(s, (tuple, list)):
            s = (s, s, s)
        roll, pitch, yaw = item.get("rot", (0, 0, 0))
        smc = a.static_mesh_component
        # roll = the angle in the frame (counter-clockwise as the camera sees it): a turn about world X applied last
        inframe = unreal.Rotator(roll=-roll, pitch=0, yaw=0)
        if kind in ("plane", "glow"):
            # the plane lies in XY facing +Z; pitch 90 turns it to face -X (the camera); local X becomes up
            base = unreal.Rotator(roll=0, pitch=90, yaw=0)
            scale = unreal.Vector(s[1] / 100.0, s[0] / 100.0, 1)
        else:
            base = unreal.Rotator(roll=0, pitch=pitch, yaw=yaw)
            scale = unreal.Vector(s[2] / 100.0, s[0] / 100.0, s[1] / 100.0)
        rot = unreal.MathLibrary.compose_rotators(base, inframe)
        x = depth
        a.set_actor_location_and_rotation(unreal.Vector(x, y, z), rot, False, False)
        a.set_actor_scale3d(scale)
        for idx, v in item.get("cpd", {}).items():
            smc.set_custom_primitive_data_vector4(idx, unreal.Vector4(*v))

    def film(self, width, out_dir, f):
        self.cap.set_editor_property("ortho_width", float(width))
        self.flush()
        for name, value in (("b", 0.0), ("w", 1.0)):
            self.back.static_mesh_component.set_custom_primitive_data_vector4(0, unreal.Vector4(value, value, value, 1))
            self.cap.capture_scene()
            unreal.RenderingLibrary.export_render_target(self.world, self.rt, out_dir, "%s_%03d.exr" % (name, f))


def bake(stage, name):
    mod = importlib.import_module(name)
    importlib.reload(mod)
    out = os.path.join(HERE, "out", name)
    os.makedirs(out, exist_ok=True)
    for fn in os.listdir(out):
        if fn.endswith(".exr"):
            os.remove(os.path.join(out, fn))
    frames = mod.FRAMES
    with open(os.path.join(out, "meta.json"), "w") as fh:
        fh.write('{"frames": %d, "cell": %d, "loop": %s}' % (frames, getattr(mod, "CELL", 256),
                                                         "true" if getattr(mod, "LOOP", False) else "false"))
    t0 = time.time()
    for f in range(frames):
        rng = random.Random(mod.SEED)
        stage.begin()
        for item in mod.draw(f, f / max(frames - 1, 1), rng):
            stage.place(item, mod.WIDTH)
        stage.end()
        stage.film(mod.WIDTH, out, f)
    log("%s: %d frames in %.1f s" % (name, frames, time.time() - t0))


def main():
    names = [a for a in sys.argv[1:] if not a.startswith("-")]
    errs = ue_materials.build()
    for k, v in errs.items():
        if v:
            log("material %s errors: %s" % (k, list(v)))
    stage = Stage()
    for n in names:
        try:
            bake(stage, n)
        except Exception as e:  # keep baking the rest; the log names the failure
            import traceback
            log("FAILED %s: %s\n%s" % (n, e, traceback.format_exc()))
    log("done")


main()
