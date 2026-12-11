# Every SFX from Openverse (2026-12-10; developer: "for sound, find from this https://github.com/WordPress/openverse.git
# Apply to all SFX, you are in charge of revamping teh whole sound effects and design of teh game"; picker "Also CC BY
# (credits list)"). For each slot: search the Openverse API (api.openverse.org, anonymous: 100/min, 1000/day) for
# CC0, public-domain and CC BY sound effects, download the candidates (Freesound previews and the like; cached in
# OV/cache), cut each recording at its onsets into single events, let earshot's listening model (CLAP) rank every cut
# against the slot's description, take the best (z >= MIN_Z; otherwise the slot keeps its current file and says so),
# trim, fade and level it, and write it over the slot's file (UI/, SFX/UIFoley, SFX/World, SFX/Weapons, SFX/Ambience),
# so upload_audio.py --update and gen_luau.py carry it into the game unchanged. Every source is recorded in
# OV/credits.json (title, creator, licence, link); the CC BY ones are listed in the game's Credits page.
# usage: ~/.local/share/uv/tools/earshot/bin/python openverse.py [slot-name-prefix ...]
import hashlib, json, os, re, sys, time, urllib.parse, urllib.request
import numpy as np
import soundfile as sf
import soxr

HERE = os.path.dirname(os.path.abspath(__file__))
OV = os.path.join(HERE, "OV")
CACHE = os.path.join(OV, "cache")
CUTS = os.path.join(OV, "cuts")
SR = 48000
MIN_Z = 2.0
MAX_CUTS = 4  # events cut from one recording (6 at first)
# recordings never to use (OV/exclude.json, by Openverse id): ones with words spoken in them, found by the speech check
EXCLUDE_PATH = os.path.join(OV, "exclude.json")
API = "https://api.openverse.org/v1/audio/"
UA = "crimelife-sfx-tool/1.0"

# ------------------------------------------------------------------------------------------------ the slots
# name: (folder, [queries], description for the ranking, max cut length s, rms dB, takes, kind)
# kind: "one" one-shot cut at an onset; "loop" a long stretch made seamless
S = {}
def slot(folder, name, queries, desc, maxlen=1.5, rms=-16, takes=1, kind="one"):
    S[name] = dict(folder=folder, name=name, queries=queries, desc=desc, maxlen=maxlen, rms=rms, takes=takes, kind=kind)

# weapons: a class pool each, shared out per gun (see GUN_CLASSES)
GUN_QUERIES = {
    "PistolLight": (["pistol gunshot", "9mm pistol shot", "handgun shot"], "a single pistol gunshot"),
    "PistolHeavy": (["revolver gunshot", "magnum revolver shot", "44 magnum"], "a single loud revolver gunshot"),
    "PistolAuto": (["machine pistol", "uzi gunshot", "submachine gun shot"], "a single submachine gun shot"),
    "Suppressed": (["silenced pistol", "suppressed gunshot", "silencer gun"], "a silenced pistol shot"),
    "SMG": (["submachine gun single shot", "mp5 gunshot", "smg shot"], "a single submachine gun shot"),
    "Rifle": (["assault rifle gunshot", "ak47 shot", "rifle gunshot"], "a single assault rifle gunshot"),
    "Battle": (["rifle shot outdoor", "sniper rifle shot", "hunting rifle gunshot"], "a single powerful rifle gunshot"),
    "LMG": (["machine gun shot", "heavy machine gun", "m249"], "a single heavy machine gun shot"),
    "Shotgun": (["shotgun blast", "shotgun gunshot", "12 gauge shotgun"], "a single shotgun blast"),
}
for fam, (q, d) in {
    "Pistol_Equip": (["pistol draw holster", "gun draw"], "a pistol drawn from a holster"),
    "Pistol_MagOut": (["pistol magazine release", "magazine eject"], "a pistol magazine released"),
    "Pistol_MagIn": (["pistol magazine insert", "magazine insert"], "a pistol magazine inserted with a click"),
    "Pistol_Charge": (["pistol slide rack", "pistol cocking"], "a pistol slide racked"),
    "Pistol_Dry": (["gun dry fire click", "empty gun click"], "an empty gun clicking"),
    "Rifle_Equip": (["rifle handling", "weapon grab"], "a rifle picked up and raised"),
    "Rifle_MagOut": (["rifle magazine out", "magazine release rifle"], "a rifle magazine pulled out"),
    "Rifle_MagIn": (["rifle magazine insert", "ak magazine insert"], "a rifle magazine inserted"),
    "Rifle_Charge": (["rifle charging handle", "rifle bolt cocking"], "a rifle bolt pulled back and released"),
    "Rifle_Dry": (["rifle dry fire", "gun trigger click"], "an empty rifle clicking"),
    "Shotgun_Equip": (["shotgun handling", "shotgun grab"], "a shotgun picked up"),
    "Shotgun_MagOut": (["shotgun shell drop", "shell casing drop"], "shotgun shells dropping"),
    "Shotgun_MagIn": (["shotgun shell load", "shotgun reload"], "a shell loaded into a shotgun"),
    "Shotgun_Charge": (["shotgun pump", "shotgun rack"], "a shotgun pump racked"),
    "Shotgun_Dry": (["shotgun dry fire", "trigger click"], "an empty shotgun clicking"),
}.items():
    slot("SFX/Weapons", fam, q, d, maxlen=1.2, rms=-20)
