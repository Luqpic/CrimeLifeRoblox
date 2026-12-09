# The world's sounds, new (2026-12-09 evening, the sound overhaul; developer: "revamp the whole sound design in teh game.
# Change every single existing sound too. Use this repo too to enhance the sfx experience" (earshot, MIT, CC0-learned);
# pickers "Foley clicks, keep stingers", "City ambience").
#   SFX/World/<Name>.wav    one-shots and loops: doors, latches, alarms, cars, sirens, explosions, cloth, people
#   SFX/UIFoley/<Name>.wav  the menu sounds as foley (earshot's ui set: a key for a tap, a drawer for open and close)
#   SFX/Ambience/<Name>.wav quiet beds by area, seamless loops
# earshot where it has the thing; synthesized here where it does not (an alarm bell, a bank alarm, a police siren, a
# radio squelch, a car engine, a lift hum, slot machines). Each checked with `earshot rank` against its description.
# usage: uv run --no-project --with numpy --with scipy --with soundfile python world.py [Name ...]
import os, subprocess, sys, tempfile
import numpy as np
import soundfile as sf
from scipy import signal

HERE = os.path.dirname(os.path.abspath(__file__))
SR = 48000
rng = np.random.default_rng(23)


def earshot(design, path, seed=0, dur=None, mono=True, **axes):
    args = ["earshot", "make", "--sound", design, "-o", path, "--seed", str(seed)]
    if mono:
        args.append("--mono")
    if dur:
        args += ["--dur", str(dur)]
    for k, v in axes.items():
        args += [f"--{k}", f"{max(-1, min(1, v)):.2f}"]
    r = subprocess.run(args, capture_output=True, text=True)
    if r.returncode != 0:
        raise SystemExit(f"earshot {design}: {r.stderr[-400:]}")
    x, sr = sf.read(path, always_2d=True)
    assert sr == SR
    return x.mean(axis=1) if mono else x


def level(x, rms_db, peak_db=-1.0, trim=True):
    if trim:
        a = np.abs(x) if x.ndim == 1 else np.abs(x).max(axis=1)
        keep = np.nonzero(a > a.max() * 10 ** (-50 / 20))[0]
        x = x[: keep[-1] + int(SR * 0.02)] if len(keep) else x
        n = int(SR * 0.004)
        x[-n:] = (x[-n:].T * np.linspace(1, 0, n)).T
    loud = x[np.abs(x) > np.abs(x).max() * 0.1]
    g = min(10 ** (rms_db / 20) / np.sqrt(np.mean(loud ** 2)), 10 ** (peak_db / 20) / np.abs(x).max())
    return x * g


def mix(*parts):
    """(signal, offset seconds, gain) parts summed."""
    n = max(int(SR * o) + len(s) for s, o, g in parts)
    out = np.zeros(n)
    for s, o, g in parts:
        i = int(SR * o)
        out[i : i + len(s)] += g * s / (np.abs(s).max() + 1e-9)
    return out


def loopable(x, fade=0.25):
    """A seamless loop: the last `fade` s crossfaded into the start."""
    n = int(SR * fade)
    head, tail = x[:n], x[-n:]
    w = np.linspace(0, 1, n)
    y = x[n:].copy()
    y[-n:] = tail * (1 - w) + head * w
    return y


# ---------------------------------------------------------------- synthesized
def alarm_bell(seconds=2.0):
    """A ringing alarm bell (the vault's): a struck steel bell, its hammer at 20 Hz."""
    t = np.arange(int(SR * seconds)) / SR
    partials = [(1180, 1.0), (2830, 0.55), (4610, 0.35), (6990, 0.2)]
    strike = np.zeros_like(t)
    for k in range(int(seconds * 20)):
        i = int(SR * k / 20)
        strike[i] = 1.0
    out = np.zeros_like(t)
    for f, g in partials:
        ring = np.sin(2 * np.pi * f * t[: int(SR * 0.3)]) * np.exp(-t[: int(SR * 0.3)] / 0.08)
        out += g * signal.fftconvolve(strike, ring)[: len(t)]
    out += 0.3 * signal.lfilter(*signal.butter(2, 3000, btype="high", fs=SR), strike * rng.standard_normal(len(t)))
    return out


