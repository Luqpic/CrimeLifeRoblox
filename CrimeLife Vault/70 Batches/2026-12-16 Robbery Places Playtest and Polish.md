---
type: batch
tags: [batch, robbery, crew, police, testing, ui, vfx, skills]
updated: 2026-12-16
sources: ["The developer's request, 2026-12-16: [[90 Reference/Original Prompts/Tycoon/2026-12-16 Robbery Places Polish Playtest Agent New Skills|prompt]]", "Playtest agent reports (Sonnet 5.5), one per place, in this session"]
---

# 2026-12-16 Robbery Places Playtest and Polish

Place: the local file `Roblox Games/Crimelife city .rbxl` (Studio "Crimelife city .rbxl"), saved by Claude after each place passed (picker "Yes, save after each place"), never published.

## Asked for
- Polish the robbery places; "my crew won't attack ready made polices that are in the new station place".
- An agent that playtests and tries to break each robbery place; Claude reviews and fixes; the agent replays to confirm. One place at a time.
- Try the new skills (picked: roblox-game-pipeline's QA phase, roblox-vfx, roblox-ui-maker; "I don't want stud style").
- Added mid-batch: "ensure the cursor is always a free cursor when there's a frame GUI on the screen while you are equiping a weapon ... Apply this to future modules (save to memory)".

## How the loop ran
A Sonnet 5.5 playtest agent per place (News Station, SlowFoods, Gas2Go, Bank, Casino), briefed with the place's numbers, the admin remote, and the test methods the earlier agents had worked out; Claude read each report, reproduced the doubtful findings itself, fixed in Edit, ran the suites, and sent the same agent back. Findings ids per place (NS, SF, G, B, C). The agents worked only in Play (no Edit writes, no saves).

Test methods worth keeping (they cost rounds to learn):
- Stand on the floor (raycast down, +3): a character placed in mid-air falls and the fall cancels a prompt hold; no PivotTo loop during a hold.
- Same-key prompts with `OnePerButton` show one at a time and `InputHoldBegin` on a hidden one does nothing; `PromptShown` does not fire for a prompt already shown.
- Client `Humanoid:MoveTo` is overridden by the default controls; `PlayerModule:GetControls():Disable()` first. A character holding a gun ignores it anyway.
- Clearing stars (admin `clearAllStars`) keeps a tester out of busts, but before this batch it also stopped the crew from fighting police.
- Server `Humanoid.MaxHealth = 1e6` keeps a tester alive and lets hits land (a ForceField stops the hits that make threats).

## What changed

### Crew and posted guards (the reported bug)
- **Root cause:** posted guards (`Heist.Components.GuardPost`, Witness-tagged rigs with `WitnessRole` "Guard") are not EnemyAIs, so `EnemyAI:_findHostileNpc` (which walks `activeEnemies`) never saw them; on top, a crew could hurt a guard only while its owner was `InHeist`.
- `EnemyAI:_findHostileNpc` also weighs Witness-tagged guards for a crew member (a `weigh` helper shared with the NPC loop).
- One rule, `ReplicatedStorage.Crew.Rivals.crewMayFightGuard(crew, guard)`: the owner `InHeist`, or the guard is the owner's foe: guard attribute `Foe<UserId>` (server time until; `Rivals.guardFoeKey`, `markGuardFoe`). `EnemyAI.crewMayFightGuard` (the seam, was `crewInHeist`), `canDamageHumanoid` and `_hostileTo` all use it.
- Foe marks: `GuardPost` while it targets a player (10 s after), when provoked (30 s); a crew member's hit on a guard provokes it against the owner; `CrewTactics` on a guard's hit on the owner or a member (10 s) and on ATTACK (20 s). ATTACK may name a guard anywhere (`CrewTactics.attackable`, `CrewStrip`).
- Picker "When they fight you": a guard that fights you or the crew is fair game even before the robbery; unprovoked guards are left alone (measured: 10 s next to one, 100 hp).

### Crew fights (found by the agents)
- **Robbing crew ignored fire (NS9):** `CrewRobbery.step` drops the rob job while `CrewTactics.threats(owner)` has anyone near; back to robbing once they're gone. Live: Brick left the register 0.4 s after the first hit and went back after the guard died.
- **Threats are fair game (SF8):** the `EnemyAI.ordered` hook (`CrewTactics`) now answers ordered OR threat, so police who shoot a starless owner are fought (stars used to be the only gate). Live: 0.4 s to Fighting, both store police down in 10 s with stars cleared.
- **A threat on another floor (NS14):** `CrewService.follow` sends the member to its owner's side when the threat is more than `CrewService.OTHER_FLOOR` (7) studs above or below (no path up to a balcony); the stuck rescue does the rest.
- **A member left far away never came back (NS18):** the break-off (`DROP_AT` / `DROP_NEAR`) set Patrol but kept `ai.target`, so the next think resumed the chase and the follow / rescue never ran. It clears the target now; and `rankWithThreats` refuses targets farther from the owner than the fight leash. Live: fighting a Casino guard, owner teleported 1,750 studs, member beside the owner in 0.5 s.

### Places
- **News Station zone (NS10):** `NewsStationZones.NewsroomZone` ran 44 studs past the building's east wall (the street, the parking lot and `NewsStationExitSpawn` counted as inside: walking past the door armed started the robbery; an ejected robber landed inside). Now the building's walls: CFrame (-653.55, 20.5, 1040.1), Size 55.1 x 37 x 127 (old values in attributes `OldSize`, `OldCFrame`). The other four places' exit spawns are outside their zones (checked).
- **Locked doors (SF6):** `SharedSystems.LockedDoor` makes its Pick Lock prompt `RequiresLineOfSight = false` (the door's own parts hid it from front and back). Every locked door (SlowFoods storage, News Station, Gas2Go, the Bank's deposit boxes).
- **Carry refusal text (G5):** `HeistShared.Config.SupplyCarryingRefusalMessage` "Put down what you're carrying first." (it said "Supplies" while you held an ATM, a gold bar or the Jewel).

### Free cursor (added mid-batch)
- `CameraAuthority.MouseBehavior` priorities Panel > Blaster > ShiftLock; a new `CameraAuthority.MouseIconEnabled` channel (Panel > Blaster). `UI.Panels.opened` claims "Panel" (Default, icon shown) and `Panels.closed` clears it; `Blaster.Scripts.GuiController` hides the icon through the channel instead of writing it. Every frame GUI already opens through `UI.Panels` (puzzles, keypads, lockpick, word scramble, cuffs, casino reels, dialogue, menus), so each gets it, and a new one does by opening through Panels.
- Live: gun out LockCenter / icon hidden; a panel open Default / shown; closed LockCenter / hidden with the gun still out. The SlowFoods and Gas2Go lockpick panels opened with a gun out read Default / shown.

### Bank (3 agent rounds)
- **Terminals:** a pressed terminal's prompt switches off (B2; it stayed "Activate" and opened nothing); Rearm brings it back.
- **Guard stuck in cover (B5):** `HeistMarkers.CoverPoint4` sat 0.93 studs from a HighBorder cover box, so the guard sent there climbed in and stayed out of reach; moved to (1348.6, -115.3, 2395.3) (clearance 3.19, a plain path; old in `OldPosition`). All six cover points now 3.19+.
- **How-to and invite cards (B8):** `UI.Panels.modal(name, on)` frees the cursor for a small card with buttons without hiding the HUD; `CrewFightHud` registers the how-to card and the crew invite.
- **Fingerprint (B11):** `HeistPuzzleController.clipper`: the target and every piece draw their tilted print inside a CanvasGroup ([[UI Layout Traps]]); checked on screen.
- **Death pan (B12):** `DeathScreen` starts the pan near the body when the camera was far (1,454 studs after a teleport) and clamps the cast under 1024 (it errored every frame).
- **Pit (B14):** `DeathVolume:_handleNpc`: an NPC that falls in dies (a timed officer stood in the pit for good, holding a place in its wave); crew left to the rescue.
- **Test seam:** `HeistPuzzles.peek(player)` (server only) returns the live attempt's state; the agents solved the fingerprint and read the pattern through the real GUI with it.
- Passed: terminal 1 by GUI, C4, Go to Vault, the lift down with the crew beside, the fingerprint and the vault door roll, vault loot accrual, Armed and gold-room police on clear ground, the crew killing guards (round 1).

### Casino (found ahead, then 2 agent rounds)
- **Boot blocker:** `RobbableObject` looked for its burst emitter only on the part nearest the model's pivot; the 288-part gold piles 1 and 2 keep theirs on another part, so the assert stopped `CasinoServer` at boot and nothing after it ran (jackpots, cameras, computers, the door, the lift, the police plan). `RobbableObject` now falls back to the model's `CashBurstEmitter`; `CasinoServer.robbable` builds each object in a pcall and warns. Live: "Casino booted: ... jackpots=3 computers=1 cameras=4".
- **Hack prompt (C1):** `MasterComputer`'s "Hack" needs no line of sight (an officer at the desk hid it; News Station too).
- Passed: the three computers for real (word hack, wire splice, pattern memory), three 30 s uploads with COME BACK, the lamps, Open Vault Door, the lift down with Brick beside, the Jewel taken and returned from the pit, the pit death message, a gold pile.

### Bank-in burst (roblox-vfx)
- The payoff had only the HUD's coin flight. `Combat.AnimeFX` recipe **Bank**: a gold flash (Impact, 0 s), a gold shockwave (Ring, 0.04 s, about 10 studs), the game's coin (`CashBurstEmitter`'s 134682502484497 as a still layer) thrown up and raining down (18, 0.06 s), gold sparkles last (0.15 s). Layers gained opt-in `still`, `delay`, `grow`, `drag`, `spin` (old recipes unchanged). `Heist.Services.Net:NotifyRobberySuccess` drops it at the robber, so every bank-in (bag or heavy carry) shows it to everyone near.
- Checked as the skill asks, frozen at 0.12, 0.5 and 1.1 s from a third-person distance: the ring shrank from 13 to 10 studs (it framed the whole screen) and the coins live 1.25 s (they fell through the floor before fading). Live: a SlowFoods bag banked at 210 studs (500 to 2,525), the server dropped the marker and the client played all four layers. `AnimeFX_Test` 3/3.
- Skill vs CrimeLife: CrimeLife's own runtime (`AnimeFX`, server marker, client player) instead of the skill's Emit module; its Blender flipbook sheets and the existing coin, nothing uploaded.

### UI sweep (roblox-ui-maker's property sweep)
Ported its checks (text fit, sibling button overlap, tap size, escaping children) and ran them on the robbery GUIs at the PC viewport (1083 x 679): HeistHUD in a live run clean; in Edit, HeistPuzzleGui (3 panels), LockpickGui, WordScrambleGui, HackCodeGui, HeistModals, DuffelUpgradeGui, CrewFightGui. No real defect: every `TEXT_NOFIT` had bounds inside its box (Edit's TextFits is unreliable, as the skill warns); the lockpick's Stop/Exit overlap is by design (Stop is the whole panel, Exit sits above it). Flag for the developer: close and exit buttons are 36 to 40 px at this size (the skill's floor is 44 on a phone), the bag-upgrade buttons 38 tall.

## Decisions
- Crew vs posted guards: "When they fight you" (picker). Recorded in [[Robbery Decisions]].
- Free cursor on every frame GUI, now and in future modules (developer). Recorded in [[GUI Rules]] and memory.
- By design, kept: rob and rip are one or the other per run (G2); a dropped carry goes back to its spot after `SupplyDespawnTime` (G1, the 2026-12-02 rule); the timer's eject consumes a heavy carry only inside the building (G8); the Manager escapes about 15 s after the alarm (SF2); `ALARM_LEVELS` small stores 2 (SF3); busts at low stars (SF4); a session runs on after its robbers die or are busted, and walking back in rejoins it (NS7, NS11, NS16); police at low health go Downed and the crew leaves them (NS13); the News Station roof floor is reached by the rung ladder at its north-west end (x -678.6, z 1104.5; the developer's answer; the crew can't path a ladder of parts and is put beside you).

## Asset sources
No new world objects. Two markers moved or resized (the News Station zone, Bank `CoverPoint4`). The bank-in burst reuses the Blender flipbook sheets and the game's coin texture; nothing uploaded.

## Statement check
- "my crew won't attack ready made polices" (News Station guards): met, live and by the agent (NS1-NS3, NS9, NS14).
- "assign an agent that will play test and try to break the robbery systems ... play test it again": met per place (agent rounds listed per place).
- "Do one by one": met, in the order News Station, SlowFoods, Gas2Go, Bank, Casino.
- Free cursor: met (live read-back), memory saved, rule in [[GUI Rules]].
- Reuse the world, no new objects ([[Developer Statements]]): met.
- Try the skills: roblox-game-pipeline's QA phase ran every round (logs, measured, defects with repro), roblox-vfx built the bank-in burst, roblox-ui-maker's sweep ran on the robbery GUIs; no stud style. Met.
- Save after each place: saved after each (News Station, SlowFoods, Gas2Go, Bank with the Casino boot fix, Casino, the burst). Never published.

## Verified
- Crew suites 37/37 (new: guard foes, threats are fair game), `AnimeFX_Test` 3/3, heist `RunAll` 788/0 after each place (one run 787/1, a known timing flake, clean on the rerun).
- Live numbers above and per place in [[Current Work]] (2026-12-16 request).
- After the Studio crash: all 22 changed scripts matched the 18:20 save by length and checksum; the zone and cover point edits were there.
- Mirrors: every changed script re-extracted from the saved file with `tools/rbxl_sources.py` (26 files, one new: `Heist.Components.DeathVolume`). Camera home.

## Not verified
- By a person: the Bank obby (moving platform), a deposit box lockpick, the gold bar over the carrier ledges, banking the Bank bag and the gold bar, the Casino underground (lasers, tiles, platform, gold piles 1 and 3), the Jewel and casino banking, jackpots and cameras, the crew fighting in the casino. A bot could not time the jumps or the needle.
- Phones: the sweep ran at the PC viewport only (no device emulator control).

## Left open
- B10: the Bank's inner timed police idled 28 to 39 studs from a robber at the vault door. SF5: a crew member chasing with no police near (target never identified). Sound ids 86958877432595, 88801896548939, 134782976018004 (`UI.SoundIds`) loaded as animations somewhere; asset 124987465 not found. Small close buttons (36 to 40 px). All in [[Open Items]].

## Links
[[Crew]] · [[Robbery Heists and Getaway]] · [[Police and Wanted]] · [[Camera Authority]] · [[HUD and UI Shell]] · [[Robbery Prompts]]
