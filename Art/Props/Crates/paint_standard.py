# The wooden crate's paint (run inside paint.py). Colours sampled from ref/standard_from_picture.png.
INK = '0B0A17'
wood = part('Body_planks', 'Body_posts', 'Body_railX', 'Body_railY', 'Lid_planks', 'Lid_blocks', 'Lid_railX', 'Lid_railY')
steel = part('Body_straps', 'Lid_straps', 'Body_band', 'Lid_band', 'Lid_plate')
planks = part('Body_planks', 'Lid_planks'); railX = part('Body_railX', 'Lid_railX'); railY = part('Body_railY', 'Lid_railY')
posts = part('Body_posts', 'Lid_blocks'); lidw = z > 2.94
U = np.where(sy, x, np.where(top | bot, x, y)); V = np.where(top | bot, y, z)

# ---- wood: a colour per direction, then per board
put(wood & top, 'DF9546'); put(wood & sx, 'A86337'); put(wood & sy, '874629')
put(wood & sy & ~lidw, '7E4129'); put(posts & sx & ~lidw, 'B06B39')
put(wood & (np.abs(nz) <= .6) & ~sx & ~sy, 'C07A40')
pt = PIX['Lid_planks'] & top
put(pt, 'C97A40'); put(pt & (y < .6), 'E19D50'); put(pt & (y < -.38), 'C47C45')
px = PIX['Body_planks'] & sx
put(px, 'A5613A'); put(px & (y < .76), 'AB6538'); put(px & (y < -.5), 'A05C36')
# grain: soft two-tone streaks along each board
gx = railX | pt | (part('Lid_blocks') & top); gz = (planks & ~lidw & ~top) | (posts & ~lidw) ; gy = railY
q = np.where(gx[:, None], P * [.55, 5.5, 5.5], np.where(gy[:, None], P * [5.5, .55, 5.5], P * [5.5, 5.5, .5]))
s1 = noise(q + 11, 1.0); s2 = noise(q * 1.9 + 31, 1.0)
mul(wood * ss(.60, .64, s1), .90); mul(wood * ss(.70, .73, s2), .93); put(wood * ss(.36, .32, s1), C * 1.07)

# ---- worn light edges: on the chamfers, ragged where they run out on the face
# (lit from above and the left as in the picture: tops and upright corners; under edges stay dark)
wob = noise(P, 2.2) * .7 + noise(P + 9, 7.0) * .3
for n in ('Body_posts', 'Body_railX', 'Body_railY', 'Lid_blocks', 'Lid_railX', 'Lid_railY'):
    out = lambda k: (abs(EA[k] + EB[k])[0] > 4.25 or abs(EA[k] + EB[k])[1] > 3.72)
    up = creases(n, lambda k: out(k) and (EN[k, 2] > .3 or EN[k, 5] > .3) and (EA[k, 2] > 3.7 or .5 < EA[k, 2] < .8))
    d = segdist(PIX[n] & ~inside, up); w = .006 + .055 * ss(.42, .85, wob)
    rail = n.startswith('Body_rail')
    put(PIX[n] * line(d, w), 'F0B65F' if not rail else np.where(sy[:, None], hexc('BE8A5C'), hexc('D29E68')))
c1 = posts & ~inside & (np.abs(nx) > .8) & (np.abs(ny) > .2) & (np.abs(nz) < .3); c2 = posts & ~inside & (np.abs(ny) > .8) & (np.abs(nx) > .2) & (np.abs(nz) < .3)
put(c1, 'C98445'); put(c1 & (2.0 * noise(P * [0, 0, 1], 1.7) + (np.abs(y) - 1.87) * 9 > 1.05), 'EFB060'); put(c2, '9A5631')
ch = wood & ~inside & (nz > .25) & (nz < .97) & (z > 3.8); put(ch, 'F0B65F', .55)

