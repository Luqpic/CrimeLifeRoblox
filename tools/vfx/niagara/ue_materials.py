# The anime materials, built by script inside Unreal (2026-12-21). One look for every particle, from the video
# (DKJsMwCeQRM): three flat tones lit from one side, a lumpy noise edge, holes that eat in (erosion), an ink rim.
#
# Every value a particle needs rides Custom Primitive Data (set per actor per frame by ue_bake.py):
#   P0  (idx 0-3)  light tone rgb, erosion          (-1 = solid, 1 = gone)
#   P4  (idx 4-7)  mid tone rgb, seed
#   P8  (idx 8-11) dark tone rgb, shape type (M_Shape) or rim on/off (M_Toon)
#   P12 (idx 12-15) shape params p1..p4
#   P16 (idx 16-19) toon: lump (world units); shape: edge noise, light threshold, mid threshold, hole scale
import unreal

MEL = unreal.MaterialEditingLibrary
FOLDER = "/Game/Bake"

PREAMBLE = r"""
#ifndef CLV_NOISE
#define CLV_NOISE 1
float clv_h31(float3 p) { p = frac(p * 0.1031); p += dot(p, p.yzx + 33.33); return frac((p.x + p.y) * p.z); }
float clv_vn3(float3 p)
{
	float3 i = floor(p); float3 f = frac(p); f = f * f * (3.0 - 2.0 * f);
	float a = clv_h31(i), b = clv_h31(i + float3(1, 0, 0)), c = clv_h31(i + float3(0, 1, 0)), d = clv_h31(i + float3(1, 1, 0));
	float e = clv_h31(i + float3(0, 0, 1)), g = clv_h31(i + float3(1, 0, 1)), k = clv_h31(i + float3(0, 1, 1)), l = clv_h31(i + float3(1, 1, 1));
	return lerp(lerp(lerp(a, b, f.x), lerp(c, d, f.x), f.y), lerp(lerp(e, g, f.x), lerp(k, l, f.x), f.y), f.z);
}
float clv_fbm3(float3 p)
{
	float s = 0.0; float a = 0.5;
	for (int o = 0; o < 4; o++) { s += a * clv_vn3(p); p = p * 2.03 + 17.1; a *= 0.5; }
	return s / 0.9375;
}
float clv_h11(float x) { return frac(sin(x * 127.1 + 311.7) * 43758.5453); }
#endif
"""

# 3D blob (sphere / cone): lit from the upper left on the camera side, a noisy terminator, an ink rim, holes.
TOON = r"""
float3 n = normalize(N);
float3 L = normalize(float3(-0.55, -0.55, 0.65));
float S = B.w;
float jit = clv_fbm3(P * 0.045 + S * 13.7) - 0.5;
float d = dot(n, L) + jit * 0.55;
float3 col = d > 0.28 ? A.rgb : (d > -0.3 ? B.rgb : C.rgb);
float facing = abs(n.x);
if (C.w > 0.5 && facing < 0.22 + jit * 0.2) col = C.rgb * 0.5;
float m = clv_fbm3(P * 0.03 + S * 5.3 + 3.1) - A.w;
return float4(col, m);
"""

TOON_WPO = r"""
float k = clv_fbm3(P * 0.022 + S * 2.2) - 0.5;
return normalize(N) * E.x * k * 2.0;
"""