slot("SFX/Weapons", "RPG_Shot1", ["rocket launch", "rpg launch", "missile launch"], "a rocket launcher firing", 2.5, -12)
slot("SFX/Weapons", "RPG_Impact", ["explosion", "big explosion"], "a big explosion", 3.0, -10)
slot("SFX/Weapons", "RPG_Equip", ["heavy weapon handling", "metal tube handling"], "a heavy weapon lifted", 1.2, -20)
slot("SFX/Weapons", "RPG_Load", ["rocket reload", "heavy metal latch"], "a heavy metal latch locking", 1.2, -18)
MELEE = {
    "Crowbar": (["metal pipe hit", "crowbar hit"], "a metal crowbar hitting a person", ["stick swing whoosh"], "a metal bar swung through the air"),
    "Knife": (["knife stab", "knife slash flesh"], "a knife stabbing", ["knife swish", "blade swoosh"], "a knife slashed through the air"),
    "Baton": (["baton hit", "stick hit body"], "a baton hitting a person", ["stick swing", "baton swing"], "a baton swung through the air"),
    "BaseballBat": (["baseball bat hit", "bat hit"], "a baseball bat hitting a person", ["bat swing", "baseball bat swing"], "a baseball bat swung through the air"),
    "FireAxe": (["axe chop", "axe hit"], "an axe chopping", ["axe swing", "heavy swing whoosh"], "a heavy axe swung through the air"),
    "Machete": (["machete chop", "machete slash"], "a machete slashing", ["machete swing", "sword swing"], "a machete swung through the air"),
    "Fists": (["punch", "body punch"], "a punch hitting a body", ["punch whoosh", "fist swing"], "a fist swung through the air"),
}
for k, (hq, hd, sq, sd) in MELEE.items():
    slot("SFX/Weapons", k + "_Hit", hq, hd, 0.8, -14, takes=2)
    slot("SFX/Weapons", k + "_Swing", sq, sd, 0.8, -18, takes=3)

