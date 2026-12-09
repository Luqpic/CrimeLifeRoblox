# Every weapon's sounds, new (2026-12-09 evening, the sound overhaul; developer: "revamp the whole sound design in teh
# game. Change every single existing sound too. Use this repo too to enhance the sfx experience" (earshot,
# github.com/Leonxlnx/earshot, MIT: what it renders is ours, from CC0 / public-domain recordings); picker "earshot,
# shaped per gun").
# A shot is synthesized here (`shot`): a saturated muzzle crack, a driven band-noise body, a low thump, the action's
# click, slapback echoes off buildings and a diffuse tail. earshot's own shot designs read to its listening model as
# a kick drum or a door slam (best "a gunshot" z +1.8, no match, 2026-12-09); these read as gunshots (z +3.5 to +4.2,
# strong; rifle and shotgun "sounds most like a gunshot"), tuned over three rounds against that model. Per class a
# recipe (CLASSES), per gun a seeded jitter of it, three takes per gun; suppressed guns muffled. Mechanics (equip, mag out, mag in, charge) per class from earshot foley; melee swings and
# hits per weapon. Levels: shots -12 dB RMS, mechanics -20, melee -16 (the loudest part), mono 48 kHz 16-bit.
# usage: uv run --no-project --with numpy --with scipy --with soundfile python weapons.py [Name ...]  -> SFX/Weapons/*.wav
#        then earshot rank "a gunshot" SFX/Weapons/*Shot*.wav (the check), upload_audio.py 4998611 SFX/Weapons
import hashlib, json, os, subprocess, sys, tempfile
import numpy as np
import soundfile as sf
from scipy import signal

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "SFX", "Weapons")
SR = 48000
rng = np.random.default_rng(11)

# class recipes for `shot` (gunlab rounds 1 to 3, 2026-12-09: scored by earshot rank "a gunshot" / "a pistol firing")
_RIFLE = dict(body_ms=100, drive=7, body_lo=200, body_hi=2500, thump_g=1.1, thump_hz=55, crack_ms=0.8, tail_s=1.1,
              slap_ms=(140, 260, 420), slap_g=0.55)
