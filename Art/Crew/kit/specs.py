# One entry per crew member: make (3D pieces, kit.py), cloth (fabric and colour per island), draw (prints, in studs), shirt and pants (the
# classic clothes underneath), look (marketplace ids; hair and hats keep one owner each, heads may repeat). Costumes checked on photos 2026-12-23.
CREW = {}
def who(key, name, **k): CREW[key] = dict(name=name, **k)
def L(c, cuff=None): return [(78, c), (100, cuff or c)]                 # arms under a long 3D sleeve: sleeve colour, then the shirt's cuff
def S(c, under=None): return [(50, c), (100, under)] if under else [(50, c)]  # under a short sleeve: bare below (or a long shirt)

# ---------- recipes ----------
WORN_OPEN = [(2, .40), (1.6, .46), (1, .47), (.4, .46), (0, .48), (-1.2, .60)]
def closed(zb, low=-.42, gap=.24, flat=.25): return [(2, .40), (1.72, .33), (zb+.36, .17), (zb, 0), (zb-flat, 0), (low, gap)]
def suit(K, zb=.80, kind='notch', collar='POINT', neck='tie', vest=None, worn='closed', wide=.78, tie_end=None, square=True, cuffs=True, flaps=True, buttons=1, spread=False):
    c = K.Cut('jacket', open=closed(zb) if worn == 'closed' else [(2, .40), (1.6, .42), (.8, .40), (-.42, .50)])
    K.shell(c, lap=.05 if worn == 'closed' else 0); K.sleeves(); K.lapels(c, zb if worn == 'closed' else .95, kind, wide=wide); K.collar_back('lapel', .7)
    if cuffs: K.cuff(.355, .285, .535, 'shirtcuff')
    if flaps: K.flaps(c, z=.10, x0=.52, x1=.90)
    if vest: K.waistcoat(v=vest, y=.015)
    if worn == 'closed': K.buttons(c, [zb-.06-.24*i for i in range(buttons)], x=.0, r=.045, name='coatbutton', lift=.03)
    if collar: K.shirt_collar(collar, c=c if spread else None, lift=.07 if spread else 0)
    if neck == 'tie': K.tie(tie_end or (zb-.12 if not vest else vest-.08))
    if neck == 'bow': K.bow()
    if square: K.patch(c, .60, .84, 1.17, 1.27, 'square', .03)
    return c
def overcoat(K, zb=1.0, kind='notch', open=WORN_OPEN, hem=-1.2, wide=.80, back='lapel', velvet=None, h=1.0, lining=True, flaps=True, lap=0):
    c = K.Cut('coat', open=open, slit=[(2, 0), (.05, 0), (-1.2, .04)], hem=hem); K.shell(c, lining=lining, lap=lap); K.sleeves()
    if kind: K.lapels(c, zb, kind, wide=wide, collar=velvet)
    if back: K.collar_back(velvet or back, h)
    if flaps: K.flaps(c, z=.16)
    return c
def bomber(K, open=None, collar='FOLD', hood=False, rib=True, zip=True, hem=.03, loose=.02, name='coat', welts=True, two=False, cut='bomber', lift=.0):
    k = dict(open=open or [(2, .30), (1.80, .10), (1.72, 0)]); k.update({} if cut != 'bomber' or hem == .03 else dict(half=[(2, 1.01), (1, 1.035), (hem+.30, 1.05), (hem+.17, 1.02), (hem, 1.015)], front=[(2, .555), (1.5, .60), (.9, .63), (hem+.30, .645), (hem+.17, .585), (hem, .565)], back=[(2, .55), (1.5, .59), (.9, .61), (hem+.30, .63), (hem+.17, .575), (hem, .56)]))
    c = K.Cut(cut, hem=hem, **k); shut = any(o == 0 for _, o in k['open']); K.shell(c, name, lap=.03 if shut else 0); K.sleeves(loose=loose, rib=rib, two=two)
    if hood: K.hood()
    if collar: K.leaves(c, getattr(K, collar), 'collar2', .02+lift, .06, .018, .02); K.collar_back('collar2', .55); K.DENS['collar2'] = 1.2
    if zip: K.zipper(c, hem+.04, 1.70 if shut else 1.98, side=0 if shut else 1, x=0 if shut else .03)
    if welts: [K.patch(c, *(x if s > 0 else (-x[1], -x[0])), .42, .72, 'flap', .02) for s in (1, -1) for x in ((.60, .68),)]
    return c
CREW_NECK = [(2, .46), (1.95, .43), (1.88, .30), (1.83, .14), (1.815, 0)]
def tee(K, sleeve=1.10, hem=-.3, neck=CREW_NECK, flare=.07, rib='rib', loose=.0, cut='shirt'):
    c = K.Cut(cut, open=neck, hem=hem); K.shell(c, edges=True); K.sleeves(sleeve, loose, flare=flare)
    if rib: K.rib_neck(c, rib)
    return c
def camp(K, sleeve=1.0, open=None, pocket=True, hem=-.3, buttons=True, collar='CAMP'):
    o = open or [(2, .36), (1.8, .24), (1.56, 0)]; c = K.Cut('shirt', open=o, hem=hem); shut = any(b == 0 for _, b in o); K.shell(c, lap=.05 if shut else 0); K.sleeves(sleeve, flare=.09)
    K.leaves(c, getattr(K, collar), 'collar2', .015, .045, .014); K.collar_back('collar2', .35); K.DENS['collar2'] = 1.3
    if pocket: K.patch(c, .34, .68, 1.02, 1.36, 'pocket', .02, point=.05)
    if shut and buttons: K.buttons(c, [1.42, 1.12, .82, .52, .22, -.08], r=.032)
    return c
def tank(K, hem=-.25, scoop=1.56):
    o = [(2, .34), (scoop+.22, .29), (scoop+.05, .16), (scoop, 0)]; c = K.Cut('shirt', half=[(2, .66), (1.62, .72), (1.36, .90), (1.22, 1.012), (.4, 1.012), (hem, 1.03)], open=o, slit=[(2, .34), (1.84, .22), (1.76, 0)], hem=hem)
    K.shell(c, shoulders=False); K.strap(c, .34, .66); return c
def jumpsuit(K, open=None, sleeve=.36, hood=True, collar='FOLD', belt=True):
    c = bomber(K, open=open, hood=hood, collar=None if hood else collar, hem=.0, rib=False, welts=False, loose=.015); [K.patch(c, *((.30, .72) if s > 0 else (-.72, -.30)), 1.02, 1.40, 'flap', .025) for s in (1, -1)]
    K.cuff(.44, .36, .60, 'flap')
    if belt: K.belt(c, .13, .13, 'waist', None, .02, K.w_body)
    return c
def halves(P, n, left, right):                                         # two-tone: the character's left and right side
    sg = 1 if n.endswith('F') else -1; P.box(n, 0, -1.4, sg*3.5, 2.4, left); P.box(n, 0, -1.4, -sg*3.5, 2.4, right)
WHITE, SKINNY = (238, 236, 230), (224, 172, 136); RED = (172, 24, 32); BLACK = (30, 30, 34); JEANS = dict(c=(66, 88, 124), fab='denim', belt=(48, 34, 26)); NAVY = dict(c=(40, 46, 66), fab='denim', belt=(30, 26, 24)); SUITP = dict(crease=True, belt=(24, 22, 22), shoe=(28, 26, 27))