# the world
for name, q, d, ml, rms, takes, kind in [
    ("ButtonPress", ["button press", "switch click"], "a button pressed", 0.6, -16, 1, "one"),
    ("BarrierSlide", ["sliding door", "metal door slide"], "a heavy sliding door", 3.0, -16, 1, "one"),
    ("DoorOpen", ["door open", "wooden door open"], "a door opening", 2.0, -16, 1, "one"),
    ("DoorClose", ["door close", "door shut"], "a door closing shut", 2.0, -16, 1, "one"),
    ("VaultDoorOpen", ["vault door", "heavy metal door"], "a heavy vault door opening", 4.0, -14, 1, "one"),
    ("VaultLock", ["heavy lock", "metal lock latch"], "a heavy metal lock", 1.5, -14, 1, "one"),
    ("LiftDing", ["elevator ding", "elevator bell"], "an elevator arrival bell", 2.0, -16, 1, "one"),
    ("Buzzer", ["buzzer", "door buzzer"], "an electric door buzzer", 1.5, -16, 1, "one"),
    ("LockedDoorOpen", ["creaky door", "door creak open"], "a creaky door opening", 3.0, -16, 1, "one"),
    ("SupplyPickup", ["bag zipper", "duffel bag zip"], "a bag zipped", 1.5, -16, 1, "one"),
    ("SupplyDrop", ["bag drop", "heavy bag drop"], "a heavy bag dropped on the floor", 1.5, -14, 1, "one"),
    ("RobKaching", ["cash register", "cash register open"], "a cash register ka-ching", 2.0, -14, 1, "one"),
    ("Explosion", ["explosion", "bomb explosion"], "an explosion nearby", 3.5, -10, 1, "one"),
    ("ExplosionFar", ["distant explosion", "far explosion"], "a distant explosion", 4.0, -14, 1, "one"),
    ("GlassBreak", ["glass break", "glass shatter"], "glass shattering", 2.0, -14, 1, "one"),
    ("Whoosh", ["whoosh", "swoosh"], "a fast whoosh", 1.0, -16, 1, "one"),
    ("Crouch", ["clothes rustle", "cloth movement"], "clothes rustling", 0.8, -22, 1, "one"),
    ("GetUp", ["standing up clothes", "cloth rustle"], "clothes rustling as someone stands", 1.0, -22, 1, "one"),
    ("Shutter", ["camera shutter", "camera click"], "a camera shutter", 0.8, -18, 1, "one"),
    ("Jump", ["jump grunt effort", "jump footstep"], "a person jumping", 0.6, -20, 1, "one"),
    ("Land", ["landing footstep", "jump land"], "a person landing on their feet", 0.6, -20, 1, "one"),
    ("LandHard", ["heavy landing", "body thud floor"], "a heavy landing thud", 0.8, -16, 1, "one"),
    ("Fall", ["falling wind", "wind rush"], "wind rushing past while falling", 2.0, -20, 1, "one"),
    ("Splash", ["water splash", "body splash water"], "a splash into water", 2.0, -16, 1, "one"),
    ("BodyHit", ["body punch", "body hit impact"], "a punch hitting a body", 0.6, -14, 1, "one"),
    ("BodyFall", ["body fall", "body drop floor"], "a body falling on the floor", 1.2, -16, 1, "one"),
    ("Skid", ["tire screech", "car skid"], "car tyres screeching", 2.5, -16, 1, "one"),
    ("Horn", ["car horn", "car honk"], "a car horn honking", 1.5, -14, 1, "one"),
    ("CarCrash", ["car crash", "car collision"], "a car crashing", 3.0, -10, 1, "one"),
    ("WoodSnap", ["wood snap", "wood break"], "wood snapping", 1.5, -14, 1, "one"),
    ("Brush", ["bush rustle", "leaves rustle"], "bushes rustling", 1.5, -16, 1, "one"),
    ("MetalClang", ["metal clang", "metal impact"], "a metal clang", 1.5, -14, 1, "one"),
    ("EngineLoop", ["car engine idle", "engine idle loop"], "a car engine idling", 4.0, -16, 1, "loop"),
    ("SirenLoop", ["police siren", "siren wail"], "a police siren", 8.0, -16, 1, "loop"),
    ("SirenShort", ["police siren yelp", "siren short"], "a short police siren", 2.0, -16, 1, "one"),
    ("Squelch", ["radio squelch", "walkie talkie beep"], "a walkie talkie radio squelch", 1.0, -18, 1, "one"),
    ("AlarmBell", ["alarm bell", "fire alarm bell"], "a ringing alarm bell", 4.0, -16, 1, "loop"),
    ("AlarmLoop", ["burglar alarm", "store alarm", "alarm bell", "fire alarm bell"], "a soft electronic alarm beeping steadily, muffled, heard from a distance", 4.0, -24, 1, "loop"),  # (2026-12-10: the robbery alarm; the first pick barred, developer "Change the siren song when you rob"; 2026-12-11 "I don't like the robbery alarm background noise", picker "A different, softer loop": ALERT.flac barred, a soft beep 8 dB down)
    ("LiftHum", ["elevator hum", "elevator moving"], "an elevator moving hum", 4.0, -26, 1, "loop"),
    ("Laugh", ["evil laugh", "maniacal laugh"], "a man laughing", 3.0, -16, 1, "one"),
    ("Heartbeat", ["heartbeat", "heart beat"], "a heartbeat", 3.5, -14, 1, "one"),
    ("FinPunch", ["punch impact", "hard punch"], "a hard punch hitting a body", 0.7, -12, 3, "one"),
    ("FinSlap", ["slap", "face slap"], "a face slap", 0.5, -12, 1, "one"),
    ("FinBoom", ["cinematic boom", "deep impact boom"], "a deep cinematic impact boom", 2.5, -12, 2, "one"),
    ("FinZoom", ["whoosh fast", "swoosh transition"], "a fast whoosh", 1.0, -16, 1, "one"),
    ("FinSwish", ["sword swish", "blade swish"], "a sword swishing through the air", 0.7, -16, 1, "one"),
    ("FinFlick", ["quick swish", "whip swish"], "a quick swish", 0.5, -16, 1, "one"),
    ("FinClub", ["bat hit", "wood club hit"], "a club hitting", 0.6, -12, 2, "one"),
    ("Grunt", ["male grunt pain", "pain grunt"], "a man grunting in pain", 0.9, -16, 4, "one"),
    ("Death", ["male death scream", "dying groan"], "a man crying out as he dies", 1.5, -16, 3, "one"),
    # the map atmosphere (2026-12-11): pigeons that scatter, manhole steam, thunder for the rain switch
    ("PigeonFlap", ["pigeons flying", "pigeon wings flapping", "birds fly away"], "pigeons flapping their wings as they fly off", 2.0, -16, 2, "one"),
    ("SteamHiss", ["steam hiss", "steam vent"], "steam hissing steadily from a vent", 6.0, -26, 1, "loop"),
    ("Thunder", ["thunder", "distant thunder rumble"], "a rumble of thunder", 6.0, -14, 2, "one"),
]:
    slot("SFX/World", name, q, d, ml, rms, takes, kind)