# ---- shadow under the band, hard edged as drawn
zb = 2.57 - (.30 + .12 * planks) - .05 * np.sin(U * 5) * planks
sh = wood & ~lidw & (np.abs(nz) < .6) & ~inside; mul(sh * ss(-.012, .012, z - zb), .64)

# ---- pen strokes: the ones in the picture, and their like on the unseen sides
L_ = wood & sx; F_ = wood & sy; T_ = wood & top
def both(sel, U, V, a, b, *r, **k):
    for m, s in ((sel & ((nx if sel is L_ else ny) < 0), 1), (sel & ((nx if sel is L_ else ny) > 0), -1)):
        pen(m, U * s, V, a, b, *r, **k)
BP, BO, LB = PIX['Body_planks'], PIX['Body_posts'], PIX['Lid_blocks']
for a, b, w, bow in [((.50, 2.25), (.55, 1.0), .020, .03), ((.10, 2.0), (.16, .75), .022, -.05), ((-.02, 2.05), (.02, 1.25), .030, .04), ((-.20, 1.7), (-.14, .72), .018, .05),
                     ((1.02, 2.2), (1.08, .8), .022, .03), ((.90, 1.6), (.86, .75), .026, -.02), ((-.72, 1.9), (-.68, .9), .018, .02), ((-1.02, 1.5), (-1.08, .7), .018, .02)]:
    both(L_, y, z, a, b, w * .8, bow)
for a, b, w, bow in [((-1.72, 2.3), (-1.66, .5), .018, .05), ((-1.50, 2.0), (-1.55, .3), .014, -.02), ((1.62, 2.2), (1.68, .9), .016, .03), ((1.80, 1.2), (1.76, .15), .018, .03),
                     ((1.0, .42), (-.4, .40), .014, .02), ((.9, .22), (.1, .24), .016, -.01), ((-.3, .5), (-1.15, .5), .016, .02), ((-.5, .18), (-1.2, .20), .012, .01),
                     ((.8, 3.72), (-.9, 3.70), .013, .03), ((-.1, 3.5), (-1.2, 3.48), .018, .02), ((1.2, 3.52), (.4, 3.55), .016, .02)]:
    both(L_, y, z, a, b, w, bow)
for a, b, w, bow in [((-2.0, 2.2), (-1.92, .9), .020, .04), ((-1.62, .95), (-1.74, .12), .024, -.02), ((-1.74, 1.0), (-1.86, .15), .020, .02), ((-1.90, .7), (-1.98, .1), .016, .0),
                     ((1.78, 2.3), (1.86, 1.0), .026, .04), ((1.98, 2.0), (2.0, .5), .018, -.03), ((1.72, 1.0), (1.76, .2), .016, .02),
                     ((-.75, .46), (.7, .44), .016, .02), ((-.55, .22), (.85, .25), .014, -.02), ((.05, 2.0), (.10, .8), .016, .03), ((.55, 1.9), (.5, .8), .014, .02), ((-.62, 2.1), (-.66, .8), .014, .02),
                     ((-.85, 3.62), (.85, 3.68), .020, .02), ((-.5, 3.42), (.9, 3.45), .024, -.02), ((.1, 3.8), (.9, 3.8), .016, .01),
                     ((-2.09, 2.45), (-2.10, .9), .016, .015), ((-2.08, .85), (-2.12, .06), .020, -.01), ((-2.08, 3.86), (-2.09, 3.3), .018, .0), ((-2.05, 3.62), (-1.62, 3.78), .020, .01), ((-2.0, 3.50), (-1.72, 3.60), .014, .0), ((1.7, 3.55), (2.08, 3.66), .022, .01), ((1.62, 3.42), (1.95, 3.50), .014, .0)]:
    both(F_, x, z, a, b, w, bow)
