---
type: batch
tags: [batch, police, traffic, vehicles, finishers, animation, robbery, civilians, enemies, bank, casino, lifts]
updated: 2026-12-05
sources: ["The developer's message, 2026-12-05 (after the late batch), two picker rounds and one mid-build picker: [[90 Reference/Original Prompts/Tycoon/2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts|the prompt]]", "Studio live reads and Play measurements, Crimelife city.rbxl, 2026-12-05", "Blender: Blender/_skill/CrimeLife/Civilians/rob_clips.py, Rob_work.blend", "CityMerge/builds/2026-12-05-lifts.luau"]
---

# 2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts

Place: Crimelife City, local file `Roblox Games/Crimelife city.rbxl`. **Saved to the local file by Claude** (picker "Yes, save the local file"; this also saved the late batch's changes); `CityScripts` mirrors refreshed (19 files). Not published.

## Asked for
One bug (police cars stacking on each other) and five changes: a closer stomp cinematic facing the stomped person's face; the register rob clip remade and the ATM its own; criminals attacking civilians; drivers of attacked cars sometimes flooring it (running you over) instead of getting out; the bank's teleport to the underground made a real lift with tweened doors, and the casino lift's doors fixed ("sticking out") and polished. Picks: in [[90 Reference/Original Prompts/Tycoon/2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts|the prompt note]].

## What changed
- **Police cars stacking** ([[Traffic and Police Cars]]). Reproduced at 5 stars with the player in a parked car: after 30 s, 10 police cars had parked in a pile round it and the next chasing car drove up onto two of them, 5 studs up, and stayed (a car on a roof is under CarDriver's 12-stud pushed-off limit). Three layers: a chasing car that reaches a target whose car stands still (under 4 studs/s, within 45) pulls up at a free spot round it (`freeSpot`: 14 / 21 / 28 studs, no car or other stop within 9) and its officer gets out, as for a target on foot; a driven car lifted 2.5 studs over its path for 0.3 s lets go (`CarDriver` LIFT); a loose or parked car found on another car slides off (`CarDriver.onTopOf`, `PoliceCars.unstack`, twice a second). Roles 5 and 6 no longer reuse 1's and 2's exact spot. Re-measured: cars parked 10 to 80 studs round the target, one brief landing on another at 20 s that slid off within 0.5 s.
- **Fleeing drivers** (`TrafficService` panic): a driver whose car is shot or hit without being knocked loose decides once: half floor it on along the road at 74 studs/s for 12 s (no junction stops, no siren yield, no dodge, people in front run down), half bail as before. Measured: 2 of 4 panicked, one reached 76 studs/s; one sat at a junction line it was already waiting at: fleeing cars now go at once.
- **Stomp camera** (`FinisherClient`, `Finishers`; picker "Low at their face"): the stomp's Begin carries "Stomp"; the camera cuts to the ground in front of the victim's face, just under their eyes and to one side, looking up past the face at the stomper, pushing in over 1.13 s (STOMP_HIT + 0.7); the heel's shake is harder (1.8). Falls back to the side shot when a wall is in the way. Screenshot: the screaming face in the foreground, the stomper above.
- **Register and ATM clips** (Route C, `Civilians/rob_clips.py`, `Rob_work.blend`; pickers "Pry it open, scoop cash", "Hack the keypad, grab cash"): CrimeRegisterOpen 128067376296781 (0.8 s: a hand slammed on the register, the drawer yanked), CrimeRegisterLoop 101184137161568 (2.37 s: scooping into the pockets, a glance over the shoulder), CrimeATMHack 129665113168110 (0.8 s: a device into the card slot), CrimeATMLoop 126060298340458 (2.37 s: fast taps, a look at the screen, the notes pulled out and stuffed away); hands placed at the measured heights (registers on counters 3.5 to 5.4 studs up, ATMs 7.5 tall), every frame within the 0.15-stud brush allowance, feet locked. `InteractionAnimations` plays an intro then its loop for Register, ATM (new kind: "rob atm", "rip out") and Kneel; `Combat.Clips` uses Register / RegisterOpen / ATM / ATMOpen. GIFs: `Blender/_skill/CrimeLife/Civilians/gif/Crime*.gif`.
- **Street muggings** (new `Civilians.Muggings`; pickers "Street muggings now and then", then mid-build "Street muggers": turf gangs stay home and civilians walk 134 to 205 studs from them, measured): every 35 to 70 s, round a player and never within 90 of a spawn plot, a lone Offender, Smuggler (pistols) or Thug (crowbar) spawns ahead of a walking civilian (out of sight, or 110+ studs from every player), walks up; the civilian freezes, hands up, begging (`CivilianService` MODES.mugged); the mugger talks (yellow callouts); 35 % bolt (shot twice or chased and hit), the rest hand it over and hurry off; near witnesses flee, one further off phones the police (MODES.call with a mugger: the nearest patrol officer heads there); then it walks off and is removed once unseen. It fights only a player who hits it (and police, as any criminal). `CivilianService` now reacts to hits from criminals (Tagged): down to the crawl when low, else away. Measured: a crowbar mugging that complied, a pistol mugging that bolted (shot, 100 to 73, tripped), a witness calling.
- **Lifts** (new `Lifts.Lift`, `LiftClient`, `CityMerge/builds/2026-12-05-lifts.luau`; picker "Step-in lift cabs, both"; [[Robbery Heists and Getaway]]): two cabs per lift; a ride moves everyone inside to the same spot in the other cab while both doors are shut (doors 1.1 s, ride 3.2 s: the hum, jolts and a light shake on screen, the floor count on the amber indicators, the ding). Calling opens the doors; standing inside 3.5 s with them open rides (the panel's E can lose to a call button's E outside); doors never shut on someone inside and a shut cab with someone in it opens (a rider was shut in the casino's top cab, measured). **Bank:** the lobby and vault ends already had freight-lift door props with space behind; cabs built there (9.8 x 12 x 5.4 each), the panels and seam bars slide 4.45 aside; the teleporters' prompts ("Go to Vault" after the C4, "Return to Lobby") now open the lift instead of teleporting (`Teleporter.validate` still rules the ride; the roster is joined on the ride down). **Casino:** the vault slabs sink their full 9.4 studs (they sank 5.6 of 9: the "sticking out"), staggered and eased, and are the top cab's doors (the vestibule behind them is the cab; its lift-door prop moved to `ServerStorage.LiftBackups`); below, a cab behind the underground lift doors (the west wall and trims shortened 7.5 studs, old sizes in attributes), called from "Call Lift". Measured: call, auto ride, arrival at the same spot, slabs sunk, sensor.

## Decisions
- Police pull up round a stopped target's car instead of ramming into a pile; any car that rides up onto another lets go and slides off ([[Vehicle and Traffic Decisions]]).
- Panicked drivers keep driving forward (they run over whoever is in front); a knocked-loose car still bails.
- Muggers are street criminals spawned for the mugging; turf gangs never leave their areas ([[Enemy and World Decisions]]).
- A lift is two cabs and a ride under shut doors; it leaves on its own 3.5 s after someone steps in; doors never shut on a rider ([[Robbery Decisions]]).

## Asset sources
- World: the bank's two freight-lift door props and the casino's underground lift doors reused as sliding doors; the casino vault slabs as the top cab's doors.
- Creator Store: "Dark Deception - Elevator Moving Loop" 18454901772 (ride hum), "Elevator Door Open/Close" 1614838684 (doors); the casino's own ding 6431334087.
- Built from parts: the cab interiors (walls, light, handrail, button panel, indicators).
- Blender (Route C): the four robbery clips above.

## Statement check
- "police cars would sometimes stack on top of each other": reproduced and fixed (measured).
- "stomp cinematic more close up and the camera faces the face": met (screenshot).
- "Remake the robbing cash register animation, atm gets their own": met (uploaded, wired, playing).
- "Criminals also can attack civilians too": met (street muggings, measured).
- "they sometimes will just keep driving in faster speed, often running over you": met (half, 74 studs/s, measured).
- "a lift building tween door instead of just an abrupt teleport": met at the casino (measured end to end); the bank's lift built and wired, its ride not run live (needs a full robbery).
- "the doors were sticking out when you open them, fix it and polish it": met (sink 9.4, staggered, eased, with sound).
- [[Common Sense Completeness]]: no rider shut in a cab; call buttons hidden behind shut doors (line of sight); muggers leave and despawn; a panicked car that is knocked loose still bails; the stomp shot falls back near walls.

## Verified
- Play read-backs above; city 450 / 450 (Lift_Test new: cab box, mapping, floor list, mugging rules), heist RunAll 788 passed, 0 failed. Edited scripts compile; the scan for locals used above their declaration is clean; no new errors in the logs (only the specs' own).

## Not verified
- The bank lift's ride live (a robbery through the terminals and the C4); the robbery hold playing the new clips through a real E (the scripted client is never shown the ATM prompt; each clip was loaded and played on the client instead); a mugger called police fight; phones and pads; two players.

## Left open
- Fun check, Claude's notes: muggings every 35 to 70 s near you may feel busy in a long session; the auto ride takes anyone who lingers in a cab 3.5 s. See [[Open Items]].

## Links
[[Traffic and Police Cars]] · [[Civilians]] · [[Enemies and Spawner]] · [[Melee]] · [[Robbery Heists and Getaway]] · [[Robbery Prompts]] · [[Batch Log]]
