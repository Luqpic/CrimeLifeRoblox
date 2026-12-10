# A Sculta car from a traced blueprint (2026-12-10; developer: "Let's try to rebuild again, perhaps you need better
# references ... build one of these and if it's good, we can build all of them"; "avoid having floating parts and
# consider z-fighting too"). Reads <sheet>.views.json (extract.py) and this file's pick list for the car, writes
# Art/Cars/Sculta/<car>.sculta.
#   body    the traced side, front and top silhouettes intersected (the wheels and the gap under the car taken off the
#           side view), so the proportions are the drawing's
#   cabin   hollowed by an inward vertex-normal offset (even walls), its windows cut from the traced window shapes and
#           the same shapes made the glass (flush, edge to edge with the frame: no overlapping faces)
#   decals  a traced shape through a layer straddling the surface (solidify, offset 0) and unioned in: the inner half
#           merges into the body, the outer half stands proud by a fixed amount. Never flush, never loose.
#   seams   traced panel outlines cut through an inward skin layer (grooves)
#   inside  seats on bases into the floor, a dash into the front wall, a steering wheel on its column
# usage: uv run --no-project --with shapely --with numpy python gen_car.py sedan
import json, math, os, re, subprocess, sys
from shapely.geometry import LineString, MultiPolygon, Point, Polygon, box
from shapely.ops import unary_union
from frames import load

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "Sculta")

