# Builds the map-atmosphere textures (2026-12-11, the YorusDevs realism video).
# CC0 scans from AmbientCG (ambientcg.com) become MaterialVariant maps; AmbientCG decals and drawn sprites become
# Decal / ParticleEmitter images. Everything is 1024 px or less (Roblox's cap) and lands in Art/Materials/out/.
# usage: uv run --with pillow --with numpy python3 build_materials.py <ambientcg download dir>
#   the download dir holds one folder per AmbientCG asset id, unzipped (e.g. Asphalt031/Asphalt031_1K-JPG_Color.jpg)
import os, sys
import numpy as np
from PIL import Image, ImageFilter

SRC = sys.argv[1]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(11)


def load(asset, kind, ext="jpg"):
    tag = "1K-JPG" if ext == "jpg" else "1K-PNG"
    return Image.open(os.path.join(SRC, asset, f"{asset}_{tag}_{kind}.{ext}"))


def arr(img):
    return np.asarray(img.convert("RGB"), dtype=np.float32) / 255.0


def save(a, name, mode="RGB"):
    a = np.clip(a * 255.0 + 0.5, 0, 255).astype(np.uint8)
    img = Image.fromarray(a, mode if a.ndim == 3 else "L")
    if max(img.size) > 1024:
        img = img.resize((1024, 1024), Image.LANCZOS)
    img.save(os.path.join(OUT, name + ".png"))


def lum(a):
    return a[..., 0] * 0.2126 + a[..., 1] * 0.7152 + a[..., 2] * 0.0722


def desat(a, amount):
    g = lum(a)[..., None]
    return a * (1 - amount) + g * amount


# --- MaterialVariants: (variant, AmbientCG id, how) ---------------------------------------------------------------
def material(name, asset, sat=1.0, gain=1.0, target_mean=None, contrast=1.0, rough_mul=1.0, ao=True):
    c = arr(load(asset, "Color"))
    if ao:
        try:
            c *= (0.55 + 0.45 * arr(load(asset, "AmbientOcclusion")))  # Roblox has no per-texel AO: bake it in
        except FileNotFoundError:
            pass
    c = desat(c, 1 - sat)
    if target_mean is not None:  # tintable maps: the part's Color multiplies this, so keep it bright and flat
        m = c.mean()
        c = m + (c - m) * contrast
        c *= target_mean / max(c.mean(), 1e-3)
    c *= gain
    save(c, name + "_color")
    save(arr(load(asset, "NormalGL")), name + "_normal")  # Roblox wants OpenGL (green up)
    r = np.asarray(load(asset, "Roughness").convert("L"), dtype=np.float32) / 255.0
    save(np.clip(r * rough_mul, 0.02, 1), name + "_rough")


material("CL_Asphalt", "Asphalt031", sat=0.6, gain=1.0, rough_mul=1.75)  # (the scan at 0.52 mirrored the sky navy at a low angle; asphalt is ~0.9)
material("CL_AsphaltWet", "Asphalt025C", sat=0.6, gain=1.6, rough_mul=0.35)  # rain: darker, near mirror
material("CL_Pavement", "PavingStones136", sat=0.35, gain=1.25)
material("CL_Plaster", "Plaster001", sat=0.0, target_mean=0.9, contrast=0.8, rough_mul=0.85)  # walls, colours kept
material("CL_Concrete", "Concrete048", sat=0.4, gain=1.1)


# --- Decals (RGBA) -----------------------------------------------------------------------------------------------
def rgba(color, alpha):
    a = np.concatenate([np.clip(color, 0, 1), np.clip(alpha, 0, 1)[..., None]], axis=2)
    return a


def decal_from(asset, name, size=512, alpha_mul=1.0):
    c = arr(load(asset, "Color", "png"))
    o = np.asarray(load(asset, "Opacity", "png").convert("L"), dtype=np.float32) / 255.0
    img = Image.fromarray((rgba(c, o * alpha_mul) * 255).astype(np.uint8), "RGBA").resize((size, size), Image.LANCZOS)
    img.save(os.path.join(OUT, name + ".png"))


