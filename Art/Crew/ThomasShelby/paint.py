# python paint.py <folder>  -> color.png (1024): the cloth painted by code on the UV sheet: weave per garment, light on the
# edges that stick out and shade in the folds (uv.json), seams and stitches. A Google Flow painting can replace color.png as is.
import json, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
D = sys.argv[1]; N = 2048; J = json.load(open(D+'/islands.json')); U = json.load(open(D+'/uv.json')); names = J['names']; S = N/J['W']   # px per stud
rng = np.random.default_rng(7); px = lambda u, v: (u*N, (1-v)*N)
ids = Image.new('L', (N, N), 255); d = ImageDraw.Draw(ids)
for uv, k in U['T']:
    q = [px(*p) for p in uv]; d.polygon(q, fill=k); d.line(q+[q[0]], fill=k, width=3)
ID = np.array(ids); yy, xx = np.mgrid[0:N, 0:N].astype('f')
def noise(cell):
    n = max(2, int(N/cell)); return np.asarray(Image.fromarray((rng.random((n, n))*255).astype('u1')).resize((N, N), Image.BICUBIC), 'f')/255-.5
def blur(a, r): return np.asarray(Image.fromarray(np.clip(a*255, 0, 255).astype('u1')).filter(ImageFilter.GaussianBlur(r)), 'f')/255
def herring(w, p):                                                     # w: width of a column, p: thread pitch (px)
    col = np.floor(xx/w); dirn = np.where(col % 2 == 0, 1, -1); return np.sin((yy+dirn*(xx % w))*2*np.pi/p)
big, mid, fine = noise(260), noise(70), noise(5)
# one fabric at a time, only on its own pixels (all of them at once took over 1 GB)
def weave_of(n):
    base = n[:-1] if n in ('coatL', 'coatR', 'waistcoatL', 'waistcoatR') else n
    if base in ('coat', 'sleeve', 'sleevetop', 'edge', 'hem'): return (43, 44, 53), lambda: herring(20, 9)*.10, .10
    if base in ('lapel', 'flap'): return (49, 50, 60), lambda: herring(20, 9)*.10, .10
    if base in ('waistcoat', 'edge2', 'jacketcuff', 'welt'): return (92, 93, 102), lambda: herring(15, 8)*.13, .10
    if base == 'lining': return (126, 27, 44), lambda: np.sin(xx/38+3*big)*.12, .12
    if base in ('velvet', 'velvetback'): return (27, 27, 33), lambda: noise(16)*.5, .25
    if base in ('shirt', 'club', 'shirtcuff'): return (236, 234, 226), None, .03
    if base in ('tie', 'knot'): return (128, 24, 42), lambda: np.sin((xx+yy)*2*np.pi/26)*.10, .10
    if base == 'chain': return (226, 172, 62), lambda: np.sin(yy*2*np.pi/18)*.30, .10
    return {'button': (44, 41, 43), 'coatbutton': (28, 27, 29)}[base], None, .10
img = np.full((N, N, 3), 40, 'f'); inside = ID < 255; shade = .07*mid+.05*fine
for k, n in enumerate(names):
    c, w, var = weave_of(n); m = ID == k; f = 1+var*big[m]+shade[m]+(w()[m] if w else 0); img[m] = f[:, None]*np.array(c, 'f')
# soft shade towards the rim of each piece, so pieces separate at a distance
rim = blur(inside.astype('f'), 16); img *= (0.80+.20*np.clip((rim-.5)*2.2, 0, 1))[..., None]
# edges: uneven brush, light where it sticks out, dark where it folds in
hi, lo = Image.new('L', (N, N)), Image.new('L', (N, N)); dh, dl = ImageDraw.Draw(hi), ImageDraw.Draw(lo)
for u0, v0, u1, v1, convex, a in U['E']: (dh if convex else dl).line([px(u0, v0), px(u1, v1)], fill=255, width=9 if a > .8 else 6)
press = np.clip(.75+1.5*mid+.8*noise(28), .15, 1.3); H, L = blur(np.asarray(hi, 'f')/255, 4)*press, blur(np.asarray(lo, 'f')/255, 9)
dark = img.mean(-1) < 170; img += (np.where(dark, 27, 8)*H)[..., None]*np.array((1, .98, .94)); img *= (1-.38*L)[..., None]
# soft folds in the skirt and at the elbow
box = lambda n: [v*N for v in J['pos'][n]]
def fold(n, f):
    m = ID == names.index(n); x, y, w, h = box(n); img[m] *= (1+f((xx-x)/w, (yy-y)/h))[m][:, None]
for n in ('coatL', 'coatR', 'lining'): fold(n, lambda u, v: .16*np.clip((v-.55)/.45, 0, 1)*np.sin(u*26+2*big)+.05-.13*v)
fold('sleeve', lambda u, v: .10*np.exp(-((v-.56)/.07)**2)*np.sin(v*95+u*7)+.05-.12*v)
for n in ('waistcoatL', 'waistcoatR'): fold(n, lambda u, v: .07*np.sin(v*17+u*5)*np.clip(v-.25, 0, 1)+.04-.1*v)
# stitching a little inside the rims of the tailored pieces
def stitch(n, off, c):
    m = Image.fromarray(((ID == names.index(n))*255).astype('u1')).filter(ImageFilter.GaussianBlur(off)); a = np.asarray(m, 'f')/255
    line = (np.abs(a-.80) < .035)*((np.floor((xx+yy)/9) % 2) == 0)*(ID == names.index(n)); img[line] = img[line]*.45+np.array(c)*.55
for n in ('coatL', 'coatR', 'lapel', 'flap'): stitch(n, 14, (92, 95, 108))
for n in ('waistcoatL', 'waistcoatR'): stitch(n, 13, (70, 71, 80))
stitch('club', 10, (205, 202, 192))
# bleed the paint past every piece so no seam shows when it is seen small
rgb = np.clip(img, 0, 255).astype('u1'); out = rgb.copy(); have = inside.copy()
for _ in range(14):
    for ax, s in ((0, 1), (0, -1), (1, 1), (1, -1)):
        r, hr = np.roll(out, s, ax), np.roll(have, s, ax); m = hr & ~have; out[m] = r[m]; have |= m
Image.fromarray(out).resize((1024, 1024), Image.LANCZOS).save(D+'/color.png'); print('painted', D+'/color.png')