# the menus (foley names win over the stingers of the same name in UI.SoundIds)
for name, q, d in [
    ("Hover", ["ui hover", "soft tick"], "a soft interface tick"), ("Click", ["button click", "ui click"], "a button click"),
    ("Back", ["ui back", "soft click back"], "a soft interface click"), ("Tab", ["page turn", "ui switch"], "a page turning"),
    ("Open", ["menu open", "drawer open"], "a menu opening"), ("Close", ["menu close", "drawer close"], "a menu closing"),
    ("Confirm", ["confirm sound", "ui confirm"], "a confirmation sound"), ("Toggle", ["toggle switch", "switch flip"], "a switch flipped"),
    ("Notify", ["notification", "notification chime"], "a notification chime"), ("Alert", ["alert", "warning beep"], "an alert beep"),
    ("Denied", ["error buzz", "denied"], "an error buzz"), ("Type", ["typewriter key", "keyboard key"], "a single key press"),
    ("Equip", ["equip item", "gear equip"], "gear being equipped"), ("Pickup", ["item pickup", "pick up"], "an item picked up"),
    ("Drop", ["item drop", "drop object"], "an item dropped"),
]:
    slot("SFX/UIFoley", name, q, d, 0.6, -18)
# the stingers
for name, q, d, ml, rms in [
    ("BagFull", ["bag full", "heavy bag thud"], "a heavy bag thud", 1.2, -14), ("BagStart", ["zipper", "bag zip open"], "a bag zipped open", 1.2, -16),
    ("Busted", ["fail stinger", "game over"], "a dramatic failure sting", 3.0, -14), ("Wasted", ["game over sound", "death stinger"], "a dramatic game over sting", 3.0, -14),
    ("Buy", ["purchase", "cash register coins"], "a purchase sound with coins", 1.5, -14), ("Upgrade", ["power up", "upgrade"], "an upgrade power up", 1.5, -14),
    ("CashGain", ["coins", "money gain"], "coins jingling", 1.2, -14), ("CashOut", ["cash register", "money counter"], "money being counted", 2.0, -14),
    ("CashPickup", ["coin pickup", "coins pick up"], "coins picked up", 1.0, -14), ("Reward", ["reward", "success fanfare"], "a short reward fanfare", 2.0, -14),
    ("LevelUp", ["level up", "achievement"], "a level up fanfare", 2.5, -14), ("XpTick", ["tick", "small blip"], "a tiny blip", 0.3, -20),
    ("CrateOpen", ["chest open", "wooden box open"], "a chest opening", 1.5, -14), ("CrateTick", ["wheel tick", "ratchet click"], "a wheel ticking", 0.3, -18),
    ("RevealCommon", ["reveal", "item reveal"], "a short reveal sting", 2.0, -14), ("RevealRare", ["magic reveal", "sparkle"], "a magical sparkle reveal", 2.0, -14),
    ("RevealEpic", ["epic reveal", "orchestral hit"], "an epic orchestral hit", 3.0, -13), ("RevealLegendary", ["legendary reveal", "triumphant fanfare"], "a triumphant fanfare", 3.5, -12),
    ("TimerTick", ["clock tick", "timer tick"], "a clock tick", 0.3, -18), ("TimerUrgent", ["countdown beep", "timer beep"], "an urgent countdown beep", 0.4, -16),
    ("PuzzleSuccess", ["success", "unlock success"], "a success chime", 1.5, -14), ("PuzzleFail", ["fail buzzer", "wrong answer"], "a failure buzzer", 1.5, -14),
    ("LockpickClick", ["lock pick", "lock click"], "a lock pin clicking", 0.4, -16), ("KeypadBeep", ["keypad beep", "button beep"], "a keypad beep", 0.3, -16),
    ("KeypadOk", ["access granted", "keypad correct"], "an access granted beep", 1.0, -16), ("KeypadWrong", ["access denied", "keypad error"], "an access denied buzz", 1.0, -16),
    ("WireCut", ["wire cut", "pliers cut"], "a wire snipped", 0.6, -16), ("HackChirp", ["computer beep", "data beep"], "a computer chirp", 0.6, -18),
    ("Hitmarker", ["hit marker", "metal tick"], "a crisp hit tick", 0.3, -16), ("Headshot", ["headshot", "metal ding"], "a sharp ding", 0.6, -14),
    ("FinisherStamp", ["impact stamp", "heavy stamp"], "a heavy stamp impact", 1.0, -12), ("WantedUp", ["police whistle", "alert stinger"], "a tense alert sting", 1.5, -14),
    ("WantedClear", ["relief chime", "all clear"], "a calm all clear chime", 1.5, -16), ("CrewRecruit", ["recruit fanfare", "hero fanfare"], "a short heroic fanfare", 2.5, -14),
    ("CrewLevelUp", ["level up chime", "power up"], "a level up chime", 2.0, -14),
]:
    slot("UI", name, q, d, ml, rms)
