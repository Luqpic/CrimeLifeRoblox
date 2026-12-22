---
type: batch
tags: [batch, vehicles, combat, crew, vfx, animation, ui, mobile]
updated: 2026-12-22
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-22 Heads Inside Every Vehicle Drive By Shooting Lean Out Break Window Player And Crew|original prompt]]", "[[90 Reference/Original Prompts/Tycoon/2026-12-22 Effects Affect People And Objects Around Them|two messages sent during the work]]", "Live Studio work, `Crimelife city .rbxl` (Studio 4e076048), 2026-12-22"]
---

# 2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings

## Asked for

1. Test every vehicle for heads sticking out, and solve it creatively.
2. Fire guns (no melee) out of a car: break the window, lean out, shoot. The crew too.
3. Sent during the work: explosions and fire affect the people and objects round them and in contact.
4. Sent during the work: "The guns were moving like it's glitching", and first person must work in a car.

Pickers: "Cabin fit"; "Driver one-handed, riders all"; "Pull gun smashes, aim leans"; "On their own in a fight".

## What changed

- **Cabin fit** (`Vehicles.RiderFit`): every seat carries its roof height (`HeadRoom`) and door width (`SideRoom`). Whoever sits down slouches as far as that car needs, a hat that still touches is hidden until they get out, and only a leftover would shrink them (never below 85%). Players, crew, police and traffic.
- **Drive-by** (`Vehicles.DriveBy`, `DriveByServer`, `DriveByClient`): taking a gun out smashes your window with an elbow. You stay inside until you aim or fire, then lean out toward the target, and duck in to reload or 0.7 s after the last shot. The driver fires pistols and small SMGs (`OneHanded`) with one hand; riders use any gun. Melee is refused with a notice. The server checks seat, gun, window and arc.
- **First person** works in a car: V as on foot, the eye out of the window while you shoot, sights too.
- **Crew** (`CrewService.rideFight`): lean out on their own at whoever attacks you, whoever you shoot, and the ATTACK target. HOLD keeps them in.
- **Police gunners** smash their window and use the same lean (they leaned through the glass).
- **Blasts and fire** (`Vehicles.WorldBlast`): one module that every blast calls. Trees, bushes, benches, bins and lamps fall, hydrants burst, car windows break, petrol pumps chain, bodies and loose parts fly. Fire catches on whoever and whatever touches it and is passed on by contact. Out by a roll, water, or getting in a car. A death says "BURNT TO A CRISP" or "SET ON FIRE BY ...".

### Found and fixed on the way
- **Guns glitching:** moving any joint of a body drops its IKControls for a frame (7 to 10% of frames). The driver's body now stays still and only the arm goes out. See [[Physics and Character Traps]].
- **Crew never fought from the car:** the gate read `member.passive`, which is only updated on foot.
- **Crew elbows through the doors:** they swing 2.17 studs out in `RideIdle`; `CarEntry.ARM` 2.25, `TORSO` 0.85.
- **Phone: BOOST and RESET covered the fire button, DRIFT covered RELOAD and the minimap.** One layout now fits both sets. Jump, roll and the XP bar are hidden while you sit in a car on touch.
- **Phone: a tap on fire could throw you out of the car.** Roblox shows its jump button again when jumping is allowed again (standing up from a crouch). It is now kept hidden while seated.
- **Phone: no ammo count with several guns.** It went onto the first gun's hidden buttons.
- **Rock-like smoke lump on your own muzzle in first person,** in a car and on foot: it was drawn into the flash sheets (frames 4 to 16) and a smoke sprite sat on top. Within 7.5 studs of the camera the flash now plays only its star, with no smoke (`AnimeFX` layer fields `clear` and `cut`). From further away it looks as before.
- **RESET mended the window with the gun still out**, and the gun could no longer fire. Aiming or firing now smashes it again.

## Decisions

- The driver's body stays seated; only the arm goes out. That is what stopped the glitching.
- Seats with no usable window cannot shoot: the backs of the Coupe, SWAT truck, vans, Mobster and armoured bodies, and the middle seat of the trucks (14 of 76).
- The back seats of the two-door Hatch and Offroad lean through a quarter pane that is part of the body mesh, so that glass cannot vanish.
- A crew's aim from a car is its aim on foot (a level 1 Rookie hit 2 of 15 at 35 studs).
- A fire nobody caused burns anyone; one somebody caused follows the usual rules on who they may hurt.

## Asset sources

Blender, animate-roblox-characters: `SeatSlouch`, `WindowSmashL`, `WindowSmashR`, `LeanOut` (`Catalog.SEAT_CLIPS`; `DriveBy_work.blend`). Effects, sounds and glass shards are the game's own.

## Statement check

- "do their heads petrude out": measured on all 76 seats. Met.
- "use firearm (no melee) by breaking the window and lean": met, for the player and the crew.
- "effect people and objects around them and in contact too": met.
- "The guns were moving like it's glitching": measured clean after the change. "consider first person": met.
- [[Common Sense Completeness]]: phone layout, notices, window back on RESET, police gunners.

## Verified

| Check | Result |
|---|---|
| Unit tests, on the final code | 593 run, 590 passed; the 3 failures are the known `ProfileAdoption_Test` ones. New: `DriveBy_Test` (7), one in `AnimeFX_Test`. The known `Civilians_Test` furniture walk failed in one of the runs before |
| Muzzle flash, first person | MAC-10 in a car, AK47 and Mossberg 590 on foot: a clean star, no smoke over the view |
| Ammo count, iPhone 7 (device simulator) | "17 / 17" in its navy pill |
| 20 cars, 76 seats (developer's avatar) | 1 head 0.01 over the line (Luxury back seat), none shrunk, 158 hats hidden, no arm through a door (closest 0.15 inside) |
| Driver, third and first person | Glock and MAC-10 fire and hit; no flicker; sights fine |
| Rider, third and first person | AK47 and RPG fire; largest camera step 0.03 studs a frame while firing |
| V back, gun put away | the driving camera returns |
| Refused | bat, crowbar, AK47 and RPG at the wheel, each with its notice |
| Crew | ATTACK, HOLD, joins your target, defends you when hit; the member on the far side stays in |
| Police at 5 stars | the gunner broke the rear window and leaned out |
| RPG at a pump | pump, second pump, 5 people thrown, 3 on fire, props down, car wrecked; people 60 studs away untouched |
| C4 calls | near body on fire and thrown, rim body thrown, 24 studs away untouched |
| Fire | ground fire, burning car's hood, spread by touch, put out by a roll and by sitting in; the driver inside is safe |
| Bush | burns, falls, back whole in its own colour after 60 s |
| Death by fire | "SET YOURSELF ON FIRE" on the card |
| iPhone 7 (device simulator) | no buttons overlap in the car; fire, OUT and aiming by drag work; jump, roll and XP bar return on foot |
| Logs | no script errors on client or server |
| Studio against the repo | 35 of 35 scripts identical |

## Not verified

- A real phone, a real gamepad (L1 fires at the wheel) and a second player watching.
- Fire put out by hydrant water; the crew volley's blast (it calls the same function as the RPG).
- Frame rate in a big fire on a low-end phone. Caps: 14 people, 8 props, 40 loose parts.

## Left open

[[Open Items]]: on-foot phone buttons overlap; `Humanoid.Died` fires three times.

## Saved

Saved to the local file `Crimelife city .rbxl`. NOT published.

## Links

[[Vehicles and Garage]] · [[Weapons and Blaster]] · [[Crew]] · [[Traffic and Police Cars]] · [[HUD and UI Shell]]
