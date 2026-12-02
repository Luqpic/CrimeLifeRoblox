---
type: batch
tags: [batch, civilians, npc-ai, animation, props, weapons, vehicles]
updated: 2026-12-03
sources: ["90 Reference/Original Prompts/Tycoon/2026-12-03 Civilians Round 2 Weapons Cars.md", "CrimeLifeRoblox/CityScripts (the mirrors changed in this batch)", "Blender/_skill/CrimeLife/Civilians/ (civ_clips.py, Civilians_work.blend, export/, gif/)", "Blender/_skill/CrimeLife/Weapons/make_ks.py", "Blender/_enemies/ids.json"]
---

# 2026-12-03 Civilians Round 2 Weapons Cars

Place: Crimelife City, local file `Roblox Games/Crimelife city.rbxl` (saved; never published). Blender: `Blender/_skill/CrimeLife/Civilians/Civilians_work.blend`. The developer was asleep: one picker round before, then no questions.

## Asked for
Civilians round 2 (clips, seats, structured visits, props, desk-only scared clip, any avatar with a Robux item, a city-wide crowd, a grudge), weapon welds and facing, three car bugs, then rounds of NPC polish. Verbatim request and the picker answers: [[2026-12-03 Civilians Round 2 Weapons Cars]].

## What changed

### Civilians ([[Civilians]])
- **Clips.** The OBT `NPC_` clips are gone. The "eating" one sat civilians on the floor beside the chairs, as in the developer's screenshot. I checked the Creator Store's animation dummies and "AnimSaves" folders: they held fights, dances and R6 clips. The one R15 everyday set ("R15 Roblox Animations") is Roblox's own default Animate set. Those ids play in any game, so they are used as they are: wave, point, cheer, laugh, look round, sit. Everything else is Route C ([[Animation Skill and Blender MCP]]):
  - Last batch's four clips (scared, get down, hands up, phone) are uploaded now (picker "Upload all, review after").
  - Seven new clips: CivWait (a queue: weight shifting, a look along the line, a look at the watch), CivTalk, CivPay (a card tapped on the reader twice), CivBrowse (reading a shelf, reaching up), CivTray (arms only: forearms level under a tray, over the walk), CivCarry (right arm only: a bag or suitcase by its handle, over the walk), CivEat (waist, neck and arms, seated, over the sit).
  - `make_ks.py` gained two joint sets, `arms` and `rarm`, plus the `Action2` priority. Tray, carry and eat play as a second layer at Action2.
- **Desk-only scared clip.** The heist civilians' Scared clip (`deskScared`) plays only for a civilian standing at a counter or a machine, since it braces them against the desk. Everyone else in a robbed building gets down on their knees (`getDown`).
- **Seats.** The landmarks have no Seat parts; the chairs are meshes inside "Table And Chairs" models. `CivilianService` builds an invisible Seat on each chair (CanTouch off, so only the service sits anyone on it) and a stand point behind and beside it. That makes 36 chairs (18 at SlowFoods, 18 at the Bank). Civilians walk to the stand point, sit and face the table. A tray goes on the table and they eat.
- **Structured visits inside, random outside.** Each landmark has `steps`:
  - SlowFoods: queue (pay, take a Tray), then a seat and a meal.
  - Bank: seat?, queue, look? (a suitcase).
  - Gas2Go: browse, browse?, queue (take a Bag).
  - NewsStation: look, seat?, queue.
  - Casino: machine, look?, machine? (slot machines and the jackpot; a suitcase; no staff).

  A `?` step runs half the time. "look" stands at a free spot inside; another idle visitor there may come over to chat. Outside, civilians walk random footpath legs anywhere in the city.
- **Props** (`ServerStorage.CivilianProps`, script-free):
  - Tray: geometry of Creator Store 82490557002716, welded to the UpperTorso. Once the tray clip has faded in, it is lifted or lowered onto that avatar's hands (arm lengths differ).
  - Bag: geometry of Creator Store 130031098634830, in the right hand.
  - Suitcase: built from parts, in the right hand.

  A quarter of the civilians carry a suitcase and prefer the Bank and the Casino. A frightened civilian drops what it holds. The dropped prop falls and is gone a few seconds later.
- **Avatars: any body with a Robux item.** `AvatarPool` was re-screened: 366 ids tried, 240 kept. Each kept avatar is dressed (shirt, pants or layered clothing) and wears at least one item that costs Robux or is limited, read from MarketplaceService product info (`PriceInRobux > 0`, `IsLimited`, `IsLimitedUnique` or a `CollectibleItemId`). Usernames are still never shown.
- **The crowd over the whole city** (picker "Whole city, ~40 spread"):
  - `MAX_CIVILIANS` 40 over the footpaths of the whole city. None spawns within `SPACING` 40 studs of another, and every player has at least `NEAR_MIN` 10 within 230 studs.
  - Spawns near a player are 70 to 220 studs out and out of sight. Beyond `ACTIVE` 260 studs from every player a civilian only stands (no pathfinding).
  - When the crowd is full, the city's furthest unseen civilian makes room for a player who is short. There is no distance despawn any more.
