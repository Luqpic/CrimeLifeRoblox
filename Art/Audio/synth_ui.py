# CrimeLife's UI and stinger sounds, synthesized (2026-12-09 evening, developer: "design a SFX for each sound in teh game
# stretching from GUI buttons, to fights to objects to crew to NPCs"; pickers "Mix": GUI, rewards, stingers and alerts made
# here in code, realistic sounds from the licensed library; style "Real world, punchy UI": menus, rewards and pickups
# snappy and bright like a mobile game).
# One house palette: a bright pluck (sine + a little FM shimmer) on a pentatonic in C, short noise transients for clicks,
# a sub thump under the punchy ones, a short room tail. Mono, 44.1 kHz, 16-bit WAV, peaks at -1 dBFS.
# usage: uv run --no-project --with numpy --with scipy python synth_ui.py [Name ...]   -> UI/<Name>.wav
import os, sys
import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
RMS_DB = -14.0
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "UI")
rng = np.random.default_rng(7)


def t_(dur):
    return np.arange(int(SR * dur)) / SR


def env(dur, attack=0.002, decay=0.1, sustain=0.0, release=None, curve=1.0):
    """Attack, then an exponential fall with time constant `decay` (to `sustain`)."""
    t = t_(dur)
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    d = sustain + (1 - sustain) * np.exp(-np.maximum(t - attack, 0) / max(decay, 1e-4))
    e = a * d ** curve
    if release:
        n = int(SR * release)
        e[-n:] *= np.linspace(1, 0, n)
    return e


def tone(freq, dur, wave="sine", glide=None, fm=0.0, fm_ratio=2.0):
    """A tone at `freq` (to `glide` over the duration), with optional FM shimmer."""
    t = t_(dur)
    f = np.full_like(t, freq) if glide is None else freq * (glide / freq) ** (t / dur)
    phase = 2 * np.pi * np.cumsum(f) / SR
    if fm:
        phase = phase + fm * np.sin(2 * np.pi * np.cumsum(f * fm_ratio) / SR)
    if wave == "sine":
        return np.sin(phase)
    if wave == "tri":
        return 2 / np.pi * np.arcsin(np.sin(phase))
    if wave == "square":
        return np.tanh(4 * np.sin(phase))
    if wave == "saw":
        return 2 * ((phase / (2 * np.pi)) % 1) - 1
    raise ValueError(wave)


def noise(dur, lo=None, hi=None, order=2):
    x = rng.standard_normal(int(SR * dur))
    if lo and hi:
        b, a = signal.butter(order, [lo, hi], btype="band", fs=SR)
    elif lo:
        b, a = signal.butter(order, lo, btype="high", fs=SR)
    elif hi:
        b, a = signal.butter(order, hi, btype="low", fs=SR)
    else:
        return x
    return signal.lfilter(b, a, x)


def pluck(freq, dur=0.25, decay=0.08, fm=0.6, wave="sine"):
    """The house pluck: a bright tone with a fast FM shimmer that settles."""
    t = t_(dur)
    sh = fm * np.exp(-t / 0.03)
    f = np.full_like(t, freq)
    phase = 2 * np.pi * np.cumsum(f) / SR + sh * np.sin(2 * np.pi * np.cumsum(f * 2) / SR)
    x = np.sin(phase) if wave == "sine" else tone(freq, dur, wave)
    x = x + 0.25 * np.sin(2 * phase)  # a little octave for brightness
    return x * env(dur, 0.002, decay)


def thump(dur=0.08, freq=110, amp=0.6):
    return amp * tone(freq, dur, glide=freq * 0.5) * env(dur, 0.001, dur / 4)


def click(dur=0.03, lo=2500, hi=9000, amp=0.5):
    return amp * noise(dur, lo, hi) * env(dur, 0.0005, dur / 6)


def at(total, parts):
    """Mix (offset seconds, signal) parts into one buffer of `total` seconds."""
    out = np.zeros(int(SR * total))
    for offset, x in parts:
        i = int(SR * offset)
        n = min(len(x), len(out) - i)
        if n > 0:
            out[i:i + n] += x[:n]
    return out