# ---------- Peaky Blinders ----------
def _tom(K):
    c = overcoat(K, velvet='velvet'); K.cuff(.40, .32, .548, 'jacketcuff'); K.cuff(.325, .255, .535, 'shirtcuff'); yw = K.waistcoat(); K.watchchain(yw); K.shirt_collar('CLUB'); K.tie(1.30); K.buttons(c, (.93, .62, .31), lambda z: K.tab(c.open, z)+.075, .05, 'coatbutton')
who('RazorTom', 'Thomas Shelby', make=_tom, cloth=dict(coat=('herring', (43, 44, 53)), lapel=('herring', (49, 50, 60)), flap=('herring', (49, 50, 60)), velvet=('velvet', (27, 27, 33)), vest=('herring', (92, 93, 102)), jacketcuff=('herring', (92, 93, 102)), lining=('satin', (126, 27, 44)), tie=('silk', (128, 24, 42)), coatbutton=('plain', (28, 27, 29))),
    stitch=dict(coat=(92, 95, 108), lapel=(92, 95, 108), vest=(70, 71, 80)), shirt=dict(top=WHITE, under=(43, 44, 53), arms=L((43, 44, 53), WHITE), cut=66), pants=dict(c=(80, 81, 90), fab='herring', crease=True, shoe=(27, 25, 26)),
    look=dict(head=128202565043011, h=90331259686566, hat=123135507074348, skin=0, fit=dict(Hair=(1, .96, .985, 0, .03, 0), Hat=(.85, .85, .85, 0, -.075, -.03))))
def _arthur(K):
    c = overcoat(K, kind='peak', velvet='velvet'); K.cuff(.40, .32, .548, 'jacketcuff'); K.cuff(.325, .255, .535, 'shirtcuff'); yw = K.waistcoat(); K.watchchain(yw); K.shirt_collar('CLUB'); K.bow(); K.buttons(c, (.93, .62, .31), lambda z: K.tab(c.open, z)+.075, .05, 'coatbutton')
who('Knuckles', 'Arthur Shelby', make=_arthur, cloth=dict(coat=('tweed', (34, 33, 36)), lapel=('tweed', (40, 39, 43)), flap=('tweed', (40, 39, 43)), velvet=('velvet', (20, 20, 24)), vest=('check', (58, 66, 86)), jacketcuff=('check', (58, 66, 86)), lining=('satin', (52, 60, 78)), tie=('satin', (22, 22, 26)), coatbutton=('plain', (24, 22, 24))),
    shirt=dict(top=WHITE, under=(34, 33, 36), arms=L((34, 33, 36), WHITE), cut=66), pants=dict(c=(56, 63, 82), fab='herring', crease=True, shoe=(38, 26, 20)), look=dict(head=75853796532602, h=139571117038122, face=[140354436749422], skin=1, width=1.1))
def _polly(K):
    c = K.Cut('coat', open=[(2, .34), (1.6, .22), (1.1, 0), (.1, 0), (-1.2, .10)], hem=-1.2, half=[(2, 1), (.5, 1.0), (0, 1.02), (-1.2, 1.10)]); K.shell(c, lap=.05, lining=True); K.sleeves(); K.cuff(.52, .34, .655, 'fur'); K.fur(fat=.21, down=1.02); K.belt(c, .42, .14, 'waist', 'buckle', .02, K.w_body, .11); K.buttons(c, (.80, .05, -.25), r=.06, name='coatbutton', lift=.03)
who('Tarot', 'Polly Gray', make=_polly, cloth=dict(coat=('suit', (92, 42, 72)), waist=('suit', (66, 28, 52)), fur=('fur', (74, 54, 44)), lining=('satin', (150, 120, 84)), coatbutton=('plain', (30, 24, 28))), stitch=dict(coat=(128, 76, 104)),
    shirt=dict(top=(26, 24, 28), under=(74, 54, 44), arms=L((84, 40, 66)), hands=(34, 28, 32)), pants=dict(c=(34, 30, 36), fab='satin', boot=112, shoe=(22, 20, 22)), look=dict(head=11159990982, h=110359926949404, hat=82142154044998, skin=1, fit=dict(Hair=(.93, 1, .95, 0, 0, 0), Hat=(1.13, 1.1, 1.16, 0, .02, 0))))
# ---------- Home Alone ----------
def _harry(K):
    c = overcoat(K, zb=1.30, open=[(2, .38), (1.7, .26), (1.30, 0), (0, 0), (-1.2, .12)], lap=.06, wide=.74, h=1.0); K.scarf(drop=.55, fat=.10); K.cuff(.50, .34, .60, 'flap'); K.buttons(c, (1.12, .74, .36), .0, .055, 'coatbutton', .03)
who('Penny', 'Harry', make=_harry, cloth=dict(coat=('tweed', (74, 64, 56)), lapel=('tweed', (84, 73, 63)), flap=('tweed', (84, 73, 63)), scarf=('knit', (44, 46, 52)), lining=('satin', (54, 44, 40)), coatbutton=('plain', (36, 28, 24))), shirt=dict(top=(44, 46, 52), under=(74, 64, 56), arms=L((74, 64, 56)), hands=(38, 32, 30)),
    pants=dict(c=(58, 54, 54), fab='herring', crease=True, shoe=(30, 26, 24)), look=dict(head=75853796532602, hat=12051951936, skin=2, width=1.05, height=.9))
def _marv(K):
    c = overcoat(K, zb=.95, hem=-.85, wide=.86, h=1.1, open=[(2, .36), (1.5, .42), (.4, .44), (-.85, .54)]); K.cuff(.50, .34, .60, 'flap'); K.buttons(c, (.80, .45, .10), lambda z: K.tab(c.open, z)+.08, .055, 'coatbutton')
who('Dozer', 'Marv', make=_marv, cloth=dict(coat=('cord', (104, 66, 42)), lapel=('cord', (122, 80, 52)), flap=('cord', (116, 75, 48)), lining=('satin', (72, 50, 38)), coatbutton=('plain', (52, 34, 24))), shirt=dict(top=(96, 104, 88), under=(104, 66, 42), arms=L((104, 66, 42)), neck=(.20, .22), hands=(70, 54, 44)),
    pants=dict(c=(82, 78, 76), fab='cord', belt=(40, 32, 28), shoe=(66, 44, 30)), look=dict(head=11236434712, h=93791698141854, face=[120268826059501], skin=1, width=.95, height=1.12))
# ---------- Breaking Bad ----------
def _badger(K): bomber(K, open=[(2, .36), (1.4, .38), (.03, .42)], hood=True, collar=None, loose=.05)
def _bands(P):
    for n in ('coatF', 'coatB', 'sleeve'):
        for z, h, c in ((1.52, .10, (112, 60, 44)), (1.36, .05, (70, 82, 84)), (1.22, .10, (150, 122, 88)), (.88, .10, (112, 60, 44)), (.72, .05, (70, 82, 84)), (.58, .10, (150, 122, 88))): P.box(n, -3.4, z, 3.4, z+h, c)
        P.dots(n, .17, .035, (238, 226, 200), z=(1.02, 1.12), shift=False)
