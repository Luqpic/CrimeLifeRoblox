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
    "PistolLight": (["pistol gunshot", "9mm pistol shot", "handgun shot", "glock gunshot", "beretta pistol shot",
                     "pistol shot single", "1911 pistol shot", "handgun firing"], "a single pistol gunshot"),
    "PistolHeavy": (["revolver gunshot", "magnum revolver shot", "44 magnum", "357 magnum shot", "desert eagle shot",
                     "revolver shot single"], "a single loud revolver gunshot"),
    "PistolAuto": (["machine pistol", "uzi gunshot", "uzi firing", "mac 10 firing", "automatic pistol", "submachine gun firing",
                    "smg burst"], "a single submachine gun shot"),
    "Suppressed": (["silenced pistol", "suppressed gunshot", "silencer gun", "suppressed rifle", "silenced shot"],
                   "a silenced pistol shot"),
    "SMG": (["submachine gun single shot", "mp5 gunshot", "smg shot", "submachine gun firing", "thompson submachine gun",
             "smg burst", "mp40", "ppsh"], "a single submachine gun shot"),
    "Rifle": (["assault rifle gunshot", "ak47 shot", "rifle gunshot", "m16 rifle shot", "ar15 gunshot",
               "assault rifle single shot", "ak47 firing", "m4 carbine shot", "rifle shot", "rifle firing", "military rifle",
               "rifle single shot", "gunshot rifle"], "a single assault rifle gunshot"),
    "Battle": (["rifle shot outdoor", "sniper rifle shot", "hunting rifle gunshot", "308 rifle shot", "bolt action rifle shot",
                "m14 rifle", "large caliber rifle", "30-06 rifle", "sniper shot", "rifle fire", "308 gunshot"],
               "a single powerful rifle gunshot"),
    "LMG": (["machine gun shot", "heavy machine gun", "m249", "machine gun firing", "m60 machine gun"],
            "a single heavy machine gun shot"),
    "Shotgun": (["shotgun blast", "shotgun gunshot", "12 gauge shotgun", "shotgun shot", "shotgun firing", "pump shotgun shot",
                 "double barrel shotgun", "shotgun fire outdoor", "12 gauge"], "a single shotgun blast"),
}
# What a recording's uploader called it decides its class (2026-12-11 night; developer: "some shotgun sounded like rifle
# and some vice versa"). CLAP alone had let a 9mm pistol, a machine gun, two bullet impacts and a silenced shot into the
# shotgun pool. A title that names a gun type must name this class's type and no other; a generic title ("Gunshot001")
# falls back to the tags, which must then name exactly a compatible type.
GUN_TYPES = {
    "shotgun": r"shotgun|\bshot gun\b|12.?ga|gauge|guage|buckshot|double.?barrel",
    "pistol": r"pistol|handgun|hand gun|\b9 ?mm\b|glock|beretta|barreta|\bm9\b|1911|sidearm|\bpb\b",
    "revolver": r"revolver|magnum|357|\b44\b|desert eagle|deagle",
    "smg": r"\bsmg\b|submachine|sub-machine|mp5|mp-5|thompson|ppsh|grease ?gun|\buzi\b|mac-?10|mp40|\bp90\b",
    "rifle": r"rifle|ak-?47|\bakm\b|m16|\bm4\b|ar-?15|carbine|kalash|\bsks\b|30-30|sniper|\bfal\b|\bg3\b|\bm14\b",
    "lmg": r"(?<!sub)(?<!sub-)machine.?gun|\blmg\b|m249|\bm60\b|minigun|gatling|auto-?cannon",
    "silenced": r"silenc|suppress",
}
GUN_RULE = {  # class: (the type it must name, the types it may also name)
    "PistolLight": ("pistol", {"pistol"}), "PistolHeavy": ("revolver", {"revolver", "pistol"}),
    "PistolAuto": ("smg", {"smg", "pistol"}), "Suppressed": ("silenced", {"silenced", "pistol", "smg", "rifle"}),
    "SMG": ("smg", {"smg"}), "Rifle": ("rifle", {"rifle"}), "Battle": ("rifle", {"rifle"}), "LMG": ("lmg", {"lmg"}),
    "Shotgun": ("shotgun", {"shotgun"}),
}
GUN_BAD_TITLE = (r"reload|magazine|\bmag\b|cock|rack|slide|\bbolt\b(?! ?action)|chamber|click|\bdry\b|empty|impact|ricochet|"
                 r"whiz|fly-?by|casing|shell (drop|load|insert)|loading|holster|\bdraw|handling|foley|airsoft|air ?(gun|rifle|pistol)|"
                 r"\bbb\b|toy|cap gun|nerf|laser|blaster|sci-?fi|8-?bit|retro|cartoon|battle|\bwar\b|firefight|gunfight|ambien|"
                 r"distant|far away|crowd|scene|firework|starter|flare|nail gun|stapler|identify|\.22|\b22\b|22lr|headshot|"
                 r"blood|gore|flesh|body hit|shootout|shooting range|switch|selector")