# ambience beds
for name, q, d in [
    ("City", ["city street ambience", "city traffic ambience"], "a busy city street"),
    ("CityFar", ["distant city ambience", "city ambience night"], "a distant city hum"),
    ("Park", ["park birds ambience", "birds park"], "birds in a park"),
    ("Bank", ["office room tone", "lobby ambience"], "a quiet indoor lobby"),
    ("Casino", ["casino ambience", "slot machines"], "a casino floor with slot machines"),
    ("Underpass", ["underground ambience", "tunnel ambience"], "a rumbling underground tunnel"),
    ("Rain", ["rain ambience", "rain on street", "rain city"], "steady rain falling on a city street"),  # (2026-12-11, the rain switch)
]:
    slot("SFX/Ambience", name, q, d, 40.0, -28, 1, "loop")

# footsteps (2026-12-10: "Apply to all SFX"): the Footsteps system's Default set, per surface; run with "Footsteps"
FOOT_MATERIALS = {
    "Carpet": ["footsteps carpet", "walking on carpet"], "Concrete": ["footsteps concrete", "walking on concrete"],
    "Dirt": ["footsteps dirt", "walking on dirt path"], "Glass": ["footsteps glass", "walking on broken glass"],
    "Grass": ["footsteps grass", "walking on grass"], "Gravel": ["footsteps gravel", "walking on gravel"],
    "Ladder": ["ladder climbing", "metal ladder steps"], "Mud": ["footsteps mud", "walking in mud"],
    "Rubber": ["footsteps rubber floor", "sneakers squeak floor"], "Sand": ["footsteps sand", "walking on sand"],
    "Slosh": ["footsteps puddle", "walking in shallow water"], "Snow": ["footsteps snow", "walking on snow"],
    "Tile": ["footsteps tile", "heels on tile floor"], "Wood": ["footsteps wood floor", "walking on wooden floor"],
    "Metal": ["footsteps metal", "walking on metal grate"],  # (the Metal_Auto, _Chainlink, _Grate and _Solid lists)
}
for mat, q in FOOT_MATERIALS.items():
    slot("SFX/Footsteps", mat + "_Step", q, f"a single footstep on {mat.lower()}", 0.45, -20, 8)
