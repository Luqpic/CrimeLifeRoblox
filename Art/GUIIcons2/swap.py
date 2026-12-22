"""Put the new icons into the game: rewrites the repo mirrors and prints swap.luau for Studio's Edit (same edits, plus the saved GUI objects).
Re-runnable: only names in roblox_ids.json move, so late icons (Range, Engine ...) go in by running it again. Undo: Art/GUIIcons/roblox_ids.json holds the old ids.
usage: python3 swap.py   (after the uploads are written to roblox_ids.json: {"Store": "rbxassetid://..."})"""
import json, os, re
HERE = os.path.dirname(os.path.abspath(__file__)); CITY = HERE + "/../../CityScripts/"
new = json.load(open(HERE + "/roblox_ids.json"))
old = {k[4:]: v for k, v in json.load(open(HERE + "/../GUIIcons/roblox_ids.json")).items()}
old["Store"] = "rbxassetid://96716975603193"                       # its cart never rendered; the cash stack stood in for it
icons = CITY + "ReplicatedStorage.UI.Icons.luau"
table = dict(re.findall(r'\n\t(\w+) = "(rbxassetid://\d+)"', open(icons).read())) | new
table = {n: i for n, i in table.items() if not n.startswith("Mascot") and n != "Logo"}
head = '''--!strict
-- The GUI icons (2026-12-22, "Midnight Candy" set: low poly like the gun icons, thick ink outline, the new GUI's colours).
-- One Google Flow image per icon (Nano Banana 3, the last 17 with 2.1); prompts, cut-outs and ids in Art/GUIIcons2 (the 2026-12-01 set's ids stay
-- in Art/GUIIcons/roblox_ids.json). Name -> image. Placed through UI.IconFx, which also makes them move.
return {
'''
def line(n): return f'\t{n} = "{table[n]}",' + ("" if n in new else " -- the 2026-12-01 picture until its new one is made")
ICONS_SRC = head + "\n".join(line(n) for n in sorted(table)) + "\n}\n"
# (script, old text, new text): the text side of each swap, applied only when the icon it needs is in.
E = []
def edit(script, a, b, needs):
    if needs in new: E.append((script, a, b))
for key, was, now in [("Follow", "Getaway", "CrewFollow"), ("Hold", "Map", "CrewHold"), ("StayOut", "EyeClosed", "CrewPassive"), ("Police", "PlayerCard", "CrewPolice"),
                      ("Weakest", "Bullet", "CrewWeakest"), ("Protect", "Friends", "CrewProtect"), ("Own", "Melee", "CrewSignature"), ("Fire", "Duffel", "CrewFire")]:
    edit("ReplicatedStorage.Crew.Config", f'\t{key} = {{ icon = "{was}"', f'\t{key} = {{ icon = "{now}"', now)
for key, was, now in [("speed", "Sprint", "SwingSpeed"), ("reach", "Melee", "Reach"), ("knockback", "Getaway", "Knockback"), ("bleed", "Spray", "Bleed"), ("stun", "Timer", "Stun"),
                      ("fireRate", "SMG", "FireRate"), ("range", "Sniper", "Range")]:
    n = {"fireRate": "FIRE RATE"}.get(key, key.upper())
    edit("ReplicatedStorage.UI.StatHex", f'key = "{key}", name = "{n}", icon = "{was}"', f'key = "{key}", name = "{n}", icon = "{now}"', now)
for s in ("HudFeatured", "StoreController"):
    edit("StarterPlayer.StarterPlayerScripts." + s, 'Vip = "Admin"', 'Vip = "Vip"', "Vip"); edit("StarterPlayer.StarterPlayerScripts." + s, 'ExtraSlot = "Slots"', 'ExtraSlot = "ExtraSlot"', "ExtraSlot")
    edit("StarterPlayer.StarterPlayerScripts." + s, 'InfiniteSprint = "Sprint"', 'InfiniteSprint = "Stamina"', "Stamina")
edit("ReplicatedStorage.UI.KitMap", 'Kit.window(root, "Grape", "CREW", "Players"', 'Kit.window(root, "Grape", "CREW", "Crew"', "Crew")
edit("ReplicatedStorage.UI.KitMap", 'win("Red", "SLIP THE CUFFS", "Key"', 'win("Red", "SLIP THE CUFFS", "Handcuffs"', "Handcuffs")
edit("StarterPlayer.StarterPlayerScripts.HudTouchLayout", '{ "crewButton", "CREW", "Players" }', '{ "crewButton", "CREW", "Crew" }', "Crew")
touch = open(CITY + "StarterPlayer.StarterPlayerScripts.HudTouchLayout.luau").read()          # the MENU tile drew three bars by hand
if '"MENU", "Settings", false)' in touch:
    a = touch.index('\tface(m, "TileNavy", "MENU", "Settings", false)'); b = touch.index("\tm.Activated:Connect(function()\n\t\tsetFolded(not folded)", a)
    edit("StarterPlayer.StarterPlayerScripts.HudTouchLayout", touch[a:b], '\tface(m, "TileNavy", "MENU", "Menu", false)\n', "Menu")
