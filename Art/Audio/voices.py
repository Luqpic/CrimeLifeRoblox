# The police and gang voices (2026-12-09 evening, the sound pass; developer: "connect to voicestudio to create sounds for
# teh game"; picker voices "Police", "Gangs"). Through the local VoiceStudio app (http://127.0.0.1:3900, the OmniVoice
# engine asked per request, so the app's own settings stay as they are):
#   1. one designed voice per speaker (VOICES: original voices from gender, age, pitch and accent; no cloning);
#   2. every line of theirs (PoliceBrain.LINES for the police, Callouts.LINES' gang keys for the gangs); then `--check N`
#      transcribes N lines a voice back (VoiceStudio's own whisper, 35 s a line, so a sample, not all) and reports any
#      whose words do not match (`--redo Voice:line` makes one again with another seed);
#   3. each voice packed into ONE file (Voices/<Voice>.wav, the lines 0.3 s apart, trimmed and levelled; the police
#      radio lines band-passed like a radio) with Voices/manifest.json: {voice: {line: [start, seconds]}}.
# Resumable: every line is kept in Voices/raw/<voice>/<sha1>.wav. Then: upload_audio.py 4998611 Voices; gen_luau.py.
# usage: uv run --no-project --with numpy --with scipy python voices.py [Voice ...] | --check N | --redo "Voice:line" 
import hashlib, json, os, re, sys, time, urllib.parse, urllib.request
import numpy as np
from scipy import signal
from scipy.io import wavfile

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "Voices")
RAW = os.path.join(OUT, "raw")
CITY = os.path.join(HERE, "..", "..", "CityScripts")
API = "http://127.0.0.1:3900"

VOICES = {
    "PoliceA": "a middle-aged man with a low pitch and an american accent",
    "PoliceB": "a young adult man with a moderate pitch and an american accent",
    "PoliceC": "a middle-aged man with a moderate pitch and a canadian accent",
    "Thug": "a young adult man with a low pitch and an american accent",
    "Offender": "a middle-aged man with a moderate pitch and an american accent",
    "Disrupters": "a young adult man with a low pitch and a canadian accent",  # (the high-pitched designs mumbled, 2026-12-09)
    "Smuggler": "a middle-aged man with a low pitch and a british accent",
    "Bandits": "a middle-aged man with a very low pitch and an australian accent",
    "Saboteur": "a young adult man with a moderate pitch and a british accent",
}
# a voice remade with another identity (Disrupters, 2026-12-09: two high-pitched designs mumbled 5 and 8 of 31 lines)
PROFILE_SEEDS = {"Disrupters": 3031}
# lines left unvoiced because every take came out garbled (written by the line check; the bubble still shows them)
SKIP = json.load(open(os.path.join(HERE, "Voices", "skip.json"))) if os.path.exists(os.path.join(HERE, "Voices", "skip.json")) else {}
RADIO_KEYS = {"radio", "backup", "officerDown", "lost"}  # (PoliceClient's: these carry a squelch)
# The crew (2026-12-09 evening, crew_voices.json: original lines in each character's spirit, a designed voice and seed
# each): voices Crew_<Key>.
CREW = {k: v for k, v in json.load(open(os.path.join(HERE, "crew_voices.json"))).items() if not k.startswith("_")}
for _key, _c in CREW.items():
    VOICES["Crew_" + _key] = _c["voice"]


def lua_lines(path, prefix=None):
    """key = { "line", ... } entries of a Luau table (one key a line or wrapped), as {key: [lines]}."""
    src = open(path).read()
    out = {}
    for m in re.finditer(r"^\s*(\w+)\s*=\s*\{(.*?)\}\s*,", src, re.M | re.S):
        key, body = m.group(1), m.group(2)
        if prefix and not key.startswith(prefix):
            continue
        lines = re.findall(r'"((?:[^"\\]|\\.)*)"', body)
        if lines and all(not l.startswith("rbxassetid") for l in lines):
            out[key] = [l.replace("\\'", "'") for l in lines]
    return out


def police_lines():
    src = open(os.path.join(CITY, "ServerScriptService.Wanted.PoliceBrain.luau")).read()
    block = src[src.index("local LINES: { [string]: { string } } = {"):src.index("PoliceBrain.LINES = LINES")]
    tmp = os.path.join(OUT, ".police_lines.luau")
    open(tmp, "w").write(block)
    return lua_lines(tmp)


def gang_lines():
    return lua_lines(os.path.join(CITY, "ServerScriptService.Enemy.Scripts.Callouts.luau"), "gang")


