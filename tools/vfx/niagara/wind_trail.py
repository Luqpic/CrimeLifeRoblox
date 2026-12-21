# The sprint and roll wind-line trail (2026-12-21 late; developer: "When i sprint, the lines need to be stright"; the roll
# reference's long white ribbons). A Trail texture: across (x) a thin bright core with a soft falloff; along (y, the
# trail's length, head at the top) full at the head fading to nothing at the tail, with two thin gaps so it reads as
# streaming wind lines, not a solid ribbon. White, tinted by the Trail's Color.  .venv/bin/python wind_trail.py
import numpy as np
from PIL import Image

W, H = 128, 512
x = (np.arange(W) + 0.5) / W * 2 - 1  # -1..1 across
y = (np.arange(H) + 0.5) / H  # 0 head .. 1 tail
core = np.exp(-(x / 0.16) ** 2)  # the hot line
soft = 0.45 * np.exp(-(x / 0.55) ** 2)  # the wisp round it
across = np.clip(core + soft, 0, 1)
along = (1 - y) ** 1.4
for g, w in ((0.38, 0.025), (0.62, 0.03)):  # two short breaks
    along *= 1 - 0.85 * np.exp(-((y - g) / w) ** 2)
a = np.clip(across[None, :] * along[:, None], 0, 1)
img = np.zeros((H, W, 4), dtype=np.float32)
img[..., :3] = 1.0
img[..., 3] = a
Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save("sheets/WindTrail.png")
print("sheets/WindTrail.png", a.mean())
