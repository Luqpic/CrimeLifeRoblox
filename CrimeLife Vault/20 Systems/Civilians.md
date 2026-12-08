---
type: system
tags: [system, civilians, npc-ai, dialogue, animation]
updated: 2026-12-08
sources: ["[[2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]", "70 Batches/2026-12-03 Eight Bug Fixes and Street Civilians.md", "70 Batches/2026-12-03 Civilians Round 2 Weapons Cars.md", "CrimeLifeRoblox/CityScripts/ServerScriptService.Civilians.CivilianService.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.Civilians.AvatarPool.luau", "CrimeLifeRoblox/CityScripts/StarterPlayer.StarterPlayerScripts.CivilianClient.luau"]
---

# Civilians

**Skills:** `roblox-npc-ai`, `roblox-characters-animation`, `roblox-game-systems` (add `roblox-text-chat` / `roblox-ui` for the talk)

Crimelife City only, since 2026-12-03 ([[2026-12-03 Eight Bug Fixes and Street Civilians]], round 2: [[2026-12-03 Civilians Round 2 Weapons Cars]]).

## What it does
About 40 civilians live over the whole city, at least 10 round each player. No two living civilians share a look or a hair: the looks are screened players in a classic shirt and pants, or catalog outfits (each shirt and pants used once). Each has a full name and a mood; the name shows only in the talk. Outside they walk footpath legs anywhere, chat in pairs, wave and phone. Inside the robbery landmarks they follow each one's steps: queue and pay, sit at a table (a meal with a tray at SlowFoods), browse shelves, look round and chat, play the Casino's slot machines. They carry props: a tray, a shopping bag, a suitcase. They say police-style bubble lines and talk on E (with tips). They react to crime: they cower in a robbed building, duck or put their hands up when aimed at (a hold-up drops cash), scatter from gunfire, phone the police on a player they saw (heat), and keep away from wanted players. Bystanders leave after a robbery. A civilian frightened or hurt by a player holds a grudge: it never talks to that player again and backs off from them, and talks to nobody for 1 to 2 minutes. They can be killed (ragdoll); hurting one is a crime within 45 studs and a kill within 70, so others scatter and one may phone it in.

## Where it lives
- `ServerScriptService.Civilians.CivilianService` (ModuleScript): the one brain; `CivilianRunner` (Script) calls `start()`. Live civilians are under `Workspace.Civilians`, tagged `Civilian`, attributes `CivName` (full name), `CivMood`, `Mode`, `Scared`, `Calling`, `Grudge` (`,userId,` list).
- `ServerScriptService.Civilians.AvatarPool` (round 3, 2026-12-03): `users` 48 screened players (classic shirt, classic pants, a hair, only rigid accessories; 2,770 random ids tried) and `outfits` 144 catalog outfits (`s` shirt, `p` pants, `h` hair, `hat` / `face` / `neck` / `back` / `waist`, `skin` 0-9, `style` "f" or "m"; each with a Robux item, each built in Studio).
- `ServerStorage.CivilianProps` (Tray, Bag, Suitcase: script-free models, pivot X thin, Y up, Z along) and the runtime `Workspace` seat folder (invisible Seats, CanTouch off, built on the landmark chairs).
- `StarterPlayer.StarterPlayerScripts.CivilianClient`: the E talk (`TalkPrompt` on the root, `DialogModule` chat thread, `CivilianRemotes.Talking`); a grudge sets the dialog's `blocked`.
- Shared hooks: `PolicePatrols.walkway / playerRoots / seenByAny`, `PoliceBrain.hasGun / canSee`, `Wanted.Sight`, `ShotResolver`'s `Shot` BindableEvent, `Admin.Hooks.cashDrop` (CashService), `PoliceClient` (bubbles; reports a gun on a civilian as `AimedAt`), `NpcFaces` (civilian faces), `canDamageHumanoid` (no NPC stray-shot damage), `DeathGrunt`, `RagdollController` (Corpse tag).
- Collision group `Civilians`, registered in the place: off with Civilians, Corpse, Ragdoll, CarrierLedge; on with Default.
- Test: `ServerStorage.UnitTest.Cases.Civilians_Test` (pool, no dash in lines, clip ids, queues, distinct looks and hairs, names, own hit clips).