def room(x, size=0.25, wet=0.18):
    """A short room tail: the dry signal convolved with decaying, darkened noise."""
    n = int(SR * size)
    ir = rng.standard_normal(n) * np.exp(-np.arange(n) / (SR * size / 5))
    b, a = signal.butter(1, 5000, btype="low", fs=SR)
    ir = signal.lfilter(b, a, ir)
    ir /= np.sqrt(np.sum(ir ** 2))
    out = np.concatenate([x, np.zeros(n)])
    tail = np.zeros_like(out)
    conv = signal.fftconvolve(x, ir)[: len(out)]
    tail[: len(conv)] = conv
    return (1 - wet) * out + wet * tail


def finish(x, peak_db=-1.0, fade=0.006):
    x = x - np.mean(x)
    n = int(SR * fade)
    x[-n:] *= np.linspace(1, 0, n)
    # trim the silent tail
    thresh = 10 ** (-60 / 20) * np.max(np.abs(x))
    last = np.nonzero(np.abs(x) > thresh)[0]
    x = x[: (last[-1] + int(SR * 0.01)) if len(last) else len(x)]
    # one loudness for the set: the RMS of the part above -40 dB at RMS_DB, never past the peak ceiling (a tone held for
    # its whole length otherwise sounds far louder than a click at the same peak)
    loud = x[np.abs(x) > np.max(np.abs(x)) * 0.01]
    rms = np.sqrt(np.mean(loud ** 2)) if len(loud) else 1.0
    gain = min(10 ** (RMS_DB / 20) / rms, 10 ** (peak_db / 20) / np.max(np.abs(x)))
    return x * gain


# C major pentatonic, two octaves up from C5
C5, D5, E5, G5, A5 = 523.25, 587.33, 659.25, 783.99, 880.0
C6, D6, E6, G6, A6, C7 = 1046.5, 1174.66, 1318.5, 1567.98, 1760.0, 2093.0
G4, C4, E4, A4 = 392.0, 261.63, 329.63, 440.0


def arp(notes, step, dur=0.3, decay=0.09, fm=0.5):
    return [(i * step, pluck(n, dur, decay, fm)) for i, n in enumerate(notes)]


def sparkle(dur=0.6, count=10, lo=C7, amp=0.12):
    parts = []
    for i in range(count):
        f = lo * (1 + rng.random())
        parts.append((rng.random() * dur * 0.7, amp * pluck(f, 0.12, 0.03, 0.2)))
    return parts


def swoosh(dur=0.2, f0=800, f1=5000, amp=0.5):
    """Noise through a band that sweeps from f0 to f1."""
    x = rng.standard_normal(int(SR * dur))
    out = np.zeros_like(x)
    steps = 24
    edges = np.linspace(0, len(x), steps + 1).astype(int)
    for k in range(steps):
        fc = f0 * (f1 / f0) ** (k / steps)
        b, a = signal.butter(2, [fc * 0.7, min(fc * 1.4, SR / 2 - 100)], btype="band", fs=SR)
        seg = signal.lfilter(b, a, x)[edges[k]:edges[k + 1]]
        out[edges[k]:edges[k + 1]] = seg
    return amp * out * np.sin(np.linspace(0, np.pi, len(out))) ** 1.5


SOUNDS = {}


def sound(fn):
    SOUNDS[fn.__name__] = fn
    return fn


# ---------------------------------------------------------------- menus
@sound
def Hover():  # the softest tick: pointer over a button
    return at(0.05, [(0, 0.5 * pluck(G6, 0.05, 0.012, 0.3)), (0, click(0.01, 4000, 12000, 0.15))])


@sound
def Click():  # a press: a crisp transient, a bright pop, a small thump
    return at(0.12, [(0, click(0.02, 2500, 10000, 0.6)), (0.002, pluck(C6, 0.1, 0.03, 0.8)), (0, thump(0.05, 160, 0.5))])


@sound
def Back():  # cancel, close a sub-menu: two notes down
    return room(at(0.18, [(0, pluck(E6, 0.1, 0.03)), (0.06, pluck(C6, 0.12, 0.04)), (0, click(0.015, 3000, 9000, 0.3))]), 0.15, 0.12)