who('Twitch', 'Badger', make=_badger, draw=_bands, cloth=dict(coat=('knit', (206, 188, 156)), hood=('knit', (196, 178, 146)), flap=('knit', (150, 122, 88)), zip=('metal', (120, 116, 110))), shirt=dict(top=(58, 60, 66), arms=L((206, 188, 156))), pants=dict(c=(88, 96, 112), fab='denim', belt=(40, 34, 30), shoe=(196, 192, 184), sole=(236, 234, 228)),
    look=dict(head=75853796532602, h=13645323371, face=[83672192351046], skin=1, width=.92, fit=dict(Hair=(1, .74, 1, 0, -.18, 0))))
def _pete(K): bomber(K, open=[(2, .34), (1.4, .34), (.03, .38)], hood=True, collar=None, loose=.05)
who('LookoutLou', 'Skinny Pete', make=_pete, cloth=dict(coat=('cotton', (40, 40, 44)), hood=('cotton', (46, 46, 51)), flap=('cotton', (30, 30, 34)), zip=('metal', (150, 150, 152))), stitch=dict(coat=(84, 84, 90)), shirt=dict(top=(122, 124, 122), arms=L((40, 40, 44)), draw=lambda d, at: d.line([at(-.2, 1.2), at(0, 1.35), at(.2, 1.2), at(0, 1.05), at(-.2, 1.2)], fill=(60, 62, 66, 255), width=4)),
    pants=dict(c=(62, 70, 90), fab='denim', belt=(30, 28, 28), shoe=(40, 40, 44), sole=(222, 220, 214)), look=dict(head=11236434712, hat=11238829016, face=[103581529049729], skin=1, width=.88, height=1.05))
def _jesse(K): bomber(K, open=[(2, .38), (1.4, .42), (.03, .46)], hood=True, collar=None, loose=.07)
def _skull(d, at):
    w = (226, 222, 210, 255); d.ellipse([*at(-.22, 1.52), *at(.22, 1.10)], fill=w); d.rectangle([*at(-.12, 1.16), *at(.12, .98)], fill=w)
    for x in (-.10, .10): d.ellipse([*at(x-.06, 1.40), *at(x+.06, 1.26)], fill=(30, 30, 34, 255))
    for x in (-.06, 0, .06): d.line([at(x, 1.08), at(x, .98)], fill=(30, 30, 34, 255), width=1)
who('Glitch', 'Jesse Pinkman', make=_jesse, cloth=dict(coat=('cotton', (228, 178, 34)), hood=('cotton', (232, 184, 40)), flap=('cotton', (206, 156, 26)), zip=('metal', (60, 58, 56))), stitch=dict(coat=(150, 110, 16)), shirt=dict(top=(34, 34, 38), arms=L((228, 178, 34)), draw=_skull),
    pants=dict(c=(44, 46, 56), fab='denim', belt=(26, 24, 24), shoe=(232, 230, 226), sole=(180, 40, 40)), look=dict(head=97352029854318, h=118122971099393, hat=110468434318293, skin=0))
def _saul(K): c = suit(K, kind='notch', square=True); K.patch(c, -.56, -.50, 1.42, 1.56, 'pin', .11)
def _sauldraw(P): P.dots('tie', .11, .026, (232, 206, 60)); P.dots('tie', .11, .012, (28, 70, 50))
who('Patch', 'Saul Goodman', make=_saul, draw=_sauldraw, cloth=dict(coat=('pin', (52, 50, 56)), lapel=('pin', (58, 56, 63)), collar=('cotton', (240, 200, 64)), shirtcuff=('cotton', (240, 200, 64)), tie=('silk', (34, 110, 72)), square=('satin', (34, 140, 88)), pin=('plain', (70, 130, 210)), coatbutton=('plain', (24, 22, 24))), shirt=dict(top=(240, 200, 64), under=(52, 50, 56), arms=L((52, 50, 56), (240, 200, 64))),
    pants=dict(c=(52, 50, 56), fab='pin', **SUITP), look=dict(head=80742243805526, h=96617176340254, skin=2))
def _gus(K):
    c = K.Cut('shirt', open=[(2, .30), (1.86, .10), (1.80, 0)], hem=.30, front=[(2, .54), (1.5, .575), (.6, .60), (.38, .57), (.3, .52)], back=[(2, .54), (1.5, .56), (.6, .59), (.38, .56), (.3, .52)], half=[(2, 1.008), (1, 1.02), (.5, 1.03), (.3, 1.006)]); K.shell(c, lap=.05); K.sleeves(.40); K.cuff(.50, .36, .605, 'collar'); K.shirt_collar('POINT', c=c); K.tie(.52, y=-.60); K.belt(None, .27, .15); K.patch(c, .34, .70, .98, 1.34, 'pocket', .02, point=.05); K.patch(c, -.70, -.36, 1.24, 1.38, 'tag', .025); K.buttons(c, (.40,), r=.03)
who('Ghost', 'Gus Fring', make=_gus, draw=lambda P: (P.box('tag', -.66, 1.27, -.44, 1.30, (150, 40, 30)), P.box('tag', -.66, 1.32, -.40, 1.35, (60, 50, 44))), cloth=dict(coat=('cotton', (238, 196, 72)), collar=('cotton', (242, 202, 80)), pocket=('cotton', (232, 190, 66)), tag=('plain', (240, 238, 232)), tie=('silk', (36, 34, 40))), stitch=dict(coat=(196, 152, 40)),
    shirt=dict(top=(238, 196, 72), arms=L((238, 196, 72))), pants=dict(c=(52, 50, 56), **SUITP), look=dict(head=75853796532602, face=[15395593663], skin=6))
def _mike(K): bomber(K, open=[(2, .40), (1.7, .28), (1.25, 0)], collar='SPREAD', rib=False, loose=.02, hem=-.05); K.shirt_collar('POINT', 'under')
who('Cleaner', 'Mike Ehrmantraut', make=_mike, cloth=dict(coat=('cotton', (46, 48, 54)), collar2=('cotton', (52, 54, 61)), under=('cotton', (94, 98, 92)), zip=('metal', (110, 110, 112))), stitch=dict(coat=(82, 84, 92)), shirt=dict(top=(94, 98, 92), under=(46, 48, 54), arms=L((46, 48, 54)), neck=(.12, .16)), pants=dict(c=(98, 86, 68), belt=(30, 26, 24), crease=True, shoe=(30, 28, 28)),
    look=dict(head=107149502146344, face=[79347607432912], skin=1, height=1.02))
def _walt(K): bomber(K, open=[(2, .38), (1.5, .36), (-.05, .40)], collar='SPREAD', rib=False, hem=-.05); K.shirt_collar('POINT', 'under')
who('Chemist', 'Heisenberg', make=_walt, cloth=dict(coat=('leather', (52, 42, 36)), collar2=('leather', (58, 47, 40)), under=('cotton', (66, 88, 62)), zip=('metal', (120, 112, 100))), shirt=dict(top=(66, 88, 62), under=(52, 42, 36), arms=L((52, 42, 36)), fab='pin', draw=lambda d, at: [d.ellipse([at(0, z)[0]-2, at(0, z)[1]-2, at(0, z)[0]+2, at(0, z)[1]+2], fill=(220, 214, 196, 255)) for z in (1.6, 1.35, 1.1, .85, .6)]),
    pants=dict(c=(150, 132, 100), belt=(44, 32, 26), crease=True, shoe=(56, 40, 30)), look=dict(head=139384042440431, hat=4875604683, face=[17233139772, 102338104638146], skin=2))
