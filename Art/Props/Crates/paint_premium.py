# The purple and gold chest's paint (run inside paint.py). Flat facets, colours sampled from ../../GUIIcons2/raw/CratePremium.jpg.
INK = '0B0A17'
purple = part('Body_shell', 'Lid_shell'); gem = PIX['Lid_gem']; gold = ~purple & ~gem
front = ny < 0; f = np.where(front, x, -x)     # the back is the front turned round
def by_normal(sel, table):
    """each facet takes the colour of the nearest direction in the table"""
    d = np.array([t[0] for t in table], float); d /= np.linalg.norm(d, axis=1)[:, None]; c = np.array([hexc(t[1]) for t in table])
    ix = np.nonzero(sel)[0]; C[ix] = c[np.argmax(N[ix] @ d.T, axis=1)]
Nf = N.copy(); _n = N; N = np.stack([np.where(front, nx, -nx), -np.abs(ny), nz], 1)   # mirrored directions: light from the front left
by_normal(gold, [((0, 0, 1), 'FDD036'), ((0, -.67, .74), 'FEDF55'), ((0, -.98, .2), 'FAC42C'), ((0, -1, 0), 'FAC42C'), ((1, 0, 0), 'D77921'), ((-1, 0, 0), 'D77921'),
                 ((0, 0, -1), 'A04A18'), ((0, -.6, -.7), 'C3621D')])
N = _n
sideF = np.abs(nx) > .9
F_ = gold & (np.abs(ny) > .9)

# ---- slanted pieces
diag = gold & ~sideF & (np.abs(nx) > .25)
FT = PIX['Body_feet']; inner = nx * np.sign(x) < -.25
put(FT & inner & (np.abs(ny) < .9), 'D77921'); put(FT & inner & (nz > .2), 'FA9C1A'); put(FT & inner & (nz > .2) & (np.abs(ny) > .3) & np.where(front, nx < 0, nx > 0), 'FEE065')
put(FT & (np.abs(nx) > .3) & (nz > .3) & ~inner, np.where((y < 0)[:, None], hexc('FA971C'), hexc('B85821'))); put(FT & (np.abs(ny) > .3) & (nz > .3) & ~inner & (np.abs(nx) < .3), 'FEE065')
iny = FT & (ny * np.sign(y) < -.25); put(iny, 'B85821')
put(part('Body_railX') & (nz > .3), 'FBB72F'); put(part('Body_railY') & (nz > .3), 'B45822')
RX = part('Body_railX')
hi = RX & (nz > .3); put(hi, hexc('FBB02E') + (hexc('FEE065') - hexc('FBB02E')) * ss(-1.0, .6, f)[:, None])
put(RX & (f < -1.30) & (np.abs(ny) > .5), 'F4941E')
put(RX & (np.abs(ny) > .9) & (z > .49 - .05 * ss(-.9, 1.3, f)), 'FEDF62')

# ---- feet: light upright edge, wide at the top
u = 2.40 - np.abs(x)
put(FT & F_ & (ny * y > 0) & (u < .11 * np.clip((z - .02) / .75, 0, 1)), 'FEE065')

# ---- posts: the band's shadow, a light wedge on the outer edge
PO = PIX['Body_posts']
put(PO & F_ & (f > 0) & (np.abs(x) > 2.29 - .13 * np.clip(np.minimum((z - .9) / .6, (1.95 - z) / .45), 0, 1)), 'FEDC60')
put(PO & F_ & (f < 0) & (np.abs(x) > 2.29 - .11 * np.clip(np.minimum((z - .9) / .9, (2.02 - z) / .12), 0, 1)), 'FEDC60')
put(PO & F_ & (z > 1.99 - .03 * f / 2), 'FC981B'); put(PO & sideF & (z > 2.06), 'C2661F')
put(PO & (nx * np.sign(x) < -.9), 'D87A22')
put(PO & (np.abs(ny) > .9) & (ny * np.sign(y) < 0), 'B65722')

