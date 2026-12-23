# python guides.py <folder>  -> layout.png (every piece flat, in its cloth's colour) and edges.png (ivory = sticks out, red = folds in)
import json, sys, os
from PIL import Image, ImageDraw, ImageFilter
D = sys.argv[1]; N = 2048; J = json.load(open(D+'/islands.json')); U = json.load(open(D+'/uv.json')); names = J['names']
C = dict(coat=(58,60,68), lining=(120,26,42), edge=(48,50,57), hem=(48,50,57), edge2=(92,94,102), lapel=(66,68,77), velvet=(26,26,31), velvetback=(26,26,31), flap=(66,68,77),
  sleeve=(58,60,68), sleevetop=(58,60,68), jacketcuff=(92,94,102), shirtcuff=(236,234,226), waistcoat=(104,106,115), shirt=(236,234,226), club=(246,245,240), knot=(122,24,40), tie=(122,24,40),
  button=(38,36,38), coatbutton=(24,24,26), chain=(222,170,62), welt=(88,90,98))
col = lambda n: C[n] if n in C else C[n[:-1]]
px = lambda u, v: (u*N, (1-v)*N)
def base():
    im = Image.new('RGB', (N, N), (136, 128, 134)); d = ImageDraw.Draw(im)
    for uv, k in U['T']:
        q = [px(*p) for p in uv]; d.polygon(q, fill=col(names[k])); d.line(q+[q[0]], fill=col(names[k]), width=2)
    return im
L = base(); L.save(D+'/layout.png'); G = base(); d = ImageDraw.Draw(G)
for u0, v0, u1, v1, convex, a in U['E']: d.line([px(u0, v0), px(u1, v1)], fill=(250, 240, 208) if convex else (196, 44, 40), width=7 if a > .9 else 4)
G.save(D+'/edges.png')
m = Image.new('L', (N, N)); d = ImageDraw.Draw(m)
for uv, k in U['T']: d.polygon([px(*p) for p in uv], fill=255)
m.save(D+'/mask.png'); print('covered', round(sum(m.histogram()[128:])/N/N*100, 1), '% of the sheet;', len(U['E']), 'guide edges')