# ---------- Money Heist ----------
JUMP = dict(coat=('cotton', RED), collar2=('cotton', (160, 20, 28)), hood=('cotton', (164, 22, 30)), flap=('cotton', (156, 20, 28)), waist=('cotton', (146, 18, 26)), zip=('metal', (30, 28, 30))); JP = dict(c=RED, fab='', shoe=(26, 25, 27), boot=88)
who('Brick', 'Denver', make=lambda K: jumpsuit(K, open=[(2, .40), (1.7, .34), (1.05, 0)]), cloth=JUMP, stitch=dict(coat=(108, 10, 18)), shirt=dict(top=(34, 33, 37), arms=L(RED), neck=(.18, .16)), pants=JP, look=dict(head=97352029854318, h=18464549892, skin=2, width=1.15))
def _berlin(K): c = jumpsuit(K, hood=False); K.belt(c, .13, .16, 'belt', 'buckle', .035, K.w_body)
who('Slick', 'Berlin', make=_berlin, cloth=JUMP, stitch=dict(coat=(108, 10, 18)), shirt=dict(top=RED, arms=L(RED), hands=(30, 28, 30)), pants=JP, look=dict(head=75853796532602, h=74551307788002, skin=2))
def _tokyo(K): c = jumpsuit(K, open=[(2, .42), (1.6, .40), (.80, 0)]); K.belt(c, .13, .16, 'belt', 'buckle', .035, K.w_body); K.cuff(.44, .36, .60, 'flap'); K.necklace(.018, .30, .34, 'choker')
who('Whisper', 'Tokyo', make=_tokyo, cloth=dict(JUMP, choker=('leather', (26, 24, 26))), stitch=dict(coat=(108, 10, 18)), shirt=dict(top=(28, 27, 31), arms=L(RED), neck=(.26, .30)), pants=JP, look=dict(head=11159990982, h=5972947850, skin=2, width=.92))
def _nairobi(K):
    c = bomber(K, open=[(2, .44), (1.5, .42), (.62, 0)], hood=False, collar='FOLD', hem=.0, rib=False, welts=False, zip=True); K.belt(c, .13, .13, 'waist', None, .02, K.w_body); [K.patch(c, *((.48, .82) if s > 0 else (-.82, -.48)), 1.02, 1.36, 'flap', .025) for s in (1, -1)]; K.necklace(.02, .42, .34)
who('Stitches', 'Nairobi', make=_nairobi, cloth=JUMP, stitch=dict(coat=(108, 10, 18)), shirt=dict(top=(28, 27, 31), arms=L(RED), neck=(.30, .34)), pants=JP, look=dict(head=10725626210, h=88363178564594, hat=13694638343, skin=3, fit=dict(Hair=(1, 1, 1.12, 0, 0, 0))))
who('Professor', 'The Professor', make=lambda K: suit(K, square=False), cloth=dict(coat=('suit', (50, 50, 58)), lapel=('suit', (56, 56, 65)), collar=('cotton', (190, 204, 222)), shirtcuff=('cotton', (190, 204, 222)), tie=('knit', (30, 30, 36)), coatbutton=('plain', (26, 25, 28))), shirt=dict(top=(190, 204, 222), under=(50, 50, 58), arms=L((50, 50, 58), (190, 204, 222))), pants=dict(c=(48, 48, 56), **SUITP),
    look=dict(head=75853796532602, h=75403923254231, face=[16729453752, 120966214228970], skin=2))
# ---------- GTA ----------
def _lamar(K): tee(K, 1.02, -.42, flare=.12, loose=.02); K.necklace(.02, .72, .36, 'silver', pend='tag')
who('Rookie', 'Lamar', make=_lamar, draw=lambda P: (P.line('coatF', [(-.26, 1.06), (-.26, .82), (-.06, .82)], (226, 232, 222), .05), P.line('coatF', [(.28, 1.05), (.12, 1.05), (.10, .96), (.27, .92), (.25, .82), (.08, .82)], (226, 232, 222), .05)),
    cloth=dict(coat=('cotton', (34, 92, 56)), rib=('knit', (28, 78, 48)), silver=('metal', (196, 198, 204)), pendant=('metal', (206, 208, 214))), stitch=dict(coat=(22, 64, 38)), shirt=dict(top=(34, 92, 56), arms=S((34, 92, 56))), pants=dict(c=(188, 164, 122), fab='denim', short=86, sock=(94, WHITE), shoe=(236, 236, 234), sole=(40, 120, 70)),
    look=dict(head=97352029854318, h=12094575759, hat=136238021623560, face=[125894451011207], skin=8))
def _franklin(K): camp(K, .98, open=[(2, .38), (1.7, .34), (1, .34), (-.3, .42)], collar='SPREAD')
who('Echo', 'Franklin', make=_franklin, cloth=dict(coat=('denim', (62, 92, 134)), collar2=('denim', (68, 99, 142)), pocket=('denim', (58, 87, 127))), stitch=dict(coat=(120, 148, 182)), shirt=dict(top=WHITE, arms=S((62, 92, 134), WHITE), under=(62, 92, 134)), pants=dict(c=(64, 64, 70), fab='denim', belt=(34, 28, 26), boot=94, shoe=(182, 130, 74), sole=(110, 74, 42)),
    look=dict(head=11236434712, h=84738378822492, face=[81177919052016], skin=8))
def _michael(K): suit(K, neck=None, square=False, collar='OPEN', buttons=1)
who('Blaze', 'Michael De Santa', make=_michael, cloth=dict(coat=('suit', (84, 88, 98)), lapel=('suit', (91, 95, 106)), collar=('cotton', (226, 234, 240)), shirtcuff=('cotton', (226, 234, 240)), coatbutton=('plain', (40, 40, 46))), shirt=dict(top=(226, 234, 240), under=(84, 88, 98), arms=L((84, 88, 98), (226, 234, 240)), neck=(.20, .42)), pants=dict(c=(82, 86, 96), **SUITP),
    look=dict(head=75853796532602, h=99464418162334, skin=2))
def _trevor(K): tee(K, 1.12, -.34, flare=.09, neck=[(2, .48), (1.92, .42), (1.82, .28), (1.75, 0)])
def _stains(P):                                                        # old grease and sweat: ragged blots, one inside the other
    import math, random; R = random.Random(4)
    for x, z, r in ((.30, .60, .24), (-.34, .22, .20), (-.46, .98, .12), (.12, .02, .15), (.55, 1.26, .10), (-.05, 1.42, .16)):
        wob = [R.uniform(.62, 1.15) for _ in range(14)]
        for k, tone in ((1, (208, 198, 172)), (.72, (199, 186, 155)), (.4, (190, 174, 140))): P.poly('coatF', [(x+math.cos(i*math.tau/14)*r*k*w, z+math.sin(i*math.tau/14)*r*.8*k*w) for i, w in enumerate(wob)], tone)