# Flat shape on a plane (UV): type in C.w; params D; edge noise / tone thresholds / hole scale in E.
SHAPE = r"""
float2 q = float2(UV.y - 0.5, UV.x - 0.5) * 2.0; // (the card's U runs up the frame: swap so q.x is across, q.y up)
float r = length(q);
float th = atan2(q.y, q.x);
float S = B.w;
int t = (int)round(C.w);
float inside = -1.0;
float core = 0.0;
float PI2 = 6.2831853;
if (t == 1) {
	// spiky star: D.x spikes, D.y length jitter, D.z base radius, D.w spike half-width (radians fraction)
	int n = (int)D.x;
	float R = D.z;
	for (int k = 0; k < 16; k++) {
		if (k >= n) break;
		float ak = PI2 * (k + (clv_h11(S + k * 3.7) - 0.5) * 0.6) / n;
		float lenk = lerp(1.0, 1.0 - D.y, clv_h11(S * 1.3 + k * 9.1));
		float dth = abs(atan2(sin(th - ak), cos(th - ak)));
		float hw = D.w * PI2 / n;
		float edge = D.z + (lenk - D.z) * saturate(1.0 - dth / hw);
		R = max(R, edge);
	}
	inside = R - r;
	core = 1.0 - r / max(R, 1e-3);
} else if (t == 2) {
	// ring: D.x radius, D.y width, D.z breakup
	float w = D.y * lerp(1.0, clv_vn3(float3(cos(th) * 3.0, sin(th) * 3.0, S)) * 1.6, D.z);
	float dist = abs(r - D.x);
	inside = w - dist;
	core = 1.0 - dist / max(w, 1e-3);
} else if (t == 3) {
	// crescent: outer circle r<1 minus inner circle radius D.x centred (D.y, 0); D.z clips the back half
	float2 c2 = float2(D.y, 0.0);
	float ri = length(q - c2);
	inside = min(1.0 - r, ri - D.x);
	if (D.z > 0.5) inside = min(inside, q.x + 0.15);
	core = saturate((ri - D.x) / max(1.0 - D.x + D.y, 1e-3)) ;
	core = 1.0 - saturate(abs((ri - D.x) / max((1.0 - r) + (ri - D.x), 1e-3) - 0.5) * 2.0);
} else if (t == 4) {
	// radial lines: D.x count, D.y inner radius, D.z outer radius, D.w width
	int n = (int)D.x;
	for (int k = 0; k < 24; k++) {
		if (k >= n) break;
		float ak = PI2 * clv_h11(S + k * 5.3);
		float r1 = lerp(D.y + 0.2, D.z, clv_h11(S * 2.1 + k));
		float dth = abs(atan2(sin(th - ak), cos(th - ak)));
		float taper = saturate(1.0 - (r - D.y) / max(r1 - D.y, 1e-3));
		float wk = D.w * taper;
		float ins = min(min(wk - dth * r, r - D.y), r1 - r);
		if (ins > inside) { inside = ins; core = taper; }
	}
} else if (t == 5) {
	// streak: tapered ellipse along x, D.x half-thickness
	float hx = 1.0 - q.x * q.x;
	float hy = D.x * hx;
	inside = min(hy - abs(q.y), 1.0 - abs(q.x));
	core = 1.0 - abs(q.y) / max(hy, 1e-3);
} else if (t == 6) {
	// plus / cross: D.x arm half-width
	float a1 = min(D.x - abs(q.x), 0.95 - abs(q.y));
	float a2 = min(D.x - abs(q.y), 0.95 - abs(q.x));
	inside = max(a1, a2);
	core = saturate(inside / D.x);
} else if (t == 7) {
	// hexagon outline: D.x radius, D.y width
	float2 a = abs(q);
	float h = max(a.x * 0.8660254 + a.y * 0.5, a.y);
	float dist = abs(h - D.x);
	inside = D.y - dist;
	core = 1.0 - dist / max(D.y, 1e-3);
} else if (t == 8) {
	// leaf / petal along y: D.x half-width
	float y = q.y;
	float hw = D.x * sin(3.14159 * saturate((y + 1.0) * 0.5));
	inside = min(hw - abs(q.x), 1.0 - abs(y));
	core = 1.0 - abs(q.x) / max(hw, 1e-3);
} else if (t == 9) {
	// 4-point glint: D.x exponent (0.35 thin .. 0.8 fat)
	float2 a = abs(q) + 1e-4;
	float s = pow(pow(a.x, D.x) + pow(a.y, D.x), 1.0 / D.x);
	inside = 1.0 - s;
	core = 1.0 - s;
} else if (t == 10) {
	// lumpy disc: D.x lump amount
	float R = 1.0 - D.x * clv_vn3(float3(cos(th) * 2.5, sin(th) * 2.5, S));
	inside = R - r;
	core = 1.0 - r / R;
} else if (t == 11) {
	// rounded rectangle: D.x half width, D.y half height, D.z corner radius
	float2 dd = abs(q) - float2(D.x, D.y) + D.z;
	inside = D.z - (length(max(dd, 0.0)) + min(max(dd.x, dd.y), 0.0));
	core = saturate(inside / 0.35);
} else if (t == 99) {
	return float4(UV.x, UV.y, 0.0, 1.0);
}
float en = (clv_fbm3(float3(q * 3.0, S)) - 0.5) * E.x;
inside += en;
core += en * 1.5;
float3 col = core > E.y ? A.rgb : (core > E.z ? B.rgb : C.rgb);
float holes = clv_fbm3(float3(q * E.w, S * 1.7 + 4.0)) - A.w;
float m = 0.5 + min(inside * 40.0, (holes - 0.5) * 8.0);
return float4(col, m);
"""

# Soft additive glow on a plane: A.rgb colour, A.w intensity, D.x falloff power.
GLOW = r"""
float2 q = (UV - 0.5) * 2.0;
float r = length(q);
float g = pow(saturate(1.0 - r), max(D.x, 0.1));
return A.rgb * A.w * g;
"""

BACK = r"""
return A.rgb;
"""


def _new(name, blend):
    path = FOLDER + "/" + name
    if unreal.EditorAssetLibrary.does_asset_exist(path):
        unreal.EditorAssetLibrary.delete_asset(path)
    tools = unreal.AssetToolsHelpers.get_asset_tools()
    m = tools.create_asset(name, FOLDER, unreal.Material, unreal.MaterialFactoryNew())
    m.set_editor_property("shading_model", unreal.MaterialShadingModel.MSM_UNLIT)
    m.set_editor_property("blend_mode", blend)
    m.set_editor_property("two_sided", True)
    if blend == unreal.BlendMode.BLEND_MASKED:
        m.set_editor_property("opacity_mask_clip_value", 0.5)
    return m