for a, b, w, bow in [((-.55, 1.10), (.75, 1.12), .012, .03), ((-.1, .85), (.8, .84), .012, -.02), ((-.45, .30), (-.05, .34), .016, .01), ((-.2, -.02), (.62, .16), .024, -.03),
                     ((.05, -.16), (.95, -.10), .026, .02), ((.0, -.60), (.95, -.66), .020, .02), ((-.3, -.85), (.9, -.92), .022, .03), ((-.75, -1.12), (.4, -1.15), .016, -.01), ((.2, .5), (.9, .47), .012, .0)]:
    pen(T_ & PIX['Lid_planks'], x, y, a, b, w, bow)
for a, b, w, bow in [((-.7, -1.62), (.2, -1.58), .012, .01), ((.1, -1.75), (.85, -1.72), .014, .0), ((-.5, 1.66), (.6, 1.62), .013, .02)]:
    pen(T_ & PIX['Lid_railX'], x, y, a, b, w, bow)
for a, b, w, bow in [((-1.92, .9), (-1.9, -.3), .012, .03), ((-2.05, .1), (-2.04, -1.0), .014, .0), ((1.95, 1.0), (1.93, -.2), .012, .02), ((1.8, -.4), (1.82, -1.1), .014, .0)]:
    pen(T_ & PIX['Lid_railY'], x, y, a, b, w, bow)

# ---- plank gaps (pen lines on the flat planks, a dark core and a worn light lip)
def gap(sel, d, w=.026):
    put(sel * line(np.abs(d - .045), .018), C * 1.14); put(sel * line(np.abs(d + .010 * np.sin(z * 4 + x * 3)), w), INK)
for yy in (.6, -.38): gap(pt, y - yy, .028)
for yy in (.76, -.5): gap(px, np.where(nx < 0, y, -y) - yy)
for xx in (-.27, .30): gap(PIX['Body_planks'] & sy, np.where(ny < 0, x, -x) - xx, .020)

# ---- halftone in the shade
fx = PIX['Body_planks'] & sx & ~inside; yy = np.where(nx < 0, y, -y)
dots(fx, y, z, np.maximum(ss(.34, 0, 1.30 - yy), ss(-.52, -1.35, yy) * .9), INK, al=.85)
fy = PIX['Body_planks'] & sy & ~inside
dl = np.hypot(np.maximum(np.abs(x - .26) - .40, 0), np.maximum(np.abs(z - 1.74) - .36, 0))
dots(fy & (ny < 0), x, z, np.maximum(ss(.46, .02, dl) * .85, ss(.22, 0, 2.57 - z) * .8), INK, al=.9)
dots(fy & (ny > 0), x, z, ss(.55, 0, 2.57 - z), INK, al=.85)
dots((posts | part('Body_straps')) & ~lidw & (sy | sx) & ~inside, U, z, ss(.40, .02, 2.57 - z) * np.where(sy, .8, .0), INK, pitch=.085, al=.8)
dots(pt, x, y, np.maximum(ss(.24, 0, np.abs(np.abs(x) - 0.95 + .0)), 0) * .8, '3A1A0C', pitch=.075, al=.55)