who('Titan', 'Trevor Philips', make=_trevor, draw=_stains, cloth=dict(coat=('cotton', (218, 212, 196)), rib=('knit', (200, 192, 174))), stitch=dict(coat=(170, 162, 142)), shirt=dict(top=(218, 212, 196), arms=S((218, 212, 196)), neck=(.2, .1)), pants=dict(c=(98, 110, 130), fab='denim', belt=(62, 44, 32), boot=94, shoe=(90, 62, 42), sole=(44, 32, 26)),
    look=dict(head=139384042440431, h=13571015548, face=[135894568251962], skin=2, width=1.1, height=1.03))
def _niko(K): c = bomber(K, open=[(2, .40), (1.5, .34), (.03, .40)], collar='SPREAD'); K.shirt_collar('POINT', 'under'); K.zipper(K.Cut('tight', front=[(2, .515)]), .2, 1.75)
who('Ace', 'Niko Bellic', make=_niko, cloth=dict(coat=('leather', (82, 60, 44)), collar2=('cord', (190, 162, 112)), under=('cotton', (196, 168, 118)), rib=('knit', (60, 44, 34)), flap=('leather', (70, 51, 38)), zip=('metal', (150, 144, 130))), draw=lambda P: (P.box('coatF', -3.4, -.1, 3.4, .2, (62, 45, 34)), P.box('coatB', -3.4, -.1, 3.4, .2, (62, 45, 34))),
    shirt=dict(top=(112, 122, 134), under=(82, 60, 44), arms=L((82, 60, 44)), hands=(36, 32, 32), draw=lambda d, at: [d.rectangle([*at(-1, 1.62), *at(1, 1.50)], fill=(196, 168, 118, 255)), d.rectangle([*at(-1, 1.02), *at(1, .92)], fill=(74, 84, 98, 255))]), pants=dict(c=(44, 50, 72), fab='', stripe=(214, 216, 222), shoe=(40, 36, 36), sole=(210, 208, 202)),
    look=dict(head=139384042440431, h=14202555187, face=[13682894484], skin=2))
who('Viper', 'Tommy Vercetti', make=lambda K: camp(K, .98), draw=lambda P: [P.palms(n, (18, 62, 84), 17 if n != 'sleeve' else 10, .34, k, x=(-1.9, 1.9)) for k, n in enumerate(('coatF', 'coatB', 'sleeve'), 3)], cloth=dict(coat=('cotton', (44, 164, 178)), collar2=('cotton', (52, 174, 188)), pocket=('cotton', (40, 156, 170)), button=('plain', (236, 236, 226))),
    shirt=dict(top=(44, 164, 178), arms=S((44, 164, 178)), neck=(.30, .46)), pants=dict(c=(92, 122, 164), fab='denim', belt=(52, 36, 28), buckle=(210, 178, 90), shoe=(240, 240, 238), sole=(200, 200, 198)), look=dict(head=75853796532602, h=94099636613860, face=[13682928709], skin=3))
def _smoke(K): camp(K, .98, open=[(2, .36), (1.7, .30), (1.1, .28), (-.36, .44)], hem=-.36, collar='SPREAD')
who('Vinnie', 'Big Smoke', make=_smoke, cloth=dict(coat=('cotton', (44, 98, 58)), collar2=('cotton', (50, 107, 64)), pocket=('cotton', (40, 91, 53))), stitch=dict(coat=(28, 68, 38)), shirt=dict(top=WHITE, arms=S((44, 98, 58)), under=(44, 98, 58), cut=118), pants=dict(c=(74, 96, 134), fab='denim', shoe=(60, 44, 34)), look=dict(head=75853796532602, hat=14959839349, face=[134181969589614, 129103898151118], skin=8, width=1.3))
def _ryder(K): c = K.Cut('bomber', open=[(2, .32), (1.80, .12), (1.70, 0)], hem=-.08, half=[(2, 1.01), (1, 1.04), (-.08, 1.05)], front=[(2, .555), (1.5, .60), (.4, .63), (-.08, .61)], back=[(2, .55), (1.5, .59), (.4, .61), (-.08, .60)]); K.shell(c, lap=.05); K.sleeves(loose=.04); K.cuff(.50, .36, .62, 'flap'); K.leaves(c, K.FOLD, 'collar2', .02, .055, .018, .02); K.collar_back('collar2', .5); K.buttons(c, (1.55, 1.25, .95, .65, .35, .05), r=.045, name='snap', lift=.03); [K.patch(c, *((.36, .74) if s > 0 else (-.74, -.36)), 1.05, 1.42, 'flap', .02) for s in (1, -1)]
who('Sparky', 'Ryder', make=_ryder, cloth=dict(coat=('satin', (32, 66, 46)), collar2=('cotton', (36, 73, 51)), flap=('satin', (29, 60, 42)), snap=('metal', (196, 198, 196))), stitch=dict(coat=(66, 104, 82)), shirt=dict(top=WHITE, under=(32, 66, 46), arms=L((32, 66, 46)), cut=124, neck=None), pants=dict(c=(42, 46, 60), fab='denim', shoe=(34, 34, 38), sole=(236, 236, 234)),
    look=dict(head=97352029854318, hat=78319354954618, face=[140575255926867, 140468746932375], skin=7))
def _cj(K): tank(K)
who('Rocket', 'CJ', make=_cj, cloth=dict(coat=('knit', (240, 239, 235))), stitch=dict(coat=(204, 203, 198)), shirt=dict(top=(240, 239, 235), arms=[], neck=(.30, .40), cut=1), pants=dict(c=(70, 96, 140), fab='denim', belt=(36, 28, 26), shoe=(34, 34, 38), sole=(238, 238, 236)), look=dict(head=97352029854318, h=13646692832, face=[97855197939627], skin=7))
def _sweet(K): tee(K, 1.16, -.34, flare=.10, loose=.01)
who('Grove', 'Sweet', make=_sweet, cloth=dict(coat=('cotton', (30, 76, 44)), rib=('knit', WHITE)), stitch=dict(coat=(56, 108, 72)), draw=lambda P: P.box('sleeve', -3, 1.0, 3, 1.21, WHITE), shirt=dict(top=(30, 76, 44), arms=[(56, WHITE)]), pants=dict(c=(40, 44, 58), fab='denim', shoe=(236, 236, 234), sole=(40, 40, 44)),
    look=dict(head=97352029854318, hat=89380301130147, face=[76401406610899], skin=8, width=1.1))
# ---------- gangster films ----------
def _fredo(K): suit(K, neck=None, collar='SPREAD', spread=True, square=False, wide=.84, cuffs=True); K.necklace(.016, .30, .30)
who('Mumbles', 'Fredo', make=_fredo, cloth=dict(coat=('suit', (226, 178, 66)), lapel=('suit', (232, 186, 76)), collar=('cotton', (240, 234, 214)), shirtcuff=('silk', (240, 234, 214)), coatbutton=('plain', (120, 82, 34))), stitch=dict(coat=(176, 130, 36), lapel=(176, 130, 36)), shirt=dict(top=(240, 234, 214), under=(226, 178, 66), arms=L((226, 178, 66), (240, 234, 214)), neck=(.30, .52)),
    pants=dict(c=(132, 130, 132), crease=True, belt=(60, 40, 28), shoe=(70, 46, 32)), look=dict(head=80742243805526, h=120051635397010, face=[121505806218879], skin=2))