GUN_BAD_TAGS = (r"silenc|suppress|battle|\bwar\b|impact|ricochet|reload|flare|toy|airsoft|air-?gun|cartoon|8-?bit|headshot|"
                r"blood|gore|flesh")


def gun_label_ok(cls, title, tags):
    must, may = GUN_RULE[cls]
    t, g = (title or "").lower(), " | ".join(tags or []).lower()
    if re.search(GUN_BAD_TITLE, t):
        return False
    named = {k for k, rx in GUN_TYPES.items() if re.search(rx, t)}
    if not named:  # a generic title: the tags decide
        if cls != "Suppressed" and re.search(GUN_BAD_TAGS, g):
            return False
        named = {k for k, rx in GUN_TYPES.items() if re.search(rx, g)}
    return must in named and named <= may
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
def search(q, kind, page_size=None):
    params = {"q": q, "license": "cc0,pdm,by", "page_size": str(page_size) if page_size else ("8" if kind == "one" else "6")}  # (12 / 8 at first: too slow under memory pressure)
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
                                   "foreign_landing_url", "provider", "url", "duration", "filetype")}
           | {"tags": [t.get("name", "") for t in r.get("tags") or []]} for r in data.get("results", [])]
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

# ------------------------------------------------------------------------------------------------ mastering
# Sharper and punchier shots and hits (2026-12-12; developer: "add sharpness to the sound since it sounds muffled, and I
# need that impact sound to simulate a stronger feedback"; pickers "Both" (the shot's punch and the hit feedback),
# "Clear but natural"). Sharpness: the boxy low-mids down, presence and air up, a harder attack. Punch: a short
# sub-bass thump (a falling sine) under the onset. Gentle saturation, then finish() levels as before.
from scipy.signal import lfilter


def _biquad(kind, f, db, q=0.71):
    """RBJ cookbook peaking / low-shelf / high-shelf filter coefficients at SR."""
    a, w = 10 ** (db / 40), 2 * np.pi * f / SR
    cw, al = np.cos(w), np.sin(w) / (2 * q)
    if kind == "peak":
        b = [1 + al * a, -2 * cw, 1 - al * a]; den = [1 + al / a, -2 * cw, 1 - al / a]
    else:
        sq = 2 * np.sqrt(a) * al
        if kind == "low":
            b = [a * ((a + 1) - (a - 1) * cw + sq), 2 * a * ((a - 1) - (a + 1) * cw), a * ((a + 1) - (a - 1) * cw - sq)]
            den = [(a + 1) + (a - 1) * cw + sq, -2 * ((a - 1) + (a + 1) * cw), (a + 1) + (a - 1) * cw - sq]
        else:
            b = [a * ((a + 1) + (a - 1) * cw + sq), -2 * a * ((a - 1) + (a + 1) * cw), a * ((a + 1) + (a - 1) * cw - sq)]
            den = [(a + 1) - (a - 1) * cw + sq, 2 * ((a - 1) - (a + 1) * cw), (a + 1) - (a - 1) * cw - sq]
    return np.array(b) / den[0], np.array(den) / den[0]


def _eq(m, bands):
    for kind, f, db, *q in bands:
        b, a = _biquad(kind, f, db, *(q or [0.71]))
        m = lfilter(b, a, m)
    return m


def _follow(m, attack_ms, release_ms):
    """A peak envelope follower."""
    at, rt = np.exp(-1 / (SR * attack_ms / 1000)), np.exp(-1 / (SR * release_ms / 1000))
    out, e = np.empty(len(m)), 0.0
    for i, v in enumerate(np.abs(m)):
        e = (at if v > e else rt) * e + (1 - (at if v > e else rt)) * v
        out[i] = e
    return out


def _attack(m, db):
    """Transient shaper: up to db more on the attack (a fast envelope ahead of a slow one)."""
    if db <= 0:
        return m
    fast, slow = _follow(m, 0.3, 8), _follow(m, 12, 80)
    g = np.clip(fast / (slow + 1e-9), 1, 10 ** (db / 20))
    return m * g


