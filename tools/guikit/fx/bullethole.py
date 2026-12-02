"""Bullet hole decal (2026-12-02, combat brief "bullet-hole decals on world geometry"): a cartoon hole in the kit style,
chipped light rim, dark core, 64 x 64 box rendered at 4x (256 px, transparent). usage: python3 bullethole.py"""
import subprocess, os, math, random
random.seed(7)
def ring(cx, cy, r, jag, n=14):
    pts = []
    for i in range(n):
        a = i / n * math.tau
        rr = r * (1 + random.uniform(-jag, jag))
        pts.append(f"{cx + rr * math.cos(a):.1f},{cy + rr * math.sin(a):.1f}")
    return "M" + " L".join(pts) + " Z"
body = (f'<path d="{ring(32, 32, 22, 0.22, 16)}" fill="#C9C1AE" fill-opacity="0.85" stroke="#0B0E1C" stroke-width="2.5" stroke-linejoin="round"/>'
        f'<path d="{ring(32, 32, 13, 0.18, 12)}" fill="#3A3430" stroke="#0B0E1C" stroke-width="3" stroke-linejoin="round"/>'
        f'<path d="{ring(32, 32, 7, 0.12, 10)}" fill="#0B0E1C"/>'
        ''.join(f'<path d="M{32 + 19 * math.cos(a):.1f} {32 + 19 * math.sin(a):.1f} L{32 + 26 * math.cos(a):.1f} {32 + 26 * math.sin(a):.1f}" stroke="#0B0E1C" stroke-width="2.2" stroke-linecap="round"/>' for a in (0.5, 2.3, 3.6, 5.2)))
CHROME = "/Applications/Google Chrome Dev.app/Contents/MacOS/Google Chrome Dev"
here = os.path.dirname(os.path.abspath(__file__))
html = os.path.join(here, "BulletHole.html")
open(html, "w").write('<!doctype html><html><head><style>html,body{margin:0;background:transparent}</style></head><body>'
    f'<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 64 64">{body}</svg></body></html>')
png = os.path.join(here, "BulletHole.png")
subprocess.run([CHROME, "--headless", "--disable-gpu", "--hide-scrollbars", f"--screenshot={png}", "--window-size=256,256",
    "--default-background-color=00000000", "file://" + html], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
print(os.path.getsize(png))
