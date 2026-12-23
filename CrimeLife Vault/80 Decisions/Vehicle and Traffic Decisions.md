---
type: decision
tags: [decision, vehicles, traffic, police, civilians]
updated: 2026-12-23
sources: ["The developer's pickers, 2026-12-04: [[90 Reference/Original Prompts/Tycoon/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|the prompt]]"]
---

# Vehicle and Traffic Decisions

## 2026-12-04: another game's systems are rebuilt from what they do, never copied
The developer asked for Criminal Life's car system and ragdoll civilians "using" REA, then rea-games. Neither can read a Roblox game; pulling its client scripts would need an exploit in the Roblox client (against the Terms of Use, a ban risk for the account and the group) and would copy another studio's work (their place has copying off). The developer picked "You play, I build": they play the game and send notes or recordings, Claude builds CrimeLife's own version and writes the behaviour down in the GAME.md format ([[Cars and Civilians Behavior Spec]]).

## 2026-12-04: what was picked
- Cars: NPC traffic, handling feel, police car chases. Not stealing cars.
- Ragdoll civilians: thrown by cars, knocked down by hits, stumble and fall, fall from heights.
- Keys: Space drift, Shift boost, F out (phones DRIFT, BOOST, OUT; pads X, R1, B).
- Boost: a nitro bar that refills (4 s, 8 s to refill).
- Get-up clip: the animation skill, GIF first.
- Police cars: only at 3+ stars (2 / 3 / 4 cars).

## 2026-12-04: how NPC cars move (Claude's call)
Physics movers (an AlignPosition and an AlignOrientation) on server-owned rigs, along a road graph read from the map: smooth on every screen, a few property writes a frame, and a ram can still knock one loose. Not a stepped suspension for every NPC car (server cost) and not anchored CFrames (jerky on clients, nothing to ram). Police drive the centre line, clear of both traffic lanes; traffic pulls over for a siren.

Related: [[Traffic and Police Cars]] · [[Vehicles and Garage]] · [[Decisions MOC]]

## 2026-12-05: what was picked
- Car reactions: drivers react, spin-outs and pile-ups, skid marks that stay, bump feedback; cars run people over (players too) and they get up.
- Death screen: a slanted ribbon, the cause as its title. Civilian hits: damage numbers, every hit reacts, downed and begging, kill rewards pop, "make them more ragdoll-like".
- Police: more cars, earlier (1 at 2 stars to 6 at 5), roadblocks at 4+, shooting from cars.

## 2026-12-05: people are never solid to a moving car (Claude's call)
A body the driver's client cannot push is a wall to that client: the car bucked and flew. A moving car passes through characters and the ram decides what happens to them; slow or parked, it is solid again.

## 2026-12-05: an NPC car is simulated where the nearest driving player is (Claude's call)
Two machines each simulating one of two colliding cars cannot make them push each other. The nearest driver within 45 studs runs the NPC car; their client reports hits, and the server checks every report (tag, numbers, distance, who runs it) before knocking a car loose or hurting it. [[70 Batches/2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos|2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos]]