CARS = {
    "sedan": dict(
        sheet="sedan", height=7.2, key="Sedan",
        tyres=dict(side=[22, 23], front=18), body_bottom=1.01,
        # the front and top silhouettes come from the traced regions less these (the mirrors: they would widen the whole
        # cabin band); the mirrors are their own solids (front view x z, top view x y)
        skip=dict(front=[3, 4, 6, 7], top=[0, 35, 9, 33]), mirrors=dict(front=[3, 4], top=[0, 35]),
        windows=dict(side=[6, 5, 8], front=[2], rear=[2]),
        cabin=dict(y0=-4.9, y1=4.7, floor=1.8, ws_y1=4.6, rw_y0=-5.9),
        seat=2.6, seats=[(-1.75, 0.95), (1.75, 0.95), (-1.75, -2.55), (1.75, -2.55)],
        dash=dict(y0=3.0, y1=4.75, z0=3.45, z1=4.4),
        exhaust=dict(x=2.42, r=0.12),  # a tip in a round socket in the rear valance
        paint=(0.16, 0.36, 0.7),
        # parts, read for what they are rather than line by line (developer, 2026-12-10: "The outline in the reference is
        # there to show you the shape of the car, don't literally draw teh outlines on the car, use bezels to show an
        # extrsuion to separeate the parts, not lines ... teh rear lights is supposed to connect with each other ... Get
        # a gist of what connects and what doesn't"). Regions of one part merge into one unit; face + side regions wrap
        # the corner; sub = a second colour standing 0.025 above the first; panels are raised skins with chamfers.
        parts=[
            dict(m="Plate", t=0.05, face=("rear", [12])),
            dict(m="Paint", t=0.05, face=("top", [16]), inset=0.16),  # the hood
            dict(m="Paint", t=0.05, face=("top", [20]), inset=0.16),  # the trunk lid
            dict(m="Paint", t=0.05, side=[1], below_windows=True, inset=0.1),  # the front door skin
            dict(m="Paint", t=0.05, side=[2], below_windows=True, inset=0.1),  # the rear door skin
        ],
        # lamps as assemblies (developer, 2026-12-10: "Model the entire headlight as ONE cohesive assembly ... a proper outer
        # headlight housing ... a properly shaped, continuous transparent lens with integrated internal reflector/projector
        # details ... Keep protrusion to a minimum"): a housing pocket set into the body (wrapping the corner), one clear
        # lens just under the surface, the lamp sections inside on the housing floor
        lamps=[
            # (second pass, developer: "ONE COHESIVE HEADLIGHT ... Reduce the excessive thickness and size of the current
            # white housing ... Give the indicator a deliberately shaped profile rather than a simple rectangular block")
            dict(view="front", face=[9, 10, 8, 11], side=[18, 17, 24], design="head"),
            dict(view="rear", face=[9, 10, 13, 14], side=[14, 19], design="tail", sections=[("Indicator", [13, 14], [19])]),
        ],
        # bumpers (developer, 2026-12-10, "VEHICLE BODYWORK REFINEMENT – FRONT & REAR BUMPERS"; picker: body colour + dark
        # lower trim): moulded in the paint colour, the upper band standing a little prouder than the lower (the sheet's
        # crease), a dark lower lip; every band wraps the corners and ends on the sides in an arc round the wheel arch
        bumpers=[dict(view="front", upper=[16], lower=[19], intake=[20]),
                 dict(view="rear", upper=[15], lower=[18], reflectors=True)],
        grille=dict(ids=[12], frame=0.14, bars=2),
        handles=[[13, 16], [12, 15]],
    ),
    "hatchback": dict(
        sheet="hatchback", height=7.0, key="Hatchback",
        tyres=dict(side=[30, 31], track=3.15, tw=1.05), body_bottom=0.82,
        skip=dict(front=[9, 10, 11, 12, 14, 15, 24, 25], top=[0, 1, 60, 61, 2, 3, 53, 54]), mirrors=dict(front=[9, 10], top=[2, 53]),
        windows=dict(side=[6, 7], front=[8], rear=[8]),
        cabin=dict(y0=-6.5, y1=2.9, floor=1.65),
        seat=2.45, seats=[(-1.6, -0.4), (1.6, -0.4), (-1.6, -3.2), (1.6, -3.2)],
        dash=dict(y0=1.4, y1=2.9, z0=3.4, z1=4.3),
        exhaust=dict(x=[-2.06, 2.06], r=0.11),
        paint=(0.11, 0.57, 0.59),
        parts=[
            dict(m="Plate", t=0.05, face=("rear", [21])),
            dict(m="Paint", t=0.05, face=("rear", [15]), inset=0.12),  # the tailgate
            dict(m="Paint", t=0.05, face=("top", [24]), inset=0.16),  # the hood
            dict(m="Paint", t=0.05, side=[14], below_windows=True, inset=0.1),  # the door skin
        ],
        lamps=[dict(view="front", face=[16, 17], design="head"),
               dict(view="front", face=[26, 27], design="plain"),  # fog lamps
               dict(view="rear", face=[16, 17], design="tail", sections=[("Indicator", [22, 23], [])])],
        bumpers=[dict(view="front", upper=[20], lower=[30], intake=[29]),
                 dict(view="rear", upper=[24], lower=[29], reflectors=True)],
        recesses=[("front", [22], 0.12)],  # the slot grille under the bonnet
        handles=[[22]],
    ),
    "suv": dict(
        sheet="suv", height=8.1, key="SUV",
        tyres=dict(side=[49, 50], r=1.62, track=3.4, tw=1.2), body_bottom=1.52,
        skip=dict(front=[10, 11], top=[0, 84, 1, 2, 5, 92, 94, 96, 97, 98, 99, 100]), mirrors=dict(front=[10, 11], top=[0, 84]),
        windows=dict(side=[12, 13, 15, 10], front=[7], rear=[6]),
        cabin=dict(y0=-8.0, y1=3.5, floor=2.4),
        seat=3.2, seats=[(-1.7, 0.5), (1.7, 0.5), (-1.7, -2.7), (1.7, -2.7)],
        dash=dict(y0=2.0, y1=3.5, z0=4.3, z1=5.2),
        exhaust=dict(x=2.4, r=0.13),
        paint=(0.59, 0.61, 0.64),
        parts=[
            dict(m="Plate", t=0.05, face=("rear", [16])),
            dict(m="Paint", t=0.05, face=("rear", [15]), inset=0.12),  # the tailgate
            dict(m="Paint", t=0.05, face=("top", [32]), inset=0.16),  # the hood
            dict(m="Paint", t=0.05, side=[26], below_windows=True, inset=0.1),  # the front door skin
            dict(m="Paint", t=0.05, side=[21], below_windows=True, inset=0.1),  # the rear door skin
        ],
        lamps=[dict(view="front", face=[19, 21], design="head"),
               dict(view="front", face=[33, 34], design="plain", m="Indicator"),  # corner markers
               dict(view="rear", face=[17, 18], design="tail", sections=[("Indicator", [23, 24], [])])],
        bumpers=[dict(view="front", upper=[48, 49, 50], lower=[59]),
                 dict(view="rear", upper=[26], lower=[31], reflectors=True)],
        recesses=[("front", [67, 68, 69, 70], 0.1)],  # the skid plate's slots
        grille=dict(ids=[20], frame=0.14, bars=2),
        handles=[[33], [32]],
    ),
    "taxi": dict(
        sheet="taxi", height=7.75, key="Taxi",
        tyres=dict(side=[123, 124], r=1.45, track=3.35, tw=1.15), body_bottom=1.05,
        skip=dict(front=[5, 6], top=[0, 51]), mirrors=dict(front=[5, 6], top=[0, 51]),
        roof=[dict(front=[0, 1], side=[0, 1], m="Plate")],  # the roof sign
        windows=dict(side=[8, 9, 11], front=[4], rear=[4]),
        cabin=dict(y0=-5.1, y1=3.8, floor=1.85, rw_y0=-5.6),
        seat=2.65, seats=[(-1.75, 1.0), (1.75, 1.0), (-1.75, -1.9), (1.75, -1.9)],
        dash=dict(y0=2.3, y1=3.8, z0=3.5, z1=4.4),
        exhaust=dict(x=2.43, r=0.12),
        paint=(0.98, 0.77, 0.08),
        parts=[
            dict(m="Plate", t=0.05, face=("rear", [16])),
            dict(m="Paint", t=0.05, face=("rear", [15]), inset=0.1),  # the boot's rear panel
            dict(m="Paint", t=0.05, face=("top", [15]), inset=0.16),  # the hood
            dict(m="Paint", t=0.05, face=("top", [21]), inset=0.16),  # the boot lid
            dict(m="Paint", t=0.05, side=[117], below_windows=True, inset=0.1),  # the front door skin
            dict(m="Paint", t=0.05, side=[116], below_windows=True, inset=0.1),  # the rear door skin
        ],
        lamps=[dict(view="front", face=[10, 11, 13, 14], design="head"),
               dict(view="rear", face=[13, 14, 17, 18], design="tail", sections=[("Indicator", [17, 18], [])])],
        bumpers=[dict(view="front", upper=[20, 21, 22, 18, 19], lower=[23]),
                 dict(view="rear", upper=[21, 22, 23, 19, 20], lower=[24], reflectors=True)],
        grille=dict(ids=[9], frame=0.14, bars=3),
        handles=[[16], [15]],
    ),
    "van": dict(
        sheet="van", height=10.4, key="Van",
        # the drawn roof rack read as a second roof (the review): cut off, a low rack of two rails and three bars instead
        side_cut=[("rect", -6.6, 9.32, 0.9, 12.0)],
        beams=[dict(side=("rect", -5.8, 9.25, 0.3, 9.5), x=2.3, hw=0.15, m="Trim"),
               dict(side=("rect", -5.8, 9.25, 0.3, 9.5), x=-2.3, hw=0.15, m="Trim"),
               dict(side=("rect", -5.4, 9.3, -5.0, 9.6), hw=2.45, m="Trim"),
               dict(side=("rect", -2.95, 9.3, -2.55, 9.6), hw=2.45, m="Trim"),
               dict(side=("rect", -0.5, 9.3, -0.1, 9.6), hw=2.45, m="Trim")],
        tyres=dict(side=[57, 58], r=1.55, track=3.55, tw=1.3), body_bottom=1.7,
        skip=dict(front=[14, 15], top=[0, 75, 1, 2, 74, 78]), mirrors=dict(front=[14, 15], top=[0, 75]),
        windows=dict(side=[32], front=[13], rear=[19, 20]),
        cabin=dict(y0=-7.7, y1=5.2, floor=2.7),
        seat=3.55, seats=[(-1.75, 2.2), (1.75, 2.2), (-1.75, -1.4), (1.75, -1.4)],
        dash=dict(y0=3.6, y1=5.2, z0=4.6, z1=5.5),
        exhaust=dict(x=3.2, r=0.14),
        paint=(0.89, 0.89, 0.9),
        parts=[
            dict(m="Plate", t=0.05, face=("rear", [42])),
            dict(m="Paint", t=0.05, face=("rear", [13]), inset=0.1),  # the rear doors
            dict(m="Paint", t=0.05, face=("rear", [14]), inset=0.1),
            dict(m="Paint", t=0.05, face=("top", [20]), inset=0.16),  # the hood
            dict(m="Paint", t=0.05, side=[46], below_windows=True, inset=0.1),  # the front door skin
            dict(m="Paint", t=0.05, side=[30], below_windows=True, inset=0.1),  # the sliding door
        ],
        lamps=[dict(view="front", face=[21, 22, 25, 23, 24, 28], design="head"),
               dict(view="rear", face=[29, 31, 35, 30, 32, 36], design="tail", sections=[("Indicator", [35, 36], [])])],
        bumpers=[dict(view="front", upper=[42, 43, 45, 40, 41], lower=[42, 43, 45, 40, 41]),
                 dict(view="rear", upper=[41], lower=[41], reflectors=True)],
        grille=dict(ids=[26, 27, 32, 33, 34, 35, 30], frame=0.12, bars=2, hull=True),
        handles=[[42], [40]],
    ),
    "muscle": dict(
        sheet="muscle", height=6.0, key="Muscle",
        tyres=dict(side=[26, 21], front=35), body_bottom=1.0,
        skip=dict(front=[8, 10], top=[4, 43, 0, 47, 1, 2, 45, 49]), mirrors=dict(front=[8, 10], top=[4, 43]),
        roof=[dict(front=[6], side=[8], m="Paint")],  # the hood scoop, moulded in the body colour (the review)
        windows=dict(side=[5, 7], front=[2], rear=[2]),
        cabin=dict(y0=-5.8, y1=2.4, floor=1.45, ws_y1=2.75),
        seat=2.3, seats=[(-1.65, -0.6), (1.65, -0.6), (-1.65, -3.0), (1.65, -3.0)],
        dash=dict(y0=1.2, y1=2.3, z0=3.3, z1=4.0),
        exhaust=dict(x=[-2.08, 2.1], r=0.15),
        paint=(0.09, 0.36, 0.21),
        parts=[
            dict(m="Plate", t=0.05, face=("rear", [29])),
            dict(m="Paint", t=0.05, face=("top", [13]), inset=0.16),  # the hood
            dict(m="Paint", t=0.05, face=("top", [27]), inset=0.16),  # the trunk lid
            dict(m="Paint", t=0.05, side=[17], below_windows=True, inset=0.1),  # the door skin
        ],
        lamps=[dict(view="front", face=[19, 20], design="head"),
               dict(view="front", face=[37, 38], design="plain"),  # fog lamps
               dict(view="rear", face=[15, 16], design="tail", sections=[("Indicator", [18, 20], [])])],
        bumpers=[dict(view="front", upper=[34], lower=[39, 43], intake=[40]),
                 dict(view="rear", upper=[23], lower=[31], reflectors=True)],
        grille=dict(ids=[14], frame=0.14, bars=3),
        handles=[(-1.75, 3.55)],
    ),
    "pickup": dict(
        sheet="pickup", height=8.0, key="Pickup",
        tyres=dict(side=[33, 34], front=29), body_bottom=2.0,
        skip=dict(front=[4, 5], top=[22, 70, 54, 0, 1, 2, 3, 4, 5, 6, 7, 9, 10, 11, 12, 13, 14, 16, 19, 75, 76, 77, 78, 79, 80,
                                     81, 82, 83, 84, 85, 86, 87, 88, 90, 91, 94, 95]), mirrors=dict(front=[4, 5], top=[22, 70]),
        windows=dict(side=[6, 7], front=[3], rear=[5]),
        cabin=dict(y0=-2.4, y1=4.4, floor=2.8, ws_y1=4.8),
        seat=3.65, seats=[(-1.75, 1.6), (1.75, 1.6), (-1.75, -0.9), (1.75, -0.9)],
        dash=dict(y0=3.0, y1=4.4, z0=4.8, z1=5.6),
        exhaust=dict(x=2.4, r=0.14),
        paint=(0.52, 0.1, 0.1),
        bed=dict(ids=[49], floor=4.2), plan_round=0.15,
        parts=[
            dict(m="Plate", t=0.05, face=("rear", [36])),
            dict(m="Paint", t=0.05, face=("rear", [15]), inset=0.12),  # the tailgate
            dict(m="Paint", t=0.05, face=("top", [41]), inset=0.16),  # the hood
            dict(m="Paint", t=0.05, side=[2], below_windows=True, inset=0.1),  # the front door skin
            dict(m="Paint", t=0.05, side=[1], below_windows=True, inset=0.1),  # the rear door skin
        ],
        lamps=[dict(view="front", face=[14, 16], design="head"),
               dict(view="front", face=[35, 37], design="plain"),  # fog lamps
               dict(view="rear", face=[18, 19], design="tail", inset=0.03, sections=[("Indicator", [24, 25], [])])],
        bumpers=[dict(view="front", upper=[24, 25, 28], lower=[40], intake=[36]),
                 dict(view="rear", upper=[30], lower=[38], reflectors=True)],
        grille=dict(ids=[13], frame=0.16, bars=2),
        handles=[[17], [16]],
    ),
    "coupe": dict(
        sheet="coupe", height=5.6, key="Coupe",
        tyres=dict(side=[31, 32], r=1.36, front=15), body_bottom=0.55,
        skip=dict(front=[5, 6, 8, 9], top=[0, 1, 56, 57]), mirrors=dict(front=[5, 6], top=[0, 56]),
        windows=dict(side=[4, 6], front=[4], rear=[5]),
        cabin=dict(y0=-3.9, y1=2.4, floor=1.2, ws_y1=3.0, rw_y0=-5.85),
        seat=2.1, seats=[(-1.55, -0.5), (1.55, -0.5), (-1.55, -2.8), (1.55, -2.8)],
        dash=dict(y0=1.0, y1=2.4, z0=3.0, z1=3.7),
        exhaust=dict(x=[-1.97, 1.97], r=0.17),
        paint=(0.93, 0.46, 0.09),
        parts=[
            dict(m="Paint", t=0.05, face=("rear", [21]), inset=0.1),  # the boot panel
            dict(m="Paint", t=0.05, face=("top", [26]), inset=0.16),  # the hood
            dict(m="Paint", t=0.05, face=("top", [31]), inset=0.16),  # the boot lid
            dict(m="Paint", t=0.05, side=[17], below_windows=True, inset=0.1),  # the door skin
        ],
        lamps=[dict(view="front", face=[12, 13], design="head"),
               dict(view="rear", face=[15, 16], design="tail", sections=[("Indicator", [20, 22], [])])],
        bumpers=[dict(view="front", upper=[14], lower=[24], intake=[21]),
                 dict(view="rear", upper=[23], lower=[26], reflectors=True)],
        handles=[[25]],
    ),
    "supercar": dict(
        sheet="supercar", height=5.0, key="Supercar",
        tyres=dict(side=[38, 36], r=1.3, track=3.3, tw=1.3), body_bottom=0.5,
        skip=dict(front=[15, 16], top=[1, 51]), mirrors=dict(front=[15, 16], top=[1, 51]),
        roof=[dict(front=[0, 1, 2, 4, 5], side=[0], cut_side=[15], posts=[-1.77, 1.77], m="Trim")],  # the rear wing
        windows=dict(side=[5, 8], front=[[8, 9, 10]], rear=[8]),
        cabin=dict(y0=-2.4, y1=1.9, floor=1.1, ws_y1=4.3),
        seat=1.95, seats=[(-1.45, -0.5), (1.45, -0.5)],
        dash=dict(y0=1.2, y1=2.2, z0=2.8, z1=3.4),
        exhaust=dict(x=[-1.17, 1.17], r=0.17),
        paint=(0.82, 0.09, 0.13),
        parts=[
            dict(m="Plate", t=0.05, face=("rear", [34])),
            dict(m="Paint", t=0.05, face=("top", [2]), inset=0.16),  # the front lid
            dict(m="Paint", t=0.05, side=[24], below_windows=True, inset=0.1),  # the door skin
        ],
        # (the sheet's front view is drawn from above: its lamps at the side view's height are the slanted 25 / 26)
        lamps=[dict(view="front", face=[25, 26], design="head"),
               dict(view="rear", face=[23, 24], design="tail", sections=[("Indicator", [26, 31], [])])],
        bumpers=[dict(view="front", upper=[22], lower=[38]),
                 dict(view="rear", upper=[12], lower=[39], reflectors=True)],
        recesses=[("front", [32], 0.15), ("front", [33], 0.15)],
        handles=[[33]],
    ),
    "police": dict(
        sheet="police", height=7.8, key="PoliceCruiser", police=True,
        tyres=dict(side=[48, 49], track=3.45, tw=1.1), body_bottom=1.05,
        skip=dict(front=[21, 22, 23], top=[0, 1, 2, 3, 86, 84]), mirrors=dict(front=[22, 23], top=[0, 86]),
        roof=[dict(front=[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 12], side=[0, 1, 2, 3, 4], lightbar=True)],
        side_cut=[39], pushbar=dict(side=[39], up=[31, 32], bars=[[35, 36], [52, 53]]),
        windows=dict(side=[16, 17, 19], front=[[18, 19]], rear=[[20, 21]]),
        cabin=dict(y0=-4.4, y1=2.9, floor=2.0, ws_y1=3.2, rw_y0=-6.1),
        seat=2.9, seats=[(-1.75, 0.8), (1.75, 0.8), (-1.75, -2.4), (1.75, -2.4)],
        dash=dict(y0=1.8, y1=3.0, z0=3.8, z1=4.6),
        exhaust=dict(x=-2.5, r=0.13),
        paint=(0.09, 0.09, 0.1),
        parts=[
            dict(m="Plate", t=0.05, face=("rear", [32, 33])),
            dict(m="Paint", t=0.05, face=("top", [22, 49]), inset=0.16),  # the hood
            dict(m="Paint", t=0.05, face=("top", [26, 59]), inset=0.16),  # the trunk lid
            dict(m="Paint2", t=0.05, side=[27], below_windows=True, inset=0.1),  # the doors in the second colour (white)
            dict(m="Paint2", t=0.05, side=[9], below_windows=True, inset=0.1),
        ],
        lamps=[dict(view="front", face=[37, 38, 39, 40], design="head"),
               dict(view="rear", face=[28, 29, 30, 35], design="tail", sections=[("Indicator", [30, 35], [])])],
        bumpers=[dict(view="front", upper=[46, 47], lower=[62, 63]),
                 dict(view="rear", upper=[46, 47], lower=[58, 59], reflectors=True)],
        grille=dict(ids=[42, 45], frame=0.12, bars=2),
        handles=[[42], [40]],
    ),
    "policesuv": dict(
        sheet="policesuv", height=8.4, key="PoliceSUV", police=True,
        tyres=dict(side=[48, 49], track=3.75, tw=1.2), body_bottom=1.9,
        skip=dict(front=[17, 18, 20], top=[0, 103, 17, 109, 1, 3, 115, 116, 124]), mirrors=dict(front=[17, 18], top=[0, 103]),
        roof=[dict(front=[0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 11], side=[0, 1, 2, 3], lightbar=True)],
        side_cut=[30], pushbar=dict(side=[30], up=[22, 23], bars=[[26, 32], [62]]),
        windows=dict(side=[16, 14, 15], front=[16], rear=[20]),
        cabin=dict(y0=-8.0, y1=3.6, floor=2.6, ws_y1=3.95),
        seat=3.5, seats=[(-1.75, 0.9), (1.75, 0.9), (-1.75, -2.6), (1.75, -2.6)],
        dash=dict(y0=2.3, y1=3.6, z0=4.7, z1=5.6),
        exhaust=dict(x=2.3, r=0.14),
        paint=(0.09, 0.09, 0.1),
        parts=[
            dict(m="Plate", t=0.05, face=("rear", ("rect", -0.75, 2.45, 0.75, 3.15))),
            dict(m="Paint", t=0.05, face=("rear", [27]), inset=0.12),  # the tailgate
            dict(m="Paint", t=0.05, face=("top", [48]), inset=0.16),  # the hood
            dict(m="Paint2", t=0.05, side=[10], below_windows=True, inset=0.1),  # the doors in the second colour (white)
            dict(m="Paint2", t=0.05, side=[9], below_windows=True, inset=0.1),
        ],
        lamps=[dict(view="front", face=[27, 28], design="head"),
               dict(view="rear", face=[30, 31], design="tail")],
        bumpers=[dict(view="front", upper=[48, 49], lower=[64, 65]),
                 dict(view="rear", upper=[37], lower=[51], reflectors=True)],
        grille=dict(ids=[32, 34, 35, 37, 38, 47], frame=0.12, bars=2, hull=True),
        handles=[[34], [32]],
    ),
    "swat": dict(
        sheet="swat", height=9.0, key="SWAT", police=True,
        tyres=dict(side=[91, 92], track=3.6, tw=1.3), body_bottom=1.6,
        skip=dict(front=[25, 26, 27, 28, 32, 33, 34, 35, 37, 38],
                  top=[0, 1, 2, 160, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 163, 164, 166, 167, 168, 169, 170, 171, 173, 174, 175,
                       176, 177, 178]), mirrors=dict(front=[25, 26], top=[2, 160]),
        roof=[dict(front=[3, 4, 7, 9, 12], side=[1, 2, 3, 7], lightbar=True)],
        side_cut=[81], pushbar=dict(side=[81], up=[49, 50], bars=[[54], [68]]),
        windows=dict(side=[36, 31, 32], front=[22, 23], rear=[39, 40]),
        cabin=dict(y0=-8.3, y1=3.5, floor=2.4, ws_y1=3.9),
        seat=3.4, seats=[(-1.75, 1.0), (1.75, 1.0), (-1.75, -3.0), (1.75, -3.0)],
        dash=dict(y0=2.2, y1=3.5, z0=4.6, z1=5.5),
        exhaust=dict(x=2.56, r=0.15),
        paint=(0.1, 0.125, 0.18),
        parts=[
            dict(m="Plate", t=0.05, face=("rear", [71])),
            dict(m="Paint", t=0.05, face=("rear", [23]), inset=0.1),  # the rear doors
            dict(m="Paint", t=0.05, face=("rear", [24]), inset=0.1),
            dict(m="Paint", t=0.05, face=("top", [47]), inset=0.16),  # the hood
            dict(m="Paint", t=0.05, side=[25], below_windows=True, inset=0.1),  # the front door
        ],
        lamps=[dict(view="front", face=[48, 51], design="head"),
               dict(view="rear", face=[55, 58], design="tail", inset=0.03)],
        bumpers=[dict(view="front", upper=[69, 70, 72], lower=[104]),
                 dict(view="rear", upper=[76, 77], lower=[83], reflectors=True)],
        grille=dict(ids=[47], frame=0.12, bars=3, hull=True),
        handles=[(1.6, 4.9), (-2.5, 4.9)],
    ),
    "boxtruck": dict(
        sheet="boxtruck", height=10.5, key="BoxTruck", join_pieces=True, rear_split=1.9,
        tyres=dict(side=[52, 53], r=1.58, track=3.7, tw=1.3), body_bottom=1.45,
        skip=dict(front=[10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21], top=[0, 36, 1, 33],
                  rear=[14, 15, 17, 18]),
        mirrors=dict(front=[16, 17], top=[1, 33]),
        windows=dict(side=[10], front=[9], rear=[]),
        cabin=dict(y0=2.8, y1=7.0, floor=3.0, ws_y0=2.5, ws_y1=7.4),
        seat=4.2, seats=[(-1.9, 4.3), (0.0, 4.3), (1.9, 4.3)],
        dash=dict(y0=5.6, y1=7.0, z0=5.0, z1=5.7),
        exhaust=dict(x=2.6, r=0.14),
        paint=(0.93, 0.93, 0.94),
        parts=[
            dict(m="Plate", t=0.05, face=("front", [39])),
            dict(m="Paint", t=0.05, face=("rear", ("rect", -3.4, 3.65, 3.43, 9.5))),  # the roller door
            dict(m="Paint", t=0.05, side=[4, 16, 17], inset=0.2),  # the box's side panel
            dict(m="Paint", t=0.05, side=[8], below_windows=True, inset=0.1),  # the door skin
        ],
        lamps=[dict(view="front", face=[25, 26, 27, 28], design="head"),
               dict(view="rear", face=[39, 40, 41, 42, 43, 44], design="tail", inset=0.03, sections=[("Indicator", [39, 44], [])])],
        bumpers=[dict(view="front", upper=[36], lower=[41]),
                 dict(view="rear", upper=[35, 37, 38], lower=[46, 48, 50], reflectors=True)],
        grille=dict(ids=[24], frame=0.14, bars=3, hull=True),
        handles=[(3.4, 5.1)],
    ),
    "ambulance": dict(
        sheet="ambulance", height=10.0, key="Ambulance", join_pieces=True, rear_split=2.1,
        tyres=dict(side=[79, 81], r=1.63, track=3.7, tw=1.2), body_bottom=1.6,
        skip=dict(front=[32, 33, 37, 38, 0, 1, 2, 6, 7, 8, 9, 10, 12, 13],
                  top=[0, 54, 55, 1, 2, 3, 64, 66, 68, 6, 7, 8, 9, 12, 58, 59, 60, 62, 63, 53],
                  rear=[34, 35, 36, 37, 38]),
        mirrors=dict(front=[32, 33], top=[0, 55]),
        roof=[dict(front=[15, 16, 17, 18, 19, 20, 21, 22, 24, 25], side=[16, 17], m="LightRed")],  # the light bar
        windows=dict(side=[24], front=[28], rear=[28, 29]),
        cabin=dict(y0=-8.9, y1=6.5, floor=2.5, ws_y0=2.3, ws_y1=7.6),
        seat=3.4, seats=[(-1.8, 4.0), (1.8, 4.0), (-1.9, -4.0), (1.9, -4.0)],
        dash=dict(y0=5.0, y1=6.5, z0=4.6, z1=5.4),
        exhaust=dict(x=2.6, r=0.14),
        paint=(0.93, 0.93, 0.94),
        parts=[
            dict(m="Plate", t=0.05, face=("rear", [79])),
            dict(m="Paint", t=0.05, face=("rear", [24]), inset=0.08),  # the rear doors
            dict(m="Paint", t=0.05, face=("rear", [25]), inset=0.08),
            dict(m="Paint", t=0.05, face=("top", [30]), inset=0.16),  # the hood
            dict(m="Paint", t=0.05, side=[38, 43, 70], below_windows=True, inset=0.1),  # the cab door
            dict(m="Paint", t=0.05, side=[20, 35, 57], inset=0.08),  # the box's side door
            dict(m="LightRed", t=0.05, side=("rect", -9.4, 4.7, 9.6, 5.25), inset=0.0),  # one straight red stripe, cab and box
        ],
        lamps=[dict(view="front", face=[61, 62, 64, 65], design="head"),
               dict(view="rear", face=[77, 78], design="tail", inset=0.03)],
        bumpers=[dict(view="front", upper=[79], lower=[88], intake=[86]),
                 dict(view="rear", upper=[74], lower=[91, 94, 95], reflectors=True)],
        grille=dict(ids=[63], frame=0.14, bars=3, hull=True),
        handles=[(2.8, 4.8), (0.95, 5.0)],
    ),
    "limo": dict(
        sheet="limo", height=6.6, key="Limo",
        tyres=dict(side=[49, 48], r=1.52, track=3.55, tw=1.15), body_bottom=0.85,
        skip=dict(front=[2, 3], top=[0, 70, 1, 75]), mirrors=dict(front=[2, 3], top=[0, 70]),
        windows=dict(side=[9, 8, 5, 6, 16], front=[1], rear=[1]),
        cabin=dict(y0=-10.0, y1=7.5, floor=1.4, ws_y1=8.8, rw_y0=-12.3),
        seat=2.3, seats=[(-1.6, 4.5), (1.6, 4.5), (-1.6, -6.5), (1.6, -6.5)],
        dash=dict(y0=6.2, y1=7.6, z0=3.2, z1=4.0),
        exhaust=dict(x=[-2.55, 2.55], r=0.15),
        paint=(0.08, 0.08, 0.09),
        parts=[
            dict(m="Plate", t=0.05, face=("rear", ("rect", -0.75, 3.0, 0.75, 3.6))),
            dict(m="Paint", t=0.05, face=("rear", [8]), inset=0.1),  # the boot panel
            dict(m="Paint", t=0.05, face=("top", [18]), inset=0.16),  # the hood
            dict(m="Paint", t=0.05, face=("top", [32]), inset=0.16),  # the boot lid
            dict(m="Paint", t=0.05, side=[25], below_windows=True, inset=0.1),  # the front door
            dict(m="Paint", t=0.05, side=[27], below_windows=True, inset=0.1),  # the rear door
        ],
        lamps=[dict(view="front", face=[9, 10], design="head"),
               dict(view="front", face=[37, 38, 41, 42, 43, 44], design="plain"),  # fog lamps
               dict(view="rear", face=[10, 11], design="tail", sections=[("Indicator", [12, 13], [])])],
        bumpers=[dict(view="front", upper=[39], lower=[45], intake=[40]),
                 dict(view="rear", upper=[15], lower=[18], reflectors=True)],
        # (the sheet's tall slatted grille and bonnet mascot are one maker's signature: a generic grille instead)
        grille=dict(ids=[12], frame=0.14, bars=3, hull=True),
        handles=[(4.5, 3.9), (-5.7, 3.9)],
    ),
    "offroad": dict(
        sheet="offroad", height=8.2, key="Offroad", max_hw=3.95, front_open=0.35,
        tyres=dict(side=[88, 89], r=1.78, track=3.5, tw=1.45), body_bottom=2.2,
        skip=dict(front=[17, 21], top=[27, 127, 77]), mirrors=dict(front=[17, 21], top=[27, 127]),
        side_cut=[("rect", -8.2, 3.2, -6.3, 7.0)],  # the spare wheel (its own part)
        spare=dict(x=0.1, z=4.45, r=1.55, w=0.85),
        windows=dict(side=[9, 4], front=[8], rear=[7]),
        cabin=dict(y0=-5.6, y1=1.5, floor=2.8, ws_y1=2.2, rw_y0=-6.6),
        seat=3.7, seats=[(-1.55, -0.4), (1.55, -0.4), (-1.55, -3.4), (1.55, -3.4)],
        dash=dict(y0=0.6, y1=1.8, z0=4.8, z1=5.5),
        exhaust=dict(x=2.2, r=0.13),
        paint=(0.38, 0.42, 0.24),
        parts=[
            dict(m="Plate", t=0.05, face=("front", [75])),
            dict(m="Paint", t=0.05, face=("top", [39]), inset=0.16),  # the hood
            dict(m="Paint", t=0.05, side=[5], below_windows=True, inset=0.1),  # the door
        ],
        lamps=[dict(view="front", face=[43, 44], design="head"),
               dict(view="front", face=[70, 71], design="plain"),  # the bumper lamps
               dict(view="rear", face=[42, 43], design="tail", inset=0.03)],
        bumpers=[dict(view="front", upper=[64], lower=[89]),
                 dict(view="rear", upper=[81, 82, 84], lower=[99, 102], reflectors=True)],
        # (the sheet's seven-slot grille is one maker's signature: a generic barred grille instead)
        grille=dict(ids=("rect", -1.25, 3.3, 1.25, 4.6), frame=0.14, bars=3),
        handles=[(-1.0, 5.3)],
    ),
    "tow": dict(
        sheet="tow", height=9.0, key="TowTruck", rear_split=1.9, max_hw=4.6,
        tyres=dict(side=[65, 67], r=1.94, track=4.0, tw=1.45), body_bottom=1.75,
        skip=dict(front=[24, 25, 30, 31, 0, 2, 4, 5, 71, 72, 76, 84, 87, 93, 96, 97, 100, 101, 104],
                  top=[0, 156, 157, 9, 4, 5, 160, 161, 2, 162, 1, 164], rear=[48, 49, 50, 51, 52]),
        mirrors=dict(front=[24, 25], top=[0, 156]),
        side_cut=[("rect", -11.0, 5.38, 1.85, 10.0)],  # the crane above the bed (its own parts)
        beams=[dict(side=[13], hw=0.5, m="Trim"),  # the mast
               dict(side=[0, 4], hw=2.6, m="Indicator"),  # the amber light bar on it
               dict(side=[5, 11, 14, 21, 23, 24, 25, 31, 34, 32, 27, 1, 2, 6, 10, 20], hw=0.7, m="Trim"),  # the boom
               dict(side=[26, 38], hw=0.35, m="Chrome", cable_to=7.7)],  # the hook (thick: the review, "thin parts flicker")
        windows=dict(side=[18], front=[20], rear=[31, 32]),
        cabin=dict(y0=2.3, y1=6.6, floor=2.6, ws_y0=2.3, ws_y1=7.0, rw_y0=1.6, rw_y1=2.6),
        seat=3.6, seats=[(-1.9, 4.0), (0.0, 4.0), (1.9, 4.0)],
        dash=dict(y0=5.4, y1=6.6, z0=4.9, z1=5.6),
        exhaust=dict(x=2.8, r=0.14),
        paint=(0.85, 0.3, 0.08),
        parts=[
            dict(m="Plate", t=0.05, face=("front", [74])),
            dict(m="Plate", t=0.05, face=("rear", ("rect", -0.7, 2.55, 0.7, 3.1))),
            dict(m="Paint", t=0.05, face=("top", [30]), inset=0.16),  # the hood
            dict(m="Paint", t=0.05, side=[15], below_windows=True, inset=0.1),  # the door
            dict(m="Trim", t=0.05, side=[41], inset=0.06),  # the bed's tool lockers
            dict(m="Trim", t=0.05, side=[56], inset=0.06),
        ],
        lamps=[dict(view="front", face=[36, 37], design="head"),
               dict(view="front", face=[61, 62], design="plain", m="Indicator"),
               dict(view="rear", face=[87, 88], design="tail", inset=0.05)],
        bumpers=[dict(view="front", upper=[69], lower=[89]),
                 dict(view="rear", upper=[95, 96, 97], lower=[132, 133, 134], reflectors=True)],
        grille=dict(ids=("rect", -2.2, 3.0, 2.2, 4.6), frame=0.14, bars=3),
        handles=[(3.2, 5.0)],
    ),
    "armored": dict(
        sheet="armored", height=9.2, key="Armored", rear_split=0.85, max_hw=3.95,
        tyres=dict(side=[75, 76], r=1.74, track=3.55, tw=1.2), body_bottom=1.6,
        skip=dict(front=[26, 27, 30, 31, 35, 37, 38, 39, 47, 48, 0, 1, 2, 5, 6],
                  top=[23, 122, 2, 3, 5, 6, 7, 128, 134, 135, 137, 141], rear=[27, 29, 30, 31, 32, 35, 0, 1]),
        mirrors=dict(front=[26, 27], top=[23, 122]),
        side_cut=[62, 57, 66, 69], pushbar=dict(side=[62], up=[69, 70], bars=[[74], [105, 106]]),
        windows=dict(side=[31, 25, 26], front=[28, 29], rear=[33, 34]),
        cabin=dict(y0=-9.3, y1=4.6, floor=2.4, ws_y0=1.0, ws_y1=5.5),
        seat=3.4, seats=[(-1.7, 2.6), (1.7, 2.6), (-1.8, -4.0), (1.8, -4.0)],
        dash=dict(y0=3.6, y1=4.6, z0=4.8, z1=5.5),
        exhaust=dict(x=2.6, r=0.15),
        paint=(0.55, 0.57, 0.55),
        parts=[
            dict(m="Plate", t=0.05, face=("rear", [85])),
            dict(m="Paint", t=0.05, face=("rear", ("rect", -2.15, 3.05, -0.08, 7.75))),  # the rear doors
            dict(m="Paint", t=0.05, face=("rear", ("rect", 0.08, 3.05, 2.17, 7.75))),
            dict(m="Paint", t=0.05, face=("top", [49]), inset=0.16),  # the hood
            dict(m="Paint", t=0.05, side=[21], below_windows=True, inset=0.1),  # the cab door
            dict(m="Paint", t=0.05, side=[14], inset=0.12),  # the box's armour plates
            dict(m="Paint", t=0.05, side=[15], inset=0.12),
            dict(m="Paint", t=0.05, side=[64], inset=0.12),
            dict(m="Paint", t=0.05, side=[65], inset=0.12),
        ],
        lamps=[dict(view="front", face=[73, 75], design="head"),
               dict(view="rear", face=[72, 67], design="tail", inset=0.05)],
        bumpers=[dict(view="front", upper=[109, 111, 110, 112], lower=[133]),
                 dict(view="rear", upper=[88], lower=[89, 90], reflectors=True)],
        recesses=[("front", [55], 0.1)],  # the hood vent
        grille=dict(ids=("rect", -1.4, 2.8, 1.4, 4.38), frame=0.12, bars=3),
        handles=[(1.4, 5.0)],
    ),
    "unmarked": dict(
        sheet="unmarked", height=7.0, key="PoliceUnmarked", police=True,
        grille_lights=dict(x=(0.35, 1.05), z=(2.95, 3.3)),  # (the review: "one small giveaway")
        tyres=dict(side=[37, 38], r=1.67, track=3.45, tw=1.25), body_bottom=1.45,
        skip=dict(front=[5, 6], top=[0, 63, 2, 67, 1, 68, 65]), mirrors=dict(front=[5, 6], top=[0, 63]),
        side_cut=[("rect", -9.5, 5.12, -5.95, 9.5)],  # the antennas on the boot
        windows=dict(side=[8, 9, 11], front=[3], rear=[13]),
        cabin=dict(y0=-4.4, y1=2.6, floor=1.9, ws_y1=3.9, rw_y0=-6.0),
        seat=2.8, seats=[(-1.7, 0.6), (1.7, 0.6), (-1.7, -2.7), (1.7, -2.7)],
        dash=dict(y0=2.0, y1=3.3, z0=3.9, z1=4.7),
        exhaust=dict(x=2.2, r=0.14),
        paint=(0.22, 0.24, 0.27),
        parts=[
            dict(m="Plate", t=0.05, face=("front", [45])),
            dict(m="Plate", t=0.05, face=("rear", [40])),
            dict(m="Paint", t=0.05, face=("top", [23]), inset=0.16),  # the hood
            dict(m="Paint", t=0.05, face=("top", [29]), inset=0.16),  # the boot lid
            dict(m="Paint", t=0.05, side=("rect", -0.45, 1.5, 3.45, 6.0), below_windows=True, inset=0.1),  # the front door
            dict(m="Paint", t=0.05, side=[1], below_windows=True, inset=0.1),  # the rear door
        ],
        lamps=[dict(view="front", face=[15, 16, 19, 20], design="head"),
               dict(view="rear", face=[32, 33], design="tail")],
        bumpers=[dict(view="front", upper=[41], lower=[41]),
                 dict(view="rear", upper=[45], lower=[45], reflectors=True)],
        grille=dict(ids=[10], frame=0.14, bars=3),
        handles=[(0.2, 4.0), (-3.0, 4.05)],
    ),
    "luxury": dict(
        sheet="unmarked", height=7.0, key="Luxury",
        tyres=dict(side=[37, 38], r=1.67, track=3.45, tw=1.25), body_bottom=1.45,
        skip=dict(front=[5, 6], top=[0, 63, 2, 67, 1, 68, 65]), mirrors=dict(front=[5, 6], top=[0, 63]),
        side_cut=[("rect", -9.5, 5.12, -5.95, 9.5)],  # the antennas on the boot
        windows=dict(side=[8, 9, 11], front=[3], rear=[13]),
        cabin=dict(y0=-4.4, y1=2.6, floor=1.9, ws_y1=3.9, rw_y0=-6.0),
        seat=2.8, seats=[(-1.7, 0.6), (1.7, 0.6), (-1.7, -2.7), (1.7, -2.7)],
        dash=dict(y0=2.0, y1=3.3, z0=3.9, z1=4.7),
        exhaust=dict(x=2.2, r=0.14),
        paint=(0.45, 0.07, 0.13),  # deep wine red (the review's luxury sedan, 2026-12-11)
        parts=[
            dict(m="Plate", t=0.05, face=("front", [45])),
            dict(m="Plate", t=0.05, face=("rear", [40])),
            dict(m="Chrome", t=0.05, side=("rect", -5.9, 4.25, 3.75, 4.47)),  # silver window trim along the belt
            dict(m="Paint", t=0.05, face=("top", [23]), inset=0.16),  # the hood
            dict(m="Paint", t=0.05, face=("top", [29]), inset=0.16),  # the boot lid
            dict(m="Paint", t=0.05, side=("rect", -0.45, 1.5, 3.45, 6.0), below_windows=True, inset=0.1),  # the front door
            dict(m="Paint", t=0.05, side=[1], below_windows=True, inset=0.1),  # the rear door
        ],
        lamps=[dict(view="front", face=[15, 16, 19, 20], design="head"),
               dict(view="rear", face=[32, 33], design="tail")],
        bumpers=[dict(view="front", upper=[41], lower=[41], valance="Chrome"),  # a silver bumper band
                 dict(view="rear", upper=[45], lower=[45], valance="Chrome")],
        grille=dict(ids=("rect", -1.0, 2.55, 1.0, 4.2), frame=0.14, bars=3, vertical=True, lowbars=3),  # tall, three thick bars
        handles=[(0.2, 4.0), (-3.0, 4.05)],
    ),
}
BUDGET = 16000  # body triangles
# The low-poly style (developer's design review, 2026-12-11; pickers "Fix now, re-trace later", "Review's low-poly"): big
# flat faces with one soft chamfer, no door seams, panel skins, stacked bumper layers, handles or exhausts; details painted
# flat (a 0.03 cut-in whose floor takes the colour); lights as separate glowing panels (LampHead / LampTail); grilles a dark
# recess with 2 or 3 thick bars; wheels 8 % bigger and about 200 triangles. CAR_STYLE=detailed gives the earlier build.
LOW = os.environ.get("CAR_STYLE", "low") == "low"
LAYERS = {"s": 0.08, "m": 0.13, "c": 0.16, "line": 0.04}  # how far each decal stands proud of the surface
COLORS = {"Paint": None, "Trim": (0.13, 0.13, 0.15), "Chrome": (0.8, 0.82, 0.85), "Grille": (0.07, 0.07, 0.09),
          "HeadLight": (0.98, 0.95, 0.84), "TailLight": (0.78, 0.11, 0.13), "Indicator": (1.0, 0.6, 0.13),
          "Interior": (0.18, 0.17, 0.17), "Seat": (0.33, 0.25, 0.2), "Plate": (0.91, 0.91, 0.87),
          "Tyre": (0.1, 0.1, 0.11), "Rim": (0.73, 0.75, 0.77), "Glass": (0.55, 0.72, 0.82),
          "Paint2": (0.93, 0.93, 0.94), "LightRed": (1.0, 0.16, 0.16), "LightBlue": (0.16, 0.35, 1.0),
          "Accent": (1.0, 0.77, 0.16)}


