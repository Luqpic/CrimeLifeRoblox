---
type: tool
tags: [tool, testing, unit-tests]
updated: 2026-12-08
sources: ["[[2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]", "docs/superpowers/plans/2026-09-23-persistence-phase-3.md (The medium; Running tests)", "70 Batches/FPS System/FPS-Persistence-Phase-3.md", "70 Batches/FPS System/FPS-Spraypaint-Phase-2.md", "70 Batches/FPS System/FPS-Quest-Overflow-And-Dead-Code-Removal.md", "70 Batches/FPS System/FPS-Weapon-Skins-Phase-1.md", "CrimeLifeRoblox/FPSSystem/ViewmodelAnimations/README.md", ".superpowers/sdd/skins-card-sticky-fix-report.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-4-report.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-4-review.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/progress.md", ".superpowers/sdd/2026-11-18-open-items-pass/task-6-report.md"]
---

# Unit Test Runner

CrimeLife's tests live inside the place, not in a CLI framework.

## The pieces

| Piece | What it is |
|---|---|
| `ServerStorage.UnitTest.RunUnitTest` | ModuleScript: `run(filter, timeout)` returns a table `{run, passed, failed}`. Since 2026-11-18 the module returns a **callable table** (`setmetatable({ matches = matches }, { __call = ... })`), not a function |
| `ServerStorage.UnitTest.Cases.<Name>_Test` | One ModuleScript per suite, returning `function(t)`; uses `t.test(name, fn)` and `t.expect` (`equal`, `truthy`, `falsy`, `near`, `throws`, `deepEqual`) |
| `ServerScriptService.UnitTestRunner` | A runner Script, **`Disabled` on purpose** |
| `ServerStorage.WeaponViewmodelMotionTests`, `ServerStorage.WeaponClassMotionTests` | Spec modules for the viewmodel motion (mirrors `WeaponViewmodelMotion.spec.luau`, `WeaponClassMotion.spec.luau`); "not an automatic production runner" |
| Mirrors in git | `CrimeLifeRoblox/FPSSystem/**/*_Test.luau` (9: Cosmetics 3, Persistence 3, Spraypaint 3) and `**/*.spec.luau` (4, in `ViewmodelAnimations/`) |

Cases are discovered with `Cases:GetDescendants()`, so a name search for a case finds nothing: `PropertyAuthority_Test` looked dead to an audit and is not ([[FPS-Quest-Overflow-And-Dead-Code-Removal]]).

## Run it

In a **fresh Play session, Server datamodel** (start Play with `start_stop_play`, leave Studio in Edit afterwards):

```lua
local run = require(game:GetService("ServerStorage").UnitTest.RunUnitTest)
local r = run("Profile")
return string.format("run=%d passed=%d failed=%d", r.run, r.passed, r.failed)
```

Recorded totals: city 315 / 315 and heist 740 passed, 0 failed (2026-11-18, closing run after Task 6's fix round, fresh Play, city 13.379 s; the heist total is `Heist.Tests.RunAll`'s return value, 47 specs, [[2026-11-18 Open Items Pass]]; earlier that day city 311 / 311 with heist 740 / 0 at Task 6, 295 / 295 with 749 / 0 at Task 5); 288 / 288 (2026-11-18, city, Task 4 fix round 1, through the context's `pcall(require(RunUnitTest))`; heist suite 733 passed, 0 failed in the same pass, [[2026-11-18 Open Items Pass]]); 193 / 193 in 18 suites (2026-11-16, city, phase 3 closing run, from a server `execute_luau` in Play, no temporary Script; the heist suite `Heist.Tests.RunAll` 615 passed, 1 failed in the same Play: the `Zone` sweep timing case, [[2026-11-16 Robbery Systems Into City]]); 171 / 171 in 16 suites (2026-11-15, city, phase 2b closing run, temporary Script, [[2026-11-15 FPS Hardening In City]]); 146 / 146 tests (2026-09-24, skins card sticky fix, real server VM, temporary Script); the viewmodel motion suite 7,102 assertions over 28 rigs ([[Viewmodels and Weapon Animation]]).

- **Read `Heist.Tests.RunAll`'s result from its return value** (2026-11-18). The console is flooded with asset-permission lines, so the total line is easy to miss (the controller's first closing Play lost it); return the total and read that.