def bank_alarm(seconds=3.0):
    """A building alarm: a rising electronic whoop, 0.75 s up, repeated."""
    period = 0.75
    t = np.arange(int(SR * seconds)) / SR
    phase_t = (t % period) / period
    f = 450 + 1100 * phase_t ** 0.8
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.tanh(3 * np.sin(ph)) * (0.25 + 0.75 * np.minimum(1, phase_t * 8))
    return signal.lfilter(*signal.butter(2, 3500, btype="low", fs=SR), x)


def siren_wail(seconds=8.0):
    """A police siren's wail: up and down over 4 s, two loops."""
    t = np.arange(int(SR * seconds)) / SR
    f = 950 + 450 * np.sin(2 * np.pi * t / 4 - np.pi / 2)
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) + 0.35 * np.sin(2 * ph) + 0.15 * np.sin(3 * ph)
    return signal.lfilter(*signal.butter(2, [400, 4000], btype="band", fs=SR), np.tanh(1.6 * x))


def siren_yelp(seconds=1.6):
    """A short police yelp burst (backup arriving): 0.35 s sweeps (scored "a police siren" z +5.2, 2026-12-09)."""
    t = np.arange(int(SR * seconds)) / SR
    period = 0.35
    f = 800 + 700 * np.sin(np.pi * (t % period) / period)
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.tanh(1.6 * (np.sin(ph) + 0.35 * np.sin(2 * ph)))
    x *= np.minimum(1, t / 0.03) * np.minimum(1, (seconds - t) / 0.15)
    return signal.lfilter(*signal.butter(2, [400, 4500], btype="band", fs=SR), x)


def squelch():
    """A radio: the roger beep, then a burst of band-passed static (scored "a walkie talkie radio" z +2.9)."""
    m, n = int(SR * 0.09), int(SR * 0.45)
    beep = 0.6 * np.sin(2 * np.pi * 1800 * np.arange(m) / SR)
    st = signal.lfilter(*signal.butter(4, [700, 3200], btype="band", fs=SR), rng.standard_normal(n))
    return np.concatenate([beep, st * np.exp(-np.arange(n) / (SR * 0.2))])


def engine_loop(seconds=2.0, rpm=900):
    """A car engine at idle, seamless: firing pulses at rpm/30 Hz (4 cylinders), a rough low body."""
    f0 = rpm / 60 * 2
    t = np.arange(int(SR * seconds)) / SR
    f0 = round(f0 * seconds) / seconds  # whole cycles in the loop
    x = np.zeros_like(t)
    for h, g in [(1, 1.0), (2, 0.6), (3, 0.35), (4, 0.25), (6, 0.12)]:
        x += g * np.sin(2 * np.pi * f0 * h * t + rng.random() * 6)
    x *= 1 + 0.25 * np.sin(2 * np.pi * f0 / 2 * t)
    noise = signal.lfilter(*signal.butter(2, 900, btype="low", fs=SR), rng.standard_normal(len(t)))
    x += 0.35 * noise * (1 + 0.5 * np.sin(2 * np.pi * f0 * t))
    return np.tanh(1.5 * x)


def lift_hum(seconds=2.0):
    t = np.arange(int(SR * seconds)) / SR
    x = np.sin(2 * np.pi * 60 * t) + 0.5 * np.sin(2 * np.pi * 120 * t) + 0.2 * np.sin(2 * np.pi * 180 * t)
    x += 0.3 * signal.lfilter(*signal.butter(2, 400, btype="low", fs=SR), rng.standard_normal(len(t)))
    return x


def slot_chimes(seconds, count=10):
    """Slot machines across a casino floor: little bright arpeggios and spins at random."""
    n = int(SR * seconds)
    out = np.zeros(n)
    notes = [1046.5, 1318.5, 1568.0, 2093.0, 2637.0]
    for _ in range(count):
        i0 = rng.integers(0, n)
        for k in range(rng.integers(3, 7)):
            f = notes[rng.integers(len(notes))]
            m = int(SR * 0.18)
            tone = np.sin(2 * np.pi * f * np.arange(m) / SR) * np.exp(-np.arange(m) / (SR * 0.05))
            j = (i0 + int(SR * 0.07 * k)) % n
            idx = (np.arange(m) + j) % n
            out[idx] += 0.3 * tone
    return out