decal_from("ManholeCover005", "D_Manhole")
decal_from("AsphaltDamage001", "D_RoadPatch", alpha_mul=0.9)

# rain streaks: Leaking019C is a white mask with grey runs; the runs become a dark, soft alpha
g = np.asarray(load("Leaking019C", "Color", "png").convert("L"), dtype=np.float32) / 255.0
streak_a = np.clip((1 - g) * 3.0, 0, 1) ** 1.2
fade = np.linspace(1.0, 0.25, g.shape[0])[:, None]  # runs fade toward the bottom
col = np.ones(g.shape + (3,)) * np.array([0.18, 0.16, 0.14])
Image.fromarray((rgba(col, streak_a * fade * 0.85) * 255).astype(np.uint8), "RGBA").resize((512, 512), Image.LANCZOS).save(
    os.path.join(OUT, "D_Streaks.png"))


def noise(n, octaves=5, seed=0):
    r = np.random.default_rng(seed)
    acc = np.zeros((n, n), np.float32)
    amp, total = 1.0, 0.0
    for o in range(octaves):
        s = 2 ** (o + 2)
        small = r.random((s, s)).astype(np.float32)
        big = np.asarray(Image.fromarray((small * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC), np.float32) / 255
        acc += big * amp
        total += amp
        amp *= 0.5
    return acc / total


N = 256
yy, xx = np.mgrid[0:N, 0:N] / (N - 1)

# dirt at the feet of walls (also the fake contact shadow): dark at the bottom edge, fading up, broken by noise
nz = noise(N, seed=3)
foot = np.clip((1 - yy) ** 2.2 * (0.75 + 0.5 * nz), 0, 1)  # row 0 is the top of the image
foot = foot[::-1]  # dark at the bottom
col = np.ones((N, N, 3)) * np.array([0.11, 0.095, 0.08])
Image.fromarray((rgba(col, foot * 0.8) * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "D_FootDirt.png"))

# oil stain: a soft blob with a darker core and a faint rainbow-free sheen ring
r = np.hypot(xx - 0.5, yy - 0.5) * 2
blob = np.clip(1 - (r + (noise(N, seed=5) - 0.5) * 0.7), 0, 1)
oil_a = np.clip(blob * 1.6, 0, 1) ** 1.5 * 0.85
col = np.ones((N, N, 3)) * np.array([0.05, 0.05, 0.055])
Image.fromarray((rgba(col, oil_a) * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "D_Oil.png"))

# --- Particle sprites --------------------------------------------------------------------------------------------
S = 64
y, x = np.mgrid[0:S, 0:S] / (S - 1)
rr = np.hypot(x - 0.5, y - 0.5) * 2
dot = np.clip(1 - rr, 0, 1) ** 2
Image.fromarray((rgba(np.ones((S, S, 3)), dot) * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "P_Dust.png"))


def leaf(cx, cy, w, h, ang, color, canvas):
    # one leaf: a pointed ellipse with a darker midrib
    Y, X = np.mgrid[0:canvas.shape[0], 0:canvas.shape[1]].astype(np.float32)
    ca, sa = np.cos(ang), np.sin(ang)
    u = ((X - cx) * ca + (Y - cy) * sa) / w
    v = (-(X - cx) * sa + (Y - cy) * ca) / h
    inside = (np.abs(v) < np.clip(1 - u ** 2, 0, 1) ** 1.5 * 0.9) & (np.abs(u) < 1)
    rib = inside & (np.abs(v) < 0.06)
    canvas[inside, :3] = color
    canvas[rib, :3] = np.array(color) * 0.6
    canvas[inside, 3] = 1


# a 2x2 flipbook of leaves (green, yellow, orange, brown) for the wind
L = 128
sheet = np.zeros((L * 2, L * 2, 4), np.float32)
tones = [(0.32, 0.45, 0.16), (0.78, 0.62, 0.18), (0.75, 0.38, 0.12), (0.45, 0.30, 0.16)]
for i, t in enumerate(tones):
    cell = np.zeros((L, L, 4), np.float32)
    leaf(L / 2, L / 2, L * 0.42, L * 0.26, 0.5 + i * 0.6, t, cell)
    sheet[(i // 2) * L:(i // 2 + 1) * L, (i % 2) * L:(i % 2 + 1) * L] = cell
Image.fromarray((sheet * 255).astype(np.uint8), "RGBA").filter(ImageFilter.GaussianBlur(0.6)).save(os.path.join(OUT, "P_Leaves.png"))

# litter: a 2x2 flipbook of paper scraps and a wrapper
sheet = np.zeros((L * 2, L * 2, 4), np.float32)
papers = [(0.93, 0.92, 0.88), (0.85, 0.80, 0.70), (0.80, 0.25, 0.20), (0.70, 0.78, 0.85)]
for i, t in enumerate(papers):
    cell = Image.new("RGBA", (L, L), (0, 0, 0, 0))
    w, h = int(L * (0.45 + 0.1 * i % 3)), int(L * (0.3 + 0.08 * i))
    pc = Image.new("RGBA", (w, h), tuple(int(c * 255) for c in t) + (255,))
    pc = pc.rotate(17 + 31 * i, expand=True)
    cell.paste(pc, ((L - pc.size[0]) // 2, (L - pc.size[1]) // 2), pc)
    sheet[(i // 2) * L:(i // 2 + 1) * L, (i % 2) * L:(i % 2 + 1) * L] = np.asarray(cell, np.float32) / 255
Image.fromarray((sheet * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "P_Litter.png"))

# rain: a thin streak (stretched by the emitter) and a splash ring
Rw, Rh = 16, 128
ry, rx = np.mgrid[0:Rh, 0:Rw] / np.array([Rh - 1, Rw - 1])[:, None, None]
streak = np.clip(1 - np.abs(rx - 0.5) * 4, 0, 1) ** 2 * np.sin(ry * np.pi) ** 0.5
Image.fromarray((rgba(np.ones((Rh, Rw, 3)) * 0.85, streak * 0.7) * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "P_Rain.png"))
ring = np.clip(1 - np.abs(rr - 0.75) * 8, 0, 1) * (rr < 1)
Image.fromarray((rgba(np.ones((S, S, 3)) * 0.9, ring * 0.8) * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "P_Splash.png"))

# steam: a soft, lumpy puff
P = 128
py, px = np.mgrid[0:P, 0:P] / (P - 1)
pr = np.hypot(px - 0.5, py - 0.5) * 2
puff = np.clip(1 - pr, 0, 1) ** 1.6 * (0.55 + 0.45 * noise(P, seed=9))
Image.fromarray((rgba(np.ones((P, P, 3)) * 0.95, puff) * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "P_Steam.png"))

# --- self-check: every file exists, is at most 1024 px, and the tintable wall map stays bright and grey ----------
expect = [f"{m}_{k}" for m in ["CL_Asphalt", "CL_AsphaltWet", "CL_Pavement", "CL_Plaster", "CL_Concrete"] for k in ["color", "normal", "rough"]]
expect += ["D_Manhole", "D_RoadPatch", "D_Streaks", "D_FootDirt", "D_Oil", "P_Dust", "P_Leaves", "P_Litter", "P_Rain", "P_Splash", "P_Steam"]
for e in expect:
    im = Image.open(os.path.join(OUT, e + ".png"))
    assert max(im.size) <= 1024, e
wall = arr(Image.open(os.path.join(OUT, "CL_Plaster_color.png")))
assert 0.85 < wall.mean() < 0.95 and np.abs(wall[..., 0] - wall[..., 2]).max() < 0.02, "wall map must be bright, neutral grey"
print("ok", len(expect), "images in", OUT)