CLASSES = {
    "PistolLight": dict(_RIFLE, thump_hz=70, thump_g=1.0, body_ms=75, crack_ms=0.6, drive=8, tail_s=1.3),
    "PistolAuto": dict(_RIFLE, thump_hz=72, thump_g=1.15, body_ms=65, body_lo=220, body_hi=3200, drive=8, crack_ms=0.7,
                       tail_s=0.8, slap_ms=(150, 280), slap_g=0.45),
    "PistolHeavy": dict(_RIFLE, thump_hz=65, thump_g=1.2, body_ms=110, drive=8, crack_ms=0.7, tail_s=1.8),
    "Suppressed": dict(_RIFLE, thump_hz=90, thump_g=0.7, body_ms=35, drive=4, body_hi=4500, slap_g=0.08, tail_s=0.3,
                       click_g=0.6, muffle=2200),
    "SMG": dict(_RIFLE, thump_hz=70, thump_g=1.15, body_ms=70, body_lo=220, body_hi=3200, drive=8, crack_ms=0.7, tail_s=0.85,
                slap_ms=(150, 280), slap_g=0.45),
    "Rifle": dict(_RIFLE),
    "Battle": dict(_RIFLE, thump_g=1.3, body_ms=120, tail_s=1.6),
    "LMG": dict(_RIFLE, thump_g=1.2, body_ms=110, tail_s=1.0),
    "Shotgun": dict(_RIFLE, thump_g=1.5, thump_hz=50, body_ms=140, body_hi=2000, drive=5, tail_s=1.8, slap_g=0.45),
}
GUNS = {
    "PistolLight": ["Glock 17", "PB", "USP Compact", "Compact Pistol", "SIG M17", "MP443", "M1911", "M45A1",
                    "Competition Pistol", "Smart Pistol"],
    "PistolAuto": ["Glock 18", "Machine Pistol", "APS"],
    "PistolHeavy": ["Deagle", "Mateba 2006M", "S&W 29", "Magnum Revolver", "Snub Revolver", "Heavy Pistol"],
    "Suppressed": ["Silenced Pistol", "MP5-SD"],
    "SMG": ["MP9", "MP5", "Kriss Vector", "MAC-10", "Sig MPX", "FN P-90"],
    "Rifle": ["AK47", "AKM", "AUG A-3", "Scar L", "AR-18", "M16A1", "AR Carbine", "Tactical Carbine", "Classic Rifle",
              "AMB-17"],
    "Battle": ["HCAR", "HK G3", "M14 EBR", "Battle Rifle", "DMR"],
    "LMG": ["M249"],
    "Shotgun": ["Mossberg 590", "Benelli M4", "Itacha Mag-10", "Spas 12", "SPAS-13", "MP-153", "Remington 870",
                "Sawed-Off 870", "Pump Action", "Trench Shotgun", "Double Barrel"],
}
# mechanics per class family: (earshot request words or --sound id, axes)
MECH = {
    "Pistol": {"Equip": ("swipe/cloth", {"size": -0.3}), "MagOut": ("lock/latch", {"size": -0.4, "bright": 0.2}),
               "MagIn": ("toggle/latch", {"size": -0.3, "hard": 0.5}), "Charge": ("gun/reload", {"size": -0.4}),
               "Dry": ("click/snap", {"size": -0.4})},
    "Rifle": {"Equip": ("whoosh/cloth", {"size": 0.1}), "MagOut": ("lock/latch", {"size": 0.2}),
              "MagIn": ("toggle/latch", {"size": 0.3, "hard": 0.6}), "Charge": ("gun/reload", {"size": 0.1}),
              "Dry": ("click/snap", {"size": 0.0})},
    "Shotgun": {"Equip": ("whoosh/cloth", {"size": 0.3}), "MagOut": ("shaker/tick", {"size": 0.2}),
                "MagIn": ("toggle/latch", {"size": 0.5, "hard": 0.5}), "Charge": ("gun/reload", {"size": 0.6, "hard": 0.6}),
                "Dry": ("click/snap", {"size": 0.3})},
}
FAMILY = {"PistolLight": "Pistol", "PistolAuto": "Pistol", "PistolHeavy": "Pistol", "Suppressed": "Pistol", "SMG": "Rifle",
          "Rifle": "Rifle", "Battle": "Rifle", "LMG": "Rifle", "Shotgun": "Shotgun"}
# melee: swing design; the hit = earshot's punch/body (it lands on a person) with the weapon's own material on top
# (design, gain, axes). Scored 2026-12-09: punch/body alone "a punch hitting a body" z +4.1; the plain material
# designs ("knife/chop" for an axe z +0.2) did not read as a weapon hitting anyone.
MELEE = {
    "Crowbar": ("swish/stick", ("shield/block", 0.4, {"size": 0.1})),
    "Knife": ("swish/blade", ("knife/slice", 0.5, {})),
    "Baton": ("swish/cane", ("hit/wood", 0.35, {"size": -0.2, "hard": 0.4})),
    "Baseball Bat": ("swing/heavy", ("hit/wood", 0.6, {"size": 0.3})),
    "Fire Axe": ("swing/heavy", ("knife/chop", 0.6, {"size": 0.6})),
    "Machete": ("swing/blade", ("knife/chop", 0.5, {"size": 0.2, "bright": 0.3})),
    "Fists": ("swish/soft", None),
}


def slug(name):
    return "".join(c for c in name.title() if c.isalnum())


def jitter(name, k):
    h = int(hashlib.sha1(f"{name}:{k}".encode()).hexdigest()[:8], 16) / 0xFFFFFFFF
    return (h * 2 - 1) * 0.15


def earshot(design, path, n=1, seed=0, **axes):
    args = ["earshot", "make", "--sound", design, "-o", path, "--n", str(n), "--seed", str(seed), "--mono"]
    for k, v in axes.items():
        args += [f"--{k}", f"{max(-1, min(1, v)):.2f}"]
    r = subprocess.run(args, capture_output=True, text=True)
    if r.returncode != 0:
        raise SystemExit(f"earshot {design}: {r.stderr[-400:]}")
    base, ext = os.path.splitext(path)
    return [path] if n == 1 else [f"{base}_{i}{ext}" for i in range(1, n + 1)]