## 2026-12-05: no stacking, panicked drivers
- Police pull up at free spots round a target whose car stands still (and get out) instead of ramming into the pile; any driven car lifted onto something lets go, and a car resting on another slides off (Claude's calls, after reproducing the stack).
- Picked: "About half floor it". Claude's call: they keep going forward along the road (whoever is in front is run over), not away from the attacker. [[70 Batches/2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts|2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts]]

## 2026-12-05 night: picks and calls
- Picked: your car takes half of the damage it deals to a car; running people over costs it little (1 a person).
- Claude's calls: loose NPC cars roll free where a client runs them (a held-still car froze and stalled the player); the server keeps the handbrake for knocked cars nobody is near (they park). [[70 Batches/2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props|2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props]]

## 2026-12-09: never anchored in the air (Claude's call)
- Every place that parks a car (anchors it when still, or stops a flung one) goes through `Vehicles.Placement.park`, which sets it down upright on the ground under it first.
- A 2 s sweep re-parks any anchored car whose support left: another car drove off, or the body under it went. Ground excludes characters, other cars and unanchored parts. [[70 Batches/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage|2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage]]

## 2026-12-10: the blueprint fleet
- Picked: the six new sheets go to the garage and traffic, the second police car into the police pool as an unmarked car; motorcycles later.
- Claude's calls: the unmarked car cuts in (role 2); the armoured truck takes 2.5x damage, SWAT 2x; prices and tunes by class; a maker's signature grille (the limo's, the off-roader's) became a generic barred one. [[70 Batches/2026-12-10 Sculta Car Fleet From Blueprints|2026-12-10 Sculta Car Fleet From Blueprints]]

## 2026-12-11: the low-poly fleet
- Picked: the review's low-poly look on all 19 now, the Flow sheets traced later; current colours kept (no new stripes or bands); a luxury sedan added.
- Claude's calls: the luxury car is the Executive Sedan at 45,000 (between the Mobster Muscle and the Stretch Limo); the cabin stays hollow for the crew, so bodies are 1,360-2,690 triangles instead of the review's 1,200; the unmarked car's giveaway is grille lights flashed by the siren, not a roof pair. [[70 Batches/2026-12-11 Low-Poly Car Fleet From Design Review|2026-12-11 Low-Poly Car Fleet From Design Review]]

## 2026-12-11: the steady chassis, reset and driving animations (Claude's calls; "you do all the judgement")
- **Fix the raycast chassis, don't swap it.** The design (one rigid body, a ray or sphere per wheel) is the standard arcade one; its fault was frame-rate dependence (a push worked out once a frame, held for the frame). Each corner now runs in 1/240 s steps inside the frame. Constraint suspensions were not taken up: harder to tune and network.
- **Damping from the body's speed, not the ray's change** (a kerb edge is a step the spring answers).
- **Per-corner load shares, anti-roll bars 0.5, anti-squat 0.6:** level at rest, flatter, no launch hop.
- **Self-right physically first, teleport second:** a driven car rolls back onto its wheels (about 2 s); the server's faded reset is for the wedged (4 s) and the fallen; X does it on demand. A parked car is set upright by `Placement.park`.
- **Reset in place, else the last upright spot:** not a respawn at a garage; the garage's point-to-spawn stays the way to bring a far car.
- **Hands by IK, the body by clips:** the grips follow each car's own modelled wheel; the clips are waist-and-neck layers so they fit every seat and avatar; only the look-back carries an arm.
- **IK only near the camera** (each screen enables what it watches): dozens of traffic drivers cost nothing far away.
[[70 Batches/2026-12-11 Driving Polish Reset Self-Righting Drive Animations|2026-12-11 Driving Polish Reset Self-Righting Drive Animations]]

## OBT's way in and out, a calm driver (2026-12-11, later)
- Picker "The OBT way": hop in with an arc, dip and bounce, calm sit with both hands on the wheel, climb out over the side; the lean, look-back and boost layers went.
- The hop and climb stay off until all four clips exist (no half-animated hop in the rest pose).
- A stopped car stays pass-through while a person is inside it. [[70 Batches/2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry|2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry]]

## 2026-12-19
- **Front doors cut from the bodies** (picker "Cut real front doors that swing", over the 2026-12-11 design review's "no door seams" for these two panels only): the doors and their windows swing on Motor6Ds, every screen animates them from the car's `Door<side>` attribute; rear seats keep OBT's hop.
- **Rims as a face:** a rim style sits on the car's own tyre rather than replacing the wheel. [[70 Batches/2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors|2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors]]

## 2026-12-22
- **Realistic entry replaces OBT's hop at every door** (developer: "not like OBT, I want a more realistic approach"): one set of clips (`CarEnter`, `CarLeave`, `DoorClose`) for the player, the crew and the carjack; the root follows the clip's own path (`Vehicles.CarEntry`). Van backs with no door keep the hop.
- **Rear doors only where the body has room** (picker "Cut rear doors too"): 10 bodies; a two-door body's back seat is got into through the front door on its side (`SeatHop.wayIn`, `CABIN_REACH` 2.6 studs).
- **Carjack rules** (picker "Traffic + police, +1 star"): a car under 6 studs/s, from its driver's door; +1 star; a civilian driver flees, an officer fights; the stolen car becomes the thief's to drive and is abandoned only after 60 s with its thief 150+ studs away (or dead, or gone from the game).
- **NPC fire hurts every car but its own** (developer: "Grenades or shots from criminals ... should"): a crew member spares its boss's car, stolen ones too. [[70 Batches/2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage|2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage]]

## 2026-12-22 (later): cabin fit and shooting from cars
- **Fit the rider, not the car** (picker "Cabin fit"): slouch, then hat off, then a shrink of at most 15%. On the developer's avatar no car needs the shrink.
- **The driver's body stays seated, only the gun arm goes out:** moving the body made the guns flicker.
- **14 of 76 seats have no window to shoot from** (listed in the batch note); the notice says so.
- **On touch, a car hides jump, roll and the XP bar:** the corner belongs to the fire button. [[70 Batches/2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings|2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings]]

## 2026-12-23: police arrive and leave by car
- **Who** (picker "All street police"): every officer sent for stars, an alarm or a radio call. Patrols and guards stay as they are; the Bank, NewsStation and Casino waves come in at their doors.
- **When** (picker "About 10 seconds"): the car starts out of sight about that far down the road.
- **Leaving** (picker "Back in the car, drive off"). Car wrecked, stolen or too far: they walk off.
- **The store waves drive up too** (Claude's call): at Gas2Go and SlowFoods they appeared on the street outside the door, which is what the developer complained about.
- **Boost strips** (picker "Along the doors and tail"). **Owned cars** have 3x health; police cars, traffic and SWAT trucks keep theirs. [[70 Batches/2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up|2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up]]