def mat(name, paint):
    c = paint if name == "Paint" else COLORS[name]
    extra = ", alpha=0.4" if name == "Glass" else ""
    return f'mat("{name}", color=({c[0]:.3f}, {c[1]:.3f}, {c[2]:.3f}){extra})'


def pts(coords):
    return "[" + ", ".join(f"({x:.3f}, {y:.3f})" for x, y in coords) + "]"


def polys(g):
    if g.is_empty:
        return []
    if isinstance(g, Polygon):
        return [g]
    return [p for p in getattr(g, "geoms", []) if isinstance(p, Polygon) and not p.is_empty]


def extr(fn, g, a, b):
    """Sculta expressions extruding every polygon of `g` with its holes: side/front/plan(pts, a, b, holes)."""
    from shapely.geometry.polygon import orient
    out = []
    for p in polys(g):
        p = orient(p, 1.0)  # (one winding for every prism: a clockwise plate rendered black once unioned)
        ext = list(p.exterior.coords)[:-1]
        holes = [list(h.coords)[:-1] for h in p.interiors]
        h = (", holes=[" + ", ".join(pts(x) for x in holes) + "]") if holes else ""
        out.append(f"{fn}({pts(ext)}, {a:.3f}, {b:.3f}{h})")
    return out


SCULTA = "/private/tmp/claude-501/s/472309423093/scratchpad/ext_sculta/repo/bin/sculta.mjs"


