---
type: batch
tags: [batch, crew, turf, animation, police, civilians, props, faces, vfx, blender, tycoon]
updated: 2026-12-08
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-08 Turf Look UGC Animations Prop Grips Phone Pose Blender VFX 10 Characters|2026-12-08 Turf Look UGC Animations Prop Grips Phone Pose Blender VFX 10 Characters (prompt)]]", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.Crew.Config.luau", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.Crew.TurfLook.luau", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.Crew.Faces.luau", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.Combat.AnimeFX.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.Civilians.CivilianService.luau", "CrimeLifeRoblox/tools/vfx/build_vfx.py"]
---

# 2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew

Place: the local file `Roblox Games/Crimelife city.rbxl`, **saved by Claude after each verified part** (the developer's pick). NOT published.

## Asked for
Six lines plus a mid-batch seventh:
1. the turf: rising Creator Store particles or a light gradient, a map icon and an overhead showing the holder's head (another logo when free);
2. UGC (other creators') marketplace animations instead of Roblox's, "for all of them";
3. hand props at the hand's right orientation;
4. a new phone pose (the legs and hands looked wrong);
5. the special characters' particles made in Blender from anime VFX references;
6. 10 more characters, healers too;
7. "can you use the animated faces from the marketplace".

Verbatim and every picker answer: [[90 Reference/Original Prompts/Tycoon/2026-12-08 Turf Look UGC Animations Prop Grips Phone Pose Blender VFX 10 Characters|the prompt note]].

## What changed

### 1. The turf look ([[Crew]], [[City Map and Navigation]])
- **`Crew.TurfLook`** (client, run by `StarterPlayerScripts.TurfVisuals`), per turf from its `Crew.Turfs` Configuration:
  - **wall:** a Beam up each of the 4 edges, as wide as the edge, bright at the floor, gone at 22 studs (`WALL_HEIGHT`);
  - **motes:** soft glows and sparkles rising from the edges and floor, textures from **Rei's Particle Pack** (Creator Store `10198615035`, ReiAkaris);
  - **overhead:** a BillboardGui 70 studs over the centre: the holder's headshot (`rbxthumb` AvatarHeadShot) in a ring of the colour, or the skull while the gang holds it, the name under it (gang name, YOUR TURF, or the holder's name);
  - **colours** by viewer (`TurfLook.side`): gang red, yours green, another player's gold;
  - wall and motes stop drawing past 700 studs from the camera; the overhead stays.
- **`TurfService`** writes each turf's `Floor` once at start: the median of 40 raycasts down its edges (the street, not the roofs; a client can't, it streams).
- **City map pins** (`CityMapController`): a claimed turf's pin shows the holder's head in a ringed bubble over the tag's left end, in the same colours; gang turfs keep the skull.

### 2. UGC marketplace animations ([[Crew]], [[Police and Wanted]], [[Civilians]])
Each pack was found through `AvatarEditorService` catalog search in Studio (the web catalog API answered 429), resolved to its Idle, Walk and Run animation ids, and checked on a line-up of rigs (upright, no broken limbs, a real stride).
- **Crew:** `Config.IDLE` became **`Config.MOTION`**: `{ idle, walk, run }` of one pack per character, for all 45; EnemyAI plays them as `AnimIdle`, `AnimWalk`, `AnimRun`; `Config.motion(key)`. Examples: Arthur Morgan's "Cowboy Red Dead" (AvatarVerse), Jester's "Joker DC" (Jokun Emotes), the Don's "Mafia Boss" (Benere & Chenere's), Kiryu's "Yakuza Leader" (Es and Et). Full list in the code.
- **Police:** `ServerStorage.EnemyTemplates.Police` plays "Police Officer" (Animations Verse); **Armed Police** "FSB/FBI/SWAT/Security" (Инициатив). Hits, death and holster from 2026-12-07 night stay.
- **Civilians** (the developer: "a random mixture (no fictional and weird UGC animations since they're just ordinary people)"): `CivilianService.GAITS`, six everyday packs (Realistic Male 01 and 02, Realistic Male Natural, two Casual packs, Realistic Animation Pack); each civilian draws one (`setGait`). The "Realistic Male" of Animations Bundles walked with its arms up and is out.
- `CrewStage`'s dead `LOOPS` machinery is gone; the line-up walk is the member's own pack walk.
- **Kept:** the player's sprint (the picker), the jump, the robbery workers' animations (heist systems, outside the picked scope).

