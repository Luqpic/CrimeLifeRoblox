# Shared building blocks for the effect recipes (2026-12-21). Everything is in frame units: the frame spans
# WIDTH units, centre 0, y right, z up; depth < 0 is toward the camera (drawn in front).
# Colours are linear (Unreal emissive); the anime ramp below is the video's 5-colour cool-down.
import math

# --- colour ---------------------------------------------------------------------------------------------------
def srgb(h):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


def mix(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


# fire: white, yellow, orange-red, dark red, near black (the video's cool-down)
FIRE = [srgb("#fffbe6"), srgb("#ffd23f"), srgb("#ff6a1a"), srgb("#a3160f"), srgb("#1e0a08")]
INK = srgb("#0b0a10")
WHITE3 = (srgb("#ffffff"), srgb("#d9dde6"), srgb("#8f96a8"))   # tintable white: light, mid, dark
SMOKE3 = (srgb("#c9c4bf"), srgb("#8d8782"), srgb("#4a4644"))
DUST3 = (srgb("#e6d3b3"), srgb("#b39a78"), srgb("#6d5a45"))
PURPLE3 = (srgb("#f2b8ff"), srgb("#a63bd9"), srgb("#3d0b5c"))  # the game's purple blood (Gore rule)
GOLD3 = (srgb("#fff6c2"), srgb("#ffc93c"), srgb("#a8650f"))


def ramp(cols, t):
    """Stepped ramp: which colour band a particle is in at age t (0..1) -- never a blend (the anime cut)."""
    n = len(cols)
    i = min(int(t * n), n - 1)
    return cols[i]


def tones_from(base_light, base_mid, base_dark):
    return base_light, base_mid, base_dark


def fire_tones(age):
    """Light, mid, dark tone of a fire puff at age 0..1: hot white-yellow early, cooling to red and black."""
    stops = [
        (0.00, FIRE[0], FIRE[1], FIRE[2]),
        (0.18, FIRE[1], FIRE[2], FIRE[3]),
        (0.45, FIRE[2], FIRE[3], FIRE[4]),
        (0.70, FIRE[3], FIRE[4], INK),
        (1.00, FIRE[4], INK, INK),
    ]
    for i in range(len(stops) - 1):
        if age <= stops[i + 1][0]:
            return stops[i][1:]
    return stops[-1][1:]


# --- easing ---------------------------------------------------------------------------------------------------
def clamp01(x):
    return 0.0 if x < 0 else (1.0 if x > 1 else x)


def ease_out(x, p=3):
    x = clamp01(x)
    return 1 - (1 - x) ** p


def ease_in(x, p=2):
    x = clamp01(x)
    return x ** p


def life(t, start, dur):
    """Age 0..1 of something born at `start` living `dur` (both in normalised effect time); None if not alive."""
    if t < start or t > start + dur:
        return None
    return (t - start) / dur


# --- items ----------------------------------------------------------------------------------------------------
def eat(e):
    """0 = solid, 1 = eaten away (the material's noise holes grow through it)."""
    return -0.7 + clamp01(e) * 1.2


def blob(pos, size, tones, erode=0.0, seed=0.0, lump=0.0, rim=True, stretch=(1, 1, 1), rot=0.0):
    """A 3D toon puff (sphere). size = diameter in frame units; erode 0 solid .. 1 gone; lump = bumps, x size;
    stretch (right, up, depth) before rot; rot = degrees in the frame."""
    l, m, d = tones
    return {
        "kind": "sphere", "pos": pos, "rot": (rot, 0, 0),
        "scale": (size * stretch[0], size * stretch[1], size * stretch[2]),
        "cpd": {0: (*l, eat(erode)), 4: (*m, seed), 8: (*d, 1.0 if rim else 0.0), 16: (lump * size, 0, 0, 0)},
    }


def cone(pos, length, width, tones, rot=0.0, erode=0.0, seed=0.0):
    """A 3D toon spike: the engine cone pointing up before rot (degrees in the frame)."""
    l, m, d = tones
    return {
        "kind": "cone", "pos": pos, "rot": (rot, 0, 0), "scale": (width, length, width),
        "cpd": {0: (*l, eat(erode)), 4: (*m, seed), 8: (*d, 1.0), 16: (0, 0, 0, 0)},
    }


SHAPES = {"star": 1, "ring": 2, "crescent": 3, "lines": 4, "streak": 5, "cross": 6, "hex": 7, "petal": 8, "glint": 9,
          "disc": 10, "rect": 11}


def shape(kind, pos, size, tones, params=(0, 0, 0, 0), erode=0.0, seed=0.0, noise=0.08, th=(0.55, 0.2), holes=3.0,
          rot=0.0, stretch=(1, 1)):
    """A flat masked shape card facing the camera. size = width in frame units; rot = degrees in the frame."""
    l, m, d = tones
    return {
        "kind": "plane", "pos": pos, "rot": (rot, 0, 0), "scale": (size * stretch[0], size * stretch[1], 1),
        "cpd": {0: (*l, eat(erode)), 4: (*m, seed), 8: (*d, float(SHAPES[kind])), 12: tuple(params),
                16: (noise, th[0], th[1], holes)},
    }


def glow(pos, size, colour, intensity=1.0, power=2.0):
    """Additive soft glow card (the flash's bloom). Becomes see-through light in the cut-out."""
    return {"kind": "glow", "pos": pos, "scale": (size, size, 1), "cpd": {0: (*colour, intensity), 12: (power, 0, 0, 0)}}


def polar(r, ang_deg):
    a = math.radians(ang_deg)
    return r * math.cos(a), r * math.sin(a)


# --- particle helpers -----------------------------------------------------------------------------------------
def periodic(t, phase):
    """Age 0..1 of a looping particle: a seamless loop because every particle wraps at t = 1."""
    return (t + phase) % 1.0


def puff_cloud(out, rng, t, n, born, dur, centre, spread, size, tones_of_age, rise=0.0, grow=1.6, depth=0.0,
               lump=0.12, seed=0.0, rim=True, eat_from=0.35, out_speed=1.0):
    """n toon puffs flung from `centre` (frame units): born over [born, born + 0.1], living `dur` (normalised).
    tones_of_age(age) -> (light, mid, dark). Holes eat in from age `eat_from`."""
    for i in range(n):
        ang = rng.uniform(0, 360)
        dist = rng.uniform(0.2, 1.0) * spread
        b = born + rng.uniform(0, 0.1)
        d = dur * rng.uniform(0.75, 1.15)
        sz = size * rng.uniform(0.6, 1.2)
        up = rng.uniform(0.5, 1.2)
        a = life(t, b, d)
        if a is None:
            continue
        r = dist * ease_out(a, 3) * out_speed
        y, z = polar(r, ang)
        z += rise * up * a
        s = sz * (1.0 + (grow - 1.0) * ease_out(a, 2))
        er = max(0.0, (a - eat_from) / (1.0 - eat_from)) if eat_from < 1 else 0.0
        out.append(blob((centre[0] + y, centre[1] + z, depth - i * 0.5), s, tones_of_age(a), erode=er,
                        seed=seed + i * 1.37, lump=lump, rim=rim))


def turn(items, deg):
    """Rotate a whole frame's items about the centre by deg (counter-clockwise as seen)."""
    a = math.radians(deg)
    ca, sa = math.cos(a), math.sin(a)
    for it in items:
        y, z, d = it.get("pos", (0, 0, 0))
        it["pos"] = (y * ca - z * sa, y * sa + z * ca, d)
        r = it.get("rot", (0, 0, 0))
        it["rot"] = (r[0] + deg, r[1], r[2])
    return items