- **The grudge** (picker "Remembers you until gone"):
  - A civilian hurt by, aimed at, shot near or frightened by a player never talks to that player again and backs off when they come within 14 studs. The `Grudge` attribute holds `,userId,`.
  - For 60 to 120 s it is nervous and talks to nobody.
  - `CivilianClient` hides the prompt through DialogModule's new `blocked` flag. Setting `Enabled` alone was undone by DialogModule's facing check.
- Lines for the Casino and for seated diners (`SlowFoodsSeat`).

### Weapons ([[Weapon Shop and Upgrades]])
- **Welds:** every tool in `ServerStorage.Weapons` and every viewmodel is fully welded to its Handle. No loose parts.
- **"Not facing front":** this was the 3D preview on the weapon page and the crate cards. A bounding box is symmetric, so laying a gun out by its box alone left 25 of 50 guns backwards. The new shared `ReplicatedStorage.UI.WeaponPose` reads the muzzle (`MuzzleAttachment`) before the invisible parts are removed, then puts the muzzle to the right and above the centre. Melee weapons stand up. `WeaponaryShopController` and `CrateController` both use it.
- **Classic Rifle:** its seven visible meshes (Mesh1 to Mesh7) are welded to an invisible Body, the same structure as working guns. In first person all seven stayed on screen through equip, idle, reload, shooting and sprint. I could not reproduce it disappearing. The preview fix above is the likely cause (see Not verified).

### Cars ([[Vehicles and Garage]])
- **Spawning beside a road:** the roads carry invisible light slabs 12 studs up. The cursor ray stopped on them (and on tree canopies and zones), and the ground test under that point found nothing. The ray now respects CanCollide (`VehicleClient`). `Placement.check` treats a kerb, footpath or step up to 1.5 studs high as drivable and sets the car on the highest one under it. The server then lets the car settle unanchored before it parks (`VehicleService`, the `lift` return). Result: 12 of 12 grass spots beside roads accepted; the few refused angles hit trees or lamps.
- **Crash hitbox** (picker "Hitbox reaches too far"):
  - The ram box in `CarCrash` is the body itself; it used to be 1.5 studs wider on every side.
  - The knock look-ahead in `CarCrashClient` is speed × 0.05 s + 1.5 studs, down from 0.15 s + 3 (16 studs at speed).
  - Non-colliding canopies and palm leaves no longer count as obstacles; bushes still do.
- **"Spawn while having one, decline, can't get to the old car": not reproduced.** I tried each of these, and each left the old car with its Drive prompt and let me get in and drive:
  - cancelling a second placement (button and Q),
  - a server refusal inside the 8 s cooldown,
  - replacing the car.

  Walking also still worked after a cancel. See Left open.

## Decisions
- Picker answers: see [[2026-12-03 Civilians Round 2 Weapons Cars]].
- Claude's rulings while the developer slept:
  - Roblox's own default Animate clips plus Route C clips. No other creator's clips: their ids don't play in the game, and no usable R15 everyday dummy was found.
  - "A Robux item" means a worn item with a Robux price or a limited one.
  - Props are geometry only (bundled scripts and GUIs removed).
  - The tray is fitted per avatar.
  - Blocky arms stay beside the body: a forearm across the belly clips on R15 blocks.
  - The four round 1 clips are uploaded before review (picker); the morning GIF review covers all eleven.
- Numbers: 40 civilians, spacing 40, at least 10 within 230 of each player, spawn 70 to 220, active 260; grudge back-off 14 studs, nervous 60 to 120 s; suitcase share 25 %; car kerb step 1.5; crash look-ahead 0.05 s + 1.5.

## Asset sources
- **Clips:**
  - Roblox default Animate ids: wave 507770239, point 507770453, cheer 507770677, laugh 507770818, look round 507766666, sit 2506281703.
  - Route C, group 4998611: scared 95444455430597, getDown 86697036814931, handsUp 114053985703924, phone 127977691958193, wait 136136651335781, talk 120206816934674, pay 77609993550387, browse 85352700280223, tray 103694171041945, carry 93241589040779, eat 104741776523278.
  - Desk scared: the heist civilians' 88601399527319.
- **Props:** Creator Store 82490557002716 (tray) and 130031098634830 (shopping bag), geometry only; the suitcase is built from parts (World, then Store, then parts: no Blender model needed).
- **Avatars:** stored Roblox user ids (looks only), screened in Studio.