def post(path, form=None, payload=None, files=None, timeout=900):
    if files:
        b = "----cl" + hashlib.sha1(str(time.time()).encode()).hexdigest()
        body = b""
        for k, v in (form or {}).items():
            body += f'--{b}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode()
        for k, (fname, data) in files.items():
            body += f'--{b}\r\nContent-Disposition: form-data; name="{k}"; filename="{fname}"\r\nContent-Type: audio/wav\r\n\r\n'.encode() + data + b"\r\n"
        body += f"--{b}--\r\n".encode()
        req = urllib.request.Request(API + path, data=body, method="POST", headers={"Content-Type": f"multipart/form-data; boundary={b}"})
    elif payload is not None:
        req = urllib.request.Request(API + path, data=json.dumps(payload).encode(), method="POST", headers={"Content-Type": "application/json"})
    else:
        req = urllib.request.Request(API + path, data=urllib.parse.urlencode(form).encode(), method="POST")
    return urllib.request.urlopen(req, timeout=timeout)


def lines_for(voice):
    """{key: [lines]} a voice says: the police's, the gangs', or a crew member's own (by event)."""
    if voice.startswith("Crew_"):
        return CREW[voice[5:]]["lines"]
    return police_lines() if voice.startswith("Police") else gang_lines()


def profile_for(voice, profiles):
    if voice in profiles:
        return profiles[voice]
    d = json.load(post("/design/describe", payload={"description": VOICES[voice]}))
    assert d["matched"], (voice, d["unmatched"])
    form = {"name": f"CL {voice}", "kind": "design", "vd_states": json.dumps(d["attrs"]), "instruct": d["instruct"],
            "language": "en"}
    if voice.startswith("Crew_"):
        form["seed"] = str(CREW[voice[5:]]["seed"])  # (its own identity: 45 characters, a small design space)
    elif voice in PROFILE_SEEDS:
        form["seed"] = str(PROFILE_SEEDS[voice])
    p = json.load(post("/profiles", form=form))
    profiles[voice] = p["id"]
    json.dump(profiles, open(os.path.join(OUT, "profiles.json"), "w"), indent=1)
    return p["id"]


CONTRACTIONS = [("won't", "will not"), ("can't", "cannot"), ("n't", " not"), ("'ve", " have"), ("'re", " are"), ("'ll", " will"), ("'m", " am"), ("'d", " would")]


def words(text):
    t = text.lower().replace("\u2019", "'").replace("-", " ")
    for short, full in CONTRACTIONS:
        t = t.replace(short, full)
    out = re.sub(r"[^a-z0-9 ]", "", t).split()
    return [NUMBERS.get(w, w) for w in out]


NUMBERS = {w: str(i) for i, w in enumerate("zero one two three four five six seven eight nine ten eleven twelve".split())}
NUMBERS.update({"forty": "40", "fifty": "50", "ninety": "90", "hundred": "100"})


def raw_path(voice, line):
    return os.path.join(RAW, voice, hashlib.sha1(line.encode()).hexdigest()[:16] + ".wav")


def say(voice, profile, line, seed=7, spoken=None):
    """`spoken`: other words to speak for `line` (a short shout clipped to silence is often whole with a full stop)."""
    path = raw_path(voice, line)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if os.path.exists(path) and seed == 7 and spoken is None:
        return path, True
    data = post("/generate", form={"text": spoken or line, "profile_id": profile, "num_step": "16", "language": "en",
                                   "engine": "omnivoice", "seed": str(seed), "speed": "1.08"}).read()
    open(path, "wb").write(data)
    return path, True


def heard(path):
    return json.load(post("/v1/audio/transcriptions", form={"model": "whisper-1"}, files={"file": ("line.wav", open(path, "rb").read())}))["text"]


def check(n):
    import random
    police, gangs = police_lines(), gang_lines()
    rng = random.Random(3)
    bad = []
    for voice in VOICES:
        table = police if voice.startswith("Police") else gangs
        lines = [l for ls in table.values() for l in ls]
        for line in rng.sample(lines, min(n, len(lines))):
            got = heard(raw_path(voice, line))
            ok = words(got) == words(line)
            print(f"{'ok ' if ok else 'BAD'} {voice}: {line!r} heard {got!r}", flush=True)
            if not ok:
                bad.append((voice, line, got))
    print("CHECKED", len(VOICES) * n, "bad", len(bad))