@sound
def Tab():  # switching a tab: a quick upward flick
    return at(0.1, [(0, 0.8 * tone(D6, 0.07, glide=G6) * env(0.07, 0.002, 0.025)), (0, click(0.012, 3500, 11000, 0.3))])


@sound
def Open():  # a panel opens: an upward whoosh and a soft chime
    return room(at(0.35, [(0, swoosh(0.18, 600, 6000, 0.5)), (0.1, 0.7 * pluck(G5, 0.25, 0.08)), (0.13, 0.5 * pluck(D6, 0.22, 0.07))]), 0.25, 0.15)


@sound
def Close():  # a panel closes: a downward whoosh, a low tap
    return at(0.25, [(0, swoosh(0.16, 5000, 700, 0.45)), (0.1, 0.6 * pluck(G4, 0.12, 0.04)), (0.1, thump(0.05, 120, 0.3))])


@sound
def Confirm():  # yes / select: two notes up, bright
    return room(at(0.3, [(0, pluck(C6, 0.18, 0.06)), (0.07, pluck(G6, 0.22, 0.08)), (0, click(0.015, 3000, 10000, 0.3))]), 0.2, 0.15)


@sound
def Denied():  # no money, locked, refused: a short double buzz down
    b1 = 0.5 * tone(220, 0.09, "square", glide=196) * env(0.09, 0.003, 0.05)
    b2 = 0.5 * tone(175, 0.12, "square", glide=147) * env(0.12, 0.003, 0.06)
    lp = signal.butter(2, 2200, btype="low", fs=SR)
    return signal.lfilter(*lp, at(0.25, [(0, b1), (0.1, b2)]))


@sound
def Toggle():  # a switch flipped
    return at(0.08, [(0, click(0.01, 2000, 8000, 0.5)), (0.004, 0.6 * pluck(A6, 0.06, 0.015, 0.2))])


@sound
def Notify():  # a card slides in: a two-tone chime
    return room(at(0.45, [(0, 0.8 * pluck(E6, 0.3, 0.1, 0.4)), (0.09, 0.8 * pluck(A6, 0.35, 0.12, 0.4))]), 0.3, 0.2)


@sound
def Alert():  # something urgent (an alarm card, a warning): two sharp beeps
    beep = lambda: 0.6 * tone(1400, 0.08, "tri") * env(0.08, 0.002, 0.04, sustain=0.4, release=0.02)
    return at(0.3, [(0, beep()), (0.13, beep())])


@sound
def Type():  # a dialogue letter: a tiny soft tick
    return 0.6 * pluck(A5 * 2, 0.03, 0.008, 0.2)


# ---------------------------------------------------------------- money, rewards
@sound
def Buy():  # a purchase: a register-like double coin hit and a sparkle
    bell = lambda f: at(0.5, [(0, pluck(f, 0.5, 0.12, 1.6)), (0, 0.4 * pluck(f * 2.76, 0.4, 0.06, 0.8))])
    parts = [(0, click(0.02, 3000, 12000, 0.5)), (0, thump(0.06, 140, 0.4)), (0.02, 0.6 * bell(G6)), (0.11, 0.7 * bell(C7))]
    return room(at(0.7, parts + sparkle(0.5, 8)), 0.3, 0.18)


@sound
def Upgrade():  # an upgrade bought: a quick rising run that lands
    return room(at(0.6, arp([C6, E6, G6, C7], 0.045, 0.3, 0.08) + [(0, thump(0.06, 120, 0.4))] + sparkle(0.4, 6)), 0.3, 0.18)


@sound
def Equip():  # put on, pick a loadout: a crisp latch
    return at(0.16, [(0, click(0.012, 1500, 6000, 0.7)), (0.03, click(0.01, 2500, 9000, 0.5)), (0.03, 0.5 * pluck(D6, 0.1, 0.03))])


@sound
def CashGain():  # cash comes in (a pickup, a bank-in): coins tinkling up
    return room(at(0.45, arp([E6, G6, C7], 0.05, 0.25, 0.06, 1.2)), 0.25, 0.15)


