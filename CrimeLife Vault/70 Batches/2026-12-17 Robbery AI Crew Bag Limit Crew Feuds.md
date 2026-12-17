---
type: batch
tags: [batch, robbery, crew, npc-ai, monetisation, testing]
updated: 2026-12-17
sources: ["The developer's request, 2026-12-17 night: [[90 Reference/Original Prompts/Tycoon/2026-12-17 Robbery AI Crew Bag Limit Crew Feuds|prompt]]", "Playtest agent reports (Sonnet 5.5), one per place, in this session"]
---

# 2026-12-17 Robbery AI Crew Bag Limit Crew Feuds

Place: the local file `Roblox Games/Crimelife city .rbxl` (Studio "Crimelife city .rbxl"), **saved by Claude after each verified part** (picker "Playtest agent, you save"), never published.

## Asked for
- "There were alot of inconsistencies to teh robbery, you still need to continuously imrpove the AI system of the enemeis and the crew."
- "Set a limit to duffelbag size for crew, however you can upgrade their duffelsize by gaempass."
- "Add more ideas and sharpen the crew system. Especially what happens when a crew engages with another crew."
- Added mid-batch: "Also please do ensure the physics in teh game line up, have an agent study all teh physics in the game, report what's wrong and seems unlogical such as objects floating liike duffelbags, ect. Then fix it." Then: "I am going out now so now questions for this pormpt" (defaults taken, no pickers).
- Pickers (one round): crew bags "By rarity, x2 pass"; feuds "Feud on any hit"; extras all four ("Standoff and callouts", "Smarter crew fights", "Bag stakes", "Retreat and rewards"); test "Playtest agent, you save".

## What changed