# ---------------------------------------------------------------- the list
def build(tmp):
    p = lambda name: os.path.join(tmp, name + ".wav")
    w = {}
    # props and doors
    w["ButtonPress"] = level(earshot("switch/small", p("btn"), size=0.2), -16)
    w["BarrierSlide"] = level(earshot("door/slide", p("bar"), size=0.4), -16)
    w["DoorOpen"] = level(earshot("door/open", p("do")), -16)
    w["DoorClose"] = level(earshot("door/close", p("dc")), -16)
    w["VaultDoorOpen"] = level(earshot("door/opening", p("vdo"), size=0.9, ring=0.4), -14)
    w["VaultLock"] = level(earshot("lock/latch", p("vl"), size=0.9, hard=0.5), -14)
    w["LiftDing"] = level(earshot("elevator/ding", p("ld")), -16)
    w["Buzzer"] = level(earshot("buzzer/deny", p("bz")), -16)
    w["LockedDoorOpen"] = level(earshot("door/creak", p("ldo")), -16)
    w["SupplyPickup"] = level(mix((earshot("swipe/cloth", p("sp1"), size=0.3), 0, 0.8), (earshot("zipper/pull", p("sp2")), 0.05, 0.6)), -16)
    w["SupplyDrop"] = level(earshot("title/bag", p("sd")), -14)
    w["RobKaching"] = level(earshot("cash_register/open", p("rk"), seed=7), -14)  # (rings at 0.19 s; "a cash register" z +2.7)
    w["Explosion"] = level(earshot("explosion/near", p("ex"), size=0.4), -10)
    w["ExplosionFar"] = level(earshot("explosion/far", p("exf")), -14)
    w["GlassBreak"] = level(earshot("break/glass", p("gb")), -14)
    w["Whoosh"] = level(earshot("whoosh/fast", p("wh")), -16)
    w["Crouch"] = level(earshot("swipe/cloth", p("cr"), size=-0.2), -22, -4)
    w["GetUp"] = level(earshot("cloth/rustle", p("gu")), -22, -4)
    w["Shutter"] = level(earshot("camera/shutter", p("sh")), -18)
    # the player's own body (RbxCharacterSounds)
    w["Jump"] = level(earshot("jump/soft", p("jp")), -20, -4)
    w["Land"] = level(earshot("land/soft", p("la")), -20, -4)
    w["LandHard"] = level(earshot("land/heavy", p("lah")), -16)
    w["Fall"] = level(earshot("fall/air", p("fa")), -20, -4)
    w["Splash"] = level(earshot("splash/small", p("spl")), -16)
    w["BodyHit"] = level(earshot("punch/body", p("bh")), -14)
    w["BodyFall"] = level(earshot("land/heavy", p("bf"), size=0.3), -16)
    # cars
    w["Skid"] = level(earshot("tyres/screech", p("sk")), -16)
    w["Horn"] = level(earshot("car_horn/honk", p("hn")), -14)
    w["CarCrash"] = level(mix((earshot("impact/car", p("cc1"), size=0.6), 0, 1.0), (earshot("break/glass", p("cc2"), size=0.3), 0.02, 0.45)), -10)
    w["WoodSnap"] = level(earshot("break/crate", p("ws")), -14)
    w["Brush"] = level(earshot("cloth/rustle", p("br"), size=0.6), -16)
    w["MetalClang"] = level(earshot("hit/metal", p("mc"), size=0.5), -14)
    w["EngineLoop"] = level(loopable(engine_loop(2.25)), -18, trim=False)
    # sirens and radios (synthesized)
    w["SirenLoop"] = level(loopable(siren_wail(8.25)), -16, trim=False)
    w["SirenShort"] = level(siren_yelp(), -16)
    w["Squelch"] = level(squelch(), -18)
    w["AlarmBell"] = level(loopable(alarm_bell(2.25)), -16, trim=False)
    w["AlarmLoop"] = level(loopable(bank_alarm(3.25)), -16, trim=False)
    w["LiftHum"] = level(loopable(lift_hum(2.25)), -26, trim=False)
    # people and bodies (crew abilities: the Joker's laugh, the medic's heartbeat)
    w["Laugh"] = level(earshot("laugh/person", p("lg"), size=0.2), -16)
    w["Heartbeat"] = level(earshot("heart/beat", p("hb")), -14)
    # the finishers' cues (ReplicatedStorage.Combat.FinisherMoves; were Pro Sound Effects library sounds)
    for i in (1, 2, 3):
        w[f"FinPunch{i}"] = level(earshot("punch/body", p(f"fp{i}"), seed=i, size=0.1 * i, hard=0.3), -12)
    w["FinSlap"] = level(earshot("hit/slap", p("fs")), -12)
    w["FinBoom1"] = level(earshot("boom/wide", p("fb1")), -12)  # ("a deep cinematic impact boom" z +2.9)
    w["FinBoom2"] = level(earshot("thump/door", p("fb2"), size=0.5), -12)
    w["FinZoom"] = level(earshot("whoosh/sweep", p("fz")), -16)
    w["FinSwish"] = level(earshot("swish/blade", p("fsw")), -16)
    w["FinFlick"] = level(earshot("swish/flick", p("ffl")), -16)
    w["FinClub1"] = level(earshot("hit/wood", p("fc1"), seed=1, hard=0.5), -12)
    w["FinClub2"] = level(earshot("hit/wood", p("fc2"), seed=2, hard=0.5, size=0.2), -12)
    return w