@sound
def CashPickup():  # a cash bundle picked up off the street: one coin, bright and quick
    return at(0.22, [(0, 0.8 * pluck(A6, 0.2, 0.05, 1.4)), (0.04, 0.6 * pluck(E6 * 2, 0.15, 0.04, 1.0)), (0, click(0.01, 4000, 12000, 0.3))])


@sound
def Reward():  # a reward screen: a bright arpeggio with sparkle
    return room(at(0.9, arp([C6, E6, G6, C7], 0.07, 0.4, 0.12) + sparkle(0.7, 12)), 0.4, 0.2)


@sound
def LevelUp():  # a level up: a short fanfare, a held chord and shimmer
    run = arp([C5, E5, G5, C6, E6, G6], 0.05, 0.3, 0.08)
    chord = [(0.32, 0.5 * pluck(f, 0.9, 0.35, 0.4)) for f in (C6, E6, G6, C7)]
    return room(at(1.4, run + chord + [(0.32, thump(0.12, 90, 0.6))] + [(0.3 + s[0], s[1]) for s in sparkle(0.8, 14)]), 0.6, 0.25)


@sound
def XpTick():  # an XP number counting up
    return 0.5 * pluck(C7, 0.035, 0.01, 0.2)


@sound
def BagFull():  # the duffel is full: a heavy zip and a low two-note chord
    zip_ = noise(0.18, 1500, 6000) * (0.4 + 0.6 * (np.sin(2 * np.pi * 40 * t_(0.18)) > 0)) * env(0.18, 0.01, 0.15, sustain=0.3)
    return room(at(0.55, [(0, 0.4 * zip_), (0.16, pluck(G4, 0.35, 0.12)), (0.16, pluck(D5, 0.35, 0.12)), (0.16, thump(0.1, 90, 0.6))]), 0.3, 0.15)


@sound
def BagStart():  # the first cash in the bag: a quick zip open
    zip_ = noise(0.12, 2000, 7000) * (0.4 + 0.6 * (np.sin(2 * np.pi * 55 * t_(0.12)) > 0)) * env(0.12, 0.005, 0.1)
    return at(0.2, [(0, 0.5 * zip_), (0.08, 0.5 * pluck(G5, 0.12, 0.04))])


@sound
def CashOut():  # a robbery banked: a big win stinger
    run = arp([G5, C6, E6, G6, C7], 0.06, 0.4, 0.1, 1.0)
    chord = [(0.32, 0.45 * pluck(f, 1.0, 0.4, 0.6)) for f in (C6, G6, C7, E6 * 2)]
    return room(at(1.5, run + chord + [(0.3, thump(0.15, 80, 0.7)), (0.3, 0.3 * swoosh(0.3, 2000, 9000, 0.5))]
                    + [(0.3 + s[0], s[1]) for s in sparkle(1.0, 18)]), 0.6, 0.25)


# ---------------------------------------------------------------- crates
@sound
def CrateTick():  # the reel passing a card: a wooden tick
    return at(0.05, [(0, 0.8 * noise(0.03, 800, 3000) * env(0.03, 0.0005, 0.006)), (0, 0.4 * tone(1800, 0.02) * env(0.02, 0.0005, 0.005))])


@sound
def CrateOpen():  # the crate pops open
    return room(at(0.45, [(0, thump(0.1, 110, 0.8)), (0, click(0.03, 1500, 6000, 0.6)), (0.03, swoosh(0.25, 1000, 8000, 0.5))]), 0.3, 0.15)


def reveal(notes, hold, shimmer, sub):
    run = arp(notes, 0.06, 0.35, 0.1)
    end = len(notes) * 0.06
    chord = [(end, 0.45 * pluck(f, hold, hold / 3, 0.5)) for f in notes[-3:]]
    parts = run + chord + [(end, thump(0.12, sub, 0.7))] + [(end + s[0], s[1]) for s in sparkle(hold, shimmer)]
    return room(at(end + hold + 0.2, parts), 0.5, 0.22)