for group, (q, d) in {
    "Hard": (["jump landing concrete", "landing on hard floor"], "a person landing from a jump on a hard floor"),
    "Soft": (["jump landing grass", "landing on dirt"], "a person landing from a jump on soft ground"),
    "Wood": (["landing on wooden floor", "jump wood floor"], "a person landing from a jump on a wooden floor"),
    "Wet": (["landing in puddle", "jump splash puddle"], "a person landing in a puddle"),
}.items():
    slot("SFX/Footsteps", group + "_Land", q, d, 0.6, -18, 3)
    slot("SFX/Footsteps", group + "_Jump", ["shoe scuff", "sneaker scuff jump"] if group != "Wet" else ["water step splash", "puddle step"],
         "a shoe scuffing as someone jumps", 0.4, -22, 3)

# ------------------------------------------------------------------------------------------------ Openverse
_last = [0.0]
def search(q, kind):
    params = {"q": q, "license": "cc0,pdm,by", "page_size": "8" if kind == "one" else "6"}  # (12 / 8 at first: too slow under memory pressure)
    params["length"] = "shortest,short" if kind == "one" else "short"  # (loops: 30 s to 2 min; longer is many MB)
    key = hashlib.sha1(json.dumps(params, sort_keys=True).encode()).hexdigest()[:16]
    path = os.path.join(CACHE, "q_" + key + ".json")
    if os.path.exists(path):
        return json.load(open(path))
    wait = 0.8 - (time.time() - _last[0])
    if wait > 0:
        time.sleep(wait)
    req = urllib.request.Request(API + "?" + urllib.parse.urlencode(params), headers={"User-Agent": UA})
    for attempt in range(4):
        try:
            data = json.load(urllib.request.urlopen(req, timeout=30))
            break
        except Exception as e:
            print("  search retry", q, e, flush=True)
            time.sleep(5 * (attempt + 1))
    else:
        return []
    _last[0] = time.time()
    res = [{k: r.get(k) for k in ("id", "title", "creator", "creator_url", "license", "license_version", "license_url",
                                   "foreign_landing_url", "provider", "url", "duration", "filetype")} for r in data.get("results", [])]
    json.dump(res, open(path, "w"))
    return res


def download(r):
    ext = os.path.splitext(urllib.parse.urlparse(r["url"]).path)[1] or ".mp3"
    path = os.path.join(CACHE, r["id"] + ext)
    if not os.path.exists(path):
        try:
            req = urllib.request.Request(r["url"], headers={"User-Agent": UA})
            data = urllib.request.urlopen(req, timeout=25).read()
            if len(data) > 25_000_000:
                return None
            open(path, "wb").write(data)
        except Exception as e:
            print("  download failed", r["id"], e, flush=True)
            return None
    return path


def load(path):
    try:
        x, sr = sf.read(path, always_2d=True)
    except Exception:
        import subprocess, tempfile
        tmp = tempfile.mktemp(suffix=".wav")
        if subprocess.run(["ffmpeg", "-v", "quiet", "-y", "-i", path, "-ac", "2", "-ar", str(SR), tmp]).returncode:
            return None
        x, sr = sf.read(tmp, always_2d=True)
        os.remove(tmp)
    if sr != SR:
        x = soxr.resample(x, sr, SR)
    return x

# ------------------------------------------------------------------------------------------------ cutting
def env_db(m, frame=0.005):
    w = int(SR * frame)
    n = len(m) // w
    e = np.sqrt(np.mean(m[: n * w].reshape(n, w) ** 2, axis=1))
    return 20 * np.log10(e + 1e-9), w