def _don(K): c = suit(K, .70, 'shawl', 'WING', 'bow', vest=1.10, square=False, flaps=False, wide=.80); K.rose()
who('TheDon', 'Don Corleone', make=_don, cloth=dict(coat=('suit', (28, 28, 33)), lapel=('satin', (40, 40, 47)), vest=('satin', (34, 34, 40)), tie=('satin', (22, 22, 26)), coatbutton=('satin', (20, 20, 24))), shirt=dict(top=(242, 241, 236), under=(28, 28, 33), arms=L((28, 28, 33), WHITE), draw=lambda d, at: [d.line([at(x, 1.9), at(x, .6)], fill=(214, 212, 204, 255), width=1) for x in (-.25, -.18, -.11, .11, .18, .25)]),
    pants=dict(c=(28, 28, 33), stripe=(44, 44, 52), **SUITP), look=dict(head=75853796532602, h=128977425250405, face=[130614891529816], skin=3, height=1.03))
def _montana(K): suit(K, .74, 'notch', 'SPREAD', None, spread=True, wide=.88, buttons=1); K.necklace(.022, .52, .34)
who('BigTony', 'Tony Montana', make=_montana, cloth=dict(coat=('suit', (238, 233, 220)), lapel=('suit', (244, 240, 229)), collar=('silk', (166, 24, 34)), shirtcuff=('silk', (166, 24, 34)), square=('silk', (176, 26, 36)), coatbutton=('plain', (206, 196, 176))), stitch=dict(coat=(190, 182, 164), lapel=(190, 182, 164)), shirt=dict(top=(166, 24, 34), under=(238, 233, 220), arms=L((238, 233, 220), (166, 24, 34)), neck=(.30, .74)),
    pants=dict(c=(236, 231, 218), crease=True, belt=(96, 34, 30), shoe=(112, 40, 34)), look=dict(head=74295716469720, h=93415801256469, skin=4))
def _soprano(K): camp(K, .96, hem=-.36, pocket=False); K.necklace(.02, .34, .30)
who('TankTina', 'Tony Soprano', make=_soprano, draw=lambda P: [P.box(n, *q, c) for n in ('coatF', 'coatB') for q, c in (((-.78, -.5, -.34, 1.95), (226, 214, 188)), ((.34, -.5, .78, 1.95), (226, 214, 188)), ((-.60, -.5, -.52, 1.95), (150, 36, 38)), ((.52, -.5, .60, 1.95), (150, 36, 38)))], cloth=dict(coat=('silk', (38, 36, 42)), collar2=('silk', (44, 42, 48)), button=('plain', (226, 214, 188))),
    shirt=dict(top=(38, 36, 42), arms=S((38, 36, 42)), neck=(.28, .42)), pants=dict(c=(146, 126, 100), crease=True, belt=(52, 36, 28), shoe=(60, 42, 32)), look=dict(head=80742243805526, h=7611023035, skin=3, width=1.25))
# ---------- action ----------
who('Goldie', 'Agent 47', make=lambda K: suit(K, .78, square=True), cloth=dict(coat=('suit', (34, 34, 40)), lapel=('suit', (40, 40, 47)), tie=('silk', (168, 18, 28)), square=('cotton', WHITE), coatbutton=('plain', (18, 18, 20))), shirt=dict(top=WHITE, under=(34, 34, 40), arms=L((34, 34, 40), WHITE), hands=(26, 25, 28)), pants=dict(c=(34, 34, 40), **SUITP), look=dict(head=75853796532602, skin=1, height=1.04))
who('BabaYaga', 'John Wick', make=lambda K: suit(K, .74, 'notch', vest=1.22, square=False), cloth=dict(coat=('suit', (30, 30, 35)), lapel=('suit', (37, 37, 43)), vest=('suit', (26, 26, 31)), collar=('cotton', (42, 42, 49)), shirtcuff=('cotton', (42, 42, 49)), tie=('silk', (18, 18, 22)), coatbutton=('plain', (16, 16, 18))), shirt=dict(top=(42, 42, 49), under=(30, 30, 35), arms=L((30, 30, 35), (42, 42, 49))), pants=dict(c=(30, 30, 35), **SUITP),
    look=dict(head=75853796532602, h=91885259763321, face=[6351051364], skin=2))
def _danny(K):                                                          # the end of the night: dinner suit, bow tie undone
    suit(K, .74, 'shawl', 'OPEN', None, square=False, flaps=False, wide=.80); K.leaves(K.Cut('tight'), [(.20, 2.03), (.14, 1.70), (.05, 1.46), (.08, 1.34), (.19, 1.34), (.22, 1.48), (.24, 1.70), (.30, 2.03)], 'tie', .05, .035, .010); K.DENS['tie'] = 1.6
DS = (26, 26, 31)
who('RedMask', 'Danny Ocean', make=_danny, cloth=dict(coat=('suit', DS), lapel=('satin', (38, 38, 45)), collar=('cotton', WHITE), shirtcuff=('cotton', WHITE), tie=('satin', (22, 22, 26)), coatbutton=('satin', (20, 20, 24))), shirt=dict(top=WHITE, under=DS, arms=L(DS, WHITE), neck=(.20, .46)), pants=dict(c=DS, stripe=(42, 42, 50), **SUITP),
    look=dict(head=75853796532602, h=114465164895362, skin=2))
who('Tower', 'Hans Gruber', make=lambda K: suit(K, .72, 'notch', worn='closed', square=True, wide=.82), cloth=dict(coat=('pin', (46, 50, 62)), lapel=('pin', (52, 56, 70)), tie=('silk', (112, 22, 32)), square=('cotton', WHITE), coatbutton=('plain', (24, 24, 30))), shirt=dict(top=WHITE, under=(46, 50, 62), arms=L((46, 50, 62), WHITE)), pants=dict(c=(46, 50, 62), fab='pin', **SUITP), look=dict(head=75853796532602, h=15670199205, face=[13631062181], skin=1))
def _dom(K): tank(K, scoop=1.62)
who('Nitro', 'Dom Toretto', make=_dom, cloth=dict(coat=('knit', (34, 34, 39))), stitch=dict(coat=(70, 70, 78)), shirt=dict(top=(34, 34, 39), arms=[], neck=(.30, .36), cut=1), pants=dict(c=(56, 70, 100), fab='denim', belt=(30, 26, 26), buckle=(200, 200, 204), boot=94, shoe=(34, 31, 31)), look=dict(head=75853796532602, neck=[129055253489985], skin=4, width=1.2, fit=dict(Neck=(.86, .92, .95, 0, 0, 0))))
def _majima(K):
    c = K.Cut('jacket', open=[(2, .42), (1.5, .50), (.8, .52), (-.12, .58)], hem=-.12); K.shell(c, lining=True); K.sleeves(); K.leaves(c, K.SPREAD, 'lapel', .02, .055, .018, .03); K.collar_back('lapel', .6); K.necklace(.024, .56, .34, y=-.55); K.belt(None, .30, .15); K.cuff(.44, .33, .60, 'flap')