@sound
def RevealCommon():
    return reveal([C6, E6, G6], 0.35, 3, 140)


@sound
def RevealRare():
    return reveal([C6, E6, G6, C7], 0.5, 8, 120)


@sound
def RevealEpic():
    return reveal([G5, C6, E6, G6, C7], 0.7, 14, 100)


@sound
def RevealLegendary():
    x = reveal([C5, E5, G5, C6, E6, G6, C7], 1.1, 24, 70)
    w = at(len(x) / SR + 0.01, [(0.35, 0.25 * swoosh(0.6, 3000, 12000, 0.6))])[: len(x)]
    out = x.copy()
    out[: len(w)] += w
    return out


# ---------------------------------------------------------------- robbing, puzzles
@sound
def TimerTick():  # the heist clock, each second of the last ten
    return at(0.06, [(0, 0.6 * noise(0.02, 2000, 7000) * env(0.02, 0.0005, 0.004)), (0, 0.4 * pluck(A6, 0.04, 0.01, 0.1))])


@sound
def TimerUrgent():  # the last seconds: a sharper, higher tick with a tone under it
    return at(0.1, [(0, 0.6 * noise(0.02, 3000, 9000) * env(0.02, 0.0005, 0.004)), (0, 0.5 * tone(1760, 0.08, "tri") * env(0.08, 0.002, 0.03))])


@sound
def PuzzleSuccess():  # a puzzle solved: a bright resolve
    return room(at(0.7, arp([G5, C6, E6, G6], 0.05, 0.4, 0.12) + sparkle(0.5, 8)), 0.4, 0.2)


@sound
def PuzzleFail():  # a puzzle failed: a descending buzz
    x = 0.5 * tone(330, 0.35, "square", glide=165) * env(0.35, 0.005, 0.2)
    lp = signal.butter(2, 1800, btype="low", fs=SR)
    return signal.lfilter(*lp, at(0.4, [(0, x), (0, thump(0.08, 100, 0.4))]))


@sound
def LockpickClick():  # a pin clicks into place
    return at(0.05, [(0, 0.8 * noise(0.012, 3000, 12000) * env(0.012, 0.0003, 0.003)), (0.002, 0.3 * tone(3200, 0.02) * env(0.02, 0.0005, 0.004))])


@sound
def KeypadBeep():  # a key pressed on a keypad
    return 0.55 * tone(1200, 0.08, "tri") * env(0.08, 0.002, 0.05, sustain=0.5, release=0.02)


@sound
def KeypadOk():  # the code is right
    b = lambda f: 0.5 * tone(f, 0.08, "tri") * env(0.08, 0.002, 0.05, sustain=0.5, release=0.02)
    return at(0.3, [(0, b(1200)), (0.09, b(1600)), (0.18, b(2000))])


@sound
def KeypadWrong():  # the code is wrong
    return 0.5 * tone(300, 0.3, "square", glide=240) * env(0.3, 0.003, 0.2, sustain=0.6, release=0.05)


@sound
def WireCut():  # a wire snipped
    return at(0.12, [(0, 0.9 * noise(0.02, 4000, 14000) * env(0.02, 0.0003, 0.004)), (0.005, 0.3 * tone(2400, 0.06, glide=1800) * env(0.06, 0.001, 0.02))])


@sound
def HackChirp():  # data: a run of quick chirps (a hack in progress)
    parts = []
    for i in range(6):
        f = [1800, 2400, 2100, 2800, 2000, 3200][i]
        parts.append((i * 0.045, 0.35 * tone(f, 0.03, "square") * env(0.03, 0.001, 0.01)))
    lp = signal.butter(2, 5000, btype="low", fs=SR)
    return signal.lfilter(*lp, at(0.32, parts))


@sound
def C4Tick():  # a planted charge: a hard electronic tick
    return at(0.08, [(0, 0.7 * tone(2600, 0.05, "square") * env(0.05, 0.0005, 0.012)), (0, click(0.01, 3000, 10000, 0.4))])


