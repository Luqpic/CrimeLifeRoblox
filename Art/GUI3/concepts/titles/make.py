# four grounded city titles on the real crate screen (1722x1080)
import math
from PIL import Image
im=Image.open('ref.jpg').size; st=Image.open('street.jpg').size; print(im,st)
INK='#0b0a17'
def octagon(cx,cy,r): return ' '.join(f'{cx+r*math.cos(math.pi/8+i*math.pi/4):.1f},{cy+r*math.sin(math.pi/8+i*math.pi/4):.1f}' for i in range(8))
def x_stop():  # the close button as a red road sign, no spikes
    return (f'<polygon points="{octagon(1640,82,62)}" fill="{INK}"/><polygon points="{octagon(1640,82,55)}" fill="#fff"/><polygon points="{octagon(1640,82,49)}" fill="#d3122f"/>'
            f'<path d="M1620 62 L1660 102 M1660 62 L1620 102" stroke="{INK}" stroke-width="24" stroke-linecap="round"/><path d="M1620 62 L1660 102 M1660 62 L1620 102" stroke="#fff" stroke-width="12" stroke-linecap="round"/>')
def t(x,y,s,fill,extra='',stroke=INK,sw=0,txt='CRATES',rot=0,cls=''):
    st=f'stroke="{stroke}" stroke-width="{sw}" paint-order="stroke" stroke-linejoin="round"' if sw else ''
    return f'<text x="{x}" y="{y}" font-family="LG" font-size="{s}" text-anchor="middle" fill="{fill}" {st} {extra} transform="rotate({rot} {x} {y})">{txt}</text>'
def bolt(x,y): return f'<circle cx="{x}" cy="{y}" r="9" fill="{INK}"/><circle cx="{x}" cy="{y}" r="6" fill="#c9ced8"/><path d="M{x-4} {y-2} L{x+4} {y+2}" stroke="{INK}" stroke-width="2"/>'
def sign():
    return (f'<rect x="-10" y="44" width="470" height="20" fill="{INK}"/><rect x="-10" y="48" width="466" height="11" fill="#8d93a3"/><rect x="-10" y="49" width="466" height="3" fill="#d5d9e2"/>'
            f'<g transform="rotate(-2 240 150)"><rect x="104" y="52" width="16" height="46" fill="{INK}"/><rect x="354" y="52" width="16" height="46" fill="{INK}"/>'
            f'<rect x="46" y="84" width="390" height="142" rx="18" fill="{INK}"/><rect x="53" y="91" width="376" height="128" rx="13" fill="#f4f1ea"/><rect x="61" y="99" width="360" height="112" rx="8" fill="#17724a"/>'
            f'<path d="M61 180 h360 v23 a8 8 0 0 1 -8 8 h-344 a8 8 0 0 1 -8 -8 z" fill="#0f5636"/><path d="M75 108 l60 0 l-26 40 l-34 0 z" fill="#fff" opacity=".12"/>'
            + bolt(112,112)+bolt(362,112) + t(241,192,92,'#fff',sw=0)+'</g>')
def neon():
    g='filter="url(#glow)"'
    return (f'<path d="M110 0 V70 M370 0 V70" stroke="{INK}" stroke-width="8"/><path d="M110 0 V70 M370 0 V70" stroke="#6b6880" stroke-width="3" stroke-dasharray="9 5"/>'
            f'<rect x="46" y="66" width="392" height="160" rx="22" fill="{INK}"/><rect x="54" y="74" width="376" height="144" rx="16" fill="#1a1238"/>'
            f'<rect x="68" y="88" width="348" height="116" rx="14" fill="none" stroke="#ff2fb4" stroke-width="9" {g}/><rect x="68" y="88" width="348" height="116" rx="14" fill="none" stroke="#ffd0ef" stroke-width="3.5"/>'
            + t(242,180,84,'none',f'{g}',stroke='#ffb21a',sw=9)+t(242,180,84,'#fff7dd',stroke='#ffc53a',sw=5))
def spray():
    import random; r=random.Random(4)
    dots=''.join(f'<circle cx="{242+r.gauss(0,130):.0f}" cy="{140+r.gauss(0,52):.0f}" r="{abs(r.gauss(0,2.4))+.8:.1f}" fill="#ffcf2e" opacity=".85"/>' for _ in range(150))
    drip=''.join(f'<path d="M{x} 172 V{y}" stroke="#ffcf2e" stroke-width="{w}" stroke-linecap="round"/>' for x,y,w in ((104,226,7),(168,206,5),(243,244,8),(322,214,5),(381,232,6)))
    return (f'<ellipse cx="242" cy="142" rx="196" ry="66" fill="#ffcf2e" opacity=".28" filter="url(#soft)"/>{dots}'
            f'<g filter="url(#rough)">{drip}'+t(242,184,112,'#ffcf2e',stroke='#0b0a17',sw=16,rot=-5)+t(242,184,112,'#ffcf2e',rot=-5)+'</g>')