UI_FOLEY = {  # house name: earshot ui design (picker "Foley clicks, keep stingers")
    "Hover": "hover/fingertip", "Click": "keyboard/mechanical", "Back": "back/turn", "Tab": "next/page",
    "Open": "open/drawer", "Close": "close/drawer", "Confirm": "success/shutter", "Toggle": "toggle/key_down",
    "Notify": "notify/knock", "Alert": "warning/knock", "Denied": "error/knock", "Type": "type/mechanical",
    "Equip": "toggle/latch", "Pickup": "receive/cork", "Drop": "send/swoosh",
}
AMBIENCE = {  # name: (earshot bed, extra)
    "City": ("city/street", None), "CityFar": ("city/distant", None), "Park": ("forest/morning", None),
    "Bank": ("room_tone/quiet", None), "Casino": ("cafe/busy", "slots"), "Underpass": ("city/distant", "under"),
}


def main(only):
    with tempfile.TemporaryDirectory() as tmp:
        if not only or "World" in only:
            out = os.path.join(HERE, "SFX", "World")
            os.makedirs(out, exist_ok=True)
            for name, x in build(tmp).items():
                sf.write(os.path.join(out, name + ".wav"), x, SR, subtype="PCM_16")
                print("world", name, f"{len(x) / SR:.2f} s", flush=True)
        if not only or "UIFoley" in only:
            out = os.path.join(HERE, "SFX", "UIFoley")
            os.makedirs(out, exist_ok=True)
            for name, design in UI_FOLEY.items():
                x = earshot(design, os.path.join(tmp, "ui" + name + ".wav"), seed=1)
                sf.write(os.path.join(out, name + ".wav"), level(x, -18, -3), SR, subtype="PCM_16")
                print("ui", name, flush=True)
        if not only or "Ambience" in only:
            out = os.path.join(HERE, "SFX", "Ambience")
            os.makedirs(out, exist_ok=True)
            for name, (bed, extra) in AMBIENCE.items():
                x = earshot(bed, os.path.join(tmp, "amb" + name + ".wav"), seed=2, dur=40, mono=False)
                if extra == "slots":
                    s = slot_chimes(len(x) / SR, 14)
                    x = x + 0.12 * np.stack([s, np.roll(s, 400)], axis=1) * np.abs(x).max() / (np.abs(s).max() + 1e-9)
                elif extra == "under":  # (filtered twice round, the second kept: no seam at the loop point)
                    y = signal.lfilter(*signal.butter(2, 700, btype="low", fs=SR), np.concatenate([x, x]), axis=0)
                    x = y[len(x):] * 1.5
                sf.write(os.path.join(out, name + ".wav"), level(x, -28, -10, trim=False), SR, subtype="PCM_16")
                print("ambience", name, f"{len(x) / SR:.1f} s", flush=True)


if __name__ == "__main__":
    main(sys.argv[1:])