_HEAD_CLAMPS = {}


def proven(head, options):
    """the first Sculta expression that evaluates strictly after the script so far (none: None)"""
    import subprocess, tempfile
    # (only a clamp the probe adds counts: one earlier in the script once failed every later probe)
    key = hash("\n".join(head))
    if key not in _HEAD_CLAMPS:
        with tempfile.NamedTemporaryFile("w", suffix=".sculta", delete=False) as f:
            f.write("\n".join(head) + "\n")
        r = subprocess.run(["node", SCULTA, "eval", "--strict", "--scene", f.name], capture_output=True, text=True)
        os.unlink(f.name)
        _HEAD_CLAMPS[key] = len(re.findall(r"clamped to 0\.00\d", r.stdout + r.stderr))
    for o in options:
        with tempfile.NamedTemporaryFile("w", suffix=".sculta", delete=False) as f:
            f.write("\n".join(head) + f"\ntq_probe = {o}\n")
        r = subprocess.run(["node", SCULTA, "eval", "--strict", "--scene", f.name], capture_output=True, text=True)
        os.unlink(f.name)
        txt = r.stdout + r.stderr
        # (a bevel Sculta had to shrink to almost nothing only adds sliver faces)
        if "ERR" not in txt and len(re.findall(r"clamped to 0\.00\d", txt)) <= _HEAD_CLAMPS[key]:
            return o
        if os.environ.get("GEN_DEBUG"):
            print("REJECTED", o[:90], "::", (re.findall(r"ERR.*", txt) or ["(a bevel shrunk to nothing)"])[0][:200])
    return None


def halfwidth_profile(poly, lo, hi, step, axis, close=0.0):
    """Half widths of a silhouette across `axis` sampled along the other axis, as a symmetric polygon."""
    xs0, ys0, xs1, ys1 = poly.bounds
    out = []
    t = lo
    while t <= hi + 1e-9:
        line = LineString([(xs0 - 5, t), (xs1 + 5, t)]) if axis == "x" else LineString([(t, ys0 - 5), (t, ys1 + 5)])
        cut = poly.intersection(line)
        if not cut.is_empty:
            b = cut.bounds
            w = (b[2] - b[0]) / 2 if axis == "x" else (b[3] - b[1]) / 2
            out.append((t, w))
        t += step
    if close:  # a 1D closing: fills notches narrower than `close` (where a drawn mirror hid the body's edge)
        n = max(1, int(round(close / step)))
        ws = [w for _, w in out]
        dil = [max(ws[max(0, k - n):k + n + 1]) for k in range(len(ws))]
        ero = [min(dil[max(0, k - n):k + n + 1]) for k in range(len(ws))]
        out = [(t, max(w, e)) for (t, w), e in zip(out, ero)]
    if axis == "x":  # (x, z) points
        right = [(w, t) for t, w in out]
    else:  # (x, y) points
        right = [(w, t) for t, w in out]
    left = [(-w, t) for w, t in reversed(right)]
    return Polygon(right + left).buffer(0, join_style="mitre", mitre_limit=3.0)


def region(F, view, ids):
    rs = {r["id"]: r for r in F.v[view]["regions"]}
    if isinstance(ids, str):
        a, b = ids.split("-")
        g = unary_union([Polygon(F.poly(view, rs[int(i)]["poly"])).buffer(0, join_style="mitre", mitre_limit=3.0) for i in a.split(",")])
        return g.difference(unary_union([Polygon(F.poly(view, rs[int(i)]["poly"])).buffer(0, join_style="mitre", mitre_limit=3.0) for i in b.split(",")]))
    return unary_union([Polygon(F.poly(view, rs[i]["poly"])).buffer(0, join_style="mitre", mitre_limit=3.0) for i in ids])


def low_assembly(v):
    """The low-poly body (LOW): painted details, glowing lamp panels, the body chain. `v` is build()'s locals."""
    s, C, F, paint = v["s"], v["C"], v["F"], v["paint"]
    W, L, R, fy, ry, END = v["W"], v["L"], v["R"], v["fy"], v["ry"], v["END"]
    surface, closed, rounded = v["surface"], v["closed"], v["rounded"]
    plan_poly, front_poly, side_poly, sill = v["plan_poly"], v["front_poly"], v["side_poly"], v["sill"]
    bb = C["body_bottom"]
    paints = []
    # the body less 0.03 at its ends (y) and at its sides (x): what a painted shape cuts away, so its floor follows
    # the bodywork 0.03 in (flush to the eye, never coplanar, the body one shell)
    # (a part painted over a band, a plate on the valance: 0.05, so its floor lies under the band's and keeps its colour)
    for k, t in (("", 0.03), ("5", 0.05)):
        s.append(f"_inY{k} = _body0 | move(0, -{t}, 0) | intersect(_body0 | move(0, {t}, 0))")
        s.append(f"_inX{k} = _body0 | move({t}, 0, 0) | intersect(_body0 | move(-{t}, 0, 0))")
    # (a band low on the nose or tail also takes the sloping underside there: shrunk from below too)
    s.append("_inYB = _inY | intersect(_body0 | move(0, 0, 0.03))")
    s.append("_inXB = _inX | intersect(_body0 | move(0, 0, 0.03))")

    def paint_end(view, g, m, reach=1.4, k=""):  # on the front or rear face (and the corners rounding off it)
        if g.is_empty:
            return
        d = surface(view, g)
        if d is None:
            return
        lo, hi = (d - reach, END[view]) if view == "front" else (END[view], d + reach)
        for p in extr("front", g, lo, hi):
            q = proven(s, [f"({p} | intersect(_body0) | cut(_inY{k}) | {mat(m, paint)})"])
            if q:
                paints.append(q)

    def paint_side(g, m, k=""):  # on both sides
        for p in ([] if g.is_empty else extr("side", g, -W / 2 - 2, W / 2 + 2)):
            q = proven(s, [f"({p} | intersect(_body0) | cut(_inX{k}) | {mat(m, paint)})"])
            if q:
                paints.append(q)

    def arches(extra=0.29):
        return unary_union([Point(fy, R).buffer(R + extra, 16), Point(ry, R).buffer(R + extra, 16)])

    # the lower band (the bumpers' dark valance, or a car's own colour for it), round the ends to the arches
    for bump in C.get("bumpers", []):
        view = bump["view"]
        sgn = 1 if view == "front" else -1
        up, low = region(F, view, bump["upper"]), region(F, view, bump["lower"])
        crease = (up.bounds[1] + low.bounds[3]) / 2
        lamp_faces = [l["face"] for l in C.get("lamps", []) if l["view"] == view and l.get("design") != "plain"]
        if lamp_faces:
            crease = min(crease, min(region(F, view, ids).bounds[1] for ids in lamp_faces) - 0.3)
        m = bump.get("valance", "Trim")
        paint_end(view, box(-W, bb - 0.6, W, crease), m, reach=0.9, k="B")  # (1.4 striped a truck's box face)
        ay = fy if sgn > 0 else ry
        sg = (box(ay, bb - 0.6, L / 2 + 2, crease) if sgn > 0 else box(-L / 2 - 2, bb - 0.6, ay, crease))
        paint_side(sg.difference(arches()), m, k="B")

    # painted parts: plates, a second colour (police doors), stripes, trim; panel skins in the body colour are dropped
    for part in C["parts"]:
        m = part["m"]
        if m not in ("Plate", "Paint2", "LightRed", "Chrome", "Accent"):
            continue
        if "face" in part and part["face"][0] in ("front", "rear"):
            ids = part["face"][1]
            g = box(*ids[1:]) if isinstance(ids, tuple) else closed(region(F, part["face"][0], ids))
            if m == "Plate":
                b = g.bounds
                g = box(*b).buffer(-0.06, join_style="round", resolution=3).buffer(0.06, join_style="round", resolution=3)
            paint_end(part["face"][0], g, m, k="5")
        elif "side" in part:
            ids = part["side"]
            g = box(*ids[1:]) if isinstance(ids, tuple) else closed(region(F, "side", ids))
            if part.get("below_windows"):
                g = g.intersection(box(-50, -5, 50, sill))
            g = g.difference(arches(0.4)).buffer(-part.get("inset", 0.03), join_style="mitre", mitre_limit=3.0)
            paint_side(g, m, k="5")
    s.append("_paint = [" + ", ".join(paints) + "]")

    # lamps: one glowing panel per lamp, 0.03 proud of the face and 0.07 into it (its own part: no shared faces)
    heads, tails = [], []
    for lamp in C.get("lamps", []):
        if lamp.get("design") == "plain":  # (the review: two or three big shapes on a face, no fog lamps)
            continue
        view = lamp["view"]
        sgn = 1 if view == "front" else -1
        g0 = unary_union([q.convex_hull for q in polys(closed(region(F, view, lamp["face"]), 0.12))])
        dface = surface(view, g0)
        if dface is None:
            continue
        yt = dface - sgn * 0.3
        top = side_poly.intersection(LineString([(yt, -5), (yt, 20)])).bounds[3] - 0.12
        zs = [g0.bounds[1] + (g0.bounds[3] - g0.bounds[1]) * t / 6 for t in range(7)]
        ys = [dface - sgn * 0.05 * t for t in range(7)]
        prof = v["rear_poly"] if view == "rear" and C.get("rear_split") is not None else front_poly  # (a truck's box)
        hw = min(v["halfwidth_at"](plan_poly, [LineString([(-50, y), (50, y)]) for y in ys]),
                 v["halfwidth_at"](prof, [LineString([(-50, z), (50, z)]) for z in zs]))
        ci = lamp.get("inset", v["CORNER_INSET"])
        g = rounded(g0.intersection(box(-hw + ci, -5, hw - ci, top)), 0.1)
        d = None if g.is_empty else surface(view, g)
        if d is None:
            print("LAMP SKIPPED", view, lamp["face"], round(hw, 2), round(top, 2), g0.bounds)
            continue
        # (only the lamp's own face: run out to the car's end, the panel also lay on a bumper's sloping top in front of
        # it, a second pair of lamps seen from above; developer, 2026-12-11: "it has double lights")
        # (measured at the lamp's middle: its innermost point lay deep behind a lamp on a stepped tail, and clipped it)
        cx, cz = g.centroid.x, g.centroid.y
        dm = surface(view, box(cx - 0.1, cz - 0.1, cx + 0.1, cz + 0.1)) or d
        reach = lamp.get("reach", 0.4)
        lo, hi = (dm - 1.0, dm + reach) if sgn > 0 else (dm - reach, dm + 1.0)
        for p in extr("front", g, lo, hi):
            q = proven(s, [f"({p} | intersect(_body0 | move(0, {sgn * 0.03}, 0)) | cut(_body0 | move(0, {-sgn * 0.07}, 0)))"])
            if q:
                (heads if sgn > 0 else tails).append(q)
    if heads:
        s.append(f"LampHead = union([{', '.join(heads)}]) | {mat('HeadLight', paint)}")
    if tails:
        s.append(f"LampTail = union([{', '.join(tails)}]) | {mat('TailLight', paint)}")
    gl = C.get("grille_lights")  # (an unmarked car's giveaway: a red and a blue light in the grille, flashed by the rig)
    if gl:
        z0, z1 = gl["z"]
        for name_, sx in (("LightRed", -1), ("LightBlue", 1)):
            x0, x1 = sorted((sx * gl["x"][0], sx * gl["x"][1]))
            g = box(x0, z0, x1, z1)
            d = surface("front", g)
            s.append(f"{name_} = {extr('front', g, d - 0.18, d + 0.06)[0]} | {mat(name_, paint)}")

    s.append("body = _shell | add(_mirrors) | cut(_paint) | cut(_recesses) | add(_grille) | add(_roof) | add(_seats) | add(_dash)"
             f" | {mat('Trim', paint)[:-1]}, faces=bottom)")