def _thump(n, f0, f1, ms, db, peak):
    """A falling sine (f0 to f1 Hz) with a fast decay: the felt punch under a shot or a hit."""
    t = np.arange(int(SR * ms / 1000 * 2.5)) / SR
    f = f1 + (f0 - f1) * np.exp(-t / (ms / 1000 / 2))
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (ms / 1000))
    y[: int(SR * 0.002)] *= np.linspace(0, 1, int(SR * 0.002))
    out = np.zeros(n)
    k = min(n, len(y))
    out[:k] = y[:k] * peak * 10 ** (db / 20)
    return out


# class: (thump f0, f1 Hz, decay ms, level dB under the shot's peak, attack dB, presence dB at 3.5 kHz, air dB over 5 kHz)
# Tuned by measurement (2026-12-12): a thump at -6 dB doubled the low end sevenfold and, levelled to the same loudness,
# pushed the crack down (darker, not sharper). These settings raise the share over 3 kHz in every file (0.08 to about
# 0.2) and roughly double the 40-120 Hz punch.
GUN_MASTER = {
    "Shotgun": (110, 42, 90, -14, 6, 5, 4), "Battle": (100, 45, 72, -15, 6, 5, 4), "LMG": (100, 45, 66, -16, 6, 5, 4),
    "Rifle": (120, 50, 54, -17, 6, 5, 4), "PistolHeavy": (110, 48, 60, -16, 6, 5, 4), "PistolLight": (140, 60, 36, -19, 6, 5, 4),
    "PistolAuto": (140, 60, 33, -20, 6, 5, 4), "SMG": (140, 60, 33, -20, 6, 5, 4), "Suppressed": (120, 55, 30, -24, 3, 3, 2),
}
GUN_RMS = {"Suppressed": -14.5}  # the rest -10.5 (was -12): 1.5 dB more felt impact, peaks still under -1 dB


def master(x, thump, attack_db, presence_db, air_db, mud_db=-4.0):
    m = x.mean(axis=1) if x.ndim > 1 else x
    m = _eq(m, [("peak", 350, mud_db, 1.0), ("peak", 3500, presence_db, 0.8), ("high", 5000, air_db), ("low", 90, 1.5)])
    m = _attack(m, attack_db)
    a = np.abs(m)
    onset = int(np.argmax(a > a.max() * 0.3))
    if thump:
        m = m + np.concatenate([np.zeros(onset), _thump(len(m) - onset, *thump, a.max())])
    m = np.tanh(1.6 * m / (np.abs(m).max() + 1e-9)) / np.tanh(1.6)  # gentle saturation: denser, the peaks rounded
    return m[:, None]


def master_gun(x, cls):
    f0, f1, ms, db, att, pres, air = GUN_MASTER[cls]
    return master(x, (f0, f1, ms, db), att, pres, air)


def gun_rms(cls):
    return GUN_RMS.get(cls, -10.5)


# hit feedback slots: (thump or None, attack dB, presence dB, air dB)
HIT_MASTER = {"Hitmarker": (None, 5, 5, 4), "Headshot": ((150, 70, 35, -16), 4, 4, 4), "BodyHit": ((95, 40, 70, -12), 6, 4, 3)}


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
        if s["name"] in HIT_MASTER:
            x = master(x, *HIT_MASTER[s["name"]])
        y = finish(x, s["rms"], s["kind"])
        name = s["name"] if s["takes"] == 1 else f"{s['name']}{i}"
        if s["folder"] == "SFX/Weapons" and s["takes"] > 1:  # Knife_Hit -> Knife_Hit1, Knife_Swing -> Knife_Swing1
            name = f"{s['name']}{i}"
        sf.write(os.path.join(folder, name + ".wav"), y, SR, subtype="PCM_16")

# ------------------------------------------------------------------------------------------------ the guns
# Round 2 (2026-12-11 night; developer: "some shotgun sounded like rifle and some vice versa, recheck and redo for those
# that sound weird and unsuitable"; picker "Fix wrong ones + 3 varied shots"). Each class's pool is only recordings
# labelled as that gun type (gun_label_ok); CLAP ranks their cuts. A gun whose recording passes the label rule and is
# its own keeps it; the rest take the best unused recording of their class. Every gun's three shots are three different
# cuts of its ONE recording (the same gun, natural variation; pitch variants only if it has fewer than three), and no
# recording serves two guns. OV/gun_sources.json says where each gun's sound came from.
GUN_SOURCES = os.path.join(OV, "gun_sources.json")
GUN_POOL_RECS = 40  # labelled recordings per class at most
GUN_TAKE_Z = 1.0  # a 2nd or 3rd shot from the gun's own recording needs only this (the label already vouches for it)