# ---------------------------------------------------------------- combat feedback, stingers
@sound
def Hitmarker():  # your shot landed: a tight tick
    return at(0.06, [(0, click(0.01, 3000, 11000, 0.7)), (0, 0.4 * pluck(E6 * 2, 0.04, 0.01, 0.2))])


@sound
def Headshot():  # a headshot: a brighter double tick with a ring
    return room(at(0.25, [(0, click(0.012, 3000, 12000, 0.8)), (0, 0.6 * pluck(A6, 0.2, 0.06, 1.2)), (0.04, 0.5 * pluck(E6 * 2, 0.2, 0.06, 1.2))]), 0.2, 0.15)


@sound
def FinisherStamp():  # the FINISHER name stamp: a heavy slam with a whoosh in
    return room(at(0.8, [(0, 0.5 * swoosh(0.15, 500, 4000, 0.6)), (0.14, thump(0.25, 70, 1.0)), (0.14, click(0.04, 800, 5000, 0.8)),
                         (0.16, 0.35 * pluck(C5, 0.5, 0.2, 1.0))]), 0.5, 0.25)


@sound
def WantedUp():  # a wanted star gained: a rising two-tone siren blip
    return at(0.45, [(0, 0.45 * tone(700, 0.2, "tri", glide=1100) * env(0.2, 0.005, 0.15, sustain=0.6, release=0.03)),
                     (0.2, 0.45 * tone(1100, 0.2, "tri", glide=1500) * env(0.2, 0.005, 0.15, sustain=0.6, release=0.05))])


@sound
def WantedClear():  # the stars run out: a relieved falling chime
    return room(at(0.6, [(0, pluck(G6, 0.3, 0.1)), (0.1, pluck(E6, 0.3, 0.1)), (0.2, pluck(C6, 0.4, 0.15))]), 0.3, 0.2)


@sound
def Busted():  # arrested: a low dramatic hit with a dark chord
    chord = [(0.02, 0.45 * pluck(f, 1.4, 0.6, 0.3, "tri")) for f in (C4 / 2, C4 * 0.75, C4 * 0.89)]
    return room(at(1.6, chord + [(0, thump(0.4, 55, 1.0)), (0, 0.6 * noise(0.5, 100, 800) * env(0.5, 0.005, 0.2))]), 0.8, 0.3)


@sound
def Wasted():  # killed: a deep boom that falls away
    fall = 0.6 * tone(220, 1.2, "tri", glide=55) * env(1.2, 0.01, 0.5)
    return room(at(1.5, [(0, thump(0.5, 50, 1.0)), (0, fall), (0, 0.5 * noise(0.6, 60, 500) * env(0.6, 0.005, 0.25))]), 0.8, 0.3)


@sound
def CrewRecruit():  # a crew member joins: a warm rising chord
    return room(at(1.1, arp([C5, G5, C6, E6, G6], 0.06, 0.6, 0.18) + [(0.3, thump(0.1, 90, 0.5))] + sparkle(0.7, 10)), 0.5, 0.22)


@sound
def CrewLevelUp():  # a crew member levels up (training done)
    return room(at(0.9, arp([E6, G6, C7], 0.06, 0.4, 0.12) + [(0.18, 0.4 * pluck(G5, 0.6, 0.2))] + sparkle(0.6, 9)), 0.4, 0.2)


@sound
def Pickup():  # an item picked up (a bag, a supply)
    return at(0.18, [(0, 0.7 * tone(600, 0.1, glide=1400) * env(0.1, 0.002, 0.04)), (0.05, 0.5 * pluck(C7, 0.1, 0.03))])


@sound
def Drop():  # an item put down
    return at(0.2, [(0, 0.6 * tone(900, 0.12, glide=400) * env(0.12, 0.002, 0.05)), (0.08, thump(0.06, 120, 0.4))])


def main(names):
    os.makedirs(OUT, exist_ok=True)
    for name in names or SOUNDS:
        x = finish(SOUNDS[name]())
        wavfile.write(os.path.join(OUT, name + ".wav"), SR, (x * 32767).astype(np.int16))
        print(f"{name}: {len(x) / SR:.2f} s")


if __name__ == "__main__":
    main(sys.argv[1:])