def level(x, sr):
    """Trimmed to its voice (-45 dB), levelled to -16 dB RMS under a -1 dBFS peak, 8 ms fades."""
    x = x.astype(float) / 32768
    a = np.abs(x)
    on = np.nonzero(a > a.max() * 10 ** (-45 / 20))[0]
    x = x[max(on[0] - int(0.02 * sr), 0): on[-1] + int(0.06 * sr)]
    loud = x[np.abs(x) > np.abs(x).max() * 0.05]
    gain = min(10 ** (-16 / 20) / np.sqrt(np.mean(loud ** 2)), 10 ** (-1 / 20) / np.abs(x).max())
    x = x * gain
    n = int(0.008 * sr)
    x[:n] *= np.linspace(0, 1, n)
    x[-n:] *= np.linspace(1, 0, n)
    return x


def radio(x, sr):
    b, a = signal.butter(4, [350, 3200], btype="band", fs=sr)
    y = np.tanh(2.2 * signal.lfilter(b, a, x)) / np.tanh(2.2)
    return y / np.abs(y).max() * np.abs(x).max()


def main(only):
    os.makedirs(RAW, exist_ok=True)
    profiles_path = os.path.join(OUT, "profiles.json")
    profiles = json.load(open(profiles_path)) if os.path.exists(profiles_path) else {}
    manifest_path = os.path.join(OUT, "manifest.json")
    manifest = json.load(open(manifest_path)) if os.path.exists(manifest_path) else {}
    for voice in only or VOICES:
        profile = profile_for(voice, profiles)
        table = lines_for(voice)
        pieces, regions, cursor, sr, misses = [], {}, 0.0, None, []
        for key, lines in table.items():
            for line in lines:
                if line in SKIP.get(voice, ()):
                    continue  # (still garbled after the retries: the bubble shows it, unvoiced)
                path, ok = say(voice, profile, line)
                if not ok:
                    misses.append(line)
                rate, raw = wavfile.read(path)
                sr = sr or rate
                assert rate == sr
                x = level(raw, sr)
                if voice.startswith("Police") and key in RADIO_KEYS:
                    x = radio(x, sr)
                regions[line] = [round(cursor, 3), round(len(x) / sr, 3)]
                pieces.append(x)
                pieces.append(np.zeros(int(0.3 * sr)))
                cursor += len(x) / sr + 0.3
        sprite = np.concatenate(pieces)
        wavfile.write(os.path.join(OUT, voice + ".wav"), sr, (sprite * 32767).astype(np.int16))
        # read again just before writing: another run (the line check's repacks) may have written meanwhile
        manifest = json.load(open(manifest_path)) if os.path.exists(manifest_path) else {}
        manifest[voice] = regions
        json.dump(manifest, open(manifest_path, "w"), indent=1, sort_keys=True)
        print(f"{voice}: {len(regions)} lines, {cursor:.1f} s, transcription misses {len(misses)} {misses[:3]}", flush=True)


# Pain and death grunts for every NPC (2026-12-09 evening: NpcHitReact's grunt, DeathGrunt's three), in the gang
# voices: SFX/World/Grunt<n>.wav and Death<n>.wav, levelled like the lines. Not transcribed (no words).
GRUNTS = {"Grunt1": ("Thug", "Ugh!"), "Grunt2": ("Offender", "Agh!"), "Grunt3": ("Smuggler", "Oof!"),
          "Grunt4": ("Bandits", "Hngh!"), "Death1": ("Bandits", "Argh!"), "Death2": ("Smuggler", "Uuurgh..."),
          "Death3": ("Saboteur", "Nnngh, agh...")}


def grunts():
    profiles = json.load(open(os.path.join(OUT, "profiles.json")))
    out = os.path.join(HERE, "SFX", "World")
    os.makedirs(out, exist_ok=True)
    for name, (voice, text) in GRUNTS.items():
        path, _ = say(voice, profiles[voice], text, seed=42)
        rate, raw = wavfile.read(path)
        wavfile.write(os.path.join(out, name + ".wav"), rate, (level(raw, rate) * 32767).astype(np.int16))
        print("grunt", name, voice, text, flush=True)


if __name__ == "__main__":
    if "--grunts" in sys.argv:
        grunts()
    elif "--check" in sys.argv:
        check(int(sys.argv[sys.argv.index("--check") + 1]))
    elif "--redo" in sys.argv:
        voice, line = sys.argv[sys.argv.index("--redo") + 1].split(":", 1)
        profiles = json.load(open(os.path.join(OUT, "profiles.json")))
        say(voice, profiles[voice], line, seed=21)
        main([voice])
    else:
        main(sys.argv[1:])
