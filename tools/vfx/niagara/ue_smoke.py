# Smoke test 2 inside Unreal (commandlet): why the first capture came back black. Tries, in one run:
#   A the default editor world, B a fresh level (new_level: a world with a render scene), each with a two-sided unlit
#   plane and a sphere, show-only list vs all primitives, HDR float target vs LDR. Logs the centre pixel of each.
import os
import unreal

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out", "smoke")
os.makedirs(OUT, exist_ok=True)
L = lambda m: unreal.log_warning("SMOKE: " + m)

tools = unreal.AssetToolsHelpers.get_asset_tools()
mel = unreal.MaterialEditingLibrary
path = "/Game/Bake/M_SmokeTest"
if unreal.EditorAssetLibrary.does_asset_exist(path):
    unreal.EditorAssetLibrary.delete_asset(path)
mat = tools.create_asset("M_SmokeTest", "/Game/Bake", unreal.Material, unreal.MaterialFactoryNew())
mat.set_editor_property("shading_model", unreal.MaterialShadingModel.MSM_UNLIT)
mat.set_editor_property("two_sided", True)
c = mel.create_material_expression(mat, unreal.MaterialExpressionConstant3Vector, -300, 0)
c.set_editor_property("constant", unreal.LinearColor(0.5, 0.25, 0.1, 1))
mel.connect_material_property(c, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
L("compile errors %s" % (list(mel.recompile_material(mat)) or "none"))


def run(tag):
    ues = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem)
    world = ues.get_editor_world()
    L("%s world %s" % (tag, world.get_name() if world else None))
    actors = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
    plane = actors.spawn_actor_from_class(unreal.StaticMeshActor, unreal.Vector(0, 30, 0), unreal.Rotator(0, 0, 0))
    plane.static_mesh_component.set_static_mesh(unreal.load_asset("/Engine/BasicShapes/Plane"))
    plane.static_mesh_component.set_material(0, mat)
    plane.set_actor_rotation(unreal.Rotator(roll=0, pitch=90, yaw=0), False)
    ball = actors.spawn_actor_from_class(unreal.StaticMeshActor, unreal.Vector(0, -40, 0), unreal.Rotator(0, 0, 0))
    ball.static_mesh_component.set_static_mesh(unreal.load_asset("/Engine/BasicShapes/Sphere"))
    ball.static_mesh_component.set_material(0, mat)
    cam = actors.spawn_actor_from_class(unreal.SceneCapture2D, unreal.Vector(-500, 0, 0), unreal.Rotator(0, 0, 0))
    cap = cam.capture_component2d
    cap.set_editor_property("projection_type", unreal.CameraProjectionMode.ORTHOGRAPHIC)
    cap.set_editor_property("ortho_width", 200.0)
    cap.set_editor_property("capture_every_frame", False)
    cap.set_editor_property("capture_on_movement", False)
    for name, fmt, src, only in (
        ("hdr_only", unreal.TextureRenderTargetFormat.RTF_RGBA16F, unreal.SceneCaptureSource.SCS_SCENE_COLOR_HDR_NO_ALPHA, True),
        ("hdr_all", unreal.TextureRenderTargetFormat.RTF_RGBA16F, unreal.SceneCaptureSource.SCS_SCENE_COLOR_HDR_NO_ALPHA, False),
        ("ldr_all", unreal.TextureRenderTargetFormat.RTF_RGBA8, unreal.SceneCaptureSource.SCS_FINAL_COLOR_LDR, False),
        ("base_all", unreal.TextureRenderTargetFormat.RTF_RGBA16F, unreal.SceneCaptureSource.SCS_BASE_COLOR, False),
    ):
        rt = unreal.RenderingLibrary.create_render_target2d(world, 128, 128, fmt, unreal.LinearColor(0.2, 0, 0.2, 1))
        cap.set_editor_property("texture_target", rt)
        cap.set_editor_property("capture_source", src)
        cap.set_editor_property("primitive_render_mode", unreal.SceneCapturePrimitiveRenderMode.PRM_USE_SHOW_ONLY_LIST if only
                                else unreal.SceneCapturePrimitiveRenderMode.PRM_RENDER_SCENE_PRIMITIVES)
        if only:
            cap.show_only_actors = [plane, ball]
        else:
            cap.clear_show_only_components()
        for cmd in ("Editor.AsyncStaticMeshCompilationFinishAll", "Editor.AsyncTextureCompilationFinishAll"):
            unreal.SystemLibrary.execute_console_command(world, cmd)
        for k in range(2):
            cap.capture_scene()
        px_plane = unreal.RenderingLibrary.read_render_target_pixel(world, rt, 96, 64)
        px_ball = unreal.RenderingLibrary.read_render_target_pixel(world, rt, 32, 64)
        px_bg = unreal.RenderingLibrary.read_render_target_pixel(world, rt, 64, 5)
        L("%s %s plane %s ball %s bg %s" % (tag, name, px_plane, px_ball, px_bg))
        unreal.RenderingLibrary.export_render_target(world, rt, OUT, "%s_%s.%s" % (tag, name, "exr" if "16" in str(fmt) else "png"))


les = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
ok = les.new_level("/Game/Bake/BakeMap")
L("new_level %s" % ok)
run("B")