## Statement check
- "find from creator store, tehre's usually dummies with alot of saved animations": searched. The R15 everyday set found is Roblox's own (used); the rest were fights, dances or R6. "can use our skill": seven new skill clips. Met.
- "they're sitting on the ground": seated on the chairs, facing the table. Met.
- "outside, they can walk randomly anywhere ... inside of the robbery buildings, tehy must follow the structure moevment ... queuing, looking around, sitting a seat, conversing with each other": landmark steps, and chats between visitors inside. Met.
- "give them props ... give him the tray of food. Same goes for people who do shopping in the gas2go or carrying suitcases in bank or casino": tray, bag and suitcase. Met.
- "that reused scared aniamtion is only for NPCs taht's infront of desk": desk-only, `getDown` elsewhere. Met.
- "check if all weapons are welded properly, some of them are not facing front and in teh viewmodel, tehy disappear such as the classic rifle. Do check with other weapons too": all welded; all 61 previews face front; the Classic Rifle stays visible in first person. Partly met (the disappearance wasn't reproduced).
- "it can be anyone but they must have atleast one robux item in their avatars": 240 avatars. Met.
- "tehy spawn too much in one area": 40 over 1,960 by 2,200 studs. Met.
- "You can't talk to a npc that was scared or hit by you for atleast some time": the grudge. Met.
- "it won't let me spawn a car past teh grass terain": fixed. Met.
- "when you spawn a car while havinga spawned car adn decline, you can't get ot your old car": not reproduced. Open.
- "crash sensitivity hitbox is too high": shrunk to the body. Met.
- [[Developer Statements]] this batch touched:
  - Never publish: the local file was saved.
  - Only the vault skills, no subagents.
  - No " - " in player text (unit test).
  - Edit is the truth: civilians, props and seats are runtime only, like enemies away from players.
  - Mobile first: no new GUI; talk uses the existing chat thread.
  - Common sense: dropped props, a seat stand point, room-making when the crowd is full, a per-avatar tray fit.
  - Camera home.

## Verified
- Mirrors pushed with matching Adler-32 checksums: f20 to f24 plus the earlier eight.
- Play checks:
  - Crowd: 40 civilians over 1,960 by 2,200 studs, mean nearest neighbour about 100 studs, 10 within 230 of the player, steady from 40 s on.
  - Seats: six civilians seated on SlowFoods chairs facing the table, tray on the table, the eat layer playing.
  - Tray: bottom to hand top within ±0.06 studs on three avatars while walking (was −0.2 to −0.5 with the fixed grip).
  - Suitcases: 0.5 to 0.7 studs off the ground, about 1 stud clear of the leg.
  - Grudge: backed off 25 studs when approached, prompt off on both server and client.
  - Robbery: the civilian at the counter plays `deskScared`, the rest `getDown`.
  - Casino: a civilian stood at a slot machine, still, playing the press clip. The machines are underground under the street, so a check by box alone also catches pedestrians walking on the street above.
  - New clips playing: carry, wait, pay, sit with eat.
  - Weapons: the shop pose for all 61 weapons; Classic Rifle first person through equip, reload, shooting and sprint.
  - Cars: grass spawns; the three decline paths.
- Clips: all seven pass the skill's FINAL audit and the qc joint and self-penetration audit (`qc_fails {}`). KeyframeSequences are built; all eleven are uploaded to group 4998611.
- GIFs in `Blender/_skill/CrimeLife/Civilians/gif/`: CivWait, CivTalk, CivPay, CivBrowse, CivTray, CivCarry, CivEat (new, 15 fps, front, side and three-quarter), plus last batch's CivScared, CivGetDown, CivHandsUp, CivPhone.
- Suites: city 432 / 432, heist 784 / 0 (from the Server context in Play; from Edit, WorldSpec counts 0 tagged Cashiers because SlowFoodsServer tags them at runtime).
- Saved to the local file; Edit camera home.

## Not verified
- Screenshots of the new clips in game: the Mac display slept at 04:03 and `screen_capture` hung after that. Checks after that point are numeric.
- The Classic Rifle disappearing: not seen in first person. If it still happens, the developer's steps or a recording are needed.
- Two players: grudges per player, the crowd's spread with two players far apart.
- Phone or emulator.
- Server cost of 40 civilians (the far ones don't pathfind; not profiled).

## Left open
- The developer reviews all eleven GIFs. The clips are already in the game; a change means `civ_clips.py`, re-export and re-upload.
- The car "decline" bug: say what "decline" was (a button, a key, a refusal message).
- See [[Open Items]].

## Links
[[Civilians]] · [[Vehicles and Garage]] · [[Weapon Shop and Upgrades]] · [[Animation Skill and Blender MCP]] · [[2026-12-03 Eight Bug Fixes and Street Civilians]] · [[Batch Log]]
