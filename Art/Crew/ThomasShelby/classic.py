# python classic.py <folder>  -> shirt.png, pants.png: classic 585x559 templates in the coat's own suit cloth (worn under TommyCoat)
import sys
import numpy as np
from PIL import Image
D = sys.argv[1]; W, H = 585, 559; yy, xx = np.mgrid[0:H, 0:W].astype('f'); rng = np.random.default_rng(7)
TORSO = [(231, 74, 128, 128), (165, 74, 64, 128), (361, 74, 64, 128), (427, 74, 128, 128)]       # front, right, left, back
LIMB = {'F': [(217, 355), (308, 355)], 'B': [(85, 355), (440, 355)], 'S': [(19, 355), (151, 355), (374, 355), (506, 355)]}   # 64x128 each
TOPS, SOLES = [(217, 289), (308, 289)], [(217, 485), (308, 485)]                                 # 64x64 each
grain = rng.random((H, W))-.5
col = np.floor(xx/6); weave = np.sin((yy+np.where(col % 2 == 0, 1, -1)*(xx % 6))*2*np.pi/3.5)
def new(): return np.zeros((H, W, 4), 'f')
def fill(a, x, y, w, h, c, f=None):
    s = np.s_[y:y+h, x:x+w]; k = 1+.05*grain[s] if f is None else f[s]
    a[s][..., :3] = np.array(c, 'f')*k[..., None]; a[s][..., 3] = 255
suit = 1+.09*weave+.06*grain; SUIT, BOOT, SHIRT, COAT = (80, 81, 90), (27, 25, 26), (236, 234, 226), (43, 44, 53)
p = new()
for x, y, w, h in TORSO: fill(p, x, y+66, w, h-66, SUIT, suit); p[y+66:y+69, x:x+w, :3] *= .6       # waistband
fill(p, 231, 204, 128, 64, SUIT, suit)
for side, spots in LIMB.items():
    for x, y in spots:
        fall = suit*(1.05-.16*(yy-y)/128); fill(p, x, y, 64, 104, SUIT, fall)
        if side != 'S': p[y:y+102, x+31:x+33, :3] *= 1.22; p[y:y+102, x+33:x+35, :3] *= .80          # pressed crease
        else: p[y:y+102, x+32, :3] *= .72                                                          # side seam
        p[y+100:y+104, x:x+64, :3] *= .66; fill(p, x, y+104, 64, 24, BOOT)                          # hem over the half boot
        p[y+124:y+128, x:x+64, :3] *= .5
        if side == 'F': p[y+113:y+115, x+4:x+60, :3] *= 2.1; p[y+105:y+112:3, x+24:x+40, :3] *= 2.4  # cap toe, laces
for x, y in TOPS: fill(p, x, y, 64, 64, SUIT, suit)
for x, y in SOLES: fill(p, x, y, 64, 64, (18, 17, 18))
s = new()
for x, y, w, h in TORSO: fill(s, x, y, w, h, SHIRT)
fill(s, 231, 8, 128, 64, SHIRT)
for spots in LIMB.values():
    for x, y in spots:                                                                              # coat cloth under the coat's sleeve (nothing
        fill(s, x, y, 64, 78, COAT); fill(s, x, y+78, 64, 22, SHIRT); s[y+92:y+94, x:x+64, :3] *= .84  # white can peep through), then the cuff; hand bare
for x, y, w, h in TORSO: s[y+66:y+128, x:x+w, 3] = 0                                              # the shirt draws over the trousers: let their waist show
for x, y in TOPS: fill(s, x, y, 64, 64, COAT)
for x, y, w, h in TORSO[1:]: fill(s, x, y, w, 66, COAT)
fill(s, 231, 8, 128, 64, COAT)
for n, a in (('shirt', s), ('pants', p)):
    Image.fromarray(np.clip(a, 0, 255).astype('u1'), 'RGBA').save(f'{D}/{n}.png')
assert p[355+60, 217+10, 3] == 255 and s[355+120, 217+10, 3] == 0 and p[80, 240, 3] == 0 and s[80, 240, 0] > 200 and s[360, 220, 0] < 60            # legs covered, hands bare, chest left to the shirt
b = Image.new('RGB', (W*2+10, H), (150, 170, 190))
for i, n in enumerate(('shirt', 'pants')): q = Image.open(f'{D}/{n}.png'); b.paste(q, (i*(W+10), 0), q)
b.save(sys.argv[2]); print('ok')
