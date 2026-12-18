---
type: batch
tags: [batch, bugs, crew, gore, ragdoll, casino, lift, sculta, optimisation, performance]
updated: 2026-12-18
sources: ["The developer's request, 2026-12-18: [[90 Reference/Original Prompts/Tycoon/2026-12-18 Bug Round Lift Crew Roles Optimisation|prompt]]", "Art/Props/CasinoLift/cab.sculta, build.sh", "tools/optimise/shadow_fidelity_lod.luau", "Web research listed under Optimisation"]
---

# 2026-12-18 Bug Round Lift Crew Roles Optimisation

Place: the local file `Roblox Games/Crimelife city .rbxl` (Studio "Crimelife city .rbxl", id 93f1d95e), **saved by Claude after each verified part** (picker "Yes, save after each part"), never published.

## Asked for
- "Duffel bag is small" (screenshot: the bag hung small and low on the back).
- "Bullet shot decals float on face and body, I want it ON teh surface of the body" (two screenshots: purple splats in the air round a head and a body).
- "When I die, teh player just hangs rather than ragdoll to teh ground".
- "my bullets would land on my crew which tends to block the fight, make my bullets noclip to the crew".
- "The elevator on the casino is filled with gaps and holes, i need it in a clean build. Use sculta to model teh elevator using ethe xisiting elevator".
- "When npc dies in an exploding car, make their limbs all detached using our gore system".
- "Hide my crew whenever I am in a dialogue menu".
- "We don't need crew drivers, change their traits to something else".
- "for casino's hack, reduce 30 seconds to 15 seconds".
- "Optimisation: Reserahc how open worlds and GTA like games ted to optimsie theeir games, and how roblox otpimised their heavy open words and apply to thsi game. it gets laggy when you have fights".
- Pickers (two rounds, [[CrimeLife Tycoon Decisions]] and the decision notes below): drivers "Fit each one"; duffel "Full size, high on back"; lift "Both cabs, one design"; optimisation all four ("Shadows off small props", "Lights only near you", "Far NPCs animate less", "Simpler far meshes"); save "Yes, save after each part"; car gore "In the car + its blast"; dialogue "Every crew + strip".

## What changed

### Quick fixes
- **Casino upload 15 s:** `CasinoShared.Config.UploadSeconds` 30 to 15 (the hold after each computer's puzzle; `CasinoSpec` updated).
- **Duffel full size, high on the back:** `Heist.Services.DuffelBagAttachment` `WORN_SCALE` 0.75 to 1, `ATTACH_OFFSET` (0, -0.2, 0.95) to (0, 0.1, 1.0). The 2026-12-17 shrink was measured on the Handle part's box (2.0 x 2.1 x 2.3); the mesh is smaller: rendered on a rig from the side, the full-size bag rests on the back with nothing through the chest. Crew members share the module.
- **Your bullets pass through your crew:** `Blaster.Utility.castRays` (`addOwnSide`) leaves out the shooter's own side: a player's shot passes their crew members, a crew member's shot passes its owner and the rest of that crew. Crew models carry the tag `CrewSide` (`CrewService.spawnMember`; Don Corleone's offer while it lasts). One place for the client's tracer and crosshair, the server's `ShotResolver` and `EnemyAI`'s line of sight. Rival crews (a feud) still stop and take each other's shots.

### Wounds on the body (Injuries `place`)
- Root cause (measured): accessories (hair, hats, beards, backpacks) are MeshParts with **Box collision**: a "Blonde wavy ponytail" box is 1.46 x 3.13 x 2.28 studs. `outerHit` put the wound on the first visible thing a round met within 1.5 studs of the skin, so it hung on an invisible box in the air round the head and the back. A flat mark near a face's edge also stuck out past the body.
- Now: wounds go on the **body part** only (`outerHit` removed; 100 of 107 NPCs wear classic clothes, layered clothing on 8 hides a mark under it). `place(part, at, normal, size)` puts each mark flush (0.012 off) on the face it hit, kept inside that face's edges and shrunk to fit a narrow one (a hand 0.29); on a non-box mesh (`CollisionFidelity` not Box: a dynamic head) it sits on the hit point at 0.75 of its size. Bruises the same way. Checked on a rig in Edit: torso (a corner hit pulled inside), head front and side, arms, hand, a slash on a leg, all flush.
- Tried and dropped: wounds as `Texture`s painted on the body part (six padded images uploaded, unused, ids in `tools/vfx/gore/asset-ids.md`): on a MeshPart a Texture's tiles do not follow the face's studs (three wounds on one torso drew one, half a stud off; limb hits drew nothing). Trap recorded in [[Tween and Render Traps]].