def build(name):
    C = CARS[name]
    F = load(os.path.join(HERE, C["sheet"]), C["height"])
    paint = C["paint"]
    L = F.length
    sreg = {r["id"]: r for r in F.v["side"]["regions"]}
    # the wheels, from the side view's tyres and the front view's
    tyres = []
    for i in C["tyres"]["side"]:
        x, y, w, h = sreg[i]["bbox"]
        (ya, za), (yb, zb) = F.side(x, y), F.side(x + w, y + h)
        tyres.append(((ya + yb) / 2, abs(za - zb) / 2))
    R = C["tyres"].get("r") or round(sum(r for _, r in tyres) / len(tyres), 3)  # (r: knobbly tyres trace as their inner ring)
    if LOW:  # (the review: "oversized wheels that fill the wheel arches")
        R = round(R * 1.08, 3)
    fy, ry = max(t[0] for t in tyres), min(t[0] for t in tyres)
    if "track" in C["tyres"]:  # (a sheet that draws the tyres solid black in the front view: no region to read)
        TRACK, TW = C["tyres"]["track"], C["tyres"]["tw"]
    else:
        fr = {r["id"]: r for r in F.v["front"]["regions"]}[C["tyres"]["front"]]
        x, y, w, h = fr["bbox"]
        (xa, _), (xb, _) = F.front(x, y), F.front(x + w, y + h)
        TRACK, TW = round(abs(xa + xb) / 2, 3), round(abs(xa - xb), 3)

    # the silhouettes
    side_out = Polygon(F.poly("side", F.v["side"]["outline"])).buffer(0, join_style="mitre", mitre_limit=3.0)
    under = box(ry - R - 0.05, -5, fy + R + 0.05, C["body_bottom"])
    for i in C.get("side_cut", []):  # (a push bar drawn ahead of the bumper, a spare wheel: rebuilt as their own parts)
        side_out = side_out.difference(box(*i[1:]) if isinstance(i, tuple) else region(F, "side", [i]).buffer(0.02))
    roof_items = C.get("roof", [])
    for it in roof_items:  # off the side silhouette: everything above the item's bottom over its length
        g = region(F, "side", it["side"])
        side_out = side_out.difference(box(g.bounds[0] - 0.08, g.bounds[1] - 0.03, g.bounds[2] + 0.08, 50))
        if it.get("cut_side"):  # (a wing's stands: off the silhouette too, rebuilt as posts)
            side_out = side_out.difference(region(F, "side", it["cut_side"]).buffer(0.14, join_style="mitre", mitre_limit=3.0))
        C["skip"]["front"] = list(C["skip"]["front"]) + list(it["front"])
    # the wheel arches filled to a lip round the tyre: a sheet's arch drawn larger than its tyre left a gap the whole
    # width of the car (the side silhouette runs right across), seen through from the side. The wells then cut the
    # opening (R + 0.17) from each side only.
    # (filled only below the silhouette's own top line, so a big fill never rises above a low fender)
    cols, yy = [], side_out.bounds[0] + 0.01
    while yy < side_out.bounds[2]:
        c = side_out.intersection(LineString([(yy, -5), (yy, 50)]))
        if not c.is_empty:
            cols.append((yy, c.bounds[3]))
        yy += 0.05
    columns = Polygon(cols + [(cols[-1][0], -5), (cols[0][0], -5)]).buffer(0)
    arch_fill = unary_union([Point(fy, R).buffer(R + 0.8, 32), Point(ry, R).buffer(R + 0.8, 32)])
    side_out = side_out.union(arch_fill.intersection(box(-50, C["body_bottom"], 50, 50)).intersection(columns).buffer(0))
    side_poly = side_out.difference(under).simplify(0.04)
    if not isinstance(side_poly, Polygon):  # specks cut off under the wheels: the body is the largest piece
        if os.environ.get("GEN_DEBUG"):
            print("SIDE PIECES", [round(q.area, 2) for q in polys(side_poly)])
        side_poly = max(polys(side_poly), key=lambda q: q.area)
    def body_of(view):  # the union of the view's regions (less skips), the strokes between them closed
        rs = [r for r in F.v[view]["regions"] if r["id"] not in C["skip"].get(view, [])]
        g = unary_union([Polygon(F.poly(view, r["poly"])).buffer(0, join_style="mitre", mitre_limit=3.0) for r in rs]).buffer(0.06, join_style="mitre", mitre_limit=3.0).buffer(-0.03, join_style="mitre", mitre_limit=3.0)
        if C.get("join_pieces"):  # (a truck's cab and box drawn apart in the top view: both, the profile spans the gap)
            big = max(q.area for q in polys(g))
            return unary_union([q for q in polys(g) if q.area > 0.05 * big])
        return max(polys(g), key=lambda q: q.area)
    front_out = body_of("front")
    front_poly = halfwidth_profile(front_out, 0.4, front_out.bounds[3] - 0.01, 0.06, "x").simplify(0.04)
    top_out = body_of("top")
    plan_poly = halfwidth_profile(top_out, top_out.bounds[1] + 0.01, top_out.bounds[3] - 0.01, 0.08, "x", close=1.0).simplify(0.04)
    W = plan_poly.bounds[2] * 2
    # the nose's and tail's corners rounded in plan (developer, 2026-12-10, bumpers: "Avoid the appearance of a large
    # rectangular block attached to the front of the car ... Ensure they transition smoothly into the front wheel arches
    # and fenders"): the traced top view ends square, so a bumper wrapped round it could only be a box. Length, width and
    # wheelbase unchanged; the lamps keep their approved outlines (clipped by the square plan, still inside the round one).
    if C.get("max_hw"):  # (tyres and flares drawn in the front and top views widened the body to the tyres' width)
        plan_poly = plan_poly.intersection(box(-C["max_hw"], -50, C["max_hw"], 50))
        front_poly = front_poly.intersection(box(-C["max_hw"], -5, C["max_hw"], 50))
    plan_sharp = plan_poly
    pr = C.get("plan_round", 0.45)  # (a truck's bed ends square: smaller)
    res = 1 if LOW else 4  # (LOW: each corner one diagonal cut, the low-poly way)
    plan_poly = plan_poly.buffer(-pr, join_style="round", resolution=res).buffer(pr, join_style="round", resolution=res)
    if LOW:  # (the review: big flat faces; the traces carried a point every 0.06 studs)
        # (opened first: a jagged traced underside, steps and mud flaps, simplified into thin spikes hanging below the sill)
        def opened(g, r):
            return max(polys(g.buffer(-r, join_style="mitre", mitre_limit=3.0).buffer(r, join_style="mitre", mitre_limit=3.0)), key=lambda q: q.area)
        side_poly = opened(side_poly, 0.15).simplify(0.22)
        front_poly = opened(front_poly, C.get("front_open", 0.1)).simplify(0.15)  # (front_open: drawn flares read as spikes)
        plan_poly = opened(plan_poly, 0.1).simplify(0.18)
        plan_sharp = plan_sharp.simplify(0.18)
    ROOF = side_poly.bounds[3]
    YB = L / 2 + 3  # how far the front-view prisms run along the car (a fixed 12 cut a 30-stud limo's ends off)

    s = []
    s.append(f"# generated by Art/Cars/Blueprints/gen_car.py from {C['sheet']}.jpg: do not edit by hand")
    s.append(f"L = {L:.3f}\nW = {W:.3f}\nR = {R}\nTW = {TW}\nTRACK = {TRACK}\nFY = {fy:.3f}\nRY = {ry:.3f}\nSEAT = {C['seat']}")
    s.append("def side(p, x0, x1, holes=[]) = extrude2d(p, x0, x1, holes=holes) | rot(90, 0, 90)")
    s.append("def front(p, y0, y1, holes=[]) = extrude2d(p, -y1, -y0, holes=holes) | rot(90, 0, 0)")
    s.append("def plan(p, z0, z1, holes=[]) = extrude2d(p, z0, z1, holes=holes)")
    s.append(f"_side = {extr('side', side_poly, -8, 8)[0]}")
    if C.get("rear_split") is not None:
        # a truck: the cab and the box have different cross-sections. The front view gives the cab ahead of the split,
        # the rear view the box behind it (the front view's lower half is only the cab: it narrowed the whole box)
        rear_out = body_of("rear")
        rear_poly = halfwidth_profile(rear_out, 0.4, rear_out.bounds[3] - 0.01, 0.06, "x").simplify(0.15 if LOW else 0.04)
        sp = C["rear_split"]
        s.append(f"_front = union([{extr('front', front_poly, sp, YB)[0]}, {extr('front', rear_poly, -YB, sp + 0.01)[0]}])")
    else:
        s.append(f"_front = {extr('front', front_poly, -YB, YB)[0]}")
    # (a plan in pieces: only the largest, a separate piece would float, as a tow truck's cradle did)
    s.append(f"_plan = {extr('plan', max(polys(plan_poly), key=lambda q: q.area), -1, 12)[0]}")
    # the mirrors: front view shape through the top view shape, a stalk into the body
    mir = []
    fm = [region(F, "front", [i]) for i in C["mirrors"]["front"]]
    tm = [region(F, "top", [i]) for i in C["mirrors"]["top"]]
    if LOW:  # (one chunky block each: a head traced apart from its arm came out as loose pieces)
        fm, tm = [g.convex_hull for g in fm], [t.convex_hull for t in tm]
    for g in fm:
        side_x = 1 if g.centroid.x > 0 else -1
        t = min(tm, key=lambda q: abs(q.centroid.x - g.centroid.x))
        y0, y1 = t.bounds[1], t.bounds[3]
        mir.append(f"({extr('front', g, y0, y1)[0]} | intersect({extr('plan', t, -1, 12)[0]}))")
        x0 = min(abs(g.bounds[0]), abs(g.bounds[2]))
        zc = (g.bounds[1] + g.bounds[3]) / 2
        # the stalk from 0.4 inside the body's side at the mirror (a fixed 1.0 missed a body simplified narrower, and the
        # converter dropped the mirror as a loose piece) out into the head
        yc = (y0 + y1) / 2
        hp = plan_poly.intersection(LineString([(-50, yc), (50, yc)]))
        hf = front_poly.intersection(LineString([(-50, zc), (50, zc)]))
        hw = min(hp.bounds[2], hf.bounds[2]) if not (hp.is_empty or hf.is_empty) else x0 - 0.65
        xa, xb = min(hw - 0.4, x0 - 0.85), x0 + 0.15
        if LOW:  # (into the block's centroid, inside it as it is convex: its inner edge could miss the stalk's height)
            xb, yc, zc = abs(g.centroid.x), t.centroid.y, g.centroid.y
        mir.append(f"box({xb - xa:.3f}, {(y1 - y0) * 0.5:.3f}, {0.3 if LOW else 0.22}, at=({side_x * (xa + xb) / 2:.3f}, {yc:.3f}, {zc:.3f}))")
    s.append(f"_mirrors = [" + ", ".join(mir) + f"] | {mat('Paint', paint)}")
    # (LOW: the one soft chamfer is Blender's, in to_fbx: Sculta clamps a bevel to the shortest edge's width for the
    # whole body, 0.12 became 0.002 on the sedan)
    s.append(f"_body0 = _side | intersect(_front) | intersect(_plan) | {mat('Paint', paint)}")

    # the cabin: an even inner wall, the windows, the glass
    cab = C["cabin"]
    # the inside: the three silhouettes each pulled in by the wall, intersected (a shrunk copy broke through where the
    # fenders flare; an inward offset self-intersects at thin parts). Walls are at least WALL in every view.
    WALL = 0.18
    def inset(g):
        return max(polys(g.buffer(-WALL, join_style="mitre", mitre_limit=3.0)), key=lambda q: q.area).simplify(0.15 if LOW else 0.04)
    s.append(f"_side_in = {extr('side', inset(side_poly), -8, 8)[0]}")
    s.append(f"_front_in = {extr('front', inset(front_poly), -YB, YB)[0]}")
    s.append(f"_plan_in = {extr('plan', inset(plan_poly), -1, 12)[0]}")
    # the wheelhouses kept out of the cabin's hollow: a well cut into it opened the cabin to the outside, seen through
    # from one side to the other above the tyres
    s.append(f"_wellhouse = cyl(R + 0.34, 3.2, segs={10 if LOW else 20}, axis=x)")
    s.append("_wellhouses = [_wellhouse | move(TRACK + 0.35, FY, R), _wellhouse | move(-TRACK - 0.35, FY, R), "
             "_wellhouse | move(TRACK + 0.35, RY, R), _wellhouse | move(-TRACK - 0.35, RY, R)]")
    s.append(f"_cavity = _side_in | intersect(_front_in) | intersect(_plan_in) | intersect(box(W, {cab['y1'] - cab['y0']:.3f}, 10, at=(0, {(cab['y0'] + cab['y1']) / 2:.3f}, {cab['floor'] + 5:.3f}))) | cut(_wellhouses) | {mat('Interior', paint)}")
    win = []
    # each window its convex outline (sheets draw seats, mirrors and wipers over the glass: their notches stayed body)
    def pane(view, i, inset_):
        g = region(F, view, i if isinstance(i, list) else [i]).convex_hull.buffer(-inset_, join_style="mitre", mitre_limit=3.0)
        return g.simplify(0.12) if LOW else g
    for i in C["windows"]["side"]:
        win += extr("side", pane("side", i, 0.02), -8, 8)
    # (cabin ws_y1 / rw_y0 stop them at the glass's base where a hood bulge or a trunk rises above the glass's lowest
    # visible edge: run to the car's ends they made glass blocks of it)
    for i in C["windows"]["front"]:
        win += extr("front", pane("front", i, 0.04), cab.get("ws_y0", 0.5), cab.get("ws_y1", L / 2 + 1))
    for i in C["windows"]["rear"]:
        win += extr("front", pane("rear", i, 0.04), cab.get("rw_y0", -L / 2 - 1), cab.get("rw_y1", -0.5))
    s.append("_windows = [" + ", ".join(win) + f"] | {mat('Trim', paint)}")  # (the cut faces: dark seals, not 'default')
    s.append(f"_glass_win = _body0 | cut(_cavity) | intersect(_windows) | {mat('Glass', paint)}")
    s.append(f"_well = cyl(R + 0.17, 2.8, segs={10 if LOW else 20}, axis=x) | {mat('Grille', paint)}")
    s.append(f"_wells = [_well | move(TRACK + 0.35, FY, R), _well | move(-TRACK - 0.35, FY, R), _well | move(TRACK + 0.35, RY, R), _well | move(-TRACK - 0.35, RY, R)]")
    # the wells go in with the windows, before any decal (cut after the bumpers the whole mesh re-processed and failed)
    s.append("_shell = _body0 | cut(_cavity) | cut(_windows) | cut(_wells)")

    # decals: the traced shape from just under the local surface out to a copy of the body moved out along the view
    # (proud by LAYERS[lay], following the surface; the inset keeps it off the neighbouring panels: no coplanar faces)
    def line_max(poly, t, along):  # the silhouette's far extent on a line: along "h" (fixed second coord) or "v"
        b = poly.bounds
        ln = LineString([(b[0] - 5, t), (b[2] + 5, t)]) if along == "h" else LineString([(t, b[1] - 5), (t, b[3] + 5)])
        c = poly.intersection(ln)
        return None if c.is_empty else c.bounds

    def surface(view, g):
        """the innermost surface over the region: front y, rear y, or the left side's x"""
        vals = []
        for (a, c) in list(g.exterior.coords) if isinstance(g, Polygon) else [q for p in polys(g) for q in p.exterior.coords]:
            if view in ("front", "rear"):  # (x, z): the side profile at z, the plan at x
                sb, pb = line_max(side_poly, c, "h"), line_max(plan_poly, a, "v")
                # (only the face's own end: at a height where the silhouette exists only at the other end, a rear
                # band once took the front's depth and ran the car's whole length)
                if sb and ((view == "front" and sb[2] < 0) or (view == "rear" and sb[0] > 0)):
                    sb = None
                if sb and pb:
                    vals.append(min(sb[2], pb[3]) if view == "front" else max(sb[0], pb[1]))
            elif view == "top":  # (x, y): the side profile's top at y, the front's top at x
                sb, fb = line_max(side_poly, c, "v"), line_max(front_poly, a, "v")
                if sb and fb:
                    vals.append(min(sb[3], fb[3]))
            else:  # (y, z): the plan's half width at y, the front's at z
                pb, fb = line_max(plan_poly, a, "h"), line_max(front_poly, c, "h")
                if pb and fb:
                    vals.append(-min(pb[2], fb[2]))
        if not vals:
            return None
        return min(vals) if view in ("front", "top") else max(vals)

    def closed(g, r=0.1):  # regions of one part merge across the drawn strokes between them
        return g.buffer(r, join_style="mitre", mitre_limit=3.0).buffer(-r, join_style="mitre", mitre_limit=3.0)

    def shrink(g, r):
        return g.buffer(-r, join_style="mitre", mitre_limit=3.0).simplify(0.03)

    sill = min(region(F, "side", [i]).bounds[1] for i in C["windows"]["side"]) - 0.15
    END = {"front": L / 2 + 2, "rear": -L / 2 - 2}
    BEVEL = 0.03

    def wrap_decal(view, face_ids, side_ids, t, inset, box_shape=False):
        """a part on the front or rear face, wrapping onto both sides where side regions are given"""
        if isinstance(face_ids, tuple):  # ("rect", x0, z0, x1, z1): a plate the sheet draws merged into its surround
            g = box(*face_ids[1:])
        else:
            g = shrink(closed(region(F, view, face_ids)), inset)
        if box_shape:  # (a plate: its traced shape is often a handle strip's)
            b = g.bounds
            g = box(*b).buffer(-0.06, join_style="round", resolution=3).buffer(0.06, join_style="round", resolution=3)
        sgn = 1 if view == "front" else -1
        d = surface(view, g)
        out = []
        if not side_ids:
            lo, hi = (d - 0.25, END[view]) if sgn > 0 else (END[view], d + 0.25)
            return [f"({p} | intersect(_body0 | move(0, {sgn * t}, 0)))" for p in extr("front", g, lo, hi)]
        return wrap_skin(view, g, shrink(closed(region(F, "side", side_ids)), inset), t)

    def wrap_skin(view, g, sg, t):
        """a skin t proud over face shape g (x z), wrapping onto both sides over side shape sg (y z)"""
        sgn = 1 if view == "front" else -1
        d = surface(view, g)
        out = []
        # (a side shape's first coordinate is along the car, its second the height)
        edge = sg.bounds[2] if sgn > 0 else sg.bounds[0]
        far = sg.bounds[0] if sgn > 0 else sg.bounds[2]
        for p in polys(g):
            z0, z1 = p.bounds[1], p.bounds[3]
            ext = [p]  # out to the side(s) it sits on, over its own height
            if p.bounds[2] > 0.3:
                ext.append(box(p.bounds[2] - 0.01, z0, W / 2 + 1.5, z1))
            if p.bounds[0] < -0.3:
                ext.append(box(-W / 2 - 1.5, z0, p.bounds[0] + 0.01, z1))
            fe = unary_union(ext)
            # the side shape, plus the end of the car over the face shape's height from the face's own depth (else the face
            # part below the side shape's height was cut off: the lower bumper came out body-coloured)
            se = unary_union([sg, box(min(edge, d - 0.3) - 0.01, z0, L / 2 + 2, z1) if sgn > 0 else box(-L / 2 - 2, z0, max(edge, d + 0.3) + 0.01, z1)])
            lo, hi = (min(d - 0.25, far - 0.1), END[view]) if sgn > 0 else (END[view], max(d + 0.25, far + 0.1))
            moved = f"union([_body0 | move(0, {sgn * t}, 0), _body0 | move({t}, 0, 0), _body0 | move({-t}, 0, 0)])"
            sps = extr("side", se, -W / 2 - 2, W / 2 + 2)
            for fp in extr("front", fe, lo, hi):
                out.append(f"({fp} | intersect([{', '.join(sps)}]) | intersect({moved}))")
        return out

    def top_decal(ids, t, inset):
        g = shrink(closed(region(F, "top", ids)), inset)
        d = surface("top", g)
        return [f"({p} | intersect(_body0 | move(0, 0, {t})))" for p in extr("plan", g, d - 0.25, ROOF + 2)]

    def side_decal(ids, t, inset, below_windows):
        g = box(*ids[1:]) if isinstance(ids, tuple) else closed(region(F, "side", ids))  # (a door the sheet draws merged)
        if below_windows:
            g = g.intersection(box(-50, -5, 50, sill))
        # clear of the wheel arches (the well cut through a skin's edge left slivers: non-manifold)
        g = g.difference(unary_union([Point(fy, R).buffer(R + 0.4, 16), Point(ry, R).buffer(R + 0.4, 16)]))
        g = shrink(g, inset)
        d = surface("side", g)
        if d is None:
            print("SIDE PANEL SKIPPED", ids, g.is_empty, g.bounds if not g.is_empty else None)
            return []
        return ([f"({p} | intersect(_body0 | move({-t}, 0, 0)))" for p in extr("side", g, -W / 2 - 2, d + 0.25)]
                + [f"({p} | intersect(_body0 | move({t}, 0, 0)))" for p in extr("side", g, -d - 0.25, W / 2 + 2)])

    dec = []
    for part in (C["parts"] if not LOW else []):
        t, inset = part["t"], part.get("inset", 0.03)
        if part["m"] == "Plate":  # (proud of a bumper bar too: the bar's skin, 0.1, covered a plate on it)
            t = max(t, 0.14)
        if "face" in part and part["face"][0] == "top":
            pieces = top_decal(part["face"][1], t, inset)
        elif "face" in part:
            pieces = wrap_decal(part["face"][0], part["face"][1], part.get("side"), t, inset, part["m"] == "Plate")
        else:
            pieces = side_decal(part["side"], t, inset, part.get("below_windows"))
        if "face" in part and part["face"][0] in ("front", "rear"):  # (panels never cover a window: a van's rear door
            # skins closed their windows. Cut one by one: union() of a mixed list keeps only some of its materials)
            pieces = [f"({q} | cut(_windows))" for q in pieces]
        for q in pieces:
            q2 = proven(s, [f"({q} | bevel(sharp, {BEVEL}) | {mat(part['m'], paint)})", f"({q} | {mat(part['m'], paint)})"])
            if q2:
                dec.append(q2)
        for m2, fids, sids in part.get("sub", []):  # a second colour 0.025 above (never flush with the first)
            for q in wrap_decal(part["face"][0], fids, sids, t + 0.025, inset + 0.02):
                q2 = proven(s, [f"({q} | {mat(m2, paint)})"])
                if q2:
                    dec.append(q2)
    bump_cut, bump_add = [], []  # cut after the decals (intake, reflector pockets, exhaust cut-out); added after
    # how proud: the bumper bar (body colour) and the valance under it (the dark lower trim; the sheet's crease is the
    # 0.04 step between them). The valance is the nose's underside sloping back under the bar (the side silhouette rises
    # from z 1.18 to 1.87 toward the nose), so a separate lip under it hardly existed.
    T_UP, T_LOW = 0.1, 0.06
    bb = C["body_bottom"]

    def soft(g, r):  # rounded corners
        return g.buffer(-r, join_style="round", resolution=4).buffer(r, join_style="round", resolution=4)

    for bump in (C.get("bumpers", []) if not LOW else []):
        view = bump["view"]
        sgn = 1 if view == "front" else -1
        up, low = region(F, view, bump["upper"]), region(F, view, bump["lower"])
        crease, top = (up.bounds[1] + low.bounds[3]) / 2, up.bounds[3]
        lamp_faces = [l["face"] for l in C.get("lamps", []) if l["view"] == view and l.get("design") != "plain"]
        if lamp_faces:  # the bar's top edge never runs through a lamp
            top = min(top, min(region(F, view, ids).bounds[1] for ids in lamp_faces) - 0.12)
        crease = min(crease, top - 0.3)
        # on the sides: forward of (behind) the axle, less the wheel arch with a clearance, so each band ends in an arc
        ay = fy if sgn > 0 else ry
        arch = Point(ay, R).buffer(R + 0.17 + 0.12, 32)

        def band(z0, z1):
            g = box(-2.0, z0, 2.0, z1)  # on the nose (wrap_skin carries it out round both corners)
            sg = (box(ay, z0, L / 2 + 2, z1) if sgn > 0 else box(-L / 2 - 2, z0, ay, z1)).difference(arch)
            return g, sg
        for (z0, z1, t, m) in ((crease, top, T_UP, "Paint"), (bb - 0.1, crease + 0.04, T_LOW, "Trim")):
            g, sg = band(z0, z1)
            for q in wrap_skin(view, g, sg, t):
                q2 = proven(s, [f"({q} | bevel(sharp, {BEVEL}) | {mat(m, paint)})", f"({q} | {mat(m, paint)})"])
                if q2:
                    dec.append(q2)
                elif os.environ.get("GEN_DEBUG"):
                    print("BUMPER BAND FAILED", view, z0, z1)
        if bump.get("intake"):  # a dark slot moulded into the lower band, rounded ends
            # (its outer shape: a slot can be traced as only its outline stroke; 0.08 rounding erased a 0.17-tall slot)
            g = soft(shrink(closed(region(F, view, bump["intake"])).convex_hull, 0.02), 0.05)
            d = surface(view, g)
            if os.environ.get("GEN_DEBUG"):
                print("INTAKE", view, g.is_empty, g.bounds if not g.is_empty else None, d)
            bump_cut += [f"({q} | {mat('Grille', paint)})" for q in extr("front", g, d - sgn * 0.14, END[view])]
        if bump.get("reflectors"):  # red reflectors set into the upper band near each corner
            zc = (crease + top) / 2
            yend = plan_poly.bounds[3] - 0.25 if sgn > 0 else plan_poly.bounds[1] + 0.25
            hw = min(front_poly.intersection(LineString([(-50, zc), (50, zc)])).bounds[2],
                     plan_poly.intersection(LineString([(-50, yend), (50, yend)])).bounds[2])
            for sx in (-1, 1):
                xs = sorted((sx * (hw - 0.7), sx * (hw - 0.24)))
                g = soft(box(xs[0], zc - 0.08, xs[1], zc + 0.08), 0.07)
                d = surface(view, g)
                lo_, hi_ = (d - 0.3, END[view]) if sgn > 0 else (END[view], d + 0.3)
                for q in extr("front", g, lo_, hi_):  # a pocket 0.05 into the band (dark rim), the reflector 0.02 under it
                    bump_cut.append(f"({q} | intersect(_body0 | move(0, {sgn * (T_UP + 0.05):.3f}, 0)) | cut(_body0 | move(0, {sgn * (T_UP - 0.05):.3f}, 0)) | {mat('Trim', paint)})")
                for q in extr("front", g.buffer(-0.025), lo_, hi_):
                    bump_add.append(f"({q} | intersect(_body0 | move(0, {sgn * (T_UP - 0.025):.3f}, 0)) | {mat('TailLight', paint)})")
    s.append("_decals = [" + ", ".join(dec) + "]")

    def rounded(g, r=0.09):  # softened corners, kept low-poly (3 segments a quarter)
        g = g.buffer(-r, join_style="round", resolution=3).buffer(r, join_style="round", resolution=3)
        return g.buffer(r, join_style="round", resolution=3).buffer(-r, join_style="round", resolution=3).simplify(0.02)

    def wrap_vol(view, g, sg):
        """the volume over a face shape `g` (front or rear view, x z) wrapping onto the sides over side shape `sg` (y z):
        Sculta expressions, one per face polygon"""
        sgn = 1 if view == "front" else -1
        g = unary_union(polys(g)) if not isinstance(g, Polygon) else g
        d = surface(view, g) if not g.is_empty else None
        vols = []
        if d is None:
            return [], None
        if sg is None or sg.is_empty:
            lo, hi = (d - 0.6, END[view]) if sgn > 0 else (END[view], d + 0.6)
            return [f"{p}" for p in extr("front", g, lo, hi)], d
        edge = sg.bounds[2] if sgn > 0 else sg.bounds[0]
        far = sg.bounds[0] if sgn > 0 else sg.bounds[2]
        for p in polys(g):
            z0, z1 = p.bounds[1], p.bounds[3]
            # the face part: the shape itself, from under the face out (never onto the sides)
            flo, fhi = (d - 0.6, END[view]) if sgn > 0 else (END[view], d + 0.6)
            parts = [f"({fp})" for fp in extr("front", p, flo, fhi)]
            # the wrap: beside the shape out to the side(s), only where the side shape is (or ahead of its front edge)
            # the shape's own outer end swept straight out past the body (its outer 0.25 slice, hulled with a copy moved
            # out): the outline runs on round the corner with the same top and bottom edges, no box, no seam
            ext = []
            for sx in ((1,) if p.bounds[2] > 0.3 else ()) + ((-1,) if p.bounds[0] < -0.3 else ()):
                cut_at = p.bounds[2] - 0.25 if sx > 0 else p.bounds[0] + 0.25
                sl = p.intersection(box(cut_at, -5, 50, 50) if sx > 0 else box(-50, -5, cut_at, 50))
                from shapely import affinity
                ext.append(unary_union([sl, affinity.translate(sl, sx * W, 0)]).convex_hull)
            if ext:
                fe = unary_union(ext)
                se = unary_union([sg, box(edge - 0.01, z0, L / 2 + 2, z1) if sgn > 0 else box(-L / 2 - 2, z0, edge + 0.01, z1)])
                lo, hi = (min(d - 0.6, far - 0.1), END[view]) if sgn > 0 else (END[view], max(d + 0.6, far + 0.1))
                sps = extr("side", se, -W / 2 - 2, W / 2 + 2)
                parts += [f"({fp} | intersect([{', '.join(sps)}]))" for fp in extr("front", fe, lo, hi)]
            vols.append("union([" + ", ".join(parts) + "])" if len(parts) > 1 else parts[0])
        return vols, d

    # the body eroded inward by k from the end face and both sides (copies moved in, intersected): depth layers that
    # follow the bodywork's own curvature, so a pocket, a lens and the parts inside all keep a constant depth
    erode_made = set()
    def eroded(view, k):
        name = f"_er_{view}_{int(round(k * 1000))}"
        if name not in erode_made:
            sgn = 1 if view == "front" else -1
            s.append(f"{name} = _body0 | move(0, {-sgn * k}, 0) | intersect(_body0 | move({k}, 0, 0)) | intersect(_body0 | move({-k}, 0, 0))")
            erode_made.add(name)
        return name

    def layer(view, a, b):  # between depths a and b under the surface
        return f"({'_body0' if a == 0 else eroded(view, a)} | cut({eroded(view, b)}))"

    # Lamps (third pass, developer's "HEADLIGHT REWORK – SECOND ITERATION": one cohesive headlight, a thin housing that
    # follows the fascia, an indicator with a deliberately shaped profile, no orange bar between separate sections).
    # Each lamp sits on its face only, a little inside the body's corner: wrapped round a sharp corner it could only
    # read as two planes (a front piece and a side piece with the corner between). One housing pocket, one lens, the
    # elements inside cut from the lamp's own outline, all at one depth measured straight back from the face (so
    # nothing catches the side panel). Headlights: an amber crescent along the outer contour, a position strip along the
    # top contour, a projector in a chrome ring in the rest. Tail lamps: red with the amber sections, one unit.
    POCKET, LENS_OUT, LENS_IN, PART_FRONT, PART_BACK = 0.2, 0.02, 0.07, 0.1, 0.22
    CORNER_INSET = 0.14  # paint kept between a lamp and the body's corner
    lamp_cuts, lamp_parts, lenses = [], [], []
    moved_made = set()

    def moved(view, k):  # the body moved straight back from the face by k
        name = f"_mv_{view}_{int(round(k * 1000))}".replace("-", "n")
        if name not in moved_made:
            moved_made.add(name)
            s.append(f"{name} = _body0 | move(0, {-(1 if view == 'front' else -1) * k:.3f}, 0)")
        return name

    # the body pulled in 0.14 from both sides: every lamp volume stays inside it, so a paint wall remains even where the
    # nose tapers in plan (a pocket cut straight back once broke through the taxi's wing)
    # (built from the plan and front silhouettes, narrowed in x only and run 0.3 past the ends, so a pocket can also
    # open the bumper skin standing proud in front of the face)
    from shapely import affinity as _af
    def _narrow(g):
        return _af.translate(g, 0.14, 0).intersection(_af.translate(g, -0.14, 0))
    xp = _narrow(plan_poly)
    xp = unary_union([xp, _af.translate(xp, 0, 0.3), _af.translate(xp, 0, -0.3)])
    xp = max(polys(xp), key=lambda q: q.area)
    xf = max(polys(_narrow(front_poly)), key=lambda q: q.area)
    s.append(f"_xer = {extr('plan', xp, -1, 12)[0]} | intersect({extr('front', xf, -YB, YB)[0]})")

    def in_layer(v, view, a, b):  # prism v clipped to between depths a and b straight back from the face (the small
        # prism first: two whole-body copies 0.02 apart are too near-coincident for the booleans)
        # (the pocket from 0.2 in front of the face: through a bumper skin standing proud over a fog lamp)
        top_ = f" | intersect({moved(view, -0.2)})" if a == 0 else f" | intersect({moved(view, a)})"
        return f"({v} | intersect(_xer){top_}{'' if a == 0 else ' | intersect(_body0)'} | cut({moved(view, b)})"

    def shifted(g, dx, dz):
        from shapely import affinity
        return affinity.translate(g, dx, dz)

    def clean(g, t=0.025):  # drop slivers thinner than 2t
        return g.buffer(-t, join_style="round", resolution=3).buffer(t, join_style="round", resolution=3)

    def halfwidth_at(poly, lines):
        ws = [poly.intersection(l).bounds[2] for l in lines if not poly.intersection(l).is_empty]
        return min(ws) if ws else 99

    for lamp in (C.get("lamps", []) if not LOW else []):
        view = lamp["view"]
        sgn = 1 if view == "front" else -1

        def hull(g):
            return unary_union([q.convex_hull for q in polys(g)])
        g0 = hull(closed(region(F, view, lamp["face"]), 0.12))
        g0 = rounded(g0, min(0.14, 0.2 * min(min(q.bounds[2] - q.bounds[0], q.bounds[3] - q.bounds[1]) for q in polys(g0))))  # (small lamps: a smaller radius)
        dface = surface(view, g0)
        if dface is None:
            print("LAMP SKIPPED (no face behind it)", view, lamp["face"], g0.bounds)
            continue
        yt = dface - sgn * 0.3
        top = side_poly.intersection(LineString([(yt, -5), (yt, 20)])).bounds[3] - 0.12
        # the nose's half-width at the lamp (plan near the face, front silhouette over the lamp's height)
        zs = [g0.bounds[1] + (g0.bounds[3] - g0.bounds[1]) * t / 6 for t in range(7)]
        ys = [dface - sgn * 0.05 * t for t in range(7)]
        # (the rounded plan: clipped by the square one, a lamp reaching the corner showed from the side)
        hw = min(halfwidth_at(plan_poly, [LineString([(-50, y), (50, y)]) for y in ys]),
                 halfwidth_at(front_poly, [LineString([(-50, z), (50, z)]) for z in zs]))
        ci = lamp.get("inset", CORNER_INSET)  # (a lamp drawn on the corner itself: a smaller inset)
        g = rounded(g0.intersection(box(-hw + ci, -5, hw - ci, top)), 0.12)
        if g.is_empty or surface(view, g) is None:  # (a marker drawn on the corner itself: lamps keep off corners)
            continue
        d = surface(view, g)
        lo, hi = (d - 0.6, END[view]) if sgn > 0 else (END[view], d + 0.6)

        def prisms(shape):
            return [] if shape.is_empty else extr("front", shape, lo, hi)

        for v in prisms(g):
            q = proven(s, [f"{in_layer(v, view, 0, POCKET)} | {mat('Grille', paint)})"])
            if q:
                lamp_cuts.append(q)
            q = proven(s, [f"{in_layer(v, view, LENS_OUT, LENS_IN)} | {mat('Glass', paint)})"])
            if q:
                lenses.append(q)

        def inside(shape, m, front=PART_FRONT):
            for v in prisms(shape):
                q = proven(s, [f"{in_layer(v, view, front, PART_BACK)} | {mat(m, paint)})"])
                if q:
                    lamp_parts.append(q)

        if lamp.get("design") == "head":
            for p in polys(g):
                out = 1 if p.centroid.x > 0 else -1  # the outer edge's direction
                gi = p.buffer(-0.07, join_style="round", resolution=3)
                x0, z0, x1, z1 = gi.bounds
                w = x1 - x0
                # the indicator: the outline less itself moved in, a crescent hugging the outer contour; only the outer
                # end (no slivers running along the top and bottom edges)
                edge_in = p.buffer(-0.035, join_style="round", resolution=3)
                sw = min(0.34, w * 0.24)
                ex0, _, ex1, _ = edge_in.bounds
                end = box(ex1 - sw * 1.6, -5, 50, 50) if out > 0 else box(-50, -5, ex0 + sw * 1.6, 50)
                crescent = clean(edge_in.difference(shifted(edge_in, -out * sw, 0)).intersection(end)).simplify(0.02)
                inside(crescent, "Indicator")
                # the position light: a thin strip along the top contour, clear of the indicator
                strip = clean(gi.difference(shifted(gi, 0, -0.12)).difference(crescent.buffer(0.08))).simplify(0.02)
                inside(strip, "HeadLight", PART_FRONT + 0.01)
                # the projector: in what is left, a lamp in a chrome ring standing on the housing floor
                rest = gi.difference(crescent.buffer(0.1)).difference(strip.buffer(0.06))
                rp = max(polys(rest), key=lambda q: q.area) if polys(rest) else None
                if rp is None:
                    continue
                c = rp.representative_point()
                r = max(0.18, min(0.42, rp.exterior.distance(c) * 0.92))
                cx, cz = c.x, c.y
                ys_ = surface(view, box(cx - r, cz - r, cx + r, cz + r))
                yb, yf = ys_ - sgn * PART_BACK, ys_ - sgn * PART_FRONT
                ring = (f"cyl({r + 0.06:.3f}, {abs(yf - yb) - 0.02:.3f}, segs=16, axis=y, at=({cx:.3f}, {(yb + yf) / 2 - sgn * 0.01:.3f}, {cz:.3f}))"
                        f" | cut(cyl({r:.3f}, 1, segs=16, axis=y, at=({cx:.3f}, {yf:.3f}, {cz:.3f})))")
                lamp_parts.append(f"({ring} | {mat('Chrome', paint)})")
                lamp_parts.append(f"(cyl({r:.3f}, {abs(yf - yb) - 0.01:.3f}, segs=16, axis=y, at=({cx:.3f}, {(yb + yf) / 2 - sgn * 0.005:.3f}, {cz:.3f})) | {mat('HeadLight', paint)})")
        elif lamp.get("design") == "plain":  # a fog lamp or a marker: one insert under the lens
            inside(g.buffer(-0.05, join_style="round", resolution=3), lamp.get("m", "HeadLight"))
        else:  # tail lamps: red across the whole lamp, the amber sections a little in front, overlapping
            inside(g.buffer(-0.05, join_style="round", resolution=3), "TailLight", PART_FRONT + 0.02)
            for m2, fids, _sids in lamp.get("sections", []):
                g2 = rounded(closed(region(F, view, fids), 0.12)).buffer(0.03, join_style="mitre", mitre_limit=3.0)
                inside(clean(g2.intersection(g.buffer(-0.05, join_style="round", resolution=3))), m2)
    s.append("_lamp_cuts = [" + ", ".join(lamp_cuts) + "]")
    s.append("_lamp_parts = [" + ", ".join(lamp_parts) + "]")
    s.append("_lenses = [" + ", ".join(lenses) + "]")
    s.append("glass = _glass_win")
    if lenses:
        s.append(f"lens = union(_lenses) | {mat('Glass', paint).replace('\"Glass\"', '\"Lens\"')}")

    # recesses (an intake), the grille (a chrome surround, a dark recess, chrome bars across it), the door handles (a dark
    # pocket with a chunky chrome grip fixed at both ends over it)
    rec, grl = [], []
    for view, ids, depth in (C.get("recesses", []) if not LOW else []):
        g = shrink(closed(region(F, view, ids)), 0.03)
        d = surface(view, g)
        rec += [f"({p} | {mat('Grille', paint)})" for p in extr("front", g, d - depth, END[view] if view == "front" else -END[view])]
    gc = C.get("grille")
    if gc and LOW:  # a dark recess with thick bars (the review: "Grilles: 2 or 3 thick slats at most")
        g = box(*gc["ids"][1:]) if isinstance(gc["ids"], tuple) else shrink(closed(region(F, "front", gc["ids"])), 0.02)
        g = g.convex_hull
        d = surface("front", g)
        if d is not None:
            rec += [f"({p} | {mat('Grille', paint)})" for p in extr("front", g, d - 0.14, END["front"])]
            x0, z0, x1, z1 = g.buffer(-0.12, join_style="mitre", mitre_limit=3.0).bounds
            n = gc.get("lowbars", 2)
            if gc.get("vertical"):
                bw = max(0.22, (x1 - x0) / (2 * n + 1))
                for k in range(n):
                    xb = x0 + (x1 - x0) * (k + 1) / (n + 1)
                    grl.append(f"(box({bw:.3f}, 0.17, {z1 - z0 + 0.2:.3f}, at=({xb:.3f}, {d - 0.115:.3f}, {(z0 + z1) / 2:.3f})) | {mat('Chrome', paint)})")
            else:
                bh = max(0.2, (z1 - z0) / (2 * n + 1))
                for k in range(n):
                    zb = z0 + (z1 - z0) * (k + 1) / (n + 1)
                    grl.append(f"(box({x1 - x0 + 0.2:.3f}, 0.17, {bh:.3f}, at=({(x0 + x1) / 2:.3f}, {d - 0.115:.3f}, {zb:.3f})) | {mat('Chrome', paint)})")
    elif gc:
        g = box(*gc["ids"][1:]) if isinstance(gc["ids"], tuple) else shrink(closed(region(F, "front", gc["ids"])), 0.02)
        if gc.get("hull"):  # (a grille drawn as separate bars: their outline)
            g = g.convex_hull
        inner = shrink(g, gc["frame"])
        d = surface("front", g)
        for p in extr("front", g.difference(inner), d - 0.25, END["front"]):  # (proven: a bevel can match no edge)
            q = proven(s, [f"({p} | intersect(_body0 | move(0, 0.1, 0)) | bevel(sharp, {BEVEL}) | {mat('Chrome', paint)})",
                           f"({p} | intersect(_body0 | move(0, 0.1, 0)) | {mat('Chrome', paint)})"])
            if q:
                grl.append(q)
        rec += [f"({p} | {mat('Grille', paint)})" for p in extr("front", inner, d - 0.16, END["front"])]
        x0, z0, x1, z1 = inner.bounds if not inner.is_empty else (0, 0, 0, 0)
        for k in range(gc["bars"] if not inner.is_empty else 0):  # (a grille traced as its outline only: use hull=True)
            zb = z0 + (z1 - z0) * (k + 1) / (gc["bars"] + 1)
            grl.append(f"(box({x1 - x0 + 0.2:.3f}, 0.22, 0.12, at=({(x0 + x1) / 2:.3f}, {d - 0.06:.3f}, {zb:.3f})) | bevel(sharp, 0.025) | {mat('Chrome', paint)})")
    rec += bump_cut
    pb = C.get("pushbar")
    if pb:  # a push bar: uprights from into the bumper out to the bar's front, crossbars between them, black
        ys0, ys1 = region(F, "side", pb["side"]).bounds[0::2]
        ups = [region(F, "front", [i]).bounds for i in pb["up"]]
        xl, xr = min(b[0] for b in ups), max(b[2] for b in ups)
        for (x0, z0, x1, z1) in ups:
            ya = ys0 - 0.5
            grl.append(f"(box({x1 - x0 + 0.06:.3f}, {ys1 - ya:.3f}, {z1 - z0:.3f}, at=({(x0 + x1) / 2:.3f}, {(ya + ys1) / 2:.3f}, {(z0 + z1) / 2:.3f})) | bevel(sharp, 0.04) | {mat('Trim', paint)})")
        for ids in pb["bars"]:
            _, z0, _, z1 = region(F, "front", ids).bounds
            grl.append(f"(box({xr - xl:.3f}, 0.3, {max(z1 - z0, 0.18):.3f}, at=({(xl + xr) / 2:.3f}, {ys1 - 0.2:.3f}, {(z0 + z1) / 2:.3f})) | {mat('Trim', paint)})")
    if C.get("bed"):  # a load bed: its floor plan cut down from the top to the bed floor, lined dark
        bg = shrink(closed(region(F, "top", C["bed"]["ids"])), 0.02)
        rec += [f"({q} | {mat('Trim', paint)})" for q in extr("plan", bg, C["bed"]["floor"], ROOF + 2)]
    grl += bump_add
    s.append("_recesses = [" + ", ".join(rec) + "]")
    s.append("_grille = [" + ", ".join(grl) + "]")
    pockets, grips = [], []
    for ids in (C.get("handles", []) if not LOW else []):
        if isinstance(ids, tuple):  # (a sheet that draws no handle: placed at (y, z))
            cy, cz = ids
        else:
            g = closed(region(F, "side", ids), 0.15)
            cy, cz = g.centroid.x, g.centroid.y
        d = surface("side", box(cy - 0.5, cz - 0.15, cy + 0.5, cz + 0.15))  # the left side's surface x (innermost)
        for sgn in (-1, 1):
            xs = -d if sgn > 0 else d  # the surface on that side
            pockets.append(f"box(0.24, 0.7, 0.36, at=({xs - sgn * 0.0:.3f}, {cy:.3f}, {cz:.3f}))")
            grips.append(f"(box(0.26, 1.0, 0.2, at=({xs + sgn * 0.08:.3f}, {cy:.3f}, {cz:.3f})) | bevel(sharp, 0.05))")
    # (an empty list piped into mat() is an error, which then failed every later proven() check)
    s.append("_pockets = [" + ", ".join(pockets) + "]" + (f" | {mat('Grille', paint)}" if pockets else ""))
    s.append("_handles = [" + ", ".join(grips) + "]" + (f" | {mat('Chrome', paint)}" if grips else ""))

    # wheel wells (pockets from each side), the exhaust, the inside
    # the exhaust: half inside the body's underside at the tail, out 0.25 past the rear face (never hanging loose)
    ex = C["exhaust"]
    # centred in the rear valance: between the tail's underside (it rises toward the end) and the bumper's crease (at
    # first it sat on the underside and hung half below the valance)
    yt = side_poly.bounds[0] + 0.55
    tail_under = side_poly.intersection(LineString([(yt, -5), (yt, 20)])).bounds[1]
    rb = next((b for b in C.get("bumpers", []) if b["view"] == "rear"), None)
    rcrease = ((region(F, "rear", rb["upper"]).bounds[1] + region(F, "rear", rb["lower"]).bounds[3]) / 2) if rb else tail_under + 0.5
    ez = (tail_under + rcrease) / 2
    cuts, tips = [], []
    for xx in ((ex["x"] if isinstance(ex["x"], list) else [ex["x"]]) if not LOW else []):
        tip_g = Point(xx, ez).buffer(ex["r"] + 0.07, 12)  # the socket, concentric with the tip
        dr = surface("rear", tip_g)  # the rear face there (y, the innermost)
        cuts += [f"({q} | {mat('Grille', paint)})" for q in extr("front", tip_g, -END["front"], dr + 0.35)]  # 0.35 deep
        ey0, ey1 = dr + 1.2, dr + 0.02  # the tip ends at the body face, inside the cut-out (never past the bumper)
        tips.append(f"(cyl({ex['r']}, {ey0 - ey1:.3f}, segs=12, axis=y, at=({xx}, {(ey0 + ey1) / 2:.3f}, {ez:.3f}))"
                    f" | {mat('Chrome', paint)} | cut(cyl({ex['r'] - 0.045:.3f}, 0.5, segs=12, axis=y, at=({xx}, {ey1:.3f}, {ez:.3f})) | {mat('Grille', paint)}))")
    s.append("_exhaust_cut = [" + ", ".join(cuts) + "]")
    s.append("_exhaust = [" + ", ".join(tips) + "]")
    # roof items: the item's front, side and top shapes intersected, sunk 0.15 into the roof; a light bar splits into a
    # red half and a blue half (their own parts, LightRed / LightBlue, which the rig flashes) with a dark centre
    roof_add = []
    for it in roof_items:
        gf = closed(region(F, "front", it["front"]), 0.12).convex_hull  # (a sign and its base drawn as two pieces)
        gs = closed(region(F, "side", it["side"]), 0.12).convex_hull
        # sunk 0.2 into the roof under it (an item left floating even 0.1 above the roof is a disjoint add: Sculta then
        # repaints the whole body with the item's material)
        tops = [side_poly.intersection(LineString([(y, -5), (y, 50)])).bounds[3]
                for y in [gs.bounds[0] + (gs.bounds[2] - gs.bounds[0]) * k / 6 for k in range(7)]
                if not side_poly.intersection(LineString([(y, -5), (y, 50)])).is_empty]
        zb = min([gf.bounds[1]] + tops) - 0.2
        if not it.get("posts"):  # (a wing stands on its posts, it is not sunk)
            gf = unary_union([gf, box(gf.bounds[0], zb, gf.bounds[2], gf.bounds[1] + 0.05)])
            gs = unary_union([gs, box(gs.bounds[0], zb, gs.bounds[2], gs.bounds[1] + 0.05)])
        solid = f"({extr('front', gf, -L, L)[0]} | intersect({extr('side', gs, -W, W)[0]}))"
        if it.get("lightbar"):
            hw_ = (gf.bounds[2] - gf.bounds[0]) / 2
            s.append(f"LightRed = {solid} | intersect(box({hw_ + 1:.3f}, 2 * L, 40, at=({-(hw_ + 1) / 2 - 0.2:.3f}, 0, 0))) | {mat('LightRed', paint)}")
            s.append(f"LightBlue = {solid} | intersect(box({hw_ + 1:.3f}, 2 * L, 40, at=({(hw_ + 1) / 2 + 0.2:.3f}, 0, 0))) | {mat('LightBlue', paint)}")
            roof_add.append(f"({solid} | intersect(box(0.44, 2 * L, 40)) | {mat('Trim', paint)})")
        else:
            # a wing's stands: posts from into the deck up into the wing, all one solid (added on its own, a wing that
            # does not touch the body recoloured the whole body: the material of a disjoint add is lost)
            posts = []
            for px in it.get("posts", []):
                st = region(F, "side", it["cut_side"])
                yc = (st.bounds[0] + st.bounds[2]) / 2
                z0, z1 = st.bounds[1] - 0.4, gs.bounds[1] + 0.12
                posts.append(f"box({0.5 if LOW else 0.22}, 0.7, {z1 - z0:.3f}, at=({px}, {yc:.3f}, {(z0 + z1) / 2:.3f}))")
            if LOW and posts:  # (the review: a wing on "two thick body-colored fins")
                roof_add.append(f"(union([{', '.join(posts)}]) | {mat('Paint', paint)})")
                roof_add.append(f"({solid} | {mat(it.get('m', 'Accent'), paint)})")
            else:
                piece = f"union([{', '.join(posts + [solid])}])" if posts else solid
                roof_add.append(f"({piece} | {mat(it.get('m', 'Accent'), paint)})")
    for bm in C.get("beams", []):  # a crane's mast and boom, a hook: side shapes across a narrow width, each run 0.35
        # down into what it stands on (never a floating add)
        from shapely import affinity
        g = box(*bm["side"][1:]) if isinstance(bm["side"], tuple) else closed(region(F, "side", bm["side"]), 0.15)
        g = unary_union([g, affinity.translate(g, 0, -0.35)])
        x0, x1 = bm.get("x", 0) - bm["hw"], bm.get("x", 0) + bm["hw"]
        roof_add += [f"({q} | {mat(bm['m'], paint)})" for q in extr("side", g, x0, x1)]
        if bm.get("cable_to"):  # a cable from the shape's top up into the boom
            gb = g.bounds
            yc = (gb[0] + gb[2]) / 2
            roof_add.append(f"(box(0.12, 0.12, {bm['cable_to'] - gb[3] + 0.2:.3f}, at=({bm.get('x', 0)}, {yc:.3f}, {(gb[3] + bm['cable_to']) / 2:.3f})) | {mat('Trim', paint)})")
    sp_ = C.get("spare")
    if sp_:  # a spare wheel on the tailgate: a tyre 0.1 into the body, its rim a little proud of it
        yr = surface("rear", box(sp_["x"] - sp_["r"] * 0.5, sp_["z"] - sp_["r"] * 0.5, sp_["x"] + sp_["r"] * 0.5, sp_["z"] + sp_["r"] * 0.5))
        roof_add.append(f"(cyl({sp_['r']}, {sp_['w'] + 0.1:.3f}, segs=16, axis=y, at=({sp_['x']}, {yr - sp_['w'] / 2 + 0.05:.3f}, {sp_['z']})) | {mat('Tyre', paint)})")
        roof_add.append(f"(cyl({sp_['r'] * 0.55:.3f}, {sp_['w'] + 0.14:.3f}, segs=12, axis=y, at=({sp_['x']}, {yr - sp_['w'] / 2 + 0.03:.3f}, {sp_['z']})) | {mat('Rim', paint)})")
    s.append("_roof = [" + ", ".join(roof_add) + "]")
    seats = []
    rows = sorted({sy for _, sy in C["seats"]}) if LOW else []
    for sy in rows:  # a bench a row (the review: "simple bench seats ... no visible interior clutter")
        xs = [sx for sx, y in C["seats"] if y == sy]
        x0, x1 = min(xs) - 0.72, max(xs) + 0.72
        seats.append(f"box({x1 - x0:.3f}, 1.45, SEAT - {cab['floor'] - 0.12:.2f}, at=({(x0 + x1) / 2:.3f}, {sy}, {(cab['floor'] - 0.12 + C['seat']) / 2:.3f}))")
        seats.append(f"box({x1 - x0:.3f}, 0.42, 2.0, at=({(x0 + x1) / 2:.3f}, {sy - 0.72:.2f}, SEAT + 0.8))")
    for (sx, sy) in (C["seats"] if not LOW else []):
        seats.append(f"box(1.5, 1.45, 0.45, at=({sx}, {sy}, SEAT - 0.225)) | bevel(sharp, 0.1)")
        seats.append(f"box(1.1, 1.0, SEAT - 0.4 - {cab['floor'] - 0.12:.2f}, at=({sx}, {sy}, {(cab['floor'] - 0.12 + C['seat'] - 0.4) / 2:.3f}))")
        seats.append(f"box(1.45, 0.42, 2.0, at=({sx}, {sy - 0.72:.2f}, SEAT + 0.8)) | bevel(sharp, 0.1)")
        seats.append(f"box(0.9, 0.34, 0.45, at=({sx}, {sy - 0.76:.2f}, SEAT + 2.0)) | bevel(sharp, 0.08)")
    s.append("_seats = [" + ", ".join(seats) + "]" + (f" | {mat('Seat', paint)}" if seats else ""))
    d = dict(C["dash"])
    d["y1"] = max(d["y1"], cab["y1"] + 0.2)  # (into the firewall: a dash ending short of it floated, and was dropped)
    s.append(f"_dash = box(W - 1.4, {d['y1'] - d['y0']:.3f}, {d['z1'] - d['z0']:.3f}, at=(0, {(d['y0'] + d['y1']) / 2:.3f}, {(d['z0'] + d['z1']) / 2:.3f})){'' if LOW else ' | bevel(sharp, 0.12)'} | {mat('Trim', paint)}")
    dx, dy = C["seats"][0][0], C["seats"][0][1]
    wy, wz = dy + 1.55, d["z1"] + 0.3
    s.append(f"_column = tube([({dx}, {wy:.2f}, {wz:.2f}), ({dx}, {d['y0'] + 0.4:.2f}, {d['z0'] + 0.5:.2f})], r=0.09) | {mat('Trim', paint)}")
    # the ring on a centre plate that overlaps it and the column (a bare ring floated: the column ends in its hole)
    s.append(f"_steer = [torus(0.5, 0.08, segs=12, rings=6), cyl(0.47, 0.08, segs=12), cyl(0.12, 0.5, segs=8, at=(0, 0, -0.2))] | rot(-62, 0, 0) | move({dx}, {wy:.2f}, {wz:.2f}) | {mat('Trim', paint)}")
    # the underside: shaved 0.03 along the side profile's lower edge with a dark cutter (cut faces take the cutter's
    # colour), axle to axle and on under the overhangs up to where the valance takes over (a flat cut left the
    # overhangs' undersides, z 1.10 to 1.18, in body colour: a blue strip under the bumper from low angles)
    from shapely import affinity
    def chin(y0, step):  # walking from an axle to the end: where the underside starts rising into the valance
        y = y0
        while abs(y) < L / 2 + 0.5:
            c = side_poly.intersection(LineString([(y, -5), (y, 20)]))
            if c.is_empty or c.bounds[1] > C["body_bottom"] + 0.4:  # (0.25 stopped at a bump by the rear arch)
                return y - step
            y += step
        return y
    # (shaved from below and along: the floor's steps under the overhangs face forward and back)
    keep = affinity.translate(side_poly, 0, 0.03).intersection(affinity.translate(side_poly, 0.03, 0)).intersection(affinity.translate(side_poly, -0.03, 0))
    # (only up to the chin height: up to z 2 it shaved a low car's whole front and rear faces dark)
    prof = box(chin(ry, -0.05), -5, chin(fy, 0.05), C["body_bottom"] + 0.42).difference(keep)
    s.append("_under = [" + ", ".join(extr("side", prof, -W / 2 - 2, W / 2 + 2)) + f"] | {mat('Trim', paint)}")
    if LOW:
        low_assembly(locals())
    else:
        s.append("body = _shell | add(_mirrors) | add(_decals) | cut(_under) | cut(_lamp_cuts) | add(_lamp_parts) | cut(_recesses) | add(_grille) | cut(_pockets) | add(_handles) | cut(_exhaust_cut) | add(_exhaust) | add(_roof) | add(_seats) | add(_dash) | add(_column) | add(_steer)")
    # a car without some part (no roof item, no handles): its empty list left out of the chain (add([]) is an error)
    bi = next(i for i, ln in enumerate(s) if ln.startswith("body = "))
    empties = {l.split(" = ")[0] for l in s if re.match(r"^_\w+ = \[\]( \| mat\(.*\))?$", l)}
    s[bi] = re.sub(r" \| (add|cut)\((_\w+)\)", lambda m: "" if m.group(2) in empties else m.group(0), s[bi])

    # the wheel prototype (rim facing -X), one solid
    if LOW:  # about 150 triangles: a 12-sided tyre with one chamfer, the rim a shallow pocket in its face, a hub
        s.append(f"_tyre = cyl(R, TW, segs=12, axis=x) | bevel(sharp, 0.1) | {mat('Tyre', paint)} | cut(cyl(R * 0.62, 0.3, segs=12, axis=x, at=(-TW / 2, 0, 0)) | {mat('Rim', paint)})")
        s.append(f"_hub = cyl(R * 0.24, 0.25, segs=8, axis=x, at=(-TW / 2 + 0.1, 0, 0)) | {mat('Chrome', paint)}")
    else:
        s.append(f"_tyre = cyl(R, TW, segs=16, axis=x) | bevel(sharp, 0.12) | cut(cyl(R * 0.6, TW + 1, segs=16, axis=x)) | {mat('Tyre', paint)}")
        s.append(f"_rim = cyl(R * 0.62, TW - 0.2, segs=16, axis=x) | cut(pipe(R * 0.52, R * 0.46, 0.3) | rot(0, 90, 0) | move(-(TW - 0.2) / 2, 0, 0) | {mat('Grille', paint)}) | {mat('Rim', paint)}")
        s.append(f"_hub = cyl(R * 0.26, 0.22, segs=10, axis=x, at=(-(TW - 0.2) / 2 - 0.05, 0, 0)) | {mat('Chrome', paint)}")
    s.append("wheel_proto = _tyre | add(_hub)" if LOW else "wheel_proto = _tyre | add(_rim) | add(_hub)")

    # markers for the rig builder
    s.append(f"M_Front = box(0.2, 0.2, 0.2, at=(0, L / 2 - 0.6, 2.4))")
    for n, (sx, sy) in zip(("D", "P1", "P2", "P3"), C["seats"]):
        s.append(f"M_Seat_{n} = box(0.2, 0.2, 0.2, at=({sx}, {sy}, SEAT + 0.075))")
    for n, (wx, wy_) in {"FL": (-1, fy), "FR": (1, fy), "RL": (-1, ry), "RR": (1, ry)}.items():
        s.append(f"M_Wheel_{n} = box(0.2, 0.2, 0.2, at=({wx} * TRACK, {wy_:.3f}, R))")
    path = os.path.join(OUT, C["key"].lower() + ".sculta")
    open(path, "w").write("\n".join(s) + "\n")
    # the triangle budget (Roblox: 20,000 a mesh): over BUDGET, Sculta's watertight decimation (mostly the flat fans the
    # booleans leave around each decal)
    r = subprocess.run(["node", SCULTA, "eval", "--strict", "--scene", path], capture_output=True, text=True)
    m = re.search(r"- body: V=\d+ F=(\d+)", r.stdout)
    faces = int(m.group(1)) if m else 0
    if faces > BUDGET:
        s = [ln.replace("body = _shell", "_bodyfull = _shell", 1) if ln.startswith("body = _shell") else ln for ln in s]
        at = next(i for i, ln in enumerate(s) if ln.startswith("_bodyfull = ")) + 1
        # (a ratio can leave the decimated shell passing through itself: try a few, else keep the full body, still
        # under Roblox's 20,000-triangle mesh limit)
        for ratio in [BUDGET / faces, BUDGET * 0.97 / faces, BUDGET * 1.03 / faces, BUDGET * 0.9 / faces, 1.0]:
            line = "body = _bodyfull" if ratio >= 1.0 else f"body = _bodyfull | decimate({ratio:.3f})"
            trial = s[:at] + [line] + s[at:]
            open(path, "w").write("\n".join(trial) + "\n")
            rr = subprocess.run(["node", SCULTA, "eval", "--strict", "--scene", path], capture_output=True, text=True)
            if "ERR" not in rr.stdout + rr.stderr:
                print("decimation", line)
                break
    print(f"body faces {faces}" + (f" -> decimated to {BUDGET}" if faces > BUDGET else ""))
    print(f"{path}: L {L:.2f} W {W:.2f} roof {ROOF:.2f} R {R} track {TRACK} tyre {TW} axles {fy:.2f} / {ry:.2f}; "
          f"side {sum(len(q.exterior.coords) for q in polys(side_poly))} pts, front {sum(len(q.exterior.coords) for q in polys(front_poly))}, plan {sum(len(q.exterior.coords) for q in polys(plan_poly))}; "
          f"windows {len(win)}, decals {len(dec)}")


if __name__ == "__main__":
    build(sys.argv[1])