def gun_cuts(rid, path):
    x = path and load(path)
    if x is None or len(x) < SR * 0.05:
        return []
    out = []
    for n, (a, b) in enumerate(cuts(x, 1.6, "one")):
        cp = os.path.join(CUTS, f"{rid}_{n}_one16.wav")
        if not os.path.exists(cp):
            sf.write(cp, x[a:b], SR, subtype="PCM_16")
        if (b - a) >= SR * 0.12:
            out.append(cp)
    return out


def gun_family(r):
    """One recording session: the same uploader and title stem ("M16 Single Shot 1" and "... 5", "Coachgun_Fire2_dv")."""
    t = re.sub(r"\.(wav|mp3|flac|aif+|ogg)$", "", (r.get("title") or "").lower())
    words = [w for w in re.sub(r"[\W_\d]+", " ", t).split() if len(w) > 1 and w not in ("dv", "take")][:3]
    return ((r.get("creator") or "").lower(), " ".join(words))


def gun_pool(cls, exclude):
    recs, seen = {}, set()
    must = GUN_RULE[cls][0]  # (every class of the same type searches together: Rifle with Battle, SMG with PistolAuto)
    queries = [q for c, (qs, _) in GUN_QUERIES.items() if GUN_RULE[c][0] == must for q in qs]
    for q in dict.fromkeys(queries):
        for r in search(q, "one", page_size=20):
            if r["id"] in seen or r["id"] in exclude or not r.get("url") or (r.get("duration") or 0) > 30000:
                continue
            seen.add(r["id"])
            if gun_label_ok(cls, r["title"], r.get("tags")):
                recs[r["id"]] = r
        if len(recs) >= GUN_POOL_RECS:
            break
    return recs


