# Writes the Footsteps system's Default set (ReplicatedStorage.Modules.FootstepModule.{Footsteps,Landing,Jumping}.Default,
# CityScripts mirror) from the Openverse footsteps (2026-12-10, openverse.py "Footsteps"; ids in ids.json as
# "SFX/Footsteps/<Name>"): each surface's list becomes its new steps; landings and jumps by kind of ground. A surface
# with nothing new keeps its list; Bass (the low layer under every step) is kept.
# usage: python3 foot_luau.py   (after upload_audio.py 4998611 SFX/Footsteps)
import json, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
MIRROR = os.path.join(HERE, "..", "..", "CityScripts")
ids = json.load(open(os.path.join(HERE, "ids.json")))
GROUND = {  # a surface's landing and jump sounds
    "Hard": ["Carpet", "Concrete", "Glass", "Ladder", "Rubber", "Tile", "Metal_Auto", "Metal_Chainlink", "Metal_Grate", "Metal_Solid"],
    "Soft": ["Dirt", "Grass", "Gravel", "Mud", "Sand", "Snow"],
    "Wood": ["Wood"],
    "Wet": ["Slosh"],
}


def takes(prefix):
    out, i = [], 1
    while f"SFX/Footsteps/{prefix}{i}" in ids:
        out.append(ids[f"SFX/Footsteps/{prefix}{i}"])
        i += 1
    return out


def rewrite(kind, lists):
    path = os.path.join(MIRROR, f"ReplicatedStorage.Modules.FootstepModule.{kind}.Default.luau")
    s = open(path).read()
    done = 0
    for material, new in lists.items():
        if len(new) < 2:
            continue  # (one take is too little variety: the old list stays)
        pat = re.compile(r'(\["' + re.escape(material) + r'"\]\s*=\s*\{)[^}]*(\})')
        body = "\n" + "".join(f'\t\t"{x}",\n' for x in new) + "\t"
        s, n = pat.subn(lambda m: m.group(1) + body + m.group(2), s, count=1)
        done += n
    if "Openverse" not in s:
        s = s.replace("Default.SoundIds = {", "-- (2026-12-10: the surfaces' sounds from Openverse, Art/Audio/foot_luau.py; Bass kept)\nDefault.SoundIds = {", 1)
    open(path, "w").write(s)
    print(kind, done, "lists")


steps = {}
for material in ["Carpet", "Concrete", "Dirt", "Glass", "Grass", "Gravel", "Ladder", "Mud", "Rubber", "Sand", "Slosh", "Snow", "Tile", "Wood"]:
    steps[material] = takes(f"{material}_Step")
for m in ["Metal_Auto", "Metal_Chainlink", "Metal_Grate", "Metal_Solid"]:
    steps[m] = takes("Metal_Step")
rewrite("Footsteps", steps)
for kind, part in (("Landing", "_Land"), ("Jumping", "_Jump")):
    lists = {}
    for group, materials in GROUND.items():
        new = takes(group + part)
        for m in materials:
            lists[m] = new
    rewrite(kind, lists)