### Death falls (RagdollController)
- Root cause (measured on the developer's avatar): `ragdoll()` turned collision on for **every** part of the character, accessories included. A scythe on the back and a back-holstered gun then dug into the floor and held the dead body up: the upper torso stayed at up-vector 1.00 while the hips leant 30 degrees. Now only the body parts (direct children of the character) collide when limp; accessories are made non-colliding (a stagger's recover puts back what it captured).
- A standing body with nothing pushing it also balanced on its feet (knees 5 degrees): a 7 studs/s shove died away in 0.13 s. **Topple:** 0.15 s after death (by then the server owns the body; a tip in the death frame was wiped by the client's last physics update) the body is leant `TOPPLE_STEP` 8 degrees over the outer edge of its soles on the falling side and turned over it at `TOPPLE_RATE` 2.4 rad/s, again every 0.12 s (8 tries) until the torso leans past 32 degrees. Away from the killing hit (the Humanoid's `HitFrom`) or backward. Never on a body already flung (moving at 2 studs/s or more) or already low (crawling, downed).
- **Limp bodies pass the living:** the `Ragdoll` group no longer collides with `EnemyCharacter` or `Players`: a crew member a step behind you propped your corpse at 30 to 48 degrees. Bodies still land on the floor and the props.
- Measured: 6 deaths of 6 flat within 1.5 s (head 1.6 to 1.9 studs, torso up-vector 0.0 to 0.16), backward, forward and both sides, crew beside.

### Exploding cars take everyone apart
- `Injuries.blowApart(humanoid, centre)`: an NPC the blast killed loses the head, both arms and both legs (`BLOW_APART` neck, shoulders, hips), each thrown out from the blast at `BLOW_SPEED` 38 (x 0.8 to 1.2). `CarHealth.explode` calls it for the riders and the bystanders the blast killed (picker "In the car + its blast"). Players never (gore is NPCs only); Gore off shows the pieces held on the body (GoreClient, as every cut).
- Found on the way: an NPC driver's body parts have `CanQuery` off (shots hit the car), and `Injuries.sever` / `cuttable` used `CanQuery` to spot a piece already cut, so nothing on a driver could be cut. A cut piece is now known by its `SeveredLimb` tag. And the wreck's `breakApart` destroys every joint under the car model, the driver sitting in it included: riders inside the car model are lifted out to Workspace first (`RIDER_CORPSE` 6 s).
- Measured: a traffic car blown up: its driver lost all five, the head 4 studs from the torso and rising at 1.2 s, 10 stump caps; two gang members beside it survived (55, 62 health) and kept their limbs.