## Traps

- **From `execute_luau` (Server), `ProfileAdoption_Test` fails 3 cases** (2026-12-08): the hydrators and the kill listener belong to the live Scripts' module copies, which an `execute_luau` require does not share. The same run from an injected server Script passed them all (city 466 / 468, the other 2 `AnimeFX_Test`'s upload checks). Run the full suite from a temporary Script that writes its totals to attributes. [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]

- **Never run suites from Edit after editing a module.** The plugin VM's `require` cache goes stale: Edit-mode `execute_luau` reported **127 / 132** with 5 false failures in `ProfileGateway_Test` ("attempt to call a nil value" on `Gateway.migrate`, which existed live); the same suites passed from a Script in a real server VM ([[FPS-Persistence-Phase-3]]). One of the five "passed" for the wrong reason: `expect.throws(Gateway.migrate)` is satisfied by calling `nil`.
- **The filter is a plain, unanchored substring, unless it starts with "=".** `run("Palettes")` also ran `SpraypaintPalettes_Test` (18, not 10; fixed then by renaming it `SpraypaintTier_Test`, [[FPS-Spraypaint-Phase-2]]). Since 2026-11-18 a filter that starts with "=" matches the whole case name: `run("=ProfileAdoptionMutant_Test")` ran 20 cases where a substring match would have run 40. Anything else keeps the old substring rule, and nil runs everything. `matches` is exposed on the table. Spec `RunnerFilter_Test` (2 cases; RED "attempt to index function with 'matches'").
- **`RunUnitTest` is a callable table.** `require(RunUnitTest)(filter)`, `local run = require(...); run("Profile")` and `pcall(require(RunUnitTest))` all work; `task.spawn(require(...))` does not, because `task.spawn` wants a function or thread, not a table. The disabled `UnitTestRunner` Script calls `require(...)()`, which still works.
- **Read the fields.** `tostring(r)` prints a table address, not a count.
- **Keep `UnitTestRunner` Disabled.** If it ran at server start, `ProfileGateway_Test`'s `useMockStore()` would repoint the live store mid-session ([[Safety and Security Rules]]).
- **Script services cannot be adopted by table stand-ins.** `LevelingService`, `CashService`, `WeaponShopService`, `WeaponUpgradeService` and `KillStatsService` are Scripts; their hydrators register at server start and throw on the table stand-in `ProfileAdoption_Test` uses (`FindFirstChild("leaderstats")`). The gateway `pcall`s them, so every run carries a pair of warnings ([[FPS-Persistence-Phase-3]]).
- **A test that cannot fail is not a test.** [[FPS-Skins-Card-Preview-Hover-Feedback-Vip-On-Hold]] speaks of "the tests-that-cannot-fail trap this project has hit eight times". See each new case fail first ([[Measure Before and After]]).
- **Attribute signals are deferred.** A test that writes an attribute and reads a dependent value on the next line sees the old value; `task.wait()` between them ([[Luau and Scripting Traps]]).

Related: [[Tools MOC]] · [[Studio MCP Gotchas]] · [[Persistence and Saves]]