## How it works
- **Spawn (round 2):** `MAX_CIVILIANS` 40 over the city's footpaths, none within `SPACING` 40 of another, at least `NEAR_MIN` 10 within `NEAR` 230 of each player (those spawn 70 to 220 studs out, out of every player's sight). A full crowd frees its furthest unseen civilian for a player who is short; stuck and unseen ones go. No distance despawn. Beyond `ACTIVE` 260 from every player a civilian only stands (no pathfinding). A quarter carry a suitcase (`SUITCASE_SHARE`). Looks are built ahead (`WARM_TEMPLATES` 60, one every `WARM_EVERY` 1 s; avatar lookups are throttled): a user id through `GetHumanoidDescriptionFromUserIdAsync`, an outfit as a new HumanoidDescription (its items, the six body colours from `SKIN`), the head made classic and the scale evened out. `_pickLook` skips any look whose key or any hair mesh (`MeshPart.MeshId`, a SpecialMesh's, else the accessory name; a style in another colour is one hair) a live civilian has, least recently seen first; none free means no spawn. `_pickName`: a first name by style (`FIRST.f` / `.m` 85 %, else `.n`; stored players `.n`) and a `LAST` name, unique among the living. `CivMood` from `MOODS`. The username is never shown; the prompt's ObjectText is empty.
- **Modes:** normal (street legs 30 to 90 studs at walk 7, leg into leg ahead without stopping (`walkTo` onward, 4 studs short), `IDLE_CHANCE` 0.25 of legs end in an emote, chat 15 %, landmark visit 30 % within 320), listen, talk, cower, duck, handsUp, flee, avoid, call, leave. Movement is pathfinding with the patrols' costs (`OpenLot` 3, `GangTurf` 40).
- **Visits (round 2):** `LANDMARKS[loc].steps`, run in order, a `?` step half the time, in at the entrance and out again: `queue` (a queue per staff member, 3.2 studs apart, joined on arrival; wait clip; at the counter the pay clip, the staff line, `take` handed over), `seat` (a free chair: sit, face the table; with a tray it goes on the table and the eat layer plays), `browse` (a spot facing the nearest shelf or wall), `look` (a spot inside; another idle visitor may come and chat), `machine` (a free slot machine or jackpot: the press clip 2 to 4 times, a cheer now and then). SlowFoods: queue, seat (Tray). Bank: seat?, queue, look? (suitcase). Gas2Go: browse, browse?, queue (Bag). NewsStation: look, seat?, queue. Casino: machine, look?, machine? (suitcase, no staff). Chairs: every "Table And Chairs" set (biggest part = table) and the chair models in `chairs`; the stand point is behind and beside the chair, the chair itself excluded from the clearance box.
- **Props:** `giveProp` clones from `CivilianProps`, welds at `part * grip`, plays the hold clip as a second layer (Action2): Tray on the UpperTorso (refitted to the hands 0.6 s later, per avatar), Bag and Suitcase in the right hand. Frightened: dropped (falls, gone shortly). A prop still held when the civilian leaves goes once nobody sees it.
- **Robbery:** on `LocationState` Active, civilians indoors (a roof within 30 studs above and staff or machines near) cower: `deskScared` (the heist civilians' clip, braced against the counter) only at a counter or machine, `getDown` elsewhere; calm ones within 70 of the entrance flee. On Cooldown, cowering ones leave.
- **Grudge:** hurt, aimed at, shot near or frightened by a player: that player's id goes into `Grudge` for good (the prompt is hidden from them; `onTalking` refuses too; within `BACK_RANGE` 14 the civilian backs off), and the civilian is nervous for `NERVOUS_MIN..MAX` 60 to 120 s (talks to nobody).
- **Aimed at** (`PoliceClient` reports AimedAt): within 20 studs, hands up, and after 1.6 s a hold-up (cash 15 to 45 drops), then a phone call once the gun is off them; within 60 studs, duck, then flee 2.5 s after the aim is gone.
- **Shots and kills:** `Shot` within 80 studs makes civilians flee; one who saw a player's crime calls (6 s, +0.5 heat, cooldown 25 s) unless killed or held up first.
- **Fear:** 2 stars within 22 studs means walk off (avoid); 4 stars within 45 studs means run. Again after 15 s.
- **Lines:** `LINES` per mood and per landmark (and `staff<Landmark>` for the staff's answers), at most one bubble per civilian every 3 s, seen within 140 studs. Player-facing: no " - " (test).
- **Clips:** `CLIPS` (asset ids): Roblox's default Animate ids (wave, point, cheer, laugh, lookAround, sit) and the group's Route C clips (scared, getDown, handsUp, phone, wait, talk, pay, browse, tray, carry, eat; ids in the batch note). `REACTION` and `HOLD` clips play at Action2 (`HOLD` = tray, carry, eat: a second layer over the walk or the sit), the rest at Action; wave, point, cheer and laugh are one-shots. Locomotion is the player's own idle, walk, run and jump.

- **Talk (2026-12-03):** `CivilianClient`: the greeting by mood (`GREET`, with the first name), the asks (`ASK`: easy money, cops, "How's your day going?", "Take care."), a robbery tip, the nearest patrol, `SMALL_TALK` (24), `MORE` (6), `BACK_END` / `BACK_MORE`, goodbyes by mood (`BYE`); 2+ stars: `TURNED`. The name is the dialog bubble's tag.
- **Hits (2026-12-03):** `HitReaction.react` plays `CivHit1..3` (stagger or knockdown) or `CivFlinch1..2` (flinch) at random on a civilian, never the enemies' stagger.

## Extend it
- A new landmark: a row in `LANDMARKS` (exit marker, staff to skip, `counter` and `after` clip keys) plus `LINES[loc]` and `LINES["staff" .. loc]`; the test checks the clips exist.
- A new visit step: a function in `STEPS` (returns false once interrupted) and its name in a landmark's `steps`.
- A new prop: a script-free model in `ServerStorage.CivilianProps`, a row in `PROPS` (part, grip, hold clip), and `take` on the landmark.
- New clips: a spec in `Blender/_skill/CrimeLife/Civilians/civ_clips.py`, `civ_clips.make(name)`, export, a row in `Weapons/make_ks.py` (`arms` / `rarm` / `upper` for layers), `upload_anims.py 4998611 --prefix Player_Civ` (skips uploaded names), then the id in `CLIPS`.
- More avatars: screen more ids in Studio (dressed, one Robux or limited item) and append to `AvatarPool`.

## Watch out
- `require` from the Studio MCP gets its own module copy: count civilians in `Workspace.Civilians`, not through the module. [[Luau and Scripting Traps]]
- A landmark model's box includes its lot, trees and parking: never use it for "inside". [[Physics and Character Traps]]
- `LocationState` has no `<Loc>State` attribute until a location changes: read a missing one as Idle (the city map does). [[Luau and Scripting Traps]]
- The bubbles are always on top: Studio captures don't draw them; read the bubble's text instead. [[Billboard and World GUI Traps]]
- A queue place must be taken on arrival (one held from far away stalls everyone behind an empty counter).
- The chairs have no Seat parts and a stand box beside a chair meets the table's bounding box: see [[Physics and Character Traps]].
- `DialogModule` re-enables NPC prompts a few times a second: hide one through the dialog's `blocked`, not `Enabled`. [[Luau and Scripting Traps]]
- The Casino's machines are underground under the street: a box check catches pedestrians above.
- Blocky R15 forearms can't cross the belly: hold clips keep the arms beside the body. [[Physics and Character Traps]]
- A weld into a civilian's assembly (a prop in the hand, `Seat:Sit`) puts it back on automatic network ownership: the main loop re-claims it every 0.15 s; without that a nearby client runs it and runs stutter at every waypoint. [[Physics and Character Traps]]
- The nav mesh threads gaps a body can't pass (Gas2Go's freezer aisle): `walkTo` gives up on no progress; never lengthen `STALL_SECONDS` back to the 5 s waypoint timeout. [[Physics and Character Traps]]

## History
- 2026-12-04: ragdoll knockdowns, trips and falls, the down mode, traffic drivers' looks. [[70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]
- 2026-12-03 (round 4): one place each, stuck walks give up, Gas2Go shelves, busy landmarks, gunfire, run from the wanted, server ownership re-claimed, public tables and Bank chairs. [[70 Batches/2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt|2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt]]
- 2026-12-03 (later): walkers keep off a player's talk; surrender (hands up) instead of lying prone. [[70 Batches/2026-12-03 Busted Cuffs Civilian Talks Melee Sounds|2026-12-03 Busted Cuffs Civilian Talks Melee Sounds]]
- 2026-12-03: built. [[2026-12-03 Eight Bug Fixes and Street Civilians]]
- 2026-12-03 night: round 2: clips, seats, structured visits, props, desk-only scared, any avatar with a Robux item, 40 over the city, the grudge. [[2026-12-03 Civilians Round 2 Weapons Cars]]
- 2026-12-03: round 3: unique looks (players + catalog outfits), names and moods, varied talk, own hits and flinches, walking leg into leg. [[70 Batches/2026-12-03 Arrests Death Causes Unique Civilians|2026-12-03 Arrests Death Causes Unique Civilians]]

## Talks kept clear, surrender (2026-12-03, later)
A calm walker whose next leg runs within `TALK_CLEAR` of a player's talk stops there and turns off (`CivilianService._talkInWay`, `civ.avoidFrom`, tested). `MODES.cower` (their landmark is robbed) and `heldAt` (duck, handsUp) play `handsUp`, the surrender clip 114053985703924, instead of the prone get-down; at a counter or a machine they kept `deskScared` (gone since round 3: one surrender clip). Live: a gun on a civilian from 32 studs put it in duck with 114053985703924 playing. [[70 Batches/2026-12-03 Busted Cuffs Civilian Talks Melee Sounds|2026-12-03 Busted Cuffs Civilian Talks Melee Sounds]]

## Melee scare, one surrender clip (2026-12-03, round 3)
`meleeStep` (4 a second, from the main loop): a player holding a melee weapon (`PoliceBrain.hasMelee`) within `MELEE_SCARE_RANGE` 12 studs and in sight puts calm civilians (`_scaredByMelee`: not cowering, fleeing, calling or talking) in duck with a `LINES.melee` line; while held it refreshes `data.last`, 2.5 s after it goes they flee. No witness call without a hit. `deskScared` is gone: cower and duck both play `handsUp` 114053985703924, the one surrender clip (also the counter staff's Scared). Live: Crowbar at 7 studs, the clip played; put away, it hurried 15 studs at speed 19. Test: `Civilians_Test` "a melee weapon out close by scares calm civilians". [[70 Batches/2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle|2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle]]

## Busy places, gunfire, running, ownership (2026-12-03, round 4)
- **One place each:** nobody stops within `CROWD` 2.2 studs of another (free spots, shelf and inside spots skip crowded ones; a line waits behind whoever stands in a place; `walkTo` stops short of an occupied goal; `separate()` 1 Hz). `walkTo` gives up after `STALL_SECONDS` 1.5 s without 0.5 studs of progress, or at once when slow beside another; a shelf spot whose walk stalled rests `SHELF_REST` 120 s.
- **Shelves:** a landmark's `shelves` (Gas2Go: `Cans1`, `IceCreams`) give one stand per open side of each model (`shelvesOf`); Gas2Go's steps are browse, browse, browse?, queue.
- **Busy landmarks:** `seed(roots)` (first in `populate`) keeps an open landmark within `ACTIVE` 260 of a player at 2 to 4 visitors (`SEED_MIN`/`SEED_MAX`), spawned inside out of sight with `spawnAt(point, seedLoc)`; `civ.visiting` counts them; a full crowd frees the furthest calm civilian (`removeFarthest`).
- **Gunfire:** the Blaster's `Shot(shooter, origin, impacts)`; `crime(player, at, range, impacts)` sends calm civilians to flee with `flinch` (within `SHOT_NEAR` 40: face it, scared clip) or `impact` (within `IMPACT_RANGE` 8 of a landing: 6 studs back, scared clip 0.7 s, a `dodge` line), then `runFrom`.
- **Running from the wanted:** `fearStep` sets flee or avoid with `run` (`RUN_SPEED` 19) every second while a 2+ star player is within range; the line and the grudge once per `FEAR_AGAIN`. Clips: run above `RUN_FROM` 14, walk below `RUN_UNTIL` 12. `walkTo` aims at the next waypoint 2.5 + 0.05 x speed studs out, checking every 0.03 s above walking pace. The loop re-claims server ownership (24 of 40 were client-owned: the cause of the stutter and the clip flips).
- **Seats:** `seatsOf("Public")` is every "Table And Chairs" set under `Workspace.Map` except the Casino's (17 seats); `sitOut` (`SIT_CHANCE` 0.2 of legs, within `SIT_RANGE` 100); two at one table chat (`seatedChat`). The Bank's `chairs = "Chairs"` (18 seats), steps seat, queue, look?.
Live numbers in the batch note. [[70 Batches/2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt|2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt]]

## Seated talks, racks and pumps, couches, on-foot reach (2026-12-03, round 5)
- **Walking:** `walkTo` walks a Jump waypoint, never jumps (a jump threw walkers back off the Bank's 2-stud steps).
- **On foot:** `reachable(from, to)` (exposed as `_reachable`): a path whose waypoints never rise more than `CLIMB_MAX` 1.5 studs over both its ends. Racks (`spotsAt`) and the casino couches' stands use it from the door. The nav mesh plans jumps onto couches and along the casino's divider wall tops (paths 15 studs high); `AgentCanJump` off would lose the Bank (1.5 to 2.3-stud rises plan as jumps).
- **Gas2Go:** `shelvesOf` = every rack in its `racks` folder (2.5 to 9.5 tall, not `NOT_RACK` Fabric or Grass: the staff couch, plants), a stand each side and every `FIXTURE_STEP` 5 along long ones; `pumpsOf` = the pumps; STEPS browse and pump use `useSpot` (the nearest few at random; a stalled walk rests the spot `SHELF_REST`).
- **Casino couches:** `LANDMARKS.Casino.couches` (`Map.Robbery.CasinoMain`, `Couch`, `staffTag` `CasinoCashier`: couches within 12 of a cashier skipped); three seats per couch, stood at from behind or beside the near end, one set per lounge (couches within 16) for `seatedChat`; steps `seat|machine`, `machine?`, `look?`. Only the north lounge's seats pass the on-foot check (5 to 7 of 36); the two south lounges are walled in.
- **Seats:** a failed walk to a seat rests it (`restUntil`, `freeSeat` skips it). A talk with a seated civilian keeps it on the seat (`keepSeat`).
[[70 Batches/2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan|2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan]]
- **South lounges opened (follow-up):** the north-south divider wall by the wing's outer wall moved 2 studs west (corridor 4.2 to about 6 studs); 14 of the 36 couch seats now pass the on-foot check (north 5, middle 6, south 3). [[70 Batches/2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan|2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan]]

## Ragdolls and getting up (2026-12-04)
Developer: Criminal Life's ragdoll civilians (pickers: thrown by cars, knocked down by hits, stumble and fall, fall from heights).
- **Down mode:** any ragdoll a civilian survives (attribute `IsRagdolled` set by `RagdollController`) puts it in `MODES.down` with the mode it was going into kept as `data.next`; `setMode` during a down only replaces that next mode. It waits (12 s at most) until the body is up (`IsRagdolled` and `GettingUp` clear), says a `LINES.down` line, then takes the next mode if it was a fright (flee, cower...) or else runs from where it fell.
- **Causes:** a car's ram (`ShotResolver.hurt` staggers survivors), a blast, a melee hit or a close shotgun blast (`HitReaction._civilianFall`: 26 studs/s away + 10 up, 1.2 s at least), a shot while it runs at 12 studs/s+ (it trips over its own momentum x1.05 + 6 up, 0.9 s at least), a fall of `FALL_KNOCK` 10 studs or more (Freefall to Landed: 0.8 s, momentum kept). A 6-stud drop stays on its feet.
- Props drop (`SCARED_MODE.down`). Measured: a 45 studs/s ram threw one 56 studs, down 1.6 s; melee 9.5 studs; a trip, up after 1.3 s; a 24-stud fall ragdolled on landing.
- `CivilianService.driverModel()`: a dressed look (one no walker wears, when there is one) for traffic drivers ([[Traffic and Police Cars]]). [[70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]
- 2026-12-04 (later): the get-up clips are in ([[Ragdoll]]): a knocked civilian now sits up or pushes up and stands before it runs. [[70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]

## Downed and begging, hurt lines, kill pay (2026-12-05)
- A player's hit that leaves one at 35 % health or less (`DOWNED_AT`, once per civilian): MODES.downed, a ragdoll for 9 s (re-dropped if it was mid-fall), attribute `Downed` (IndicatorClient's health bar over it), a `beg` line every 2.6 s and one at every hit; then up with the get-up clip and running. A downed or down civilian is never picked to phone the police, never puts its hands up at a gun or ducks from a melee weapon.
- `hurt` has 8 lines, `beg` 11; every hit still says one (the flee it starts forces it).
- Hits: 1.6 times an enemy's joint kick (`HitReaction.CIV_KICK`), a headshot drops it as a ragdoll (0.9 s, 14 studs/s back).
- A civilian killed by a player bursts 2 or 3 bills of $3 to $12 (`CashService`, `Remotes.CashBurst` for the "$" labels). [[70 Batches/2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos|2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos]]

## Crawling when downed, eight props (2026-12-05 night)
- MODES.downed now crawls (`Enemy.Scripts.Downed`) after any fall ends, begging; up after 8 s and running. A downed or down civilian is stompable (`Finishers`).
- 2026-12-05 late: MODES.downed starts the crawl at once (`Downed.willDown` at 35 %; `DOWNED_AT` gone, `BEG_EVERY` 2.6 s); a thrown civilian lands into the crawl; only a crawling one is stompable. [[70 Batches/2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk|2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk]]
- Props: Phone (arm clip `phoneEar` 135264942525369), Coffee, Bag, Backpack (Accessory, worn: never dropped, not over an avatar's own back accessory), HandbagBeige, HandbagBlue, Umbrella, Newspaper, Suitcase; `CivilianService.CARRY` shares (about 0.63). [[70 Batches/2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props|2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props]]

## Mugged by street criminals (2026-12-05)
- `CivilianService` MODES.mugged (data.mugger): hands up facing the mugger, a `holdup` line, `beg` every 2.2 s, until `data.done` = "comply" (`robbed` line, then away) or "run" (away, `panic`); 12 s at most. MODES.call also takes `data.mugger` (no heat) and calls `data.onCalled` after the call. Hits from a criminal (Blaster `Tagged` with a Model attacker) put a civilian down to the crawl when low (`Downed.willDown`), else away. `CivilianService.sayText` is shared (the mugger's lines).
- `Civilians.Muggings` (started from `CivilianService.start`): see [[Enemies and Spawner]]. Workspace attributes: `MuggingsOff` (tests), `MuggingNow` (one round at once). [[70 Batches/2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts|2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts]]

## Robbery workers become civilians (2026-12-05 evening)
- `CivilianService.WORKERS` maps the worker tags to their location (BankClerk Bank, Cashier and SlowFoodsManager SlowFoods, Gas2GoCashier Gas2Go, NewsWorker NewsStation, CasinoCashier Casino). The first hit on one (the Damaged handler) calls `CivilianService.adopt(model)`: unanchored, `Adopted` set, the `Witness` tag removed, enlisted (`enlist`, shared with `spawnAt`) and run like any civilian: hit reactions, the crawl, the stomp, begging, kill pay, crimes.
- An adopted worker first runs to its building's entrance (`civ.workExit`), jumping on Jump waypoints (street civilians still never jump), then flees. A dead worker's body stays (no `remove`) until its post restocks.
- `crime(player, at, range, impacts, victim)`: the victim is never picked to phone the police (street civilians too). [[70 Batches/2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians|2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians]]

## UGC gaits, the phone call, prop grips, faces kept clear (2026-12-08)
- **Gaits:** `CivilianService.GAITS`, six everyday UGC marketplace packs (`{ idle, walk, run }`); each civilian draws one (`setGait`). The developer: "For Civilians, I suggest just a random mixture (no fictional and weird UGC animations since they're just ordinary people)". The jump stays shared.
- **Phone:** a carrier walks on "On the Phone" (PointAnimations, `PHONE_GAIT`, idle, walk and run) with the phone at the cheek (`PHONE_GRIP`, Saul's); the old `phoneEar` arm clip is gone. A standing call (`phone` clip, same pack) puts a phone in the hand (`civ.callPhone`) and is skipped while that hand holds a bag or a cup; off the phone, the civilian's own gait comes back.
- **Grips:** the coffee cup upright (its model's axis is X), the handbag's width along the stride, the newspaper folded at the side.
- `NpcFaces` skips a model marked `OwnFace` (the crew's marketplace heads). [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]