def guns(credits, report):
    import glob
    man = json.load(open(os.path.join(HERE, "SFX", "Weapons", "manifest.json")))["classes"]
    prev_path = GUN_SOURCES if os.path.exists(GUN_SOURCES) else os.path.join(OV, "gun_sources_before.json")
    prev = json.load(open(prev_path))
    exclude = set(json.load(open(EXCLUDE_PATH))) if os.path.exists(EXCLUDE_PATH) else set()
    slug = lambda n: "".join(c for c in n.title() if c.isalnum())
    # who keeps their recording: labelled as its class, and the first gun on it
    keep, used = {}, set()
    for gun, cls in man.items():
        b = prev.get(gun) or {}
        if b.get("id") and b["id"] not in used and gun_label_ok(cls, b.get("title"), b.get("tags")):
            keep[gun] = b
            used.add(b["id"])
    fams_used = {gun_family({"title": b.get("title"), "creator": (credits.get(b["id"]) or {}).get("creator")})
                 for b in keep.values()}  # a new gun takes a session no other gun plays, while there is one
    # 1. each class's pool, its cuts ranked against the class's description
    pools, by_recs = {}, {}
    for cls in dict.fromkeys(man.values()):
        gunlist = [g for g, c in man.items() if c == cls]
        pool = gun_pool(cls, exclude)
        for g in gunlist:  # a kept recording is in the pool even if today's search did not find it
            if g in keep and keep[g]["id"] not in pool:
                pool[keep[g]["id"]] = {"id": keep[g]["id"], "title": keep[g].get("title"), "tags": keep[g].get("tags")}
        for rid, r in pool.items():
            if not r.get("creator") and rid in credits:
                r["creator"] = credits[rid].get("creator")
        cutmap = {}
        for rid, r in pool.items():
            path = (glob.glob(os.path.join(CACHE, rid + ".*")) or [None])[0] or (r.get("url") and download(r))
            for cp in gun_cuts(rid, path):
                cutmap[cp] = rid
        z = rank(list(cutmap), GUN_QUERIES[cls][1]) if cutmap else {}
        by_rec = {}
        for cp, rid in cutmap.items():
            if z.get(cp, -9) >= GUN_TAKE_Z:
                by_rec.setdefault(rid, []).append((z[cp], cp))
        for v in by_rec.values():
            v.sort(reverse=True)
        pools[cls], by_recs[cls] = pool, by_rec
        print(f"OK   gun {cls}: {len(pool)} labelled recordings, {len(by_rec)} usable", flush=True)

    # 2. every gun's own recording first (the kept, then the best free one of its class, a session no gun plays first),
    #    so variety never costs a gun its right sound
    plan = {}
    for gun, cls in man.items():
        if gun in keep and keep[gun]["id"] in by_recs[cls]:
            plan[gun] = (keep[gun]["id"], True)
    for gun, cls in man.items():
        if gun in plan:
            continue
        pool, by_rec = pools[cls], by_recs[cls]
        score = lambda rid: sum(t[0] for t in by_rec[rid][:3]) / min(3, len(by_rec[rid]))
        free = [rid for rid, v in by_rec.items() if v[0][0] >= MIN_Z and rid not in used]
        free.sort(key=lambda rid: (gun_family(pool[rid]) in fams_used, -score(rid)))
        if free:
            plan[gun] = (free[0], False)
            used.add(free[0])
            fams_used.add(gun_family(pool[free[0]]))

    # 3. three shots each: its recording's cuts, then the same session's recordings no gun plays, then +-4 % pitch
    out = {}
    for gun, cls in man.items():
        if gun not in plan:
            out[gun] = {"class": cls, "kept": "no labelled recording left: file unchanged"}
            print(f"KEPT gun {gun}: no labelled recording left", flush=True)
            continue
        pool, by_rec = pools[cls], by_recs[cls]
        rid, kept = plan[gun]
        r = pool[rid]
        takes = [(zz, cp, 1.0, rid) for zz, cp in by_rec[rid][:3]]
        sibs = [x for x in by_rec if x not in used and gun_family(pool[x]) == gun_family(r)]
        for sib in sorted(sibs, key=lambda x: -by_rec[x][0][0])[: 3 - len(takes)]:
            used.add(sib)
            takes.append((by_rec[sib][0][0], by_rec[sib][0][1], 1.0, sib))
        for pitch in (0.96, 1.04)[: 3 - len(takes)]:
            takes.append((takes[0][0], takes[0][1], pitch, rid))
        for t, (zz, cp, pitch, src) in enumerate(takes):
            x, _ = sf.read(cp, always_2d=True)
            if pitch != 1:
                x = soxr.resample(x, SR, int(SR / pitch))
            y = finish(master_gun(x, cls), gun_rms(cls), "one")
            sf.write(os.path.join(HERE, "SFX", "Weapons", f"{slug(gun)}_Shot{t + 1}.wav"), y, SR, subtype="PCM_16")
            if pool[src].get("url"):
                credits[src] = credit(pool[src])
        shared = [g for g, (o, _) in plan.items() if g != gun and gun_family(pools[man[g]][o]) == gun_family(r)]
        out[gun] = {"class": cls, "id": rid, "title": r.get("title"), "creator": r.get("creator"), "tags": r.get("tags"),
                    "kept": kept, "session_shared_with": shared,
                    "takes": [{"source": src, "title": pool[src].get("title"), "cut": os.path.basename(cp),
                               "z": round(zz, 2), "pitch": pitch} for zz, cp, pitch, src in takes]}
        kinds = "".join("s" if k == 0 else ("c" if p == 1 and src == rid else ("f" if p == 1 else "p"))
                        for k, (_, _, p, src) in enumerate(takes))
        print(f"     {gun:20} {'kept' if kept else 'NEW '} {str(r.get('title'))[:46]:46} takes {kinds} z {takes[0][0]:.1f}"
              + (f"  (session also: {', '.join(shared)})" if shared else ""), flush=True)
    json.dump(out, open(GUN_SOURCES, "w"), indent=1)
    report["guns"] = {"round": 2, "kept": sum(1 for v in out.values() if v.get("kept") is True),
                      "new": sum(1 for v in out.values() if v.get("kept") is False)}


def gun_remaster():
    """Every gun's three shots again from OV/gun_sources.json's takes (the same cuts and pitches), mastered."""
    man = json.load(open(os.path.join(HERE, "SFX", "Weapons", "manifest.json")))["classes"]
    slug = lambda n: "".join(c for c in n.title() if c.isalnum())
    for gun, v in json.load(open(GUN_SOURCES)).items():
        for t, tk in enumerate(v.get("takes", [])):
            x, _ = sf.read(os.path.join(CUTS, tk["cut"]), always_2d=True)
            if tk["pitch"] != 1:
                x = soxr.resample(x, SR, int(SR / tk["pitch"]))
            cls = man[gun]
            y = finish(master_gun(x, cls), gun_rms(cls), "one")
            sf.write(os.path.join(HERE, "SFX", "Weapons", f"{slug(gun)}_Shot{t + 1}.wav"), y, SR, subtype="PCM_16")
        print("REMASTERED", gun, flush=True)


def main(only):
    for d in (CACHE, CUTS):
        os.makedirs(d, exist_ok=True)
    credits = json.load(open(CREDITS_PATH)) if os.path.exists(CREDITS_PATH) else {}
    report = json.load(open(REPORT_PATH)) if os.path.exists(REPORT_PATH) else {}
    if "guns-remaster" in only:
        return gun_remaster()
    if ("guns" in only) or (not only and not os.path.exists(GUN_SOURCES)):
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