edit("StarterPlayer.StarterPlayerScripts.DeathScreen", "(Icons.Key or Icons.Skull)", "(Icons.Handcuffs or Icons.Skull)", "Handcuffs")
edit("StarterPlayer.StarterPlayerScripts.VehicleClient", "commas(Catalog.UPGRADE_PRICE[level + 1])\n\t\t\tcard(`{stat}  {level}/{Catalog.UPGRADE_LEVELS}`, label, nil, nil,",
     "commas(Catalog.UPGRADE_PRICE[level + 1])\n\t\t\tcard(`{stat}  {level}/{Catalog.UPGRADE_LEVELS}`, label, nil, (require(UI:WaitForChild(\"Icons\")) :: any)[stat],", "Engine")
edit("ReplicatedStorage.UI.IconFx", '\tAdmin = "bob", Friends', '\tAdmin = "bob", Crew = "bob", Vip = "bob", Handcuffs = "shake", Friends', "Crew")
edit("ReplicatedStorage.Leveling.Constants", old["XP"], new.get("XP", ""), "XP")
edit("ReplicatedStorage.Spraypaint.Constants", old["Spray"], new.get("Spray", ""), "Spray")
edit("ReplicatedFirst.LoadingScreen", 'local LOGO_IMAGE = ""', f'local LOGO_IMAGE = "{new.get("Logo")}"', "Logo")
edit("ReplicatedFirst.LoadingScreen", 'local MASCOT_IMAGE = ""', f'local MASCOT_IMAGE = "{new.get("MascotWave")}"', "MascotWave")
# Saved GUI objects whose picture is a stand-in: path tail -> the icon it should be (all others follow their own name).
ROLE = {"crewButton.icon": "Crew", "Rail.CREW.Icon": "Crew", "CrewGui.Root.KitHeader.Icon": "Crew", "ArrestGui.Fit.Panel.KitHeader.Icon": "Handcuffs", "PoliceTile.Icon": "CrewPolice",
        "TabCash.Icon": "CashShop", "TierTemplate.Plate.icon": "CashShop", "cashShopButton.icon": "CashShop",
        "Hex.Badge4.Icon": "Knockback", "Hex.Badge5.Icon": "Bleed", "Hex.Badge6.Icon": "Stun", "Hex.Badge2.Icon": "SwingSpeed", "Hex.Badge3.Icon": "Reach"}
for tail, n in {"Orders.Follow": "CrewFollow", "Orders.Hold": "CrewHold", "Orders.StayOut": "CrewPassive", "Targets.Police": "CrewPolice", "Targets.Weakest": "CrewWeakest", "Targets.Protect": "CrewProtect", "Sheet.Fire": "CrewFire"}.items():
    ROLE[tail] = ROLE[tail + ".KitIcon"] = n
sources = {}
for script, a, b in E:
    p = CITY + script + ".luau"; s = sources.get(script) or open(p).read()
    if b in s: continue                                            # already in (a second run)
    assert s.count(a) == 1, (script, a, s.count(a)); sources[script] = s.replace(a, b)
for script, s in sources.items(): open(CITY + script + ".luau", "w").write(s)
open(icons, "w").write(ICONS_SRC)
q = lambda t: json.dumps(t, ensure_ascii=False)
lua = ["local NEW = {" + ", ".join(f"{n} = {q(i)}" for n, i in sorted(new.items())) + "}",
       "local OLD = {" + ", ".join(f"[{q(re.sub('[^0-9]', '', i))}] = {q(n)}" for n, i in sorted(old.items()) + sorted(new.items())) + "}",   # new ids too, so a second run can move a stand-in on
       "OLD[\"98702581211323\"] = \"Store\"   -- the cash stack stood in for Store; the two real cash spots are in ROLE",
       "local ROLE = {" + ", ".join(f"[{q(t)}] = {q(n)}" for t, n in ROLE.items()) + "}",
       "local ICONS_SRC = [==[" + ICONS_SRC + "]==]", "local EDITS = {" + ", ".join("{" + ", ".join(map(q, e)) + "}" for e in E) + "}", open(HERE + "/swap_body.luau").read()]
open(HERE + "/swap.luau", "w").write("\n".join(lua))
print(len(new), "icons;", len(E), "text edits;", "still old:", [n for n in table if n not in new])