### Crew bag limit and the CREW DUFFELS X2 pass
- `Crew.Config.BAG_SHARE` by rarity of the place's BASE bag (`BankInstance:GetBaseDuffelCap()`, the config `DuffelCap` before any pass): Common 25 %, Rare 35 %, Epic 50 %, Legendary 75 %. `Config.bagMult(player)`: x2 with the pass `CrewDuffelX2` (`Config.BAG_PASS`, attribute `GamepassOwned_CrewDuffelX2`). The owner's own Duffel X2 / X4 no longer stretch crew bags (they made three Legendaries carry 4.5 bags).
- `CrewRobbery.capFor(member, bank)` = base x share x mult. A member takes objects **while its bag is below its cap; the last take may top it over** (SlowFoods playtest SF1: a Common's 1,000 fitted no 2,000 register, so the crew never robbed there). Rarity decides how many takes.
- The pass: `Monetization.Constants.Gamepasses` entry `CrewDuffelX2` "CREW DUFFELS X2", "Your crew carry twice the cash", R$299, id 0 (the STORE tile reads COMING SOON until the developer pastes the id); `StoreController.PASS_ICONS.CrewDuffelX2 = "Duffel"`. The crew sheet (`CrewGui.CrewController.bagOf`) shows "DUFFEL: n% of the base bag" and the pass line.

### Crew feuds (picker "Feud on any hit")
- `Crew.Rivals`: `FEUD_FOR` 30 s; `feudKey(userId)`, `feuding(a, b)`, `markFeud(a, b, s)` (player attributes `Feud<UserId>`, server time until, either side's mark counts; at most every 0.5 s). `Rivals.rivals` = same challenge, same turf **or a feud**, never on a plot (`PlotSafe` on the player or the crew model).
- `canDamageHumanoid`: a player may hurt another player's crew member (not their own, not one on a plot); the hit starts the feud. `PlotService` marks crew models `PlotSafe` on any plot.
- `Crew.FeudService` (new, started by `CrewServer`): Blaster `Tagged` between two sides starts or renews the feud (news to both, both crews shout "Feud"); `Eliminated` counts knockouts and pays the winner $100 (a crew member) or $250 (a player) and 15 XP, **once per victim per 180 s** (a ceiling: anti-farm by victim key; a determined alt farm would need a per-pair daily cap); the end: "Feud with X over: you WON / LOST, a to b." or "even". Player attributes `FeudVs`, `FeudEnds`, `FeudCount` ("mine|theirs"), `CrewOutnumbered` (the rival side has 2+ more fighters within 120 studs of you).
- `CrewTactics` Tagged: a **player** who hurts you or a member is a threat too (was NPCs only).
- HUD: the CrewFightGui Fight card shows "CREW FEUD", the time left, "vs NAME", "KOs a to b" (or the outnumbered line) while no challenge is on. Outlines: a rival player or crew turns orange (`CharacterOutlines` look "rival").

### Sharper crew fights, standoff, retreat (CrewService)
- **Spread:** `rankWithThreats` adds `SPREAD` 25 per teammate already on a target; **finish the weak:** a target under 35 % health gains `FINISH` 40; **duel:** a Legendary gains `DUEL` 60 on another player's Legendary. (Live: three spread Rookies left five rivals at 15 to 90 % and downed none in 9 s, so FINISH was added.)
- **Bodyguard:** `bodyguardOf(owner)` (a healer, else a tank, else the lowest slot, with two or more following) keeps `GUARD_NEAR` 22 studs while the owner is under fire; CrewState "Covering you" when it has no target. **Outnumbered:** the whole crew keeps `TIGHT` 30 (shout "FallBack"). Both through EnemyAI's leash round the owner (`config.leashRadius`, `spawnPosition`) with `ai.tightLeash` skipping the chase slack (`EnemyAI:_extendLeash`).
- **Fall back:** a fighting member under 30 % health falls back 4 s (again after 15 s) to a healer of its crew (patched 20 %) or behind its owner, fire held, CrewState "Falling back". Not a member at its post.
- **Standoff:** another player's crew member within 35 studs, in sight and not a rival: the member faces it with its gun out, CrewState "Squaring off", calls "Rival crew!" once per 45 s per crew. Scans `CrewService.crews` only.
- Callouts: `crewRival`, `crewFeud`, `crewFallBack`, `crewGrab` (kid-safe, no dashes).

### Bag stakes
- `DuffelDrop.live` (weak map bag -> dropper) and `DuffelDrop:TakeSome(bag, owner, room)` (the owner joins the robbery, the rest stays on the ground, gone when empty).
- `CrewRobbery` grab step (after the threat check, before robbing): the nearest robber with room takes a dropped bag within `GRAB_RANGE` 45 of its owner (only one robbery's cash per bag). Live: 1,400 and 900 grabbed and banked; the News Station agent saw two bags collected within 2 s.

### Robbery AI (playtest rounds)
- **A guard aiming at you is a threat (NS):** `CrewTactics.isThreat` / `threats` count a posted guard with a live `Foe<UserId>` mark (GuardPost sets it while you are its target), not only one that hit. Crew reaction 1.1 s / 2.6 s -> 0.5 s / 0.5 s (two runs).
- **Downed guards finished (NS3):** `finishStep` also scans Witness guards (they are Enemy-tagged but not EnemyAIs); before, the crew stood beside a crawling guard until it got up. Finished in 1.6 to 2.5 s.
- **Another floor (NS1/NS2):** `follow` counts a member more than `OTHER_FLOOR` (7) studs from its owner's height as not at its spot; `rescue`'s stuck clock runs there and partial ladder climbs no longer restart it. Live: owner up the News Station ladder, all three put beside them in 3.1 s; one fought and killed the upstairs guard.
- **SlowFoods (SF1, a regression from the bag limit):** a Common's 1,000 bag fitted no 2,000 register, so the crew never robbed; now the last take may top a bag over (see above). Replay: each Rookie robbed one register (6,000), none twice, cashiers unhurt, banked once. CrewState "Covering you" for the bodyguard with no target (it read as idle "Following").
- **Gas2Go:** G1 a member walked into a wall toward a register for 60 s+: `CrewRobbery` gives up a walk or a bag grab that gains under 1.5 studs in `WALK_STUCK` 4 s and skips it `SKIP_FOR` 20 s (replay: gave up in 3 s, robbed it later from another side). G2 all three stacked on one officer while a second shot at them (EnemyAI never re-picks an NPC target, and only an officer that hit was a threat): `CrewService.spreadStep` once a second moves a member whose target has more teammates on it than another foe fighting the crew (targeting the owner or a member, a threat, a guard's foe mark), within `SPREAD_REACH` 45 studs unseen or in sight, never off a target under 35 % (live, two spawned officers: a 2 + 1 split at 1.5 s, then one member per officer as the wave grew). G3 downed officers left to crawl: `FINISH_CHANCE` 1 (was 0.75), a despawned target is let go at once, and `CrewTactics.DOWNED_GRACE` 15 s keeps a downed threat a threat (it holds fire, so its last hit aged out and a starless owner's crew let it get up).
- **Bank (one round, the route gated):** the lobby lift refuses riders until the vault is breached (terminals and C4), so the agent teleported underground (no participant, so guards ignored it: by design) and could not repeat a scenario (guards stay dead for the session). Found: B10 the inner timed officers from a side with no path stood idle; `HeistPolice` now skips a spawn side whose last steering path check failed (`REACH_MEMORY` 20 s; spec 17). Crew placed beside the owner 0.5 s after the teleport, spread over the guards in 2.6 s, finished the downed ones, back to Following, never stuck.
- **Casino (one round):** crew rob-then-fight switching, "Covering you", "Falling back" at 16 to 22 hp, the 2:30 wave on time, no civilian hit. C4 a member falling back while its owner was put 960 studs away stayed behind: falling back now only near the owner (`DROP_AT`). C2 (two members Following with police shooting) did not reproduce on open ground (4 stars, six then thirteen officers: all three engaged in 0.5 s on three officers and held 15 s); C1 (guards slow to see an armed robber: line of sight and post activation range) and C3 (two officers in Chase with no movement) left open.

### Physics audit (added mid-batch: "ensure the physics in the game line up ... objects floating like duffelbags")
A Sonnet agent scanned about 1,500 props across the robbery places, plots and city props in Edit (read-only, 5 down-rays under each, mounted and hanging parts listed apart) and measured runtime physics in Play. The static world was clean (0 floating, 0 sunk props); the defects were in the runtime code.
- **P1 dropped bags hung in mid-air:** `DuffelDrop:Drop` looked down 12 studs and, on a miss, put the bag 3 studs under the drop point (anchored): a robber dying 13+ studs up left it hanging (measured gaps 13 and 30). Now `DuffelDrop.GROUND_RAY` 250 studs, `RespectCanCollide`, characters and `workspace.Enemies` ignored. Live: drops from 18 and 34 studs over a road and over a former light plane: gap 0.00 each.
- **P2 invisible light planes caught rays:** 90 invisible, non-collidable `Map` parts with a light (the `SurfaceLightRoad` planes, one 694 x 669 at y 14 over the roads) had `CanQuery` true, so bags (and any default raycast: shots, roof checks) stopped on them. `CanQuery = false` (attribute `WasQueryable`); the other 165 invisible non-collidable parts kept it (zones query them).
- **P3 the worn duffel ran through the torso:** at (0, -0.3, 0.65) and full size the 2.0 x 2.1 x 2.3 bag passed through the 0.98-deep UpperTorso and added 20 to the wearer's mass. `DuffelBagAttachment.WORN_SCALE` 0.75 (the pop tweens to it), offset (0, -0.2, 0.95) (checked from the side: resting on the back), parts `Massless` and non-collidable. Same module for crew members. The heist spec's "full size" now reads the worn size.
- **FarSleep slept a falling body:** a bandit put to sleep mid-fall hung anchored 1.4 studs up; `FarSleep.sleep` refuses an airborne body (`FarSleep.airborne`: Freefall, FallingDown, Ragdoll, Physics, Jumping or falling faster than 4 studs/s); its owner asks again after it lands. `FarSleep_Test` 6.
- **A dropped carry inside a wall:** `SuppliesServer.computeDropCFrame` put the load 2 studs ahead even into a wall; now at the carrier's spot when a wall is there.
- World: `Bank.TeleportOutsideAfterFailedRobbery` (a marker, unanchored and collidable, rose 0.7 at Play start) anchored and non-collidable; `EnemySpawns.BanditsSpawner.Bandits` Edit rig 2.38 studs into the terrain raised onto it (attribute `OldPivotY`; live bandits' feet within 0.4 of the ground).
- Left as designed: the Casino underground `Platform` settles 2.1 studs onto its PrismaticConstraint at Play start (the moving platform); traffic cars tilt 0.5 to 1 stud on the road's crown.

## Decisions
- Crew bags: a share of the base bag by rarity, x2 by its own pass; the last take may top a bag over its cap.
- Feuds live in player attributes (readable on the client, no remote); a side with no player in the server reads the other player's mark (the test rigs' fake owner).
- Bases stay safe: `PlotSafe` on players and crew models ends rivalry there.
- The pass is sold in the STORE and shown on the crew sheet, not as a third card in the duffel dialog.

## Asset sources
No new assets (code, callout lines and a STORE tile using the existing Duffel icon).

## Statement check
- "continuously improve the AI system of the enemies and the crew": met per place (agent rounds below).
- "set a limit to duffelbag size for crew ... upgrade by gamepass": met (shares by rarity; CREW DUFFELS X2, id to paste).
- "add more ideas and sharpen the crew system ... crew engages with another crew": met (feuds, standoff, spread, duel, bodyguard, fall back, outnumbered, bag stakes, bounties, WON / LOST); a two-player feud not tested (one player in Studio).
- "ensure the physics in the game line up ... objects floating like duffelbags ... Then fix it": met (audit, five runtime fixes, two world fixes); carried heavy loads in hand not measured.
- [[Common Sense Completeness]]: the pass shows in the STORE and on the crew sheet; the feud has a HUD card, outlines, callouts and an end notice; bases stay safe.

## Verified
- City suite 555 / 555 (the closing run, fresh Play, temporary Script); heist `RunAll` 791 / 0 (Server). Along the way 553 / 553 and 554 with one fail each time from a flake or a new test's own setup, fixed.
- Live, stand-in rival crew (five gang rigs re-owned by a fake player): standoff ("Squaring off", calls), spread, bodyguard, fall back, outnumbered (tight 30), the feud card and its timer, WON 2 to 0 notice, orange outlines, the $100 bounty paid once per victim.
- Live: bag stakes (1,400 and 900 grabbed and banked); bag drops from 18 and 34 studs land with gap 0.00; the worn bag on the back from the side; bandits' feet within 0.4; the News Station ladder (all three up in 3.1 s); spread with two and six spawned officers.
- Agent replays: News Station reaction 0.5 s / 0.5 s and finishers 1.6 to 2.5 s; SlowFoods one register per Rookie and one bank; Gas2Go walk give-up in 3 s.

## Not verified
- Two real players (a feud between two people, bounties to a real winner, rival outlines on another client).
- The Bank's full route with the crew (lift, gates, lasers, obby, vault) and the gold bar carry physics (the bar is a 50 % deposit-box roll).
- The Casino's balconies, cameras, batons vs guns, and the underground.
- The crew sheet's DUFFEL line and the STORE tile on screen (the code is in; not captured).
- Phones: nothing new on the HUD except the feud card, which reuses the challenge card.

## Left open
- C1 Casino guards slow to see an armed robber; C3 two officers stuck in Chase; G5 Dozer from `giveCrew` stood "Guarding" 16 s; G6 `CrewBag` read 4000 after a session with no crew out (the attribute is only republished by a member's tick); B13 an unexplained player death underground during the Bank test (teleported past the route); SF2 store officers lingering after the session.

## Links
[[Crew]] · [[Gamepasses]] · [[Robbery Heists and Getaway]] · [[70 Batches/2026-12-16 Robbery Places Playtest and Polish|2026-12-16 Robbery Places Playtest and Polish]]