def letters():
    return (f'<g transform="rotate(-2 242 150)">'+''.join(t(242+d,190+d,112,'#5a3a10' if d<12 else INK,stroke=INK if d>=12 else '#5a3a10',sw=4) for d in (13,10,8,6,4,2))
            + t(242,190,112,'#ffd45a',stroke=INK,sw=14)+t(242,190,112,'url(#gold)')+'</g>'
            f'<path d="M40 214 H446" stroke="{INK}" stroke-width="16"/><path d="M42 212 H444" stroke="#8d93a3" stroke-width="7"/>')
# selected tile and card: lamp light instead of a fire burst
def picked(col):
    return (f'<polygon points="24,292 318,304 326,484 38,496" fill="{col}"/><polygon points="24,292 318,304 326,484 38,496" fill="none" stroke="{INK}" stroke-width="7"/>'
            f'<ellipse cx="176" cy="380" rx="112" ry="78" fill="#fff2b0" opacity=".75" filter="url(#soft)"/>'
            f'<image href="ref.jpg" x="0" y="0" width="1722" height="1080" clip-path="url(#crate)"/>' + t(185,474,40,'#fff',sw=14,txt='STANDARD',rot=-1.5))
card=(f'<image href="street.jpg" x="700" y="852" width="0" height="0"/>'
      f'<rect x="748" y="884" width="40" height="124" fill="#0b0733"/><rect x="936" y="884" width="26" height="124" fill="#0b0733"/>'
      f'<ellipse cx="862" cy="952" rx="126" ry="112" fill="#ffd45a" opacity=".55" filter="url(#soft)"/>'
      f'<image href="ref.jpg" x="0" y="0" width="1722" height="1080" clip-path="url(#card)"/><image href="ref.jpg" width="1722" height="1080" clip-path="url(#side)"/>')
W,H=1722,1080
def screen(name,title,col,i):
    ox,oy=(i%2)*(W+40),(i//2)*(H+110)
    return (f'<g transform="translate({ox} {oy})"><rect width="{W}" height="100" fill="#fff"/><text x="10" y="76" font-family="LG" font-size="74" fill="#111">{name}</text><g transform="translate(0 100)">'
            f'<image href="ref.jpg" width="{W}" height="{H}"/>'
            f'<g clip-path="url(#hole)"><image href="street.jpg" x="-40" y="-60" width="1840" height="1154" preserveAspectRatio="none"/><rect width="600" height="300" fill="#120a3a" opacity=".58"/></g>'
            f'<g clip-path="url(#hole2)"><image href="street.jpg" x="-60" y="-60" width="1840" height="1154" preserveAspectRatio="none"/><rect x="1500" width="222" height="170" fill="#120a3a" opacity=".35"/></g>'
            f'<path d="M0 0 H{W} V20 H0 Z M0 0 H14 V270 H0 Z M1706 0 H1722 V260 H1706 Z" fill="#f1ebe0"/><path d="M14 18 H1706 M16 18 V268 M1706 18 V250" stroke="{INK}" stroke-width="6"/>'
            f'{picked(col)}{card}{title}{x_stop()}</g></g>')
defs='''<defs><filter id="glow" x="-30%" y="-60%" width="160%" height="220%"><feGaussianBlur stdDeviation="11"/></filter><filter id="soft" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="22"/></filter>
<filter id="rough"><feTurbulence type="fractalNoise" baseFrequency=".05" numOctaves="2" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="5"/></filter>
<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff3a8"/><stop offset=".5" stop-color="#ffd21a"/><stop offset="1" stop-color="#ff9d14"/></linearGradient>
<clipPath id="hole"><path d="M60 24 H430 V262 L330 280 L90 268 L60 240 Z"/></clipPath><clipPath id="hole2"><path d="M1568 24 H1704 V150 H1568 Z"/></clipPath>
<clipPath id="crate"><path d="M112 342 L178 312 L240 338 L240 400 L176 434 L112 412 Z"/></clipPath><clipPath id="card"><path d="M786 868 L796 858 L928 862 L936 872 L934 1034 L926 1044 L792 1040 L784 1030 Z"/></clipPath>
<clipPath id="side"><path d="M640 900 H762 V1052 H640 Z M960 900 H1082 V1060 H960 Z"/></clipPath></defs>'''
names=[('A  STREET SIGN',sign(),'#17724a'),('B  NEON SIGN',neon(),'#7a1f9a'),('C  SPRAY PAINT',spray(),'#d3122f'),('D  SHOPFRONT LETTERS',letters(),'#b3541a')]
TW,TH=2*W+40,2*(H+110)
html=f'<!doctype html><style>@font-face{{font-family:LG;src:url(lg.ttf)}}body{{margin:0;background:#fff}}</style><svg xmlns="http://www.w3.org/2000/svg" width="{TW//2}" height="{TH//2}" viewBox="0 0 {TW} {TH}">{defs}'+''.join(screen(n,b,c,i) for i,(n,b,c) in enumerate(names))+'</svg>'
open('mock.html','w').write(html); print(TW//2,TH//2)