# ---- steel
ST = part('Lid_straps', 'Body_straps'); BD = part('Lid_band', 'Body_band'); PL = PIX['Lid_plate']
put(steel, '56627A'); put(ST & top, '7E8996'); put(ST & sy, '4C566B'); put(ST & sy & ~lidw, '424D61'); put(ST & sx, '4A5463')
put(BD & sx, '5D6A7C'); put(BD & sy, '4A5267'); put(BD & ~sx & ~sy, 'A4B4C0'); put(PL & sy, '464E61')
# the straps' glint: hard diagonal patches, and a light bend
c0 = np.where(x < 0, -1.22, 1.22); gl = y - np.where(x < 0, -.42, -.10) + (x - c0) * .9
put(ST & top & (np.abs(gl) < .46), 'A6B7BD'); put(ST & top & (np.abs(gl + .10) < .24), 'BAC9C9')
put(ST & top & (y > .9), '76818E'); put(ST & top & (np.abs(np.abs(y) - 1.72) < .13), '909CA7')
bend = ST & lidw & ~sx & (nz > .2) & (nz < .97); put(bend, 'AEBAC0'); put(bend & (nz < .7), '8793A0')
put(ST & sy & lidw & (z > 3.62 + (x - c0) * .3), '6B778A')
put(ST & sy & ~lidw & (np.abs(z - .98 - (x - c0) * .55) < .13), '62708A'); put(ST & sy & ~lidw & (nz > .05), '6F7F97')
# the band: light patches, a light top edge and light corners
yb = np.where(nx < 0, y, -y); xb = np.where(ny < 0, x, -x)
put(BD & sx & (np.abs(yb - .62 - (z - 2.9) * 1.5) < .42) & (z < 2.98 + .10 * np.sin(yb * 6)), '78899A')
put(BD & sx & (np.abs(yb + .35 + (z - 2.9) * 1.2) < .10), '6A788B')
put(BD & sy & (np.abs(xb + 1.75 - (z - 2.9) * 1.4) < .16), '596379')
topz = z > 3.23 - .062 - .02 * noise(P, 3); put(BD & topz & (sx | sy), 'A9B9C6'); put(BD & topz & sy, '8F9DAE')
put(PIX['Lid_band'] & top, 'A9B9C6')
put(BD & (np.hypot(np.abs(x) - 2.32, np.abs(y) - 2.06) < .085 + .03 * noise(P, 6)) & (sx | sy), '8FA0B0')
for sgn in (1, -1):
    m = BD & sx & (nx * sgn < 0); W = y * sgn
    for a, b, w in [((1.35, 3.10), (.80, 2.88), .020), ((1.25, 2.93), (1.0, 2.80), .014), ((-.40, 3.14), (-1.0, 2.76), .020), ((.10, 3.02), (-.12, 2.92), .012), ((-1.5, 3.12), (-1.72, 2.9), .012)]: pen(m, W, z, a, b, w, .03, INK)
    m = BD & sy & (ny * sgn < 0); W = x * sgn
    for a, b, w in [((-2.08, 2.72), (-1.55, 3.06), .020), ((-1.92, 2.72), (-1.62, 2.90), .013), ((-.80, 2.80), (-.62, 2.98), .012), ((.66, 2.74), (.92, 3.02), .016), ((1.62, 2.86), (2.10, 3.12), .018), ((1.72, 2.76), (2.0, 2.92), .012)]: pen(m, W, z, a, b, w, .02, INK)
for x0, y0 in ((-1.25, 1.55), (-1.12, 1.35), (-1.24, -.92), (1.18, 1.15), (1.3, .95)):   # dents and scratches on the straps
    pen(ST & top, x, y, (x0 - .10, y0 + .14), (x0 + .08, y0 - .12), .022, .02, '2A313C'); pen(ST & top, x, y, (x0 + .02, y0 + .16), (x0 + .13, y0 - .04), .012, .0, '2A313C')
for x0, z0 in ((-1.22, 1.35), (1.2, 1.9), (-1.15, .35), (1.28, .4)): pen(ST & sy & ~lidw, x, z, (x0 - .16, z0 - .10), (x0 + .14, z0 + .12), .012, .01, '2A313C')
# the plate: light left and top edges
put(PL & sx, '39414F'); put(PL & (top | (nz > .3)), 'A9B9C2'); put(PL & sy & ((x < -.44 + .07) | (z > 3.44 - .06)), '8D9CAA')
put(PL & sy & (np.abs(z - 3.1 - (x) * .8) < .10) & (x < .2), '515B70')
# long edges in ink: thin where the side wall shows (the left, as in the picture), thick on the far side, which the wall hides
for n in ('Lid_straps', 'Body_straps'):
    k = creases(n, lambda k: abs(EA[k, 0] - EB[k, 0]) < 1e-3); near = [q for q in k if abs(abs(EA[q, 0]) - (1.49 if EA[q, 0] < 0 else .95)) < .02]
    put(PIX[n] * line(segdist(PIX[n], near), .016), INK); put(PIX[n] & ~sx & line(segdist(PIX[n] & ~sx, [q for q in k if q not in near]), .022).astype(bool), INK)