def _ink(d, at):                                                       # his chest tattoo: waves and petals down both sides of the open jacket
    for s in (-1, 1):
        for k, z in enumerate((1.62, 1.40, 1.18, .96)): p, q = at(s*.40-.17, z+.13), at(s*.40+.17, z-.13); d.ellipse([*p, *q], fill=((44, 74, 104, 255), (58, 110, 104, 255))[k % 2]); p, q = at(s*.40-.07, z+.06), at(s*.40+.07, z-.06); d.ellipse([*p, *q], fill=((168, 48, 58, 255), (206, 150, 70, 255))[k % 2])
who('MadDog', 'Goro Majima', make=_majima, cloth=dict(coat=('snake', (206, 176, 104)), lapel=('snake', (212, 184, 114)), flap=('snake', (198, 166, 96)), lining=('satin', (52, 40, 34))), shirt=dict(top=None, arms=L((206, 176, 104)), hands=(26, 25, 27), draw=_ink), pants=dict(c=(30, 29, 33), fab='leather', shoe=(196, 166, 96), sole=(40, 34, 30)),
    look=dict(head=97352029854318, h=107915642736022, face=[120691071963167], skin=2))
def _kiryu(K): suit(K, .74, 'peak', 'SPREAD', None, worn='open', spread=True, square=False, wide=.84); K.belt(None, .30, .15); K.necklace(.018, .40, .30)
who('Dragon', 'Kiryu Kazuma', make=_kiryu, cloth=dict(coat=('suit', (196, 196, 200)), lapel=('suit', (204, 204, 208)), collar=('silk', (122, 22, 36)), shirtcuff=('silk', (122, 22, 36)), belt=('leather', (28, 26, 28))), stitch=dict(coat=(148, 148, 154), lapel=(148, 148, 154)), shirt=dict(top=(122, 22, 36), under=(196, 196, 200), arms=L((196, 196, 200), (122, 22, 36)), neck=(.30, .70)),
    pants=dict(c=(194, 194, 198), crease=True, shoe=(236, 234, 230), sole=(60, 56, 54)), look=dict(head=10725826963, h=15737517655, skin=2, width=1.1))
who('Phantom', 'Lupin III', make=lambda K: suit(K, .74, 'notch', wide=.82, square=False), cloth=dict(coat=('suit', (190, 30, 40)), lapel=('suit', (198, 36, 46)), collar=('cotton', (46, 66, 128)), shirtcuff=('cotton', (46, 66, 128)), tie=('satin', (240, 200, 50)), coatbutton=('plain', (120, 16, 24))), stitch=dict(coat=(128, 14, 24), lapel=(128, 14, 24)), shirt=dict(top=(46, 66, 128), under=(190, 30, 40), arms=L((190, 30, 40), (46, 66, 128))),
    pants=dict(c=(208, 206, 198), crease=True, belt=(52, 40, 34), shoe=(56, 40, 32)), look=dict(head=75853796532602, h=134823408616472, face=[73318115800129], skin=2, width=.92))
def _arthurm(K):
    c = K.Cut('jacket', open=[(2, .40), (1.4, .42), (-.30, .52)], hem=-.30); K.shell(c); K.sleeves(loose=.02); K.leaves(c, K.SPREAD, 'lapel', .02, .06, .02, .02); K.collar_back('lapel', .7); K.kerchief(); K.belt(None, .30, .20, 'belt', 'buckle', .035, K.w_hip, .13); K.cuff(.50, .36, .60, 'flap'); [K.patch(c, *((.58, .88) if s > 0 else (-.88, -.58)), 1.02, 1.36, 'flap', .02, point=.05) for s in (1, -1)]; [K.disc((x, -.565, .30), .028, K.w_hip, 'shell', .05, 6) for x in (-.38, -.30, -.22, .22, .30, .38)]
who('TheBoss', 'Arthur Morgan', make=_arthurm, cloth=dict(coat=('leather', (158, 118, 74)), lapel=('leather', (168, 128, 84)), flap=('leather', (146, 108, 67)), scarf=('cotton', (40, 38, 42)), belt=('leather', (74, 48, 32)), shell=('metal', (206, 164, 84))), stitch=dict(coat=(108, 76, 44)), shirt=dict(top=(122, 148, 172), under=(158, 118, 74), arms=L((158, 118, 74)), draw=lambda d, at: [d.line([at(0, 1.9), at(0, .3)], fill=(92, 116, 140, 255), width=2)]+[d.line([at(s*.36, 1.9), at(s*.36, .3)], fill=(70, 50, 38, 255), width=7) for s in (-1, 1)]),
    pants=dict(c=(62, 56, 54), fab='denim', boot=70, shoe=(78, 52, 36), sole=(40, 28, 22)), look=dict(head=11236434712, h=99766212335140, hat=131849616403043, face=[13895692779], skin=2))
def _jack(K):
    c = overcoat(K, kind=None, back='collar3', h=.55, open=[(2, .42), (1.4, .50), (.4, .50), (0, .54), (-1.2, .68)]); K.cuff(.80, .38, .665, 'flap'); K.waistcoat(v=1.15, hem=-.02, back=False); K.sash(K.Cut('tight', half=[(2, 1.0)], front=[(2, .565)], back=[(2, .51)])); K.baldric(K.Cut('tight', front=[(2, .575)]), 'belt', .13, (.42, 1.90), (-.46, .56), .03, False); K.buttons(c, (1.5, 1.2, .9, .6, .3, 0, -.3), lambda z: K.tab(c.open, z)+.07, .05, 'brass', .02); K.shirt_collar('SPREAD', 'collar', c, .03)
who('Jackdaw', 'Jack Sparrow', make=_jack, cloth=dict(coat=('denim', (72, 70, 72)), collar3=('denim', (80, 78, 80)), flap=('denim', (84, 80, 80)), vest=('denim', (76, 92, 112)), sash=('cotton', (188, 172, 150)), belt=('leather', (84, 56, 38)), brass=('metal', (176, 140, 74)), lining=('satin', (92, 74, 58)), collar=('cotton', (226, 218, 198))), draw=lambda P: [P.box('sash', -4, -1+.09*k, 4, -.965+.09*k, (150, 44, 44)) for k in range(24)], stitch=dict(coat=(112, 106, 102)),
    shirt=dict(top=(226, 218, 198), under=(72, 70, 72), arms=L((72, 70, 72), (226, 218, 198)), neck=(.28, .66)), pants=dict(c=(74, 60, 50), fab='denim', boot=66, shoe=(88, 60, 42), sole=(40, 28, 22)), look=dict(head=139384042440431, h=118017309853334, face=[72688669955347], skin=3, fit=dict(Hair=(1, 1, 1.22, 0, 0, 0))))
