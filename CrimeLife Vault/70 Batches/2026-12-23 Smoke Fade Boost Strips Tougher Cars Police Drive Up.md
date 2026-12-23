---
type: batch
tags: [batch, police, vehicles, vfx, ui, robbery]
updated: 2026-12-23
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-22 Explosion 2D Smoke Fade Boost Strips On Car Owned Cars Tougher Police Drive Up|the prompt and picks]]"]
---

# 2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up

## Asked for
Five things ([[90 Reference/Original Prompts/Tycoon/2026-12-22 Explosion 2D Smoke Fade Boost Strips On Car Owned Cars Tougher Police Drive Up|prompt]]): the explosion's 2D particles and smoke fade out too; the white boost strips sit on the car; owned vehicles are x3 more durable; police drive up in a police car instead of appearing; the "robbery started" message no longer lies on the robbery HUD. Picks: all street police, about 10 seconds, back in the car and drive off, strips along the doors and tail.

## What changed
**Explosion smoke** (`Combat.AnimeFX`)
- A particle that lives 1 s or more fades over its second half. A drawn sheet whose cloud breaks into crumbs (`AnimeFX.WHOLE`, measured frame by frame) is clear before it breaks, and stays on screen as long as before.
- An effect on a marker that is removed early (a blown-up car, a rocket) now plays on a part of its own until its last particle is gone.

**Boost strips** (`Vehicles.VehicleFX`, `Art/Cars/bake_strips.luau`)
- `StripDoor` and `StripTail` are baked on all 20 rigs, 0.06 studs off the metal: two strips along the doors, two off the rear corners.

**Owned cars:** `Catalog.OWNED_HEALTH = 3` (`CarHealth.setup(car, times)`): 300 health on a car of 100.

**Police drive up** (`Traffic.PoliceCars`, `Wanted.PoliceDispatcher`, `Wanted.SquadPlan`, `Vehicles.SeatHop`)
- Every squad officer and radio backup comes in a car from 1 star, also to a player on foot: 2 officers a car under 3 stars, up to 4 from 3. The car starts out of sight, comes down the road with its siren, stops at the kerb and the crew gets out through the doors.
- Let go of, they walk back, get in and drive off. A target who drives away is followed: they get back in first.
- The store waves at Gas2Go and SlowFoods drive up as well (`HeistPolice.byCar` in their configs). The Bank, NewsStation and Casino waves still come in at their doors.

**Robbery HUD** (`UI.HudLayout`, `HeistClient`, `Modules.NotificationController`, `TouchInputController`)
- The message sits under the robbery card, worked out from the card's place. On touch with a gun out it also stays left of the ammo pill, and the notification cards stay left of the gun's buttons, under the message, at 0.8 size.

## Found and fixed on the way
- Officers rarely got back in to chase: their thinking is held while they walk to the car.
- Police cars drove up onto other cars (13 to 41 studs high): they slow down behind a car and pass on the free side.
- A boxed-in player drew up to 12 cars: parked cars with their crew out now count against the star level's number.
- Two chase cars fell through the world over plots with no floor: a car checks the ground before it drives straight at someone.
- A stolen or wrecked police car left its officers trying to board it: they are called off. The people thrown out of a stolen car stand beside their own seat.
- ADMIN sat one row too low at start (a race with the Edit-only inset).
- In Edit ADMIN still sat beside GARAGE after the declutter batch; moved to its place in the one column, as in Play (`StarterGui.AdminHudGui.AdminButton`).
- Three police tests worked on the live police cars when run from a server Script (2 of them failed there, and one unhooked the cars): `setCarrier` returns the one before it and the tests put it back.

## Decisions
[[Vehicle and Traffic Decisions]] (2026-12-23).

## Asset sources
Nothing new was made or uploaded.

## Statement check
- "also meant the 2d particles and smoke that you made, fade that out as well": yes, every sheet, by unit test over all recipes; a car's blast watched frame by frame.
- "ensure it's on the vehicle and not floating above the vehcile": yes, all 20 by test, four by photo.
- "Owned Vehciles are x3 more durable": yes, 300 against 100.
- "make them drive up to you with a police car, not spawned out of nowhere": yes for every street officer and the two store waves.
- "robbery place notification overlaps with the the robbery HUD": gone on PC and phone, by photo.

## Verified
| Check | Result |
|---|---|
| 1, 3, 4, 5 stars on foot | first officers out after about 9 to 16 s; 5 stars: a cruiser with 4, two SWAT trucks with 3 each |
| Real driving at 4 and 5 stars | boxed in within 10 s; 986 samples, no car up on another, none fallen |
| Gas2Go robbery | three cars sent at 60 s, there 12 s later; an arrest; the officers walked back, got in and drove off |
| Police car blown up with its crew, police car stolen | everything cleaned up, no errors |
| Phone (iPhone 7), after the menu declutter | robbery card, message and ammo pill apart; three police cars at the kerb, officers out |
| Unit tests, from a server Script with the live police cars | 600 of 600; police still came by car afterwards |
| Heist specs | HeistPolice 18, Gas2GoConfig 5, RestaurantConfig 4, LocationServer 22, Casino 10, NewsStationConfig 5: all pass |
| Studio against the repo | 28 changed scripts the same |

## Not verified
- By eye: the rocket, grenade, pump and C4 smoke (only by the unit test). Radio backup on its own and the SlowFoods wave (same code as Gas2Go's).
- A real phone, two players at once.

## Left open
- On a phone with a gun out, VIEW and reload lie on the cash chip. Not new, not part of this request.
- A few chase cars wait behind their own roadblock or parked cars before they set off again.
- Old copies in `CityScripts/`: about 25 files with a space round the name, and `StarterGui.Custom Inventory.InventoryController.SETTINGS.luau` (the current one is the `Custom%20Inventory` file).

## Saved
Local file `Crimelife city .rbxl`, 2026-12-23, by Claude, with the icon set and declutter batches in it. Not published.

## Links
[[Traffic and Police Cars]] · [[Police and Wanted]] · [[Vehicles and Garage]] · [[Notifications]] · [[HUD and UI Shell]] · [[Robbery Heists and Getaway]]
