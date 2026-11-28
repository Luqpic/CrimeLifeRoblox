---
type: batch
tags: [batch, weapons, melee, heists, casino, guards, police]
updated: 2026-11-28
sources: ["90 Reference/Original Prompts/Tycoon/2026-11-28 New Guns and Casino Heist.md", "FPSSystem/Blaster/BuildNewPistolsShotguns.luau", "FPSSystem/Blaster/BuildMeleeFromCrowbar.luau"]
---

# 2026-11-28 New Guns and Casino Heist

Crimelife City, **local file** `Roblox Games/Crimelife city.rbxl` (the developer's pick: the cloud place "Crimelife Tycoon" was not open). Saved to the file after each part, never published.

## Asked for
Verbatim: [[2026-11-28 New Guns and Casino Heist]]. (1) More guns: low-poly Creator Store guns through the weapon pipeline, plus side-profile shots for a loadout photo. (2) A casino robbery: heavily guarded by security; the casino is mostly obby, so use it creatively; registers and ATMs as usual; the main robbery is a door opened by a button after hacking a computer; some casino machines robbable; the underground from the copy unlocks behind the door; lots of PvP; rewards above the Bank; falling into the pit kills.

Picker answers: Studio "Local file"; guns "10" + kinds "Fill existing tabs" and "Melee too"; shots "PNG only"; door "Hack 3 computers"; hack "Puzzle, then defend"; way down "Elevator behind door"; reward "About 2x Bank"; machines "Both kinds"; hazards "Laser grids", "Collapsing tiles", "Moving platforms"; guards "Heavy"; PvP "Anyone, door stays open"; obby "Computers on obby tops", "Chip stacks on routes", "Security cameras"; pit loot "Drops at the pit edge"; heat/time "Bank-like, longer".

## What changed

### Part 1: weapons
- **10 guns and 3 melee** in `ServerStorage.Weapons` + `Blaster.ViewModels`: Silenced Pistol, Smart Pistol (Burst), Machine Pistol (Pistol tab); MAC-10, AR Carbine, Battle Rifle, DMR (semi), M249 (AutoRifle tab); Pump Action, Double Barrel (Shotgun tab); Fire Axe, Baseball Bat, Machete (Melee). Rarity and Price inside the gacha bands (Common up to 450, Rare up to 700, Epic up to 950, Legendary above): 3 Common, 5 Rare, 4 Epic, 1 Legendary (M249 1,250). Each has a `Description`.
- **Sources** (Creator Store, free, no scripts kept): RabiMaster9 "16 Free Low Poly FPS Weapons" 110602808776017 (three pistols, Fire Axe), ouraneox "MAC10" 6169371009, Leadership_Day "Low Poly Weapons & Gear" 12914191488 (AR, Battle Rifle, DMR, Pump Action), ComradeMaz "M249" 4985579146, ThatNotTooDumbGuy "Low Poly Double Barrel Shotgun" 15339653213, gorebuster "Baseball bat and Machette" 506014597. Staged (flattened, joints and invisible hitboxes stripped, upright, muzzle +X) in `ServerStorage.WeaponSources.NewGuns`, out of the world.
- **Guns** through `FPSSystem/Blaster/BuildNewPistolsShotguns.luau`: 10 `SPECS` rows (donors Glock 17, AK47, Mossberg 590; per-row `nativeFwd`/`nativeUp`); `icon` is optional now (`""`: the developer asked for PNGs only, so the hotbar and shop show the name). `source()` also looks in `ServerStorage.WeaponSources`.
- **Melee** through the new `FPSSystem/Blaster/BuildMeleeFromCrowbar.luau` (Crowbar skeleton; Body hidden, Trims removed, the mesh welded from its handle end). Measured in Play: the equipped Tool's right hand sits at Body (0, 0.13, 0.98) and the viewmodel's at (-0.29, -0.04, 0); the Tool's `Handle` part (z -2.03) is NOT the hand. The handle end goes 0.32 behind the Tool hand and at the Knife viewmodel's handle point, blade toward Body -Z. Spec option `roll` (the Machete: 90 degrees). Machete has a 3 s bleed (4/s); no stun (the Baton stays the only stun).
- `WeaponViewmodelMotion.profiles`: 13 rows (Studio; the mirror got the same 13 lines).
- Clean-ups found by the shots: MAC-10 `Mesh6` (a 1.5-stud plate seen as a hair line), the Pump Action's 0.4-stud sight wire (Mesh1, 15 to 22), the Machete's two floating wedges, and the Machete re-staged 15 degrees straight from its blade's own axes.
- **Side-profile PNGs**: `Documents/Roblox/Loadout Shots 2026-11-28/` (13 transparent, 2048 wide, muzzle or tip right; `previews/` on green). Difference matte: every weapon shot twice in Edit against an unlit white and an unlit black `SurfaceGui` backdrop (FOV 12, post effects off, HUD hidden), alpha = 1 - (W - B) / (backdrop W - backdrop B). Gun-pixel drift between the pair 0 to 7 / 255.

### Part 2: the casino heist
- **A fifth location** on `Heist.Services.LocationServer`: `ServerScriptService.CasinoServer`, `ReplicatedStorage.CasinoShared` (`Config`, `PromptTemplates`, `ModelTemplates.JewelTool`, `Remotes`). Interior role "Casino": three `CasinoZone` parts (both wings from their neon roof blocks, and the underground). `Workspace.CasinoMarkers` (Persistent): `StatusBillboardAnchor`, `CasinoExitSpawn` (footpath outside the entrance), 14 `GuardPost`s, `HeistPoliceSpawn1..3`, `CasinoPoliceUnder1..3`. Session 720 s, cooldown 2400 s, bag 25,000, alarm 4 stars (cap 5).
- **Upstairs**: a cashier counter with 2 registers (2,000) and 2 ATMs (3,000) by the entrance; 8 marked slots "Crack Open" (hold 5, 1,500); 3 gold slots "Rig Jackpot" (`Heist.Components.CasinoJackpot`: stop three reels on the 7, server-timed, 4,000; a miss locks the machine 12 s, +0.5 heat, guards alerted); 9 chip stacks (500) on the obby routes and balconies; neon obby pads up to both balconies and a tower; 4 security cameras (`Heist.Components.CasinoCamera`: sweep +/-40 degrees over 8 s, cone 22 degrees, 70 studs, line of sight, Stealth's notice range; a sighting adds 0.5 heat and alerts every casino guard, at most once a 6 s per player; a 3 s hold on its hack box blinds it 30 s).
- **The door**: the two leaves at the far end of the slot floor are `CasinoMain.CasinoVaultDoor` with three lamps above. The three computers stand on the obby tops (wing A balcony end, wing B balcony end near the door, the tower). Each is `MasterComputer` (word hack, no code) then `BroadcastDesk` (a 30 s "upload" held within 12 studs, pauses, never resets). Each lamp goes green; with three, the button (`OpenBTN`'s prompt, "Open Vault Door") slides the leaves into the floor, opens the lift and starts the underground police plan. The door stays open (PvP: anyone may follow).
- **The lift**: no room behind the door (the outer wall is 2 studs back, a city building 10 beyond), so a lit lift car sits in the recess; "Ride Down" fades the screen and moves the rider to the underground lobby; "Ride Up" in the underground lobby brings them back in front of the door.
- **The underground**: `UnderGroundCasino` moved out of `ServerStorage.CityQuarantine.StagingSlab` to `Workspace.Map.Robbery.CasinoUnderground`, centre (-700, -300, 2790), sealed in `Workspace.Map.UndergroundShells.Casino` (six slabs, the Bank's way). A catwalk at y -310 over a pit (floor -337) with three gaps: 4 blinking lasers on the first straight (`LaserHazard`, 25 % of max health a touch), 3 collapsing tiles over the 12-stud gap (`Heist.Components.CollapsingTile`), a 6-stud plain jump, and a platform bobbing 8 studs in the 9-stud gap (`Heist.Components.MovingPlatform`, server-owned servo). The vault at the end: 3 gold piles "Grab Gold" (4,000 each) and the Jewel ("Take Jewel", a 15,000 heavy carry banked 200 studs out like the gold bar, `CarryGetaway`). The cage's latch bar is non-solid so its gate is open. 4 armed guards below.
- **The pit**: below y -330 inside the underground a player dies (`WantedService.markHurt` first, as the Bank's pit). A dead participant's bag drops at the last ground they stood on (new opt-in `LocationServer` `dropPosition`). A Jewel below the pit line goes back to its plinth.
- **Guards** (Heavy): 14 Security rigs (`GuardPost`, always posted, fight once the robbery starts or for a wanted or provoking player): balconies 4 armed (Security rig with the Police rig's Mateba and aim), the floor 4 batons, the door 2 armed, underground 4 armed. Police: 3 into the casino at 2:30, +2 every 90 s, cap 8; from the door's opening 3 Armed Police into the underground lobby at +20 s, +2 every 60 s, cap 6.
- **Shared modules extended by opt-in deps** (default behaviour unchanged): `MasterComputer` (`objectText`, `revealCode = false`, `onAttemptStart`); `BroadcastDesk` (`texts`); `LocationServer` (`dropPosition`).
- **Registered**: `HeistClient` (`LOCATIONS`, `MARKER_FOLDERS`, `CONFIG_FOLDERS`: the timer, duffel and getaway widgets and the status badge), `UiButtonEffects`, `HeistShared.Config.LocationPhrase` ("the Casino"), `Wanted.Constants` (`ALARM_LEVELS.Casino` 4, `HEAT_CAPS.Casino` 5), `PoliceDispatcher` (`MARKERS`, `ROBBERY_ZONE_FOLDERS` + "CasinoZones", `LOCATION_MODEL` with a dotted path "Map.Robbery.CasinoMain"), `Admin.Config` (`HEISTS`, `PLACES`), `Admin.Hooks.casino` (the live parts, for the panel and tests).
- **Client**: `StarterPlayerScripts.CasinoClient` (the camera sweep drawn locally from attributes; the reel GUI with STOP, E, Space or pad A; the lift fade).
- **World fixes**: the two invisible solid walls on the balconies' inner edges (`BalconyGhostWall`, 150 x 23 x 3) are now non-solid and non-queryable: they blocked the obby onto the balconies, the cameras' view of the room and the balcony guards' shots.
- **Tests**: `Heist.Tests.CasinoSpec` (10 cases: config, heat, tags, the sweep, the cone, reel timing and ping allowance, MasterComputer with and without code reveal, the desk's wording). `Admin_Test` used "Casino" as an unknown heist: now "Warehouse", plus "Casino" is valid.

## Decisions
- New guns: names describe the Rabi pistols (Silenced, Smart, Machine) and the Leadership guns (AR Carbine, Battle Rifle, DMR, Pump Action); stats, prices and rarities are Claude's, inside the existing bands. The Smart Pistol fires 3-round bursts. No icons: the developer makes the loadout art from the PNGs.
- Casino rulings by Claude: all guards are Security rigs (the request said "security guards"); the third computer sits on a new tower; the lift is a fade and move (no space behind the door); the platform bobs vertically (sideways it hit the catwalk's railings); camera heat 0.5, cooldown 6 s; jackpot window +/-0.16 s per reel, ping forgiven up to 0.25 s; the cage gate opened by its latch bar.

## Verified
In Play on the local file, by read-back (screen captures stopped working mid-session, see Not verified):
- Weapons: catalog has all 13 (category, rarity, price); equipping each: 0 client and 0 server errors; first person upright, muzzle forward for the DMR, Smart Pistol and AR Carbine; the Fire Axe handle in the hand in third and first person (the first build had the Machete's handle at the far end; the hand points above fixed it).
- Casino end to end: armed entry -> Active, participant, heat 4; all three computers hacked (lamps green, "HACKED"); the button opened the door (leaves at y 1.9, non-solid); "Ride Down" -> (-700, -316, 2612); a jackpot won (+4,000) and another missed (locked 12 s, heat +0.5); cameras spotted a player in the open on 3 of 4 sweeps tried (the 4th was occluded); a tile fell 1.5 s after a step; the lasers cycled (transparency 0 to 1); the platform bobbed between y -310.5 and -317.4; the Jewel taken (carry "Casino" widget), ridden up and banked 200 studs out: cash +15,000 once; a bag of 3,000 banked at 200 studs: cash +4,000 (with the jackpot); a pit death dropped the bag at the last catwalk spot (-700, -308.95, 2825), not in the pit; 14 guards alive; after the door opened 7 police-faction NPCs below (4 guards + the first wave of 3); 0 server errors.
- Suites (fresh Play): city 407 / 407 (from a temporary Script), heist 781 passed / 0 failed (+10 casino).
- World: Workspace 148,102 instances; the casino adds about 3,900 parts at run time (the underground 3,673, streamed); 0 scripts in `Map.Robbery`.

## Not verified
- **No screenshots of the finished casino.** `screen_capture` hung from the middle of the casino work (Edit and Play; probably the display slept). The door, lamps, lift car, pads, cameras, cashier and slot gold were placed by code and checked by read-back only.
- Real input: a human hacking (the word puzzle typed), holding prompts, the reel GUI on phone, console and PC, jumping the gaps and tiles, riding the bobbing platform; the jackpot's feel.
- Two players: PvP at the door and below, a rival taking a dropped bag, rivals following through the open door.
- Guards and police fighting a real player (the tests ran with a ForceField).
- Third person holds of the 10 guns beyond the spot checks; fire, reload and ADS feel.
- The cloud place: everything is in the local file only.

## Left open
See [[Open Items]] (casino block): icons for the 13 weapons, a look at the casino, a two-player run, the local file vs the cloud place, the machete's crude model, the jewel carry's walk speed (read 5.5 while carrying), the `WeaponViewmodelMotion` mirror lag.

## Links
[[Robbery Heists and Getaway]] · [[Weapons and Blaster]] · [[Melee]] · [[Police and Wanted]] · [[City Map and Plots]] · [[Add a Gun]] · [[Add a Melee Weapon]] · [[Robbery Decisions]] · [[Weapon and Combat Decisions]]
