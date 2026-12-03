---
type: batch
tags: [batch, civilians, police, casino, gas2go, guards, crew]
updated: 2026-12-03
sources: ["CrimeLife Vault/90 Reference/Original Prompts/Tycoon/2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan.md", "CrimeLifeRoblox/CityScripts (CivilianService, GuardPost, HeistPolice, PoliceDispatcher, CasinoServer, CasinoShared.Config, DialogModule, tests)"]
---

# 2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan

## Asked for

Round 5 of 2026-12-03 ([[90 Reference/Original Prompts/Tycoon/2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan|prompt and images]]):
- Five bugs: a seated customer you talk to breaks out of the sit; first-person talk makes your body invisible; police you fought inside a robbery place stay stuck inside when the place finishes and throws you out; Gas2Go visitors clump in one spot (use the shelves by the storage room too, scatter round the station); casino visitors only use the machines (also sit and chat on the couches, Image #19); more police while you hack the casino computers.
- The crew restructure: plan and brainstorm only, not built.

Picker answers: "Come out after you", "Escalate 2, 3, then 4", "All racks + pumps", "About half lounge".

## What changed

- **Seated talks** (`CivilianService` keepSeat): a seated customer you talk to stays on the seat with the sit clip and walks on after LEAVE (it waits on `SeatPart` and re-seats at once).
- **First-person talk** (`DialogModule` talkCamera): the body's `LocalTransparencyModifier` is set to 0 while the talk camera runs; it stayed 1 under the Scriptable camera, so the body was invisible.
- **Police stuck inside** (`PoliceDispatcher`): when a location closes and throws players out, the police inside are evicted to its exit next to you (picker "Come out after you"), with a watcher for officers who walk back in.
- **Casino hack police** (`CasinoServer`, `CasinoShared.Config`, `HeistPolice`): each computer's upload calls 2, then 3, then 4 officers toward that computer (`HackPolice`), up to 12 alive (`callCap`; the plan's own waves stop at 8). Called officers search toward the computer for 25 s (`CALL_SEARCH`); the 5 s default ran out halfway.
- **Gas2Go spread** (`CivilianService`): visitors use every rack (one stand per side and one every 5 studs along long racks) and the pumps outside (STEPS.pump, browse), the nearest few at random, so they scatter round the station. The staff couch behind the counter and the potted plants are no longer racks (`NOT_RACK`: Fabric, Grass).
- **Casino lounges** (`CivilianService`): the couches are seats (three per couch, the couches round one table are a set, so two sitters chat), the cashiers' couches are skipped (tag `CasinoCashier`), and half the visits start on a couch or a machine (`seat|machine`). A couch is sat on from behind or beside its end, never in front.
- **Only seats a walker can reach on foot** (`CivilianService.reachable`): a stand counts only when the path from the door never rises more than 1.5 studs over both its ends. The nav mesh planned jumps onto the couches and along the tops of the 11-stud divider walls into the two south lounges (paths up to 15 studs high); walkers never jump, so they climbed, stalled and never sat. The racks' reachability uses the same check. A seat whose walk still fails rests a while for the others (`restUntil`).
- **Walkers never jump** (`CivilianService.walkTo`): a Jump waypoint is walked. Jumping threw walkers back off the Bank's front steps (13 walk-ins bounced, none sat); walking up them takes 6.9 s with no stall.
- **Guards keep their floor** (`GuardPost`): a beat point needs floor within 6 studs under it, and a beat path must stay within 2.5 studs of the post's height. The casino's balcony guards took points past the edge, dropped to the lounge and stood in its corner for good; the ground guards' beats climbed couches, pots and the wall tops.
- **Tests:** `GuardSpec` (a beat point over thin air is skipped; the beat test stands on a floor), `Civilians_Test` (a walk that climbs the furniture is not on foot; pump step, `a|b` steps, racks and pumps), `HeistPoliceSpec` (called police).
- **Follow-up (picker "Open a gap"): the south lounges opened.** The blocker was not a couch or a pot: the lounge wing's south half is reached only through the corridor between the north-south divider wall (`Map.Robbery.CasinoMain.Model`, 17.5 x 11.5 x 2, yaw 106) and the wing's outer wall, 4.2 studs at its narrowest, under the walkers' path width. That divider wall moved 2 studs west, (-729.2, 2753.2) to (-731.2, 2753.2), so the corridor is about 6 wide. It carries the attribute `MovedFor`; undo = move it 2 studs east. World edit only, in the local `.rbxl`; no script change.
- **Crew plan** (not built): [[90 Reference/Genre Study/Crew Roster Plan|Crew Roster Plan]] and a "Restructure proposed: the crew" section in [[CrimeLife Game Plan]].

