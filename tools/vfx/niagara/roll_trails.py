# The roll's HD trail textures (2026-12-21 night; developer: "The rolling feels not hd, I want 3 effects for this ...
# Basically same but replace dash animatuon with rolling", the reference clip's dash). Trail textures: the image's vertical
# axis runs along the trail (head at the top), its horizontal axis across the width. White, tinted by the Trail's Color.
#   StrandTrail.png  the hand and foot ribbons: five thin strands that leave the limb together and fan apart, each ending
#                    at its own length, a soft glow round them
#   WindSweep.png    the swept wind arc: fine streaks across the band, brightest along the outer rim, broken by gusts,
#                    full at the head and thinning to the tail
#   .venv/bin/python roll_trails.py
import numpy as np
from PIL import Image

rng = np.random.default_rng(7)
W, H = 256, 1024
x = (np.arange(W) + 0.5) / W * 2 - 1  # -1..1 across
y = (np.arange(H) + 0.5) / H  # 0 head .. 1 tail
X, Y = np.meshgrid(x, y)


def save(name: str, a: np.ndarray):
    img = np.zeros((H, W, 4), dtype=np.float32)
    img[..., :3] = 1.0
    img[..., 3] = np.clip(a, 0, 1)
    Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save(f"sheets/{name}.png")
    print(f"sheets/{name}.png", round(float(img[..., 3].mean()), 4))


# Strands: they start bunched (head), fan out and wave toward the tail
a = np.zeros((H, W))
for i, base in enumerate((-0.55, -0.27, 0.0, 0.27, 0.55)):
    spread = 0.25 + 0.75 * Y**0.8  # bunched at the head, apart at the tail
    wave = 0.07 * np.sin(Y * (5 + i * 1.3) + i * 1.7) * Y
    cx = base * spread + wave
    width = 0.035 + 0.02 * (1 - Y)  # thinner as they trail off
    core = np.exp(-(((X - cx) / width) ** 2))
    length = 0.62 + 0.38 * rng.random()  # each strand ends at its own length
    along = np.clip(1 - Y / length, 0, 1) ** 1.3
    a += core * along * (0.75 + 0.25 * rng.random())
glow = 0.35 * np.exp(-((X / 0.6) ** 2)) * (1 - Y) ** 2.2
save("StrandTrail", np.maximum(a, 0) + glow)

# The sweep: fine streaks (constant across along the trail, so they read as wind lines round the arc)
streaks = np.zeros(W)
for _ in range(46):
    c, w, v = rng.uniform(-1, 1), rng.uniform(0.006, 0.03), rng.uniform(0.25, 1)
    streaks += v * np.exp(-(((x - c) / w) ** 2))
rim = np.exp(-(((x - 0.82) / 0.12) ** 2))  # the bright outer edge (Attachment1's side)
across = np.clip(0.55 * streaks + 0.9 * rim, 0, 1) * np.clip((x + 1) / 0.5, 0, 1)  # fades out at the inner edge
gusts = np.ones((H, W))
lane = np.floor((x + 1) * 9)  # breaks staggered by lane and sheared, so they read as wisps, not bands
for _ in range(14):
    g, w, k = rng.uniform(0.12, 0.95), rng.uniform(0.012, 0.04), rng.integers(0, 18)
    hit = (np.abs(lane - k) <= rng.integers(1, 4))[None, :]
    gusts *= 1 - 0.8 * hit * np.exp(-(((Y - g - 0.08 * X) / w) ** 2))
along = np.clip(1 - Y, 0, 1) ** 1.2 * gusts
save("WindSweep", across[None, :] * along)
