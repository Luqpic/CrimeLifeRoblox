---
type: batch
tags: [batch, vehicles, traffic, police, civilians, animation, arrests, bank, camera]
updated: 2026-12-05
sources: ["The developer's message, 2026-12-05 night, two picker rounds and a follow-up: [[90 Reference/Original Prompts/Tycoon/2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props|the prompt]]", "Studio live reads and Play measurements, Crimelife city.rbxl, 2026-12-05 night", "Blender: Blender/_skill/CrimeLife/Civilians/crawl_clips.py, Crawl_work.blend"]
---

# 2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props

Place: Crimelife City, local file `Roblox Games/Crimelife city.rbxl`. **Saved to the local file by Claude** (picker "Yes, save the local file"); mirrors refreshed from it. Not published.

## Asked for
Nine bugs (cuffed GUIs and camera, your own car never hurt, cars colliding before touching in narrow lanes, the aim not gliding, a car you crash into bugging, getting thrown out of your car by a car exploding next to it, police spawning inside the bank vault and a 15 s vault prompt, floating police cars), a crawl clip for downed enemies, police and civilians, a stomp finisher on bodies on the ground, Armed Police only from 4 stars and only they roll, more civilian props, then a bug hunt with a fun and vision check. Follow-up: running people over should cost the car little. The developer slept: every call after the pickers is Claude's, written below.