## Decisions

- Picker answers as above, recorded in [[Enemy and World Decisions]], [[Robbery Decisions]] and [[CrimeLife Tycoon Decisions]].
- Claude's call: walkers walk Jump waypoints; jumping is not worth it for a 2-stud step.
- Claude's call: a seat or rack counts only if a walker reaches it on foot. The two south lounges stay out until the developer opens a way in (see Left open); no world edit made.
- Claude's call: guard beats stay on the post's floor, for every location (Bank, News Station, Casino).

## Asset sources

World only: the casino's existing couches, Gas2Go's racks and pumps. No new parts or uploads.

## Statement check

- "If you talk to a customer that's sitting, they break off animation": met (screenshot, seat and clip kept).
- "if you are in first person and you talk, your character becomes invisible": met (body shown, read back).
- "the police you fought with is stuck inside": met (3 inside to 0, the 3 at the exit by the player).
- "more NPCs go the shelves on the other side ... scatter them around the station": met (west 11, centre 36, east 57, pumps 23 visits across 19 spots).
- "I also want them chilling and sitting at these couches too while chatting": met after the follow-up. 14 couch seats are reachable on foot (north 5, middle lounge 6, south lounge 3; before 5 to 7, north only); over 100 s a mean of 0.52 sat (was 0.24), peak 2, 4 different sitters (one in the middle lounge). The other 22 seats still need a climb (inside the couch rings or against the walls).
- "more polices show up as I hack the computers": met (waves 2, 5, 9 alive, cap 12, heading to the computer; the 25 s search not re-watched).
- "just plan out and brainstorm": met, plan only.
- [[Developer Statements]] "Common sense completeness": the guard and stair fixes are the extras.

## Verified

- Live (Play, server reads): the Bank walk-ins (lobby mean 5, up to 4 seated); seated talk keeps the seat; the first-person body; police eviction; casino waves; Gas2Go spread; casino couch sitters (peak 2, 100 s); casino guards 14 / 14 on their floor and beat at 30, 60 and 90 s (before: one in the lounge corner within 60 s).
- Paths measured: the south lounge seats reach only with climbs of 4.8 studs; with `AgentCanJump` off the Bank route needs 1.5 to 2.3 studs and fails, so jumping stays planned and the height check filters.
- Suites: city 442 / 442, heist 788 passed, 0 failed. After the follow-up: the civilian cases 11 / 11; no walker seen up on furniture in 100 s.

## Not verified

- Phones and two players.
- The 25 s search of called casino officers (added after the wave check).
- Gas2Go after `NOT_RACK` (the excluded couch and plants checked by list, not by a new count).
- A walker leaving a couch may still path over it at runtime (only the build-time check filters); seen once.

## Left open

- Closed by the follow-up: the south lounges are open (see What changed). Image #19's lounge was not named; both south lounges now get stands.
- The crew plan's 8 questions (pickers when building starts).

## Links

[[Civilians]] · [[Police and Wanted]] · [[Robbery Heists and Getaway]] · [[Quests and Dialogue]] · [[Batch Log]] · [[Open Items]] · [[Crew Roster Plan]]