- **Shield the Play player for a full city run** (2026-11-20). `WantedService_Test` and `EnemyTargetFilter_Test` use the real player and fail if an enemy hurts them mid-run (the spawn is near the criminals' area). Parent a `ForceField` (Visible false) to the character for the run, then remove it. [[2026-11-20 Edit Rigs on Every Spawner]]

- **Run the city suite from a Script, not from `execute_luau`** (2026-11-20). From a Server `execute_luau` in Play, `ProfileAdoption_Test` showed 5 false failures (quest, kill-stats and cash hydrators "expected true, got nil", "expected 1300, got 800"): that context's `require` gets its own `ProfileGateway`, whose hydrator list is empty because the Script services registered theirs in the live server's copy. The same run from a temporary Script parented to `ServerScriptService` (write the result to an attribute, read it, destroy the Script): 382 / 382. `Heist.Tests.RunAll` is fine from `execute_luau`. [[2026-11-20 Combat Feel]] **Bit again** 2026-12-06: the city suite from a Server `execute_luau` gave the same 5 `ProfileAdoption_Test` false failures, the heist suite from Edit 4 (deaths and the cashier count need Play) and from a temporary Script 2 (`Source` capability). Right contexts: city from a temporary Script in Play, heist from the Server command bar in Play. [[70 Batches/2026-12-06 Crew B2 One Follower|2026-12-06 Crew B2 One Follower]]

## History
- 2026-12-08 late (grey arms, Roblox heads, ten finishers): city 469 / 471 from a temporary Script in Play; fails: the 2 `AnimeFX_Test` upload checks. `Finishers_Test` 7 / 7 (13 moves, cues, weighted pick). From `execute_luau` first: the documented 3 false `ProfileAdoption_Test` failures. Heist not rerun (no heist code touched). [[70 Batches/2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation|2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation]]
- 2026-12-08 night (marketplace heads): city 468 / 472 from a temporary Script in Play (failed log lines collected through `LogService.MessageOut` into an attribute; `[TIMEOUT]` lines need `GetLogHistory`). Fails: the 2 `AnimeFX_Test` upload checks, and 2 `ProfileGateway_Test` 5 s timeouts that passed 22 / 22 on a rerun. New `Crew_Test` case "marketplace heads". Heist `RunAll` 787 / 1 (`UITransitions` SlideIn timing), then 788 / 0. [[70 Batches/2026-12-08 Night Marketplace Heads Civilians Workers Crew Sweet Moves|2026-12-08 Night Marketplace Heads Civilians Workers Crew Sweet Moves]]
- 2026-12-07 night (real names, idles, props, police, crew polish): city 463 / 463 from a temporary Script in Play. New: `PoliceAnims_Test`, `HeldProps_Test`, and `Crew_Test` cases for the idles, the prop table and `Crew.Portrait` (456 at the start). Heist `RunAll` 788 / 0 from `execute_luau`. Earlier runs failed one real-time timing test each time, a different one per run (a light fade, a UI slide, a supply timer), then passed on rerun: flaky timing, not the batch. A run from inside a Script also fails the cases that read `Source`. [[70 Batches/2026-12-07 Night Real Names Idles Props Police Crew Polish|2026-12-07 Night Real Names Idles Props Police Crew Polish]]
- 2026-12-07 (admin CREW tab): city 456 / 456 from a temporary Script in Play (`Admin_Test` 18: the new `giveCrew` case, owner-only count 23; it read 16 / 18 before the action existed), heist `RunAll` 788 / 0 from the Server command bar (it returns a function: call it). [[70 Batches/2026-12-07 Admin Character Preview|2026-12-07 Admin Character Preview]]
- 2026-12-07 (the 10 icons): city 455 / 455 from a temporary Script in a fresh Play (`Crew_Test` roster case extended: 35, the alias rule; it reads 17 / 18 with an alias pointing at an alias), heist `RunAll` 788 / 0 from the Server command bar. [[70 Batches/2026-12-07 Crew Icons|2026-12-07 Crew Icons]]
- 2026-12-07 (crew B7, quests gone): city 455 / 455 (471 before; QuestReach_Test and QuestSave_Test quarantined and three quest cases cut from ProfileAdoption_Test, 17 in all; `Crew_Test` one new B7 case). Heist `RunAll` 788 / 0. [[70 Batches/2026-12-07 Crew B7 Turfs Challenges Scrap Quests|2026-12-07 Crew B7 Turfs Challenges Scrap Quests]]
- 2026-12-06 (crew line-up): city 471 / 471 (`Crew_Test` one new case: the line's order, the framing maths, the room's Center); no crew errors in either log. [[70 Batches/2026-12-06 Crew Preview Line-Up|2026-12-06 Crew Preview Line-Up]]
- 2026-12-06 (crew ability clips): city 470 / 470 (`Crew_Test` 16, 1 new; no mutation run, budget), heist `RunAll` 788 / 0 from the Server command bar; from a temporary Script it reads 786 / 2 (TestRunner's freshRequire and Getaway's source check need plugin rights to read `Source`). [[70 Batches/2026-12-06 Crew Ability Clips|2026-12-06 Crew Ability Clips]]
- 2026-12-06 night (B6): city 469 / 469 (`Crew_Test` 15 and `FactionFights_Test` 5, one new each; mutations: a repeated shirt, a trait of 5, no Boss lift, `ABILITY_LIVE` on Rookie, no taunter each fail), heist `RunAll` 788 / 0. A case that compares with the constant it checks passes when the constant is mutated: compare with the number. [[70 Batches/2026-12-06 Crew B6 Characters Looks Traits Abilities|2026-12-06 Crew B6 Characters Looks Traits Abilities]]
- 2026-12-06 night (B5): city 467 / 467 from a temporary Script in Play (`Crew_Test` 14, 1 new; it fails with Rookie's multiplier at 1 and with no level cap), heist `RunAll` 788 passed, 0 failed. [[70 Batches/2026-12-06 Crew B5 Training and Upgrades|2026-12-06 Crew B5 Training and Upgrades]]
- 2026-12-06 (B4): city 466 / 466 from a temporary Script in Play (`Crew_Test` 13, 3 new; each new case seen failing on a broken rule in a server copy), heist `RunAll` 788 passed, 0 failed. [[70 Batches/2026-12-06 Crew B4 Crew Menu|2026-12-06 Crew B4 Crew Menu]]
- 2026-12-06 (B3): city 463 / 463 twice from a temporary Script in Play (`Crew_Test` 10, 4 new; each new case seen failing on a broken rule in a server copy), heist `RunAll` 788 passed, 0 failed. [[70 Batches/2026-12-06 Crew B3 Roster and Recruit Crate|2026-12-06 Crew B3 Roster and Recruit Crate]]
- 2026-12-06: city 459 / 459 from a temporary Script in Play (`Crew_Test` 6 new), heist `RunAll` 788 passed, 0 failed from the Server command bar. [[70 Batches/2026-12-06 Crew B2 One Follower|2026-12-06 Crew B2 One Follower]]
- 2026-12-02 afternoon: city 423 / 423 from a temporary Script (the 5 `ProfileAdoption_Test` false failures again from `execute_luau`, as documented above; `Finishers_Test` 5 with `stand` and `MOVES`), heist `RunAll` 784 passed, 0 failed (`CasinoSpec` with the 12-stud upload range). [[2026-12-02 Crates Thug Facing Guard Baton Finishers]]
- 2026-12-02: heist `RunAll` 784 passed, 0 failed (775 / 8 first: one new zone case, five SupplyObject cases on the old despawn rule, two stale expectations from earlier batches: casino upload range 18, the cash icon); city 420 / 421 with the one failure the stale admin count (22 owner-only actions), `Admin_Test` 17 / 17 after it. Studio's `Admin_Test` held a 2026-11-28 edit the mirror missed: compare Studio and the mirror before pushing a test. [[2026-12-02 Police Squad AI Golden Hour Robbery Triggers]]
- 2026-11-20: city 382 / 382 from a temporary Script; the `execute_luau` hydrator trap. [[2026-11-20 Combat Feel]]
- 2026-11-18: closing totals city 315 / 315, heist 740 / 0; RunAll's result is its return value. [[2026-11-18 Open Items Pass]]