# ---- the two bands: a light wedge on the top edge, widest at the corners; light corners; the lock's shadow beside it
for n, t in (('Body_band', 2.59), ('Lid_band', 3.01)):
    b = PIX[n] & F_; h = .15 * np.clip((np.abs(x) - .95) / 1.35, 0, 1)
    put(b & (z > t - h), 'FEE16A')
    put(b & (2.45 - np.abs(x) < .02 + .09 * np.clip((z - t + .34) / .34, 0, 1)), 'FEE482')
    put(b & front & (x > .78) & (x < 1.02), 'F4951E')
    put(PIX[n] & ~sideF & (nz > .3) & (nz < .97), 'FEE16A')
LB = PIX['Lid_band']; put(LB & (nz > .97), 'FDD438'); put(part('Body_band', 'Lid_band') & (np.abs(nx) > .3) & (np.abs(ny) < .3) & (np.abs(nz) > .2), 'D77921')

# ---- arched end frames
FR = PIX['Lid_frames']; fx = np.abs(x); out_ = np.where(f > 0, 2.44 - fx, fx - 1.9)   # from each frame's right-hand edge
low = FR & (np.abs(ny) > .9) & (z > 3.02); wed = .17 * np.clip((z - 3.0) / .85, 0, 1)
put(low & (out_ < wed), 'FDE782')
kn = FR & (nz > .4) & (nz < .95) & (np.abs(ny) > .3); put(kn, 'FFE883')
t = (z - 3.87) / .71; put(kn & (f > 0) & (t > .20 + .1 * (fx - 1.9)) & (fx - 1.9 > .10 * (1 - t)) & (2.44 - fx > .30 * (1 - t) - .02), 'FEDF53')
put(kn & (f < 0) & (t > .82), 'FEE070')
put(FR & (np.abs(nx) > .9) & (nx * np.sign(x) < 0), 'D77921')
rec = FR & (np.abs(nx) < .5) & (fx > 2.2) & (np.abs(y) < 1.32) & (z < 4.23) & (z > 3.07) & ((ny * y < -1e-3) | (nz * (3.5 - z) > .2))
put(rec, 'B4551F'); put(rec & (nz < -.9), '9C4518')

# ---- purple
put(purple, '7A2CE0'); put(purple & sideF, '4C1690')
LS = PIX['Lid_shell']; sl = LS & (nz > .4) & (nz < .95); put(LS & (nz > .95), '8A3CEA')
put(sl, '9F51FC'); put(sl & ((z - 3.80) / .62 > (f + 1.25) / 1.6), 'AB5CFD')
e = f + 1.9                                       # the left frame's cast shadow
put(LS & (nz > .95) & (e < .20), '6A2BB8'); put(sl & (e < .20), '783BBD'); put(LS & (np.abs(ny) > .9) & (e < .20), '571E9C')
BS = PIX['Body_shell'] & (np.abs(ny) > .9) & (KL == 0)
put(BS & ((f < -1.87 + .20) | (z > 2.045 - .16)), '521C96')
s1 = BS & front & (x > 0) & (x < 1.10) & (z > 1.30 + np.abs(x - .30) * np.where(x > .30, .42, 1.6)) ; put(s1, '521C96')

# ---- lock plate and gem
PL = PIX['Lid_plate']; pf = PL & (ny < -.95)
put(PL & ~pf & (nx > .3) & (np.abs(ny) < .3), 'C2601D'); put(PL & ~pf & (nx < -.3) & (np.abs(ny) < .3), 'E08A26')
put(PL & ~pf & (nz > .3) & (np.abs(ny) < .3), 'FCD83A'); put(PL & ~pf & (nz < -.3), 'C3621D')
cham = PL & (ny < -.3) & (ny > -.95); put(cham & (np.abs(nx) < .3), 'FEE370'); put(cham & (nx < -.3), 'FEEA8C'); put(cham & (nx > .3), 'FCA62A'); put(PL & ~pf & (nx > .3) & (nz > .3) & ~cham, 'FC9E1B'); put(PL & ~pf & (nx < -.3) & (nz > .3) & ~cham, 'FEE788')
put(pf & (x < -.76 + .13 * np.clip((z - 1.95) / .5, 0, 1)), 'FEE788')
def hexd(px, pz, w, t_, s_, b_):
    """distance outside the gem's six sides, minus inside"""
    pts = np.array([(0, b_), (w, s_[1]), (w, s_[0]), (0, t_), (-w, s_[0]), (-w, s_[1])]); d = np.full(len(px), -9.)
    for i in range(6):
        a, b = pts[i], pts[(i + 1) % 6]; e_ = b - a; d = np.maximum(d, ((px - a[0]) * e_[1] - (pz - a[1]) * e_[0]) / np.hypot(*e_))
    return d