### Crew hidden in a dialogue
- `DialogModule.hideOthers` also hides every crew model (tag `CrewSide`, yours and other players') on your screen: parts and faces `LocalTransparencyModifier` 1, plates, lights and effects off, the outline skipped (attribute `TalkHidden`, read by `CharacterOutlines`); exactly those come back; a crew member arriving mid-talk hides too. The crew strip (`CrewStripGui`) is a ScreenGui and already went with the HUD. Checked: during a talk TalkHidden true, torso 1, plate off, CrewStripGui off; after it all back.

### Crew roles: no drivers
- `Crew.Config.CHARACTERS` (keys unchanged, saved rosters safe): Fredo (`Mumbles`) **Bag man**, "Carries a bigger bag" (trait `bag` 1.6: 40 % of the base bag, a Common's is 25 %; `Config.bagShare`); CJ (`Rocket`) **Street soldier**, "Fast and accurate", ability "Smoke grenade" (speed 1.15, accuracy 1.3; `ABILITY_OF` Blaze); Dom Toretto (`Nitro`) **Bodyguard**, "Tough, draws police fire", ability "Covers you" (hp 1.6, taunt; `ABILITY_OF` TankTina). Badger's "Runner" moved to THIEF. The DRIVER kind and its colour are gone; Bodyguard is TANK and strong, Street soldier FIGHTER.
- Removed: the police-car shake-off (`CrewAbilities` Rocket branch, `SHAKE_*`, `PoliceCars` ShakeOff reader). Lines: Fredo "I'll carry the bag", Dom "Get behind me." and "I got your back. Family."

### Casino lift in Sculta (picker "Both cabs, one design")
- Found: the top cab (`Workspace.Lifts.CasinoTop`, behind the vault door) was a back wall, a handrail and a light: open sides, no floor (the casino's floor strips at two heights with holes between), no ceiling. The underground cab's sliding doors stopped 1.06 studs above its floor and the frame posts 0.23. The vault door's centre seam (two identical stacked parts) stayed standing in the middle of the open doorway.
- `Art/Props/CasinoLift/cab.sculta` (one parametric cab modelled on the underground one: a diamond-plate floor, steel walls with sunk panels above and below a rail, a ceiling with a lit panel in a recess, a front frame round the opening, a handrail on brackets), `build.sh` builds both sizes: top 6 x 2.57 x 8.4 inside a niche measured 2.84 deep between the vault slabs and the casino wall (front 0.15, back 0.12, floor 0.03 resting on the strips, ceiling 0.2 up to the niche's slab, opening 5.4 x 6.95 so the floor indicator sits on the lintel); underground 6.6 x 5.5 x 8.2 (its walls stop clear of the sliding doors; no front piece, it keeps its own door frame; its floor lengthened under the doors in Studio). Uploaded as group Models 88589120445975 (top) and 133585979030227 (underground) (`Art/Props/ids.json`), placed as `Cab` models in each lift with the old pieces' materials and colours. The replaced pieces are in `ServerStorage.CityQuarantine.Duplicates` (`CasinoTop_Back_old` and so on); the old light slabs stay unseen for their SurfaceLights.
- The underground doors and posts now run from the floor to the header (the doors' `Shut` CFrames updated; the thin seam strip 0.06 short at each end, no coplanar faces). The vault seam is `CasinoVaultDoor.Seam` and sinks with the slabs (`CasinoServer` leaves; the duplicate quarantined).
- No overlaps with the casino (GetPartsInPart; the top floor plate measured 0.015 above the strips, flagged only by its default collision hull), no z-fighting (`ZFighting_Test`).

### Optimisation
- **Research** (sources below): GTA V leans on level of detail: distant objects batched and low detail, distant lights drawn as cheap glows with the real light only near, streaming the world round the player and lowering detail when moving fast; animation level of detail for distant characters is reported (not confirmed by Rockstar). Roblox: StreamingEnabled (on, target 512), its own client animation throttling of far and off-screen characters (`ClientAnimatorThrottling` Default, on), fewer shadow casters and shadowed lights, `RenderFidelity` Automatic, fewer parts; SLIM needs a published Team Create place.
- **Measured** (Edit): 1,425 lights (1,400 on, 964 spot, 402 point, 59 surface, 2 shadowed), 46,600 visible shadow casters (17,895 under 6 studs, 6,319 thin), 17,956 meshes and unions (198 Precise), 114 characters with 2,400 shadow-casting parts. Shots add no lights. The client was render-bound in fights (2026-12-17 evening).
- **Shadows off small props** (Edit pass, `tools/optimise/shadow_fidelity_lod.luau`, re-runnable with an UNDO): 22,769 small or thin parts (longest side under 6 studs, or thinner than 0.35 and under 20 cubic studs) stop casting shadows, marked `ShadowLOD`; shadow casters 46,600 to 23,831. Characters untouched.
- **Simpler far meshes:** the 198 Precise meshes and unions to Automatic (marked `FidelityLOD`). Decorative `CanTouch` left alone (383 parts, too small a gain against the risk of a Touched trigger).
- **Lights only near you** (`StarterPlayerScripts.WorldLOD`, new): every map light farther than 160 studs (175 off, 15 of hysteresis) from the camera casts nothing on this screen (`Range` 0) and fades in as you come near (0.5 s). `Enabled` is never written: the first version wrote it and an alarm light the server switched off while far came back on near (a value already false gives no change event). Lights on characters and cars, and the screen's own, are left alone.
- **Far NPCs:** Roblox already lowers far characters' animation rate on each client (ClientAnimatorThrottling, Default); `WorldLOD` also drops the shadows of characters farther than 90 studs (back near). Faces were already limited to 80 studs (`Crew.Faces.RANGE`).
- Measured after: at the downtown view 2 lights on within 175 studs and 158 off; 26 to 35 far characters with no shadow parts; `WorldLOD` itself 0.14 s per 15 s on the client (about DayNight's). Frame times could not show the gain: unfocused Studio held 22.7 fps and 16.7 ms render before and after ([[Performance Measurement]]).

## Decisions
- Picks recorded in [[Enemy and World Decisions]] (crew roles, dialogue, optimisation), [[Robbery Decisions]] (lift, upload, duffel) and [[Weapon and Combat Decisions]] (car gore).
- Claude's calls: wounds as flush decals, not Textures; the topple's numbers (8 degrees a try, 2.4 rad/s, 0.15 s after death); limp bodies never collide with the living; the underground cab keeps its own doors and frame; light switching by Range, not Enabled; 160 / 90 studs; CanTouch left alone.

## Asset sources
- Lift cabs: **Sculta** (`Art/Props/CasinoLift/cab.sculta`, `build.sh`, via `npx sculta-3d`), uploaded with `Art/Props/upload_props.py` (group 4998611): 88589120445975, 133585979030227 (earlier uploads 114292785354051, 102603672426248, 76798526794495, 117295342204840 superseded). No Claude Design board (a remodel of an existing object from its measurements).
- Six padded wound textures uploaded and unused (listed in `tools/vfx/gore/asset-ids.md`).
- Everything else: the world (the lifts' doors, posts, panels, indicators, the vault seam).

## Statement check
- "Duffel bag is small": full size, high on the back, no clipping from the side. Met.
- "Bullet shot decals ... ON the surface of the body": flush on the body part, never on accessories, inside the face's edges. Met (checked on a rig; not seen in a live fight).
- "When I die, the player just hangs": 6 / 6 deaths flat; the scythe kickstand and the crew prop removed. Met.
- "make my bullets noclip to the crew": your shots pass your crew (and theirs pass you); a gang member's still hit them. Met.
- "The elevator on the casino is filled with gaps and holes ... Use sculta": both cabs closed shells from one Sculta design, door gaps closed, the seam fixed. Met; ridden in Play: not done (see Not verified).
- "When npc dies in an exploding car, make their limbs all detached": riders and blast victims lose head, arms and legs. Met.
- "Hide my crew whenever I am in a dialogue menu": every crew and the strip. Met.
- "We don't need crew drivers": no driver roles, traits or abilities left. Met.
- "reduce 30 seconds to 15 seconds": 15. Met.
- "Research ... apply ... laggy when you have fights": research summarised, four GTA-style measures applied; the frame-time gain not measurable in this Studio state. Partly met (by structure).
- Standing statements: no overlaps (checked), no coplanar faces (ZFighting_Test), reuse the world (doors, posts, panels reused; replaced pieces quarantined), phones (WorldLOD is screen-local and cheap), save after each part (done), never publish (done), camera home (done).

## Verified
- City 558 / 558 from a temporary Script in Play (new cases: wounds flush on the body with none on a hat, exploding car takes five, no drivers and the new roles; updated: CrewRobbery bag share, CasinoSpec 15 s). Heist `RunAll` 791 / 0. Earlier runs this batch: a ProfileGateway 5 s timeout and a CashClaimVFX miss, both passing on the rerun.
- Live in Play: the death falls (6 / 6), the crew ray casts both ways, the dialogue hide and restore, a traffic car explosion, the light switch near and far with the server's on and off, the far characters' shadows, WorldLOD's cost.

## Not verified
- A real fight's frame rate before and after (Studio capped at 22.7 fps unfocused).
- Riding the casino lift down and up in Play after the change (the Lift script and its frames are unchanged; only cosmetic pieces, the doors' height and their Shut CFrames changed).
- Wounds in a live gunfight on screen (placement checked on a rig in Edit, the rule by unit test).
- Two players: another player's crew hidden in your dialogue, others' shots at your crew.

## Left open
- In [[Open Items]]: the lift ride, a fight's feel, the new roles' balance, Fredo's 40 %.

## Links
[[Crew]] · [[Injuries and Gore]] · [[Ragdoll]] · [[Robbery Heists and Getaway]] · [[Weapons and Blaster]] · [[Quests and Dialogue]] · [[Vehicles and Garage]] · [[World Look and Lighting]] · [[Performance Measurement]]

Sources (research): [GTA V graphics study (Courrèges)](https://www.adriancourreges.com/blog/2015/11/02/gta-v-graphics-study/), [part 2](https://www.adriancourreges.com/blog/2015/11/02/gta-v-graphics-study-part-2/), [TechRadar: the tech that built GTA 5](https://techradar.com/news/gaming/the-tech-that-built-an-empire-how-rockstar-created-the-world-of-gta-5-1181281), [Roblox: instance streaming](https://create.roblox.com/docs/workspace/streaming), [DevForum: updates to animation throttling](https://devforum.roblox.com/t/updates-to-animation-throttling/1672224), [DevForum: animation throttling moving to opt-out](https://devforum.roblox.com/t/animation-throttling-is-moving-to-opt-out/1745000), [DevForum: optimising an open world](https://devforum.roblox.com/t/how-do-i-optimize-an-open-world-game/644847).