# ---------- DC ----------
def _joker(K): c = overcoat(K, kind='peak', wide=.90, open=[(2, .40), (1.4, .44), (.4, .44), (-1.2, .56)]); K.waistcoat(v=1.30); K.shirt_collar('POINT'); K.tie(1.22); K.cuff(.34, .27, .54, 'shirtcuff'); K.buttons(c, (.80, .48), lambda z: K.tab(c.open, z)+.08, .055, 'coatbutton'); K.patch(c, .52, .74, 1.10, 1.20, 'square', .02)
HEX = (58, 74, 110)
who('Jester', 'Joker', make=_joker, draw=lambda P: (P.hexes('collar', .07, HEX), P.hexes('shirtcuff', .07, HEX), P.dots('tie', .10, .022, (150, 96, 60))), cloth=dict(coat=('suit', (92, 52, 122)), lapel=('suit', (102, 60, 134)), flap=('suit', (98, 56, 129)), vest=('satin', (74, 112, 62)), collar=('cotton', (156, 176, 200)), shirtcuff=('cotton', (156, 176, 200)), tie=('silk', (60, 84, 62)), lining=('satin', (188, 120, 52)), square=('satin', (196, 130, 50)), coatbutton=('plain', (40, 26, 50))), stitch=dict(coat=(136, 96, 164), lapel=(136, 96, 164)),
    shirt=dict(top=(156, 176, 200), under=(92, 52, 122), arms=L((92, 52, 122), (156, 176, 200)), hands=(104, 70, 130)), pants=dict(c=(70, 50, 92), fab='pin', crease=True, shoe=(74, 48, 36)), look=dict(head=139384042440431, h=85388509487326, face=[15230039096], skin=0))
def _harley(K): bomber(K, open=[(2, .42), (1.5, .52), (.42, .58)], collar=None, hem=.42, two=True, loose=.04, welts=False, lift=.02); K.belt(None, .16, .13, 'belt', 'buckle', .03, K.w_hip, .10); K.necklace(.04, .10, .44, 'choker', -.50); [K.disc((x, -.535, .16), .026, K.w_hip, 'stud', .04, 5) for x in (-.8, -.65, -.5, -.35, .35, .5, .65, .8)]
HB, HR = (38, 74, 164), (190, 30, 44)
def _hq(P):
    for n in ('coatF', 'coatB'):
        halves(P, n, HB, HR)
        for z in (.45, .53): P.box(n, -3.4, z, 3.4, z+.035, (232, 206, 120))
    for n in ('sleeveL', 'sleeveR'): [P.box(n, -3, z, 3, z+.03, (232, 206, 120)) for z in (.39, .46)]; P.box(n, -1.56, .56, -1.38, 2.1, (236, 230, 214))
who('Mayhem', 'Harley Quinn', make=_harley, draw=_hq, cloth=dict(coat=('satin', HB), sleeveL=('satin', HB), sleeveR=('satin', HR), sleevetop=('satin', (150, 40, 90)), collar2=('knit', (232, 226, 208)), belt=('leather', (34, 30, 32)), choker=('leather', (226, 190, 90)), stud=('metal', (222, 222, 226)), zip=('metal', (220, 190, 100))), shirt=dict(top=(240, 238, 232), arms=L(HR), arms2={0: HB, 78: HB}, draw=lambda d, at: [d.polygon([at(s*1.0, 2), at(s*.45, 2), at(s*.62, 1.2), at(s*1.0, 1.1)], fill=(196, 36, 48, 255)) for s in (-1, 1)], cut=112),
    pants=dict(c=(196, 30, 46), c2=(44, 80, 176), fab='satin', short=26, boot=92, sock=(26, (52, 46, 58)), shoe=(30, 28, 32), sole=(224, 222, 220)), look=dict(head=10725626210, h=72314113490658, skin=0))
def _cat(K): c = K.Cut('tight', open=[(2, .30), (1.9, .10), (1.62, 0)]); K.shell(c); K.sleeves(.42, -.035); K.band('coat2'); K.zipper(c, .30, 1.62, wide=.022); K.tube([(.05*K.math.cos(a), -.60, 1.56+.06*K.math.sin(a)) for a in [i*K.math.tau/10 for i in range(10)]], .012, K.w_top, 'zip', 5, True); K.belt(None, .24, .10, 'belt', 'buckle', .035, K.w_hip, .12); [K.patch(K.Cut('tight', front=[(2, .54)]), x-.09, x+.09, .20, .28, 'buckle', .02, K.w_hip) for x in (-.72, -.42, .42, .72)]; K.cuff(.98, .90, .575, 'glove'); K.cuff(.90, .36, .553, 'glove')
who('Prowler', 'Catwoman', make=_cat, cloth=dict(coat=('leather', (40, 38, 46)), coat2=('leather', (48, 46, 55)), glove=('leather', (30, 28, 34)), belt=('leather', (24, 22, 26)), buckle=('metal', (196, 198, 206)), zip=('metal', (206, 208, 214))), stitch=dict(coat=(84, 82, 94)), shirt=dict(top=(40, 38, 46), fab='leather', arms=L((40, 38, 46), (30, 28, 34)), hands=(30, 28, 34), neck=(.12, .18)), pants=dict(c=(40, 38, 46), fab='leather', boot=58, shoe=(26, 24, 29), sole=(16, 15, 18)),
    look=dict(head=10725626210, hat=17349240942, skin=1, width=.92))
def _ivy(K):
    c = K.Cut('tight', open=[(1.55, .0)], hem=-.12, top=1.52, front=[(2, .545), (1.3, .565), (.8, .535), (-.12, .55)]); K.shell(c, shoulders=False, rim=True); R = [(x, 1.50+.05*(i % 2), 180+x*26, True) for i, x in enumerate((-.84, -.60, -.36, -.12, .12, .36, .60, .84))]
    K.leafs(R+[(x, 1.50, 180-x*26, False) for x in (-.80, -.48, -.16, .16, .48, .80)]+[(x, -.02-.04*(i % 2), x*24, True) for i, x in enumerate((-.80, -.52, -.24, .04, .32, .60, .86))]+[(x, -.04, -x*24, False) for x in (-.78, -.40, 0, .40, .78)]+[(.16, 1.02, 150, True), (-.10, .80, 205, True), (.12, .58, 160, True)], size=.19)
    K.tube([(.78-1.5*t, -.60+.02*K.math.sin(t*9), 1.42-1.25*t+.10*K.math.sin(t*8)) for t in [i/12 for i in range(13)]], .025, K.w_body, 'vine', 5); K.cuff(1.02, .94, .56, 'vine')
who('Thorn', 'Poison Ivy', make=_ivy, cloth=dict(coat=('leafy', (52, 122, 58)), leaf=('satin', (78, 158, 70)), vine=('plain', (38, 88, 42))), shirt=dict(top=None, arms=[(66, None), (100, (46, 108, 54))], hands=(46, 108, 54), afab='leafy'), pants=dict(c=(56, 118, 62), fab='leafy', boot=62, shoe=(34, 82, 42), sole=(24, 52, 30)), look=dict(head=11159990982, h=12981246617, hat=104234937398903, skin=0, width=.92))
if __name__ == '__main__':
    ids = [i for c in CREW.values() for k in ('h', 'hat', 'face', 'neck') for i in (lambda v: v if isinstance(v, list) else [v])(c['look'].get(k, []))]
    assert len(CREW) == 45, len(CREW); assert len(ids) == len(set(ids)), [i for i in ids if ids.count(i) > 1]; print('45 characters,', len(ids), 'accessories, none shared')