G = (.45, 3.24, (2.94, 2.23), 1.96)
put(pf & (hexd(x - .06, z + .07, *G) < .08), 'F5981E'); put(pf * line(hexd(x, z, *G), .075), '20316E')
gt = gem & (ny < -.97); ang = np.degrees(np.arctan2(z - 2.6, x))
put(gem, '49BAFA'); gn = gem & ~gt
for test, col in ((nz > .15, None), (nz < -.15, None)): pass
put(gn & (nx < 0) & (nz > .15), '98E2FD'); put(gn & (nx > 0) & (nz > .15), '40B6FC'); put(gn & (nx > .2) & (np.abs(nz) <= .15), '347DCA')
put(gn & (nx > 0) & (nz < -.15), '233682'); put(gn & (nx < 0) & (nz < -.15), '337BC6'); put(gn & (nx < -.2) & (np.abs(nz) <= .15), '5CC4FB')
put(gt, '4ABBFF'); put(gt & (x < (z - 3.03) * .53), 'C3EEFC')
put(gem & ~gt & (y > -2.392), '20316E')

# ---- ink where parts meet; the groove between the bands is all ink
for n in NAMES:
    if n == 'Lid_gem': continue
    skip = {'Lid_frames': ['Lid_band'], 'Lid_band': ['Lid_frames'], 'Lid_plate': ['Lid_gem']}.get(n, [])
    j = joints(n, skip); put(PIX[n] * line(segdist(PIX[n], j), .046), INK)
    if n in ('Body_shell', 'Body_railX', 'Body_railY', 'Body_band'):   # beside and under a raised piece, up to its ink shell
        fr_ = PIX[n] & (np.abs(ny) > .3) & ~inside; sd_ = PIX[n] & (np.abs(nx) > .3) & (np.abs(ny) < .3) & ~inside
        for m_, sh_ in ((fr_ & front, (.07, 0, .045)), (fr_ & ~front, (-.07, 0, .045)), (sd_, (0, -.10, .045))):
            put(m_ * line(segdist(m_, j, sh_), .05), INK)
ub = ~inside & (np.abs(nz) < .5)      # the band hides what is right under it: the line reaches down to where it shows
put(PO & ub & (z > 2.245 - np.where(sideF, .15, .11)), INK); put(PIX['Body_shell'] & ub & (z > 2.245 - np.where(sideF, .30, .19)), INK)
put(part('Body_band', 'Lid_band') & (ny < -.3) & (np.abs(np.abs(x) - .76) < .07), INK)   # beside the lock plate
put(part('Body_band', 'Lid_band') & (np.abs(z - 2.635) < .046) & (KL == 0), INK)

# ---- inside, underneath, rim; occlusion last, lighter than on the wood: the picture is flat
put(inside & purple, '2A0C55'); put(inside & gold, '7A4312'); put(rim & purple, '6A2BC4'); put(rim & gold, 'E8A52A')
k = np.where(inside, .25 + .75 * AO, np.where(gold, .66, .56) + np.where(gold, .34, .44) * np.clip(AO / .9, 0, 1) ** 1.2); k = np.where(rec, np.maximum(k, .92), k)
C *= 1 - (1 - k)[:, None] * np.where(gold[:, None], [.45, 1.0, 1.0], [.95, 1.0, .72])   # gold darkens to orange, purple to deep purple