### 3. Hand prop grips ([[Character Movement and Animation]])
A bench of posed rigs, each frozen at its clip's hold frame with its prop; every grip was built in the body's frame, read back in hand space and checked on camera.
- **Crew** (`Config.PROP_IDLE`): the cash and cards flat between the hands, the coin flat on the fist, the flask held at the neck with the glow toned down.
- **Police and robbery** (`HeldProps`): the radio raised by the mouth (the block hand hid its body), the C4 bigger and flat under the kneeling hand, the flashlight in the fist lens forward, the ATM card jutting from the fingers.
- **Civilians:** the coffee cup upright in front of the knuckles (its model's axis is X), the handbag's width along the stride, the newspaper folded at the side by its spine.

### 4. The phone pose ([[Character Movement and Animation]], [[Civilians]])
UGC phone packs replace the Route C phone clips that bent the legs:
- **The Professor and the robbery hack:** "Phone Texting" (dvdko Animations), both hands at the chest, screen up (`Combat.Clips.DeviceBrowse` = `135965585030273`).
- **Saul:** "On the Phone" (PointAnimations) `93519552651482`, the phone at the cheek below the fist.
- **Civilians on a call:** the same pack as a whole gait (`PHONE_GAIT`, idle, walk and run), our phone in the hand at Saul's grip; a standing call puts the phone in the hand (`callPhone`) and is skipped while that hand holds a bag or a cup.
- Full-body phone idles only play while a member stands relaxed (`relax(false)` fires the moment it moves), so the walk is never frozen.

### 5. Ten more characters ([[Crew]])
The developer's picks: Claude picks them with real names, 2 Common, 3 Rare, 3 Epic, 2 Legendary, three healers, signatures with VFX for the Legendaries.

| Key | Name | Tier | Role | Ability |
|---|---|---|---|---|
| Stitches | Nairobi | Common | Medic | heals 1.5 % every 2 s within 25 studs |
| Grove | Sweet | Common | Street boss | none (tough, slow) |
| Tarot | Polly Gray | Rare | Healer | heals 2 % within 35; revives a downed member in 8 s |
| Cleaner | Mike Ehrmantraut | Rare | Cleaner | blinds one camera (Glitch's) |
| Prowler | Catwoman | Rare | Cat burglar | hidden from cameras (Whisper's); melee only |
| Thorn | Poison Ivy | Epic | Healer | heals 3 % within 35; **Bloom**: below 60 % health in the crew, heals 30 % and roots hostiles 3 s (radius 14, 30 s) |
| MadDog | Goro Majima | Epic | Mad dog | dash strike (Viper's); melee only |
| Tower | Hans Gruber | Epic | Heist leader | shows the vault code (Professor's) |
| Dragon | Kiryu Kazuma | Legendary | Dragon of Dojima | **Heat**: a 3x opener that throws, then 8 s of blue aura: 2x damage, half damage taken, pushes (35 s) |
| Phantom | Lupin III | Legendary | Gentleman thief | **Calling card**: a smoke bomb dazes hostiles 3 s, lifts $25 from each gang member (up to 4), he vanishes 2 s (30 s) |

- **Healers:** Patch's heal became `Config.HEALERS` (`heal`, `every`, `range`, `revive?`); four healers share one path in `CrewService.abilities`, the fastest revive up wins.
- Trevor's rampage and Kiryu's Heat share one `rage` helper.
- Looks: Avatar Shop items by character name, picked from contact sheets. Catwoman's first outfit didn't render and her cat pack walked on all fours; Lupin's thief pack failed to load: both swapped. Mike's grandpa pack leaned 30° and ran at walking pace: he has the Realistic Animation Pack.
- 45 characters now: 10 Common, 11 Rare, 14 Epic, 10 Legendary.

### 6. Anime VFX from Blender ([[Crew]], [[Weapons and Blaster]], [[Vehicles and Garage]], [[World Look and Lighting]])
- **Sheets:** `CrimeLifeRoblox/tools/vfx/build_vfx.py` renders seven 4x4 flipbooks (16 frames of 256 px, 1024 px PNGs) headless in Blender 5.2 with a toon material (flat colour bands, a dark rim, a noise dissolve): Explosion (a cel-shaded fireball that turns to smoke), Puff, Impact (an 8-point star with ink lines), Sparkle, Slash, Flame (a teardrop tongue that licks off a piece) and Ring. Out: `Documents/Roblox/Blender/CrimeLife_VFX/`.
- **References:** web searches for cel-shaded anime explosions, impact frames and heal effects. Pinterest boards themselves were not opened (a login wall, and no browser is used here).
- **`Combat.AnimeFX`:** ten recipes (Blast, Hit, Flash, Smoke, Slash, Sparkles, Heal, Slam, Bloom, Card) built from the sheets. The server drops a tagged marker (`AnimeFX.at`, attributes FX, FXColor, FXSize, FXSeconds, FXAt); every client plays it (`StarterPlayerScripts.AnimeFXRunner`). `AnimeFX.aura` is a replicated Flame emitter for rages.
- **Wired:** every crew ability effect (puff, flash, blast, smoke, dash slash, hits, Titan's slam, Kiryu's aura, Lupin's card, Ivy's bloom, `burst` sparkles), the healers' heal pulse, the RPG blast (`Blaster.Objects.RPGBlast` is a marker now; its Store 8x8 flipbook is gone) and the car explosion (`CarHealth.boom`, size 22). The engine Explosions stay invisible as the camera shake's cue.
- **NOT live yet:** `AnimeFX.SHEETS` are empty until the sheets are uploaded; until then these effects show nothing (the old visuals are removed). See Left open.

### 7. Animated faces ([[Crew]], [[Civilians]])
- **Heads:** each of the 45 looks has a `head`: a marketplace dynamic head from one creator's classic-style series (unhoIygraiI), picked per character, so all match; `CrewService.dress` puts it on, tints it the look's skin and marks the model `OwnFace`, which `NpcFaces` leaves alone.
- **`Crew.Faces`** (client, `StarterPlayerScripts.CrewFacesRunner`), through the head's FaceControls within 80 studs of the camera: a blink every 2 to 5 s; a frown while fighting (`Aware`); a grin after an ability (`AbilityAt`, stamped by `CrewAbilities`); a wince when hit; `Crew.Portrait` smiles in the crate reveal.

## Decisions
- UGC packs by other creators for crew, police and civilians; civilians draw from everyday packs only (the developer's).
- Turf colours are per viewer, client-built; the server only publishes `Floor`.
- Particles from the server play through tagged markers, never a server `Emit()` (it doesn't replicate).
- Faces from one creator's series so the 45 match each other and the block bodies.

## Asset sources
- **Creator Store:** Rei's Particle Pack `10198615035` (turf mote textures).
- **Marketplace (UGC):** 55 animation packs (45 crew, 2 police, 6 civilian, 2 phone), ids in `Config.MOTION`, `EnemyTemplates`, `CivilianService.GAITS`; 45 dynamic heads (unhoIygraiI), ids in `Config.LOOKS`; 20 clothing and hair items for the ten new characters.
- **Blender:** the seven sheets above (`tools/vfx/build_vfx.py`); not uploaded yet.
- **World:** the existing phone, C4, radio, flashlight and civilian prop models.

## Statement check
- Turf particles, light gradient, map icon, overhead head, another logo when free: **met**.
- UGC animations for all: **met** for crew, police and civilians; the player's sprint kept by the picker; the robbery workers not done (outside the picked scope).
- Hand props at the right orientation: **met** for every crew, police, robbery and civilian prop.
- Phone poses redone: **met** (a different pose, from UGC packs).
- Blender VFX from anime references: **built and wired, not live**: the upload is blocked (Studio 401). Pinterest not opened; web references used.
- 10 more characters with healers: **met** (3 healers, 2 Legendary signatures with VFX).
- Animated marketplace faces: **met**.

## Verified
- **Suites** (fresh Play, from an injected server Script): city **466 / 468**; the 2 failures are `AnimeFX_Test`'s upload checks, which fail on purpose until the sheet ids are in. Heist **788 / 0**. Earlier in the batch: Crew 21 / 21, NpcFaces 5 / 5, Civilians 11 / 11, PoliceAnims 2 / 2.
- **Turf:** in Play, the wall and motes render; the three colours paint (set on the client); the map shows the skull, YOUR TURF with your head and another player's head in gold. The overhead was read by property (captures leave BillboardGuis out).
- **Moves:** Jester walked in his Joker run and relaxed into the Joker idle (tracks read live); civilians and police on their new packs live.
- **Grips:** every prop checked on camera at its hold frame.
- **Ten characters:** Kiryu's Heat (a thug 90 to 18), Lupin's card ($75 from three thugs), Ivy's Bloom fired live; healers topped up 81 to 92 HP in 5 s; Polly revived Kiryu in 8.3 s; all 45 crew-room copies built.
- **Faces:** live: 5 to 6 shut-eye frames in 10 s, a frown for 110 to 124 frames while fighting, the wince on hits, the grin after an ability, the crate smile at 0.70 with the eyes open.
- **VFX:** the sheets reviewed on a dark background; all edited modules load.

## Not verified
- The VFX in game (no sheet ids yet).
- Any phone emulator check (the device toggle is the developer's); the HUD and map changes keep their existing touch layouts.
- The turf overhead on screen (Studio's capture leaves BillboardGuis out).

## Left open
- **Upload the seven sheets** (Studio's upload answers 401 "User is not authenticated" since the network drop; Open Cloud needs the folder approved). Then fill `AnimeFX.SHEETS` and check every effect live. [[Open Items]]
- The robbery workers keep their default animations; `CrewStage`'s WAVE and CHEER are still Roblox emotes.
- The crew room line-up has no expressions (faces run in the world and the crate).
- Tina, Echo, Rocket, Glitch and The Professor have no VFX (their abilities are covers and info).

## Links
[[Crew]] · [[Civilians]] · [[Police and Wanted]] · [[Character Movement and Animation]] · [[City Map and Navigation]] · [[Weapons and Blaster]] · [[Vehicles and Garage]] · [[World Look and Lighting]] · [[90 Reference/Blender Pipeline|Blender Pipeline]] · [[Unit Test Runner]]
