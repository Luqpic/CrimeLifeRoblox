---
type: batch
tags: [batch, crew, turf, enemies, civilians, faces, ui]
updated: 2026-12-08
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-08 Evening Turf Blocks Crew Menu Icons Fire Animation Own Weapons Kazuma Civilian Faces|prompt and picks]]", "Studio Edit and Play, Crimelife city.rbxl (local file)"]
---

# 2026-12-08 evening: turf blocks, crew menu icons, own weapons, civilian faces

## Asked for
Verbatim in [[90 Reference/Original Prompts/Tycoon/2026-12-08 Evening Turf Blocks Crew Menu Icons Fire Animation Own Weapons Kazuma Civilian Faces|the prompt note]]. In short:
- turf shine lower, six new turfs that each stay inside one block of one ground;
- a less cluttered crew menu with icons (the developer will add and revamp icons);
- a fire animation;
- Legendary own weapons;
- one weapon per member;
- Kazuma had no VFX and no fight animation (check all);
- animated civilian faces.

## What changed
- **Kazuma's fight:** crew on the gunman's template carried a melee weapon and engaged at 0.1 of its 6-stud reach (0.6 studs), so they never swung. Melee now engages at `MELEE_ENGAGE_FRACTION` 0.9 of the reach (`EnemyAI:_engageRange`). This hit every melee member (Kiryu, Denver's crowbar and the others); the Thug and Security templates already used 0.9.
- **Kazuma's VFX:** still blocked by the upload. `Combat.AnimeFX.SHEETS` is empty until the seven sheets go up; see Left open.
- **Turf:**
  - The shine is about half (`Crew.TurfLook`).
  - Six turfs, each one block of one ground (`Workspace.PatrolKeepOut.GangTurf_*Spawner`): Bandits (1000, 3510), Saboteur (-215, 1130), Thug (-320, 2510), Offender (-785, 2055), Smuggler (-120, 1615), Disrupters (-560, 1360).
  - Each gang's pads and preview rigs moved inside its block ("Gangs move in").
  - A gang walks no nearer than `LEASH_BOX_INSET` 4 studs to its block's edge: `EnemySpawner` passes `leashBox`, and `EnemyAI:_leashed` and `_patrolPoint` clamp to it.
  - `TurfService.floorOf` reads the ground under the gang's pad. The old median of the points landed on a roof, 37 studs up.
- **Crew menu:**
  - Every button is an icon over one small word, from one list: `Crew.Config.MENU` (key: `icon` names an `UI.Icons` entry, `word` the label).
  - `UI.Kit` tiles any button carrying a `KitIcon` attribute.
  - The rows were re-laid: captions ORDERS and FIGHTS FIRST, four orders, five targets, and four actions (Gear, Train, Swap, Fire). Rename is icon only.
- **Firing:** hold FIRE, then the member waves you off (Roblox's wave emote 507770239), turns, droops its head and walks out of the line-up at 0.45 pace (`CrewStage.dismiss`). The card fades out and back to the empty slot. A short tap says "Hold FIRE to let them go."
- **Own weapons:** each Legendary carries a fitting game gun, locked: `Crew.Config.OWN_WEAPON` (Kiryu: `ServerStorage.CrewWeapons.Fists`). Their Gear tile reads SIGNATURE with the weapon's picture. A tap says "<name> only uses the <weapon>." and opens no picker.
- **One weapon per member:** a weapon you own goes to one member at a time (`Config.oneEach`, `RosterService` hydrator). The rest carry the free pistol or crowbar (`defaultGear`), and you keep yours.
- **Civilian faces:**
  - Each civilian wears a random crew classic head, tinted to its skin, marked `OwnFace` (`CivilianService._build`).
  - `Crew.Faces.civilian` picks the pose. In priority: wince when hit, scared while `Scared` (robbed or shot at), smile through a talk, laugh or wave (`Act`) or a chat with you (`Mode` talk), else its resting mood from `CivMood`: friendly and chatty cheerful, grumpy grumpy, shy tired.
  - Four new poses (scared, grumpy, cheerful, tired), and blinking as for the crew.
- **Hints in the menu:** two new hints use the red card (`report(false, …)`), because `NotificationController.show` holds a message until the open panel closes.

## Decisions
In [[CrimeLife Tycoon Decisions]] (2026-12-08 evening): the six blocks, gangs move in, icon over a word from one list, the walk-off reusing the wave emote, game guns locked, free pistol or crowbar, you keep your weapon, the civilian moods.

## Asset sources
- **World:** the six blocks, the existing pads and rigs.
- **Existing `UI.Icons`:** all menu icons (placeholders until the developer's revamp; prompts in [[GUI Revamp Icon Prompts]]).
- **Roblox:** the wave emote 507770239.
- **Weapons:** existing game guns; the Fists tool is new, with no mesh.
- **Faces:** the crew's classic heads ([[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|earlier batch]]).

## Statement check
- "lower the gradient's shine opacity": met, about half.
- "cannot cross the road, be in 2 different grounds": met. Each box is one block; the test checks every pad is inside its box.
- "It looks very cluttered. I'd prefer we have icons": met, icon and one word. "I plan to add more icons and revamp": one list, `Config.MENU`.
- "when you fire them, make an animation for it, not just disappear": met, the walk-off.
- "legendary characters have their own weapons": met. "a weapon can only be used by a single crew": met.
- "Kazuma ... wasn't doing any fighting animation": met for every melee member. "I didn't see any VFX": **not met**, the upload is blocked.
- "Give civilians animated faces too": met.

## Verified
- City suite **469 / 471** in Play. The 2 fails are `AnimeFX_Test`'s upload checks, which fail until the sheets are uploaded. Crew_Test has new cases: weapons, turf blocks, icons and civilian faces.
- **Turf:** all six pads sit inside their boxes at runtime. The Saboteur floor reads the ground, not the roof. Screenshot of the Thug park turf.
- **Fire:** the walk-off, logged in Play. Agent 47 waved for about 0.9 s, turned from yaw 179 to 89 and walked out; the model was destroyed, the slot emptied and the card faded back.
- **Menu:**
  - Screenshot: every label fits (`TextFits`), and the captions are on one line.
  - Kazuma's Gear reads "KIRYU KAZUMA only uses the Fists." with the picker shut (read back in Play).
- **Civilians:** all 8 spawned with `OwnFace` heads and FaceControls. Grumpy Noah Lopez held brow 0.5 and lip-down 0.4 on the client. Every pose property is a real FACS name (tested).

## Not verified
- **Screenshots:** the walk-off and a civilian's face could not be caught (the capture tool renders from its own camera and the civilian walked off). Some menu icons did not load: Roblox's servers refused Studio's and the shell's connections (`SslConnectFail`, curl exit 35) for most of the session.
- **Phone:** not walked on a phone this batch.
- **Cost:** the civilian faces were not measured. The cost should be small: the same 15 Hz loop within 80 studs, which held 8 civilians in this test.

## Left open
- **VFX upload:** the auto-mode classifier refused `upload_image` (and Studio answered 401 earlier). The seven sheets are in `Documents/Roblox/Blender/CrimeLife_VFX`.
- **Icons:** the developer will make them; prompts are in [[GUI Revamp Icon Prompts]].
- **Civilian heads:** a crew head can land on a civilian of the other style (heads are not split male and female).

## Links
[[Crew]] · [[Civilians]] · [[Enemies and Spawner]] · [[HUD and UI Shell]] · [[Open Items]]