def _cpd(m, idx, y):
    e = MEL.create_material_expression(m, unreal.MaterialExpressionVectorParameter, -900, y)
    e.set_editor_property("parameter_name", "P%d" % idx)
    e.set_editor_property("use_custom_primitive_data", True)
    e.set_editor_property("primitive_data_index", idx)
    return e


def _custom(m, code, inputs, out_type, y):
    c = MEL.create_material_expression(m, unreal.MaterialExpressionCustom, -450, y)
    c.set_editor_property("code", code)
    c.set_editor_property("output_type", out_type)
    c.set_editor_property("preamble", PREAMBLE)
    ins = []
    for name, _, _ in inputs:
        ci = unreal.CustomInput()
        ci.set_editor_property("input_name", name)
        ins.append(ci)
    c.set_editor_property("inputs", ins)
    for name, expr, outname in inputs:
        MEL.connect_material_expressions(expr, outname, c, name)
    return c


def _mask(m, src, rgb, y):
    e = MEL.create_material_expression(m, unreal.MaterialExpressionComponentMask, -200, y)
    for ch, on in zip("rgba", (rgb, rgb, rgb, not rgb)):
        e.set_editor_property(ch, on)
    MEL.connect_material_expressions(src, "", e, "")
    return e


def build():
    errors = {}
    F4 = unreal.CustomMaterialOutputType.CMOT_FLOAT4
    F3 = unreal.CustomMaterialOutputType.CMOT_FLOAT3

    # M_Toon: 3D blobs
    m = _new("M_Toon", unreal.BlendMode.BLEND_MASKED)
    A, B, C, E = _cpd(m, 0, -300), _cpd(m, 4, -150), _cpd(m, 8, 0), _cpd(m, 16, 150)
    nrm = MEL.create_material_expression(m, unreal.MaterialExpressionVertexNormalWS, -900, 300)
    pos = MEL.create_material_expression(m, unreal.MaterialExpressionLocalPosition, -900, 400)
    c = _custom(m, TOON, [("N", nrm, ""), ("P", pos, ""), ("A", A, "RGBA"), ("B", B, "RGBA"), ("C", C, "RGBA")], F4, -100)
    MEL.connect_material_property(_mask(m, c, True, -150), "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    MEL.connect_material_property(_mask(m, c, False, 0), "", unreal.MaterialProperty.MP_OPACITY_MASK)
    sB = MEL.create_material_expression(m, unreal.MaterialExpressionComponentMask, -700, 500)
    sB.set_editor_property("a", True)
    sB.set_editor_property("r", False)
    sB.set_editor_property("g", False)
    sB.set_editor_property("b", False)
    MEL.connect_material_expressions(B, "RGBA", sB, "")
    w = _custom(m, TOON_WPO, [("N", nrm, ""), ("P", pos, ""), ("E", E, "RGBA"), ("S", sB, "")], F3, 450)
    MEL.connect_material_property(w, "", unreal.MaterialProperty.MP_WORLD_POSITION_OFFSET)
    errors["M_Toon"] = MEL.recompile_material(m)

    # M_Shape: flat masked shapes
    m = _new("M_Shape", unreal.BlendMode.BLEND_MASKED)
    A, B, C, D, E = _cpd(m, 0, -300), _cpd(m, 4, -150), _cpd(m, 8, 0), _cpd(m, 12, 150), _cpd(m, 16, 300)
    uv = MEL.create_material_expression(m, unreal.MaterialExpressionTextureCoordinate, -900, 450)
    c = _custom(m, SHAPE, [("UV", uv, ""), ("A", A, "RGBA"), ("B", B, "RGBA"), ("C", C, "RGBA"), ("D", D, "RGBA"),
                          ("E", E, "RGBA")], F4, 0)
    MEL.connect_material_property(_mask(m, c, True, -150), "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    MEL.connect_material_property(_mask(m, c, False, 0), "", unreal.MaterialProperty.MP_OPACITY_MASK)
    errors["M_Shape"] = MEL.recompile_material(m)

    # M_Glow: additive soft glow
    m = _new("M_Glow", unreal.BlendMode.BLEND_ADDITIVE)
    A, D = _cpd(m, 0, -300), _cpd(m, 12, 0)
    uv = MEL.create_material_expression(m, unreal.MaterialExpressionTextureCoordinate, -900, 300)
    c = _custom(m, GLOW, [("UV", uv, ""), ("A", A, "RGBA"), ("D", D, "RGBA")], F3, 0)
    MEL.connect_material_property(c, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    errors["M_Glow"] = MEL.recompile_material(m)

    # M_Back: the black / white backdrop
    m = _new("M_Back", unreal.BlendMode.BLEND_OPAQUE)
    A = _cpd(m, 0, 0)
    c = _custom(m, BACK, [("A", A, "RGBA")], F3, 0)
    MEL.connect_material_property(c, "", unreal.MaterialProperty.MP_EMISSIVE_COLOR)
    errors["M_Back"] = MEL.recompile_material(m)
    return errors