def load(path):
    x, sr = sf.read(path, always_2d=True)
    x = x.mean(axis=1)
    assert sr == SR, (path, sr)
    return x


def crack(gain, hp, ms):
    n = int(SR * ms / 1000 * 4)
    x = rng.standard_normal(n) * np.exp(-np.arange(n) / (SR * ms / 1000))
    b, a = signal.butter(2, hp, btype="high", fs=SR)
    return gain * signal.lfilter(b, a, x)


def thump(gain):
    t = np.arange(int(SR * 0.12)) / SR
    return gain * np.sin(2 * np.pi * (70 * t - 80 * t * t)) * np.exp(-t / 0.035)


def level(x, rms_db, peak_db=-1.0):
    a = np.abs(x)
    keep = np.nonzero(a > a.max() * 10 ** (-50 / 20))[0]
    x = x[: keep[-1] + int(SR * 0.02)] if len(keep) else x
    n = int(SR * 0.004)
    x[-n:] *= np.linspace(1, 0, n)
    loud = x[np.abs(x) > np.abs(x).max() * 0.1]
    g = min(10 ** (rms_db / 20) / np.sqrt(np.mean(loud ** 2)), 10 ** (peak_db / 20) / np.abs(x).max())
    return x * g


def write(name, x):
    os.makedirs(OUT, exist_ok=True)
    sf.write(os.path.join(OUT, name + ".wav"), x, SR, subtype="PCM_16")


def shot(seed=0, crack_ms=1.5, body_ms=40, body_lo=400, body_hi=4000, drive=3.0, thump_hz=90, thump_g=0.5,
         click_g=0.15, slap_ms=(110, 190), slap_g=0.35, tail_s=0.9, tail_g=0.25, tail_lp=2500, muffle=0):
    """One gunshot (see the top)."""
    r = np.random.default_rng(seed)
    n = int(SR * (0.25 + max(slap_ms) / 1000 + tail_s))
    out = np.zeros(n)
    cn = int(SR * crack_ms / 1000 * 6)
    out[:cn] += 1.6 * r.standard_normal(cn) * np.exp(-np.arange(cn) / (SR * crack_ms / 1000))
    m = int(SR * body_ms / 1000 * 6)
    b = r.standard_normal(m) * np.exp(-np.arange(m) / (SR * body_ms / 1000))
    b = signal.lfilter(*signal.butter(2, [body_lo, body_hi], btype="band", fs=SR), b)
    out[:m] += 1.2 * b
    k = np.arange(int(SR * 0.15)) / SR
    out[: len(k)] += thump_g * np.sin(2 * np.pi * (thump_hz * k - thump_hz * 0.8 * k * k)) * np.exp(-k / 0.04)
    out = np.tanh(drive * out) / np.tanh(drive)
    if click_g:
        i0, cl = int(SR * 0.018), r.standard_normal(int(SR * 0.006)) * np.exp(-np.arange(int(SR * 0.006)) / (SR * 0.0012))
        cl = signal.lfilter(*signal.butter(2, 3000, btype="high", fs=SR), cl)
        out[i0 : i0 + len(cl)] += click_g * cl
    dry = out.copy()
    lp = signal.butter(2, tail_lp, btype="low", fs=SR)
    for j, d in enumerate(slap_ms):
        i = int(SR * d / 1000)
        out[i:] += signal.lfilter(*lp, dry)[: n - i] * slap_g * (0.7 ** j)
    ir_n = int(SR * tail_s)
    ir = signal.lfilter(*lp, r.standard_normal(ir_n) * np.exp(-np.arange(ir_n) / (SR * tail_s / 5)))
    tail = signal.fftconvolve(dry, ir / np.sqrt(np.sum(ir ** 2)))[:n]
    out += tail_g * tail / (np.abs(tail).max() + 1e-9) * np.abs(dry).max()
    if muffle:
        out = signal.lfilter(*signal.butter(3, muffle, btype="low", fs=SR), out)
        # the slide's clack stays bright through a suppressor (it is outside it)
        i0, cl = int(SR * 0.012), r.standard_normal(int(SR * 0.01)) * np.exp(-np.arange(int(SR * 0.01)) / (SR * 0.002))
        cl = signal.lfilter(*signal.butter(2, [1500, 7000], btype="band", fs=SR), cl)
        out[i0 : i0 + len(cl)] += click_g * cl * np.abs(out).max() * 3
    return out / np.abs(out).max()