put(PIX['Lid_straps'] & sx & (z > 3.3) & (z < 3.99) & (np.abs(y) < 1.36), '20262E')

# ---- shackle, staple, padlock
RG = part('Lid_staple', 'Lid_shackle'); lit = -nx * .55 - ny * .35 + nz * .65
lit = N @ np.array([-.60, -.61, .515]); put(RG, '7F868F'); put(RG & (lit > .55), 'A3A9B0'); put(RG & (lit > .55) & (nx < -.2) & (ny > -.75), 'DADFE2')
LK = PIX['Lid_lock']; put(LK, 'E9B02E'); put(LK & sy, 'EDB535'); put(LK & sy & (x + (z - 2.0) * .6 > .12), 'F2C04A'); put(LK & sx, 'C98F29'); put(LK & (top | (nz > .3)), 'F6D468'); put(LK & (np.abs(nx) > .3) & (np.abs(ny) > .3), 'F8DC78')
put(LK & bot, '8A5E1C')
kx, kz = x / 1.18, (z - 2.09) / 1.18; f = LK & sy & (ny < 0)
put(f * np.maximum(line(np.hypot(kx, kz), .085), line(np.maximum(np.abs(kx) - .035 - np.clip(-kz, 0, 1) * .16, np.maximum(kz, -kz - .27)), 0)), INK)
put(LK & sx & (y < -2.36 - .14 + .035 + .016), '5A3A10')

# ---- ink where parts meet
for n in NAMES:
    w = .052 if n not in ('Lid_staple', 'Lid_shackle', 'Lid_lock') else .02
    d = segdist(PIX[n], joints(n))
    put(PIX[n] * line(d, w * (.85 + .4 * noise(P, 1.6))), INK)
up = np.abs(nz) < .6   # behind an edge that hides it from above the line has to reach further to be seen
wobl = .02 * noise(P, 1.6)
put((posts | planks) & up & ~lidw & ~inside & (z > 2.57 - .165 - .085 * planks - wobl), INK); put(part('Body_straps') & (z > 2.57 - .12 - wobl), INK)
put(PIX['Body_planks'] & up & ~inside & (z < .66 + .085 + wobl), INK)
put(fx & (yy < -1.30 + .15 + wobl), INK)
put((posts | railX | railY) & up & lidw & ~inside & (z < 3.23 + .055 + wobl), INK)
put((railX & lidw & (np.abs(y) < 1.36 + .075) & (nz > .3)) | (railY & lidw & (np.abs(x) < 1.61 + .075) & (nz > .3)), INK)
put(BD & (nz < -.2), INK)
# the shell's line stands .06 off the edge: fill up to it on the side each raised piece hides
for c_ in (-1.22, 1.22): put(wood & ~inside & (x > c_) & (x < c_ + .27 + .16 + .08 * pt) & (top | (ny < -.3) | (ny > .3)) & (lidw | ~planks), INK)
put(pt & (y < -1.35 + .16), INK)
e = np.maximum(line(.44 - x, .012) * (z > 2.4), line(z - 2.50, .012)); put((PL & (sy | (ny < -.5))) * e, INK); put(PL & (nz < -.3), INK)
near_pl = segdist((BD | wood) & lidw, [k for k in joints('Lid_plate')]); put(((BD | wood) & lidw) * line(near_pl, .085), INK)

# ---- inside, underneath, rim
put(inside, '2A1810'); mul(inside & (noise(P * [6, 6, .6], 1.0) > .6), .8); put(rim & wood, '9A5E34'); put(rim & steel, '5D6A7C')
k = (.30 + .70 * np.clip(AO / .92, 0, 1) ** 1.1)
C *= (1 - (1 - k)[:, None] * np.array([.88, .95, .95]))