def cuts(x, maxlen, kind):
    """(start, end) sample ranges: single events from their onsets, or for a loop one long stretch."""
    m = x.mean(axis=1)
    if kind == "loop":
        n = min(len(m), int(SR * maxlen))
        start = max(0, (len(m) - n) // 2)
        return [(start, start + n)] if n > SR * min(3.0, maxlen * 0.5) else []
    e, w = env_db(m)
    floor, peak = np.percentile(e, 10), e.max()
    if peak - floor < 12:
        return []
    on, out, quiet = floor + max(12, (peak - floor) * 0.45), [], 0
    i = 0
    while i < len(e) and len(out) < MAX_CUTS:
        if e[i] < floor + 8:
            quiet += 1
        elif e[i] >= on and quiet >= 4:
            s = max(0, i - 2)
            j, top = s, e[s]
            limit = min(len(e), s + int(maxlen / 0.005))
            k = s + 1
            while k < limit:
                top = max(top, e[k])
                if e[k] < top - 45 or (k > s + 20 and e[k] >= on and e[k - 1] < floor + 8):
                    break
                k += 1
            if (k - s) * 0.005 >= 0.05:
                out.append((s * w, min(len(m), k * w)))
            i, quiet = k, 0
            continue
        else:
            quiet = 0 if e[i] >= floor + 8 else quiet
        i += 1
    if not out and len(m) <= SR * maxlen:
        out.append((0, len(m)))
    return out


def finish(x, rms_db, kind, peak_db=-1.0):
    m = x.mean(axis=1) if kind != "loop" else x
    if kind == "loop":
        n = int(SR * 0.5)
        head, tail = m[:n], m[-n:]
        w = np.linspace(0, 1, n)[:, None]
        m = np.concatenate([m[n:-n], tail * (1 - w) + head * w])
    else:
        a = np.abs(m)
        keep = np.nonzero(a > a.max() * 10 ** (-50 / 20))[0]
        m = m[keep[0] : keep[-1] + int(SR * 0.02)] if len(keep) else m
        f = int(SR * 0.003)
        m[:f] *= np.linspace(0, 1, f)
        f = int(SR * min(0.05, len(m) / SR * 0.2))
        m[-f:] *= np.linspace(1, 0, f)
    loud = m[np.abs(m) > np.abs(m).max() * 0.1]
    g = min(10 ** (rms_db / 20) / (np.sqrt(np.mean(loud ** 2)) + 1e-9), 10 ** (peak_db / 20) / (np.abs(m).max() + 1e-9))
    return m * g

# ------------------------------------------------------------------------------------------------ choosing
def candidates(s):
    seen, out = set(json.load(open(EXCLUDE_PATH)) if os.path.exists(EXCLUDE_PATH) else []), []
    for q in s["queries"]:
        for r in search(q, s["kind"]):
            if r["id"] in seen or not r.get("url"):
                continue
            if s["kind"] == "one" and r.get("duration") and r["duration"] > 30000:
                continue
            if s["kind"] == "loop" and (not r.get("duration") or r["duration"] > 120000):
                continue  # (long recordings are many MB: slow to fetch on this connection)
            seen.add(r["id"])
            path = download(r)
            x = path and load(path)
            if x is None or len(x) < SR * 0.05:
                continue
            for n, (a, b) in enumerate(cuts(x, s["maxlen"], s["kind"])):
                cp = os.path.join(CUTS, f"{r['id']}_{n}_{s['kind']}{int(s['maxlen'] * 10)}.wav")
                if not os.path.exists(cp):
                    sf.write(cp, x[a:b], SR, subtype="PCM_16")
                out.append((cp, r))
    return out


def rank(paths, desc):
    from earshot.search import rank as er
    res = er(paths, desc)["results"]
    return {r["path"]: r["z"] for r in res if not r["near_silent"]}


CREDITS_PATH = os.path.join(OV, "credits.json")
REPORT_PATH = os.path.join(OV, "chosen.json")


def credit(r):
    return {k: r.get(k) for k in ("id", "title", "creator", "creator_url", "license", "license_version", "license_url",
                                   "foreign_landing_url", "provider")}


def choose(s, credits, report):
    cands = candidates(s)
    if not cands:
        report[s["name"]] = {"kept": "no candidates"}
        print(f"KEPT {s['name']}: no candidates", flush=True)
        return []
    z = rank([c[0] for c in cands], s["desc"])
    order = sorted((c for c in cands if c[0] in z), key=lambda c: -z[c[0]])
    picked, used = [], set()
    for c in order:  # different recordings first
        if len(picked) < s["takes"] and c[1]["id"] not in used and z[c[0]] >= MIN_Z:
            picked.append(c); used.add(c[1]["id"])
    for c in order:
        if len(picked) < s["takes"] and c not in picked and z[c[0]] >= MIN_Z:
            picked.append(c)
    if not picked:
        best = order[0] if order else None
        report[s["name"]] = {"kept": f"best z {z[best[0]]:.2f}" if best else "unranked"}
        print(f"KEPT {s['name']}: best z {z[best[0]]:.2f}" if best else f"KEPT {s['name']}", flush=True)
        return []
    report[s["name"]] = {"z": [round(z[c[0]], 2) for c in picked], "from": [c[1]["id"] for c in picked]}
    for c in picked:
        credits[c[1]["id"]] = credit(c[1])
    print(f"OK   {s['name']}: z {[round(z[c[0]], 2) for c in picked]} {[c[1]['title'][:30] for c in picked]}", flush=True)
    return picked


def write(s, picked):
    folder = os.path.join(HERE, s["folder"])
    os.makedirs(folder, exist_ok=True)
    for i, (cp, r) in enumerate(picked, 1):
        x, _ = sf.read(cp, always_2d=True)
        y = finish(x, s["rms"], s["kind"])
        name = s["name"] if s["takes"] == 1 else f"{s['name']}{i}"
        if s["folder"] == "SFX/Weapons" and s["takes"] > 1:  # Knife_Hit -> Knife_Hit1, Knife_Swing -> Knife_Swing1
            name = f"{s['name']}{i}"
        sf.write(os.path.join(folder, name + ".wav"), y, SR, subtype="PCM_16")

# ------------------------------------------------------------------------------------------------ the guns
def guns(credits, report):
    man = json.load(open(os.path.join(HERE, "SFX", "Weapons", "manifest.json")))
    by_class = {}
    for gun, cls in man["classes"].items():
        by_class.setdefault(cls, []).append(gun)
    slug = lambda n: "".join(c for c in n.title() if c.isalnum())
    for cls, gunlist in by_class.items():
        if "best" in report.get("gun " + cls, {}):
            continue  # (done on an earlier run)
        qs, desc = GUN_QUERIES[cls]
        s = dict(name="gun " + cls, queries=qs, desc=desc, maxlen=1.6, kind="one")
        cands = candidates(s)
        z = rank([c[0] for c in cands], desc) if cands else {}
        good = [c for c in cands if z.get(c[0], -9) >= MIN_Z]
        if not good:
            report["gun " + cls] = {"kept": "no match"}
            print(f"KEPT gun {cls}", flush=True)
            continue
        files = {}
        for c in sorted(good, key=lambda c: -z[c[0]]):
            files.setdefault(c[1]["id"], []).append(c)
        recs = list(files.values())
        report["gun " + cls] = {"recordings": len(recs), "cuts": len(good), "best": round(max(z[c[0]] for c in good), 2)}
        print(f"OK   gun {cls}: {len(recs)} recordings, {len(good)} cuts, best z {report['gun ' + cls]['best']}", flush=True)
        for gi, gun in enumerate(gunlist):
            rec = recs[gi % len(recs)]
            pitch = 1 + 0.05 * ((gi // len(recs)) % 3) * (-1 if gi % 2 else 1)  # a reused recording, its own pitch
            for t in range(3):
                cp, r = rec[t % len(rec)]
                credits[r["id"]] = credit(r)
                x, _ = sf.read(cp, always_2d=True)
                if pitch != 1:
                    x = soxr.resample(x, SR, int(SR / pitch))
                y = finish(x, -16 if cls == "Suppressed" else -12, "one")
                sf.write(os.path.join(HERE, "SFX", "Weapons", f"{slug(gun)}_Shot{t + 1}.wav"), y, SR, subtype="PCM_16")


def main(only):
    for d in (CACHE, CUTS):
        os.makedirs(d, exist_ok=True)
    credits = json.load(open(CREDITS_PATH)) if os.path.exists(CREDITS_PATH) else {}
    report = json.load(open(REPORT_PATH)) if os.path.exists(REPORT_PATH) else {}
    if not only or "guns" in only:
        guns(credits, report)
        json.dump(credits, open(CREDITS_PATH, "w"), indent=1, sort_keys=True)
        json.dump(report, open(REPORT_PATH, "w"), indent=1, sort_keys=True)
    for name, s in S.items():
        if only and not any(name.startswith(o) or s["folder"].endswith(o) for o in only):
            continue
        if s["folder"] == "SFX/Footsteps" and not (only and "Footsteps" in only):
            continue  # (asked for by name only)
        if "z" in report.get(name, {}) and "--again" not in only:
            continue  # (chosen on an earlier run)
        picked = choose(s, credits, report)
        if picked:
            write(s, picked)
        json.dump(credits, open(CREDITS_PATH, "w"), indent=1, sort_keys=True)
        json.dump(report, open(REPORT_PATH, "w"), indent=1, sort_keys=True)
    print("DONE", sum(1 for v in report.values() if "kept" not in v), "chosen,", sum(1 for v in report.values() if "kept" in v), "kept")


if __name__ == "__main__":
    main(sys.argv[1:])
