# The deep punch layers (2026-12-21 night; developer: "The sound design just doesn't feel impactful enough ... I need
# something more bassy and deep with thud sounds for gun system and hurting player"; picker "Deep punch": a sub-bass
# thud under every shot and every hit on a body, the crack kept). Combat.CombatAudio plays one of these UNDER the shot or
# the hit, so no gun is remastered and the crack stays as it is:
#   SFX/World/ShotThud       under pistols, SMGs and rifles: a falling sine 95 to 40 Hz and a low knock
#   SFX/World/ShotThudHeavy  under shotguns and launchers: 80 to 32 Hz, longer
#   SFX/World/BodyThud       under a round into any body: earshot's punch on a body + a 110 to 48 Hz thump
#   SFX/World/HurtThud       your own hit taken: earshot's dull thud + a 70 to 30 Hz thump, muffled (felt, not heard)
# The sine's harmonics from the saturation carry the thud on phone speakers, which play little under 100 Hz.
# usage: uv run --no-project --with numpy --with scipy --with soundfile python thuds.py [--measure]
import os, subprocess, sys, tempfile
import numpy as np
import soundfile as sf
from scipy import signal

SR = 48000
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "SFX", "World")


def sub(f0, f1, ms, dur):
    """A falling sine f0 to f1 Hz, decaying in `ms`, with a 2 ms fade in."""
    t = np.arange(int(SR * dur)) / SR
    f = f1 + (f0 - f1) * np.exp(-t / (ms / 1000 / 2))
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (ms / 1000))
    y[: int(SR * 0.002)] *= np.linspace(0, 1, int(SR * 0.002))
    return y


def knock(cut, ms, dur, seed):
    """Low-passed noise with a fast decay: the knock that gives the thud its start."""
    n = np.random.default_rng(seed).standard_normal(int(SR * dur))
    b, a = signal.butter(2, cut / (SR / 2))
    t = np.arange(len(n)) / SR
    y = signal.lfilter(b, a, n) * np.exp(-t / (ms / 1000))
    return y / (np.abs(y).max() + 1e-9)


def lowpass(y, cut):
    b, a = signal.butter(2, cut / (SR / 2))
    return signal.lfilter(b, a, y)


def earshot(design, seed, dur):
    path = os.path.join(tempfile.mkdtemp(), "e.wav")
    r = subprocess.run(["earshot", "make", "--sound", design, "-o", path, "--seed", str(seed)], capture_output=True, text=True)
    if r.returncode:
        raise SystemExit(f"earshot {design}: {r.stderr[-400:]}")
    y, sr = sf.read(path, always_2d=True)
    y = y.mean(axis=1)
    if sr != SR:
        y = signal.resample_poly(y, SR, sr)
    a = np.abs(y)
    y = y[max(0, int(np.argmax(a > a.max() * 0.2)) - int(SR * 0.002)):]  # (from its hit)
    y = y[: int(SR * dur)]
    if len(y) < int(SR * dur):
        y = np.pad(y, (0, int(SR * dur) - len(y)))
    return y / (np.abs(y).max() + 1e-9)


def finish(y, drive=1.8, fade_ms=40):
    y = np.tanh(drive * y / (np.abs(y).max() + 1e-9)) / np.tanh(drive)  # saturation: harmonics a phone can play
    f = int(SR * fade_ms / 1000)
    y[-f:] *= np.linspace(1, 0, f)
    return y / np.abs(y).max() * 10 ** (-1 / 20)  # peak -1 dBFS


def make():
    os.makedirs(OUT, exist_ok=True)
    s = {
        # (drive 3, a brighter knock and a sine an octave up: a share of the energy at 120 to 500 Hz, where a phone plays it)
        "ShotThud": finish(sub(95, 40, 75, 0.4) + 0.5 * sub(230, 130, 35, 0.4) + 0.6 * knock(700, 14, 0.4, 1), drive=3),
        "ShotThudHeavy": finish(sub(80, 32, 130, 0.6) + 0.5 * sub(200, 110, 60, 0.6) + 0.6 * knock(550, 28, 0.6, 2), drive=3.2),
        "BodyThud": finish(0.9 * lowpass(earshot("hurt/thud", 3, 0.32), 2500) + sub(110, 48, 60, 0.32), drive=2.4),
        "HurtThud": finish(lowpass(0.9 * earshot("hurt/thud", 7, 0.5) + sub(70, 30, 120, 0.5), 1400), drive=3, fade_ms=60),
    }
    for name, y in s.items():
        sf.write(os.path.join(OUT, name + ".wav"), y, SR, subtype="PCM_16")
        print("wrote", name, f"{len(y) / SR:.2f} s")


def bands(y):
    """Shares of energy: sub (30-120 Hz), low-mid (120-500), crack (over 3 kHz)."""
    f, p = signal.welch(y, SR, nperseg=4096)
    tot = p.sum() + 1e-12
    return {k: p[(f >= lo) & (f < hi)].sum() / tot for k, (lo, hi) in
            {"sub": (30, 120), "lowmid": (120, 500), "punch": (100, 250), "crack": (3000, 20000)}.items()}


def measure():
    """Before and after for a light and a heavy gun: the shot alone, then with its thud at the game's level."""
    rows = []
    for shot, thud, gain in (("Glock17_Shot1", "ShotThud", 0.55), ("Ak47_Shot1", "ShotThud", 0.55),
                             ("Remington870_Shot1", "ShotThudHeavy", 0.6)):
        p = os.path.join(HERE, "SFX", "Weapons", shot + ".wav")
        if not os.path.exists(p):
            continue
        x, sr = sf.read(p, always_2d=True)
        x = x.mean(axis=1)
        t, _ = sf.read(os.path.join(OUT, thud + ".wav"))
        n = max(len(x), len(t))
        mix = np.pad(x, (0, n - len(x))) + gain * np.pad(t, (0, n - len(t)))
        b, a = bands(x), bands(mix)
        rows.append(f"{shot:22} sub {b['sub']:.3f} -> {a['sub']:.3f}   crack {b['crack']:.3f} -> {a['crack']:.3f}   "
                    f"crack energy kept {a['crack'] * (mix ** 2).sum() / (b['crack'] * (x ** 2).sum()):.2f}   "
                    f"100-250 Hz punch x{a['punch'] * (mix ** 2).sum() / (b['punch'] * (x ** 2).sum()):.1f}")
    for name in ("ShotThud", "ShotThudHeavy", "BodyThud", "HurtThud", "BodyHit"):
        y, _ = sf.read(os.path.join(OUT, name + ".wav"))
        y = y.mean(axis=1) if y.ndim > 1 else y
        b = bands(y)
        rows.append(f"{name:22} sub {b['sub']:.3f}  lowmid {b['lowmid']:.3f}  crack {b['crack']:.3f}")
    print("\n".join(rows))


if __name__ == "__main__":
    if "--measure" in sys.argv:
        measure()
    else:
        make()