def gun(cls, name, tmp):
    recipe = dict(CLASSES[cls])
    for key in ("body_ms", "thump_hz", "body_hi"):  # this gun's own voice within its class
        recipe[key] = recipe[key] * (1 + 0.8 * jitter(name, key))
    base = int(hashlib.sha1(name.encode()).hexdigest()[:6], 16) % 100000
    for i in range(1, 4):
        out = shot(seed=base + i, **recipe)
        write(f"{slug(name)}_Shot{i}", level(out, -16 if recipe.get("muffle") else -12))


def mechanics(family, tmp):
    for part, (design, axes) in MECH[family].items():
        path = earshot(design, os.path.join(tmp, f"{family}{part}.wav"), seed=3, **axes)[0]
        write(f"{family}_{part}", level(load(path), -20, -3))


def melee(name, tmp):
    swing, material = MELEE[name]
    for i, path in enumerate(earshot(swing, os.path.join(tmp, slug(name) + "Swing.wav"), n=3, seed=5), 1):
        write(f"{slug(name)}_Swing{i}", level(load(path), -18, -2))
    bodies = earshot("punch/body", os.path.join(tmp, slug(name) + "Body.wav"), n=2, seed=9,
                     size=0.2 if name in ("Baseball Bat", "Fire Axe", "Crowbar") else 0.0)
    mats = (earshot(material[0], os.path.join(tmp, slug(name) + "Mat.wav"), n=2, seed=13, **material[2])
            if material else [None, None])
    for i, (bp, mp) in enumerate(zip(bodies, mats), 1):
        x = load(bp)
        x = x / np.abs(x).max()
        if mp:
            m = load(mp)
            m = m / np.abs(m).max() * material[1]
            n = max(len(x), len(m))
            x = np.pad(x, (0, n - len(x))) + np.pad(m, (0, n - len(m)))
        write(f"{slug(name)}_Hit{i}", level(x, -14))


def rpg(tmp):
    write("RPG_Shot1", level(load(earshot("rocket/launch", os.path.join(tmp, "rpg.wav"), seed=1, size=0.4)[0]), -12))
    write("RPG_Impact", level(load(earshot("explosion/big", os.path.join(tmp, "rpgboom.wav"), seed=1)[0]), -10))
    write("RPG_Equip", level(load(earshot("whoosh/cloth", os.path.join(tmp, "rpgeq.wav"), seed=2, size=0.6)[0]), -20, -3))
    write("RPG_Load", level(load(earshot("toggle/latch", os.path.join(tmp, "rpgload.wav"), seed=2, size=0.8)[0]), -18, -3))


def main(only):
    with tempfile.TemporaryDirectory() as tmp:
        for cls, names in GUNS.items():
            for name in names:
                if not only or name in only:
                    gun(cls, name, tmp)
                    print("gun", name, flush=True)
        if not only:
            for family in MECH:
                mechanics(family, tmp)
                print("mechanics", family, flush=True)
            rpg(tmp)
            print("rpg", flush=True)
        for name in MELEE:
            if not only or name in only:
                melee(name, tmp)
                print("melee", name, flush=True)
    manifest = {"classes": {n: cls for cls, ns in GUNS.items() for n in ns}, "family": FAMILY, "melee": list(MELEE)}
    json.dump(manifest, open(os.path.join(OUT, "manifest.json"), "w"), indent=1)


if __name__ == "__main__":
    main(sys.argv[1:])