## What changed
- **Cuffed** (`ArrestClient`): any open menu or puzzle closes (`Panels.closeCurrent`), every other GUI goes (`CinematicBars.hideOthers("Cuffed")`, the break-free puzzle kept), the view narrows to 56 and the camera glides in to 9 studs (new `Cuffed` FOV source in `CameraAuthority`); all back when the cuffs come off, after the BUSTED screen if one is up (`DeathScreen` counts a GUI `CinematicBars.heldOff` as on, so the HUD can never stay off).
- **Your car takes damage** (`CarDriver` CarHit): half of what the NPC car you hit loses (picker "Half of it"), when the hit point is at your car's body; `CarCrash`'s speed-drop crash skips a crash into an NPC car (the report pays it; attribute `CarHitAt`). Running people over costs the car 1 a person (was 3; picker "Your car takes little").
- **Collisions before touching** (measured round SlowFoods): the look-ahead box that topples trees, props and bushes used bounding boxes and fired early by up to 9 studs on trees (1.7 on average), 5.5 on props, 2.5 on bushes. It now asks `GetPartsInPart` with an invisible probe posed as the box (`CarCrashClient`). The cars' collider is smaller than their bodies on all six rigs (it was not the cause). A wheel whose sphere met a wall beside it lost its spring and the corner sagged into the wall: it now finds the road under it with a thin ray (`Chassis.probe`).
- **The aim glide** (`CameraAuthority`, `ShoulderCamera`): the zoom's Quint-out did half of it in 0.1 s (measured: 72 to 64 in one frame, first and later aims alike); now 0.4 s ease in and out, the shoulder pull-in 0.35 s.
- **A car you crash into bugged.** Two causes. (1) A knocked car run on your machine was stepped with the handbrake, and a car under 1.5 studs/s is held still: it froze where it was hit and your car stuck against it (measured: moved 1 stud, then 10 s still, your car at 0 with W held). Loose NPC cars now roll free (`Chassis.freeRoll`: no hold-still, 0.45 grip): at 71 it was shoved 19 studs at 38 studs/s, spinning 3.5 rad/s, and pushable after. (2) Since this morning's bail-out, `knocked()` never built the server's suspension for a car nobody drove near (the driver's bail set `looseAt` first): such cars never settled. Keyed on its own flag now: parked 3.6 s after a shove, upright.
- **Thrown out by an explosion** (`ShotResolver`): a seated body is hurt by a car blast or a rocket but never ragdolled out of its seat (measured: 100 to 37 health, still in the DriveSeat, the car 400 to 370).
- **Bank vault** (`VaultDoor`, `HeistMarkers`): the roll / close hold is 5 s (was 10; `VaultDoorSpec` follows); the gold-room police (`HeistPoliceGoldSpawn1-3`) spawn 15 studs outside the door in the hall (they were placed just inside on 2026-11-21).
- **Floating police cars** (`PoliceCars.ground`): the rays hit the roads' invisible night light panel (694 x 669 studs at y 14, CanCollide off), so a direct chase aimed 10 studs up and the movers lifted the car. `RespectCanCollide` now; measured 3.3 studs over the road in a chase (4.5 at most in a ram).
- **Armed Police from 4 stars** (`Wanted.Constants`): 3 stars is 6 police, 4 stars 4 + 4 armed, 5 stars 4 + 6 (picker "A mix from 4 stars"); radio backup is Armed only from 4 stars too (`PoliceBrain`); `SquadPlan_Test` follows. **Only Armed Police roll** (`EnemyMoves.rollTo`: a Police template never rolls; gangs and guards still do).
- **Civilian props** (`CivilianService`, `ServerStorage.CivilianProps`): phone at the ear (new arm clip), takeaway coffee, the shopping bag, a backpack (an Accessory on the back, worn: kept in a fright), beige and blue handbags, a closed umbrella, a folded newspaper, besides the suitcase; about 6 in 10 carry one (`CARRY` shares). Phone and coffee built from parts; the rest Creator Store geometry (Source attribute on each template).
- **Crawl** (new `Enemy.Scripts.Downed`): police and gangs hit to 30 % or less (once a life) and civilians at 35 % (their downed mode, begging) drop to 5 health and crawl away on their belly at 2.6 studs/s (`Combat.Clips` Crawl over everything); police and gangs hold fire; any hit finishes them; left alone 8 s they get up (GetUpFront) and carry on. EnemyAI leaves a Downed body's walk speed alone.
- **Stomp** (`Finishers`, `CombatActions`): "E  STOMP" over anyone on the ground alive within 8 studs (downed and crawling, or knocked down); the player stands 1.55 studs from its torso and plays the stomp; the heel lands at 0.43 s and kills, with the finishers' reward and bonus.
- **Clips** (Route C, `Civilians/crawl_clips.py`, `Crawl_work.blend`, uploaded to group 4998611): CivCrawl 106404834402258 (1.2 s loop, belly crawl, the arms pulling, legs dragging), CivStomp 104787083803484 (1 s, knee up, heel down at frame 13), CivPhoneEar 135264942525369 (2 s, right arm only). GIFs: `Blender/_skill/CrimeLife/Civilians/gif/CivCrawl.gif`, `CivStomp.gif`, `CivPhoneEar.gif`. First crawl try read as a push-up shuffle (the IK hands never got ahead of the head); remade with joint angles.

## Decisions
- Knocked-loose cars roll free on the machine that runs them; the server keeps its handbrake for cars nobody is near (they park) ([[Vehicle and Traffic Decisions]]).
- A downed body is at 5 health: any hit kills it through the shot's own damage, so kill credit, XP, cash and wanted heat all work unchanged ([[Weapon and Combat Decisions]]).
- The stomp kills at once and pays like a finisher; civilians can be stomped too (the stars and the witnesses are the price).
- The arrest view rides the shared `CinematicBars.hideOthers` rather than its own GUI list.

## Asset sources
- Creator Store geometry, scripts stripped: backpack 112082161591109, handbags 4877834033, closed umbrella 105839362476832, newspaper 136788868116490. Parts: phone, takeaway coffee. World: nothing fitting (no cups, phones, bags or papers in the map).
- Blender (Route C): the three clips above.

## Statement check
- "break out of any GUI or menu when you are in handcuffed mode" / "hide all of your GUIs, zoom in the camera slightly": met (read back: only NotificationGui on, FOV 56, zoom 9; 28 GUIs back after).
- "You can hurt other cars but not your car": met (half). "very sensitive ... narrow areas": two causes fixed, measured; not driven behind SlowFoods by hand.
- "the camera would not glide": the curve changed; measured before, not after.
- "that car will bug": fixed and measured. "must stay in the car": met. Vault: met. Floating police: met.
- Crawl, stomp, armed police, rolls, props: met. Fun check: see Left open.
- [[Common Sense Completeness]]: the crawler's health bar (civilians), no shooting while down, a stomp prompt for knocked-down bodies too, worn backpacks not dropped, no two backpacks on one avatar, the cuffed view never strands the HUD.

## Verified
- Play read-backs and measurements above; crawl on a civilian and a Saboteur (5 health, Downed, the clip at Action4, 2.4 studs/s away, stunned 9.5 s); stomp through the real remote (hint "E  STOMP", the clip on the player, the civilian dead, 22 XP); props on 10 civilians (2 coffee, 2 suitcases, umbrella, backpack, phone, 3 none), the backpack seen worn.
- Suites: city 445 / 445 (temporary Script, ForceField), heist RunAll 788 passed, 0 failed. All edited scripts compile; no new errors in Play logs.

## Not verified
- By hand: the narrow lane behind SlowFoods, the new aim glide, a real arrest with the puzzle (the cuffed view was set by attribute), the crawl and stomp from a player's own screen, the phone clip on a walking civilian up close.
- Phones and pads; two players.

## Left open
- Fun check, Claude's notes: a downed enemy at 5 health makes fights end on a crawl more than on a death (feels good, but watch that police fights are not too easy); stomping civilians also heals 25 and refills ammo (the finishers' reward); the crawl lasts 8 s and then they are back up at 5 health (any hit ends them).
- See [[Open Items]].

## Links
[[Vehicles and Garage]] · [[Traffic and Police Cars]] · [[Police and Wanted]] · [[Civilians]] · [[Enemies and Spawner]] · [[Melee]] · [[Robbery Heists and Getaway]] · [[Camera Authority]] · [[Batch Log]]
