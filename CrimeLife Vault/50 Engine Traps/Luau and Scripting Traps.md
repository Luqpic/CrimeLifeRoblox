---
type: trap
tags: [trap, luau, scripting, signals]
updated: 2026-12-23
sources: ["[[2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]", ".superpowers/sdd/2026-11-17-police-and-wanted/task-1-report.md", ".superpowers/sdd/2026-11-17-police-and-wanted/task-2-report.md", ".superpowers/sdd/2026-11-17-police-and-wanted/task-4-report.md", "docs/superpowers/plans/2026-09-23-persistence-phase-3.md (The medium)", "70 Batches/FPS System/FPS-Spraypaint-Phase-2.md", "70 Batches/FPS System/FPS-Persistence-Phase-3.md", "70 Batches/FPS System/Notification-Queue-While-Panel-Open.md", "70 Batches/Robbery System/Puzzle-Prompt-Guard-Cash-Logo-And-GUI-Fades.md", "70 Batches/FPS System/FPS-Knife-Bleed-Melee.md", "70 Batches/FPS System/FPS-New-Guns-Missing-MuzzleAttachment-Fix.md", "70 Batches/FPS System/FPS-Enemy-Search-State-Spin-Fix.md", "70 Batches/Robbery System/Performance-Optimization-And-Unification.md", "OBT Vault/50 Engine Traps/Luau and Scripting Traps.md (generic traps)", "70 Batches/2026-11-20 Admin Animations Third Person.md"]
---

# Luau and Scripting Traps

Language and runtime behaviour that shipped bugs or misled a measurement.

## Signals fire deferred

### Attribute-changed signals run later, not on the write
- **Symptom:** after `player:SetAttribute("Level", 2)`, `player:GetAttribute("Spraypaint")` on the next line read the old balance (0); after one `task.wait()` it read 25.
- **Cause:** this place runs `GetAttributeChangedSignal` handlers deferred (Roblox's Deferred signal behaviour).
- **Fix:** in tests, `task.wait()` between a write and the read of anything its listeners compute. In code, never rely on a listener having run.
- **Bit us:** [[FPS-Spraypaint-Phase-2]].

### Deferred handlers coalesce same-frame writes
- 12 back-to-back `SetAttribute` gains with no yield produced one "+78" notification, not 12. Not a queue bug: the deferred signal coalesced them. [[Notification-Queue-While-Panel-Open]].

### A "suppress" flag around your own write does not work
- **Symptom:** a reversed fade and a lockpick panel that would not close.
- **Cause:** the fade set a flag, wrote the watched property, cleared the flag; the property-changed callback ran deferred, after the flag was already clear.
- **Fix:** count your own writes (or compare to the value you wrote) instead of a flag. [[Puzzle-Prompt-Guard-Cash-Logo-And-GUI-Fades]] (Robbery System).

### Hydration order and deferral can pay rewards twice
- `SpraypaintService` seeded `lastLevel` from the `Level` attribute and listened for changes; the profile load yields, so `LevelingService.hydrate`'s `SetAttribute("Level", 12)` always landed after and fired the listener: a level-up award that never happened. The fix refuses to pay while `ProfileGateway.get(player)` is nil, so restoration is never progression **by construction**, not by ordering luck. [[FPS-Persistence-Phase-3]].

### A rate limit keyed on a Tool instance is reset by a fresh clone
- **Symptom:** the first version of the server rate of fire on `Shoot` kept its last-shot time per Tool; `SetLoadoutSlotRequest` and `EquipRequest` hand out a fresh Tool clone on every call, which had no last time, so slot-move, equip, shoot repeated swung a Crowbar every 0.22 to 0.24 s instead of every 0.67 s.
- **Cause:** the state lived on something the client can make the server replace.
- **Fix:** key per-weapon state on `player` plus `tool.Name` and clear it on `PlayerRemoving` (`validateShot`, `validateFireInterval`). Measured: before 85, 77.5, 70 (two hits), after 130, 122.5, 122.5 (refused).
- **Bit us:** [[2026-11-15 FPS Hardening In City]] (found in review, not by the first test).

### An order test on an empty GUI passes trivially
- **Symptom:** a paint-order comparison between `Global` and `Sibling` reported "equal" for a ScreenGui that held 0 objects at 25 s (`PromptUiGui`, `DamageDirectionIndicator`).
- **Cause:** the lists are both empty, so any rule gives the same order; the test cannot fail.
- **Fix:** run the tool on a known-different tree first (the notification card case must report a difference), then measure again with content live: after a notification, with arrows on screen, with the coins. `CityMerge/phase2b/paint-order.luau` has the self-check.
- **Bit us:** [[2026-11-15 FPS Hardening In City]]. See also [[UI Layout Traps]] (ZIndexBehavior) and [[Unit Test Runner]] ("A test that cannot fail is not a test").

## Strings and source edits

### string.gsub with magic characters silently replaces nothing
- `(`, `)`, `.` or `-` in a pattern change its meaning, and a no-match raises no error. After any `Source` edit, read it back, check the byte length moved, find the new text with `string.find(src, needle, 1, true)` (plain), and confirm the old text is gone. Persistence plan trap 1; [[FPS-Weapon-Skins-Phase-1]].

### A grep hit can be a comment saying the thing is absent
- Two false conclusions came from this (`DataStoreService` and `UIListLayout`). Confirm a hit is code. Persistence plan trap 7.

### bit32 loses precision past 2^53
- An FNV-1a checksum in Luau gave different hashes for identical text; Adler-32 matched Python. [[FPS-Skins-Card-Sticky-Fix-Responsive-Scale-Budget]].

## Timing

### task.wait overshoots, so clock deadlines drop the last tick
- A 5 s bleed at 4/s dealt 16, not 20: after five one-second waits the clock was already past the deadline. Count ticks for "five ticks of bleed". [[FPS-Knife-Bleed-Melee]].

### task.wait(t) resumes on a whole frame (OBT)
- A loop of one action per wait runs at frame granularity; for a rate, act on the clock.

### A think loop repeats one-shot actions
- An enemy re-thinks four times a second; a search-state turn with no guard added another 50 degrees each time, about 20 turns in a 5 s search. Guard one-shot actions the way the patrol arrival already did. [[FPS-Enemy-Search-State-Spin-Fix]].

- **`Path:ComputeAsync` can fail without yielding** (an agent far off the navmesh). Work spawned with `task.spawn` around it may finish before the next line of the caller runs; a test should accept either the in-progress or the finished state. [[2026-11-20 Walking Bank Guards and Edit Rigs]]

## Setup and structure

### The Workspace is a Model
- `part:FindFirstAncestorWhichIsA("Model")` is never nil for a part in the Workspace: `Workspace` inherits from Model. A "loose part, not in a model" filter matched nothing (0 gang pads, 0 turf boxes). Use a tag (`EnemySpawnPoint`) or `FindFirstAncestorOfClass("Model")` (the exact class). [[2026-11-21 Serious Faces Killable Civilians Priority Gang Areas]]
- **Bit again 2026-12-11:** "a top-level building model" as `not m.Parent:FindFirstAncestorWhichIsA("Model")` set SLIM on 0 of 194 buildings. Test the parent folder instead (`m.Parent:IsA("Folder")`). [[70 Batches/2026-12-11 Map Atmosphere Realism Lively|2026-12-11 Map Atmosphere Realism Lively]]

### A temporary Script takes its connections with it
- A test Script that respawns NPCs (`bank:_rearm()`) makes the NPCs' `Died` hooks in its own thread; destroying the Script drops them (the connection still reads `Connected`), so a later kill in the same Play did nothing (no ragdoll, root still anchored). Keep the Script alive through every check that needs those hooks, or respawn them from the place's own scripts. [[2026-11-21 Serious Faces Killable Civilians Priority Gang Areas]]

### One strict check at the top of a setup aborts all wiring
- The weapon setup demands `MuzzleAttachment` first; without it nothing after (equip, fire, reload listeners) connects, and the game holds the weapon as a plain object. [[FPS-New-Guns-Missing-MuzzleAttachment-Fix]].

### A Script's hydrators register at server start, not on require
- Scripts (unlike ModuleScripts) cannot be required by tests, and their hydrators throw on a table stand-in. [[Unit Test Runner]], [[FPS-Persistence-Phase-3]].

### The Write tool strips trailing whitespace
- **Symptom:** a script written to disk and pushed into Studio has a different length and Adler-32 than the Studio copy, although the text looks the same.
- **Cause:** the Write tool strips trailing whitespace from lines; Studio sources kept it.
- **Fix:** restore the trailing whitespace before comparing Adler-32 (compare length and checksum on both sides after every push). [[2026-11-20 Admin Animations Third Person]]

### The Lua pattern `^%s*(.-)%s*$` is quadratic on long runs of spaces
- **Symptom:** a helper-level admin remote could stall the whole server with one string such as `"a" .. string.rep(" ", 200000) .. "b"` (found by the security review, not run).
- **Cause:** `.-` grows one character at a time and each step makes `%s*` consume the rest of the space run and back off against `$`: O(n squared), billions of steps on the server thread. It ran before any length cap and before the cooldown.
- **Fix:** bound the length first (`if #value > max * 4 then return nil end`, 4 bytes is the most a UTF-8 character takes), then trim. Applies to any trim of player-sent text. [[Admin Panel]]
- **Bit us:** [[2026-11-20 Admin Animations Third Person]]

### Roblox's default `Health` script is replaced by a Script named `Health` in StarterCharacterScripts
- **Symptom:** characters regenerate 1 % of MaxHealth a second from the first second after a hit, with no delay, and nothing in the game's own scripts does it.
- **Cause:** every character gets Roblox's built-in `Health` script, which does that regen. A survey that grepped the game's scripts concluded there was no regen.
- **Fix:** put a Script named `Health` in `StarterPlayer.StarterCharacterScripts`; it replaces the default by name. Ours regens 6 % a second after 6 s without a loss, sleeps at full health and only raises Health. If MaxHealth rises without a Health write it stays asleep until the next hit (nothing does that today). Measured at level 70: Health held at 200 for 5.98 s, then about 22.9 a second. **Bit us:** [[2026-11-20 Readable Gunfights and Level Toughness]].

### A temp server Script lacks the PluginOrOpenCloud capability: `Source` specs fail there
- **Symptom:** the heist suite run from a temporary server Script reported two failures (the specs that read or write a script's `Source`); the same suite passed from the Server command bar (760 passed, 0 failed).
- **Cause:** a Script created by the harness runs without the `PluginOrOpenCloud` capability, so reading or writing `Source` errors.
- **Fix:** run the heist suite from the Server command bar (`execute_luau` in the Server context). The temp-Script route in the entry below is still right for sharing the game's module copies, but not for specs that touch `Source`. **Bit us:** [[2026-11-20 Readable Gunfights and Level Toughness]].

### A plugin-context `execute_luau` holds its own module copies
- **Bit us again (2026-12-03):** officer counts, "police 0" and "no dispatch on the plot" read through `require` in `execute_luau` were all from empty copies and had to be measured again with planted Scripts. Measure live state only through a planted Script. [[70 Batches/2026-12-03 Busted Cuffs Civilian Talks Melee Sounds|2026-12-03 Busted Cuffs Civilian Talks Melee Sounds]]
- **Server and Client alike (2026-11-20):** `execute_luau` run in Server or in Client holds its own ModuleScript copies too. Act through a temporary Script (it shares the game's copy) instead of a `require` from the call. Rule restated by the admin batch ([[2026-11-20 Admin Animations Third Person]]).
- **Symptom:** heat set with `require(ServerScriptService.Wanted.WantedService).addHeat(...)` from a server `execute_luau` showed on the star meter but never drained; `EnemyAI.getLive()` from the same call listed no enemies while 30 were alive.
- **Cause:** the Studio MCP runs `execute_luau` in its own (plugin) context, so `require` returns a separate copy of the module with its own state. The game's scripts share another copy. Attributes are on real instances, so they are shared; module tables are not. Measured: 0 runner steps through the patched copy.
- **Fix:** drive state through the game's own paths (a real trigger, a remote, a `BindableEvent`), or create a temporary server `Script` that requires the module (it shares the game's copy) and writes results into a `StringValue`; destroy both after. Running a test suite from `execute_luau` is fine, because the suite builds its own state. [[2026-11-17 Police and Wanted]]

### `Humanoid.Died` does not fire for a bare test rig
- **Symptom:** a stand-in character for a death test never fired `Died`: not for a bare Model with a Humanoid, and not for one with a body on `Health = 0` within 1.5 s.
- **Fix:** weld a root and a head to the Humanoid's model and call `ChangeState(Enum.HumanoidStateType.Dead)`; that fires it. [[2026-11-17 Police and Wanted]] (Task 1)

### A ModuleScript's hooks connect only when something requires it
- `PersistenceRunner` exists for that reason: one line that requires `ProfileGateway` and calls `start()`.

### A hard-coded instance path goes stale when someone moves the instance
- Moving `DuffelBag` to `ReplicatedStorage.HeistShared` left a default template path pointing at nothing. Re-read live state after the developer changes things in Studio. [[Performance-Optimization-And-Unification]], [[Post-Move-Fixes-And-GUI-Polish]].

### Importing root by root drops cross-root `ObjectValue` references
- **Symptom:** after the four heist locations were imported one root at a time, both `LinkedTeleporter` ObjectValues (Bank lobby and vault) were nil and `Go to Vault` had no target.
- **Cause:** each root is serialized on its own, so a reference from one root to an instance in another has nothing to point at. The same holds for joints, constraints and `PrimaryPart` links that cross roots.
- **Fix:** before importing, scan every `ObjectValue`, joint, constraint and `PrimaryPart` for targets outside its own root (here exactly two, found in the source place), and re-link them by hand after. [[2026-11-16 Robbery Systems Into City]]

### `UserOwnsGamePassAsync` can return a stale false right after a purchase
- **Symptom (by reading, not seen live):** a player who buys a pass is told it is theirs by `PromptGamePassPurchaseFinished`, but a cached `false` from an earlier check keeps them without it for the session.
- **Cause:** the ownership call may answer the old value for a short time after the purchase, and a cache that stores the first answer keeps it.
- **Fix:** on `wasPurchased` clear the cached entry and confirm with up to 3 pcall'd calls 2 s apart; cache only a confirmed true. Never trust the client-reported flag alone. A read that starts before a confirm can still overwrite a `true` with a stale `false` for a few hundred ms. [[2026-11-16 Robbery Systems Into City]]

### A line that starts with `(` continues the line before it
- `edge.Color = LINE` followed by `(card:FindFirstChild("Bar") :: Frame).Visible = false` parses as `LINE(card...)`: a call on the colour. Start such a line with `;` or, better, put the cast in a `local`. A line after `then`, `do` or `end` is safe. (Caught before a run in the crate controller, 2026-11-30.) [[2026-11-30 Casino Redo Gacha UI Weapons Redo Guards]]

### A divide-by-zero guard can be an amplifier
- `math.max(x, 0.01)` stops a crash but turns 0 into a 100x divisor. Floor at a sane reference value ([[Camera and Input Traps]]).

## Generic (OBT)

- A weak-keyed table whose value refers to its key never lets go (Luau has no ephemerons).
- Callback members (`OnServerInvoke`, `OnInvoke`) can be set but never read: expose handlers from the module for tests.
- `Clone()` copies attributes, not connections: never mark "already wired" with an attribute.
- On a client, `os.clock()` counts from the app's start, not the join.
- A `local function` declared below its caller is nil inside that caller.
- `ipairs` stops at the first nil.
- A `--` comment put mid-line swallows the code after it; compile-check edited scripts.
- A respawn empties PlayerGui of loose objects (BindableEvents, Folders).
- A `CollectionService` added-signal fires again for every stream-in: remember what you wired.

## Free-model backdoors
- **Symptom:** a map built from free models carries hundreds of loose scripts that nobody on the team wrote; the Studio output shows `Terrain.Fix` and `HD Admin.Settings.Loader` trying to download assets. In `Crimelife city.rbxl` there were 636 scripts in Workspace, none CrimeLife code.
- **Cause:** free models and "admin" kits ship a hidden loader that `require`s a numeric asset id at run time, so whoever owns that asset runs code on your server. Three kinds were found: five copies of `ServerScriptService.ClientReplicator` (one obfuscated line, `getfenv` plus a reversed-string `require` with a numeric id, active only when not in Studio); `Workspace.Terrain.Fix`, a 69,317-character infector (mostly blank lines before the payload, header "Removing this may cause severe damage to your game"); and the HD Admin loader `require(3239236979)`.
- **How it was found:** a source scan over every `LuaSourceContainer` in every service, with three needles: a numeric `require(<id>)`, `getfenv`, and `loadstring`; then a check for `HttpService`, `InsertService`, `MarketplaceService`, `TeleportService` and `MessagingService` (none hit). Scripts were grouped by Adler-32 hash so each distinct source was read once.
- **Fix:** save every source first (`CityCleanup/removed-scripts/`, 82 files), then destroy; do not disable, because a disabled backdoor still travels with the place. Anything you want to keep for a decision goes to `ServerStorage` with `Enabled = false`. Do not publish a place file from before the cleanup: the on-disk copies still contain the backdoors. Bit us: [[2026-11-14 City Baseline and Cleanup]].
- Terrain `WriteVoxels` does not turn a solid voxel (grass) into water in place: write Air first, then the water. And a down-ray from the sky over the city hits the street-light planes (`Roads.NIghtLights`, y 14) first: use `RespectCanCollide` or an Include filter. [[2026-11-20 Bank Guards Vault Shots Patrol Paths Park and Faces]]

Related: [[Engine Traps MOC]] · [[Studio MCP Gotchas]] · [[Unit Test Runner]]

- **A script cannot `:Fire()` a built-in event** (2026-11-28): `ProximityPrompt.Triggered:Fire(player)` errors (only `BindableEvent`s fire). For a test or admin seam, keep the handler a named function, connect it, and expose the function. [[2026-11-28 New Guns and Casino Heist]]

## The server sees PromptButtonHoldEnded before Triggered (2026-11-30)
On a held ProximityPrompt the server gets `PromptButtonHoldBegan`, then at the end `PromptButtonHoldEnded` and only then `Triggered` (measured 9.4 s / 9.4 s, in that order). A server hold check that clears the start time on `HoldEnded` therefore never pays. Record the end time instead and require end minus start to cover `HoldDuration`. [[2026-11-30 Phase 1 First Minute]]

## A type pack cannot be optional (2026-11-30)
`function f(): (number, number)?` does not compile ("Requested module experienced an error while loading" at every require). Leave the return type off or return a table. In Edit, a module that failed to load stays failed in the plugin's require cache: replace the ModuleScript with a clone to retry. [[2026-11-30 Phase 1 First Minute]]

## The command bar has its own module copies (2026-12-02)
`require` from Studio's command bar or the MCP's execute_luau returns a separate copy of a ModuleScript: patching a function there (to log `CarHealth.hit`) never reaches the running game's scripts. Instrument through instances (attributes, a remote listener) or the script itself. [[2026-12-02 Car Crashes Car Health Menu Lock Buy Celebrations]]

## PolicyService restricts paid random items in Studio (2026-12-02)
`PolicyService:GetPolicyInfoForPlayerAsync` answered `ArePaidRandomItemsRestricted = true` for the Studio session, so the game, built to hide crates from restricted players, hid them in every test ("It's gone now when I test run"). Gate policy-based features with `RunService:IsStudio()` (allowed in Studio) and keep a free path for restricted players. [[2026-12-02 Crates Thug Facing Guard Baton Finishers]]

## LocationState has no state until a location changes (2026-12-03)
`HeistShared.LocationState` gets `<Loc>State` only when that location's state changes, so at the start every read is nil: treat nil as Idle (the city map does). The civilians' robbery tip said "Quiet lately" until fixed. [[2026-12-03 Eight Bug Fixes and Street Civilians]]

## Avatar lookups are throttled (2026-12-03)
`GetHumanoidDescriptionFromUserIdAsync` started failing above about 3 calls a second while screening avatars: screen in a slow loop, and build civilians' looks ahead of need (`WARM_TEMPLATES`). [[2026-12-03 Eight Bug Fixes and Street Civilians]]

## Type annotations on a multiple local go after each name (2026-12-03)
`local a, b: T?, T? = nil, nil` fails to parse ("Expected identifier ... got '?'") and the whole script stops loading. Annotate each name: `local a: T?, b: T? = nil, nil`. [[2026-12-03 Civilians Round 2 Weapons Cars]]

## DialogModule turns NPC prompts back on (2026-12-03)
`DialogModule` sets `prompt.Enabled` a few times a second from its facing check, so a script that hides one NPC's talk prompt by `Enabled = false` is undone within 0.15 s. Set the dialog's `blocked` flag instead (the check respects it). [[2026-12-03 Civilians Round 2 Weapons Cars]]

## A local function called above its declaration is a nil global (2026-12-03)
In `HitReaction`, `react` (earlier in the file) called `playCivilian`, a `local function` declared below it: inside `react` the name is a global, nil, so every civilian hit raised "attempt to call a nil value" while the file loaded fine and the suites passed. Declare locals above their first caller (or forward-declare `local f` and assign later), and test the path that calls it. [[70 Batches/2026-12-03 Arrests Death Causes Unique Civilians|2026-12-03 Arrests Death Causes Unique Civilians]] **Bit again** 2026-12-05 late: `Finishers.loaded` below `finisher` crashed every finisher and left the player `TakingDown` (shielded) until respawn; caught only in Play. After edits, scan each script for a name used above its top-level `local` / `local function` line (a 20-line execute_luau check, in the batch note's run) as well as compiling. [[70 Batches/2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk|2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk]]

## A client parse error silently stops the whole LocalScript (2026-12-03)
`DeathScreen` (`(string, string)?`) and `CasinoClient` (a doubled `} = {`) failed to parse after a push: no death screen and no casino client at all, with the error only in the client's output. After pushing a LocalScript, check the client console (or that its GUI reacts) before moving on. [[70 Batches/2026-12-03 Arrests Death Causes Unique Civilians|2026-12-03 Arrests Death Causes Unique Civilians]]

## GetDebugId needs the Plugin capability (2026-12-05 evening)
`Instance:GetDebugId()` works in the command bar but raises a capability error in game scripts and in the unit suite. To key pairs of instances, use the instances themselves as table keys (`seen[a][b]`). [[70 Batches/2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians|2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians]]

## A parentless ModuleScript clone cannot be required in Edit (2026-12-06)
To run `KitMap` against a GUI in Edit without the module cache, a clone left unparented failed to `require`. Parent the clone under its original's folder (it can then find its siblings), require it, and destroy it at once (`KitMapEditPass`). [[70 Batches/2026-12-06 Crew B4 Crew Menu|2026-12-06 Crew B4 Crew Menu]]

## A function call as the last argument passes every result (2026-12-06)
`string.gsub` returns the string and a count; as the last argument of another call both go in, so the count lands in the next parameter (for an outer `gsub`, its replacement limit). `Config.cleanName` hit it (caught before the push). Wrap the call in parentheses, `(string.gsub(s, p, r))`, to keep one value. [[70 Batches/2026-12-06 Crew B4 Crew Menu|2026-12-06 Crew B4 Crew Menu]]

## A thread a script starts dies with that script (2026-12-06 night)
`task.defer` (or `task.spawn`, `task.delay`) run from a module belongs to the script that called it. A temporary test Script that called `RosterService.news` and was destroyed killed the deferred flush, so the queue's "pending" entry stayed and every later news line for that player was dropped. Work that must finish (a flush, a cleanup) runs from a thread or connection the long-lived service owns (here a Heartbeat in `start()`), never from the caller's. [[70 Batches/2026-12-06 Crew B6 Characters Looks Traits Abilities|2026-12-06 Crew B6 Characters Looks Traits Abilities]]

## An if-expression keeps one value of a multiple return (2026-12-07)
`local _, key = if state then outInCity(...) else nil` left `key` nil: an if-expression yields only the first value of a call. Use `select(2, f(...))` or call outside the if. Caught by the ATM walk before the push. [[70 Batches/2026-12-07 Crew Icons|2026-12-07 Crew Icons]]

## A test clone of a module loses what lives under it (2026-12-08)
Cloning a module to dodge the Edit require cache breaks it when it uses `script.Parent` (an unparented clone fails) or its own children (`HeldProps`' prop models go with the clone). Clone it into the same folder, or require the real module in Play. `multi_edit` also chokes on a large JSON edit: use `execute_luau` with a plain find and replace on `Source`. [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]

## `table.unpack` mid-constructor gives one value; FACS names differ (2026-12-08 evening)
- `{ table.unpack(a), table.unpack(b) }` keeps only `a[1]` and all of `b`: only the last expression in a constructor expands. Loop over both lists instead.
- FaceControls' eye lid raisers are `LeftEyeUpperLidRaiser` / `RightEyeUpperLidRaiser`, not `LeftUpperLidRaiser`; setting a wrong name errors inside the face loop. `Crew_Test` sets every pose property on a FaceControls. [[70 Batches/2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces|2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces]]

## A service's live state isn't in an `execute_luau` require (2026-12-08 late)
Like the test hydrators ([[Unit Test Runner]]), a module required from `execute_luau` is a fresh copy: `CivilianService.civs` was empty though 39 civilians walked, so `film` found no one. Drive a live check through the real path instead, here `Combat.Remotes.Finish:FireServer(model, "Finish")` from the Client datamodel. [[70 Batches/2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation|2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation]]

## A local function used before its line is nil (2026-12-10)
- **Symptom:** "attempt to call a nil value" in a method declared above a helper (19 heist specs failed).
- **Cause:** `local function markHeist` was declared below `BankInstance:_seal`, which used it: a local is in scope only after its line, so `_seal` looked up a global.
- **Fix:** declare helpers above their first user. [[70 Batches/2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines|2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines]]
- **Bit us again (2026-12-11):** `VehicleClient`'s RenderStepped called `poseDriver`, defined further down: the error each frame also stopped the rest of that frame's work (the car scan, so the steering IK never switched on). Fix there: `local poseDriver` declared above the connection, assigned below. Check new helpers called from a connection made higher up. [[70 Batches/2026-12-11 Driving Polish Reset Self-Righting Drive Animations|2026-12-11 Driving Polish Reset Self-Righting Drive Animations]]

## A long `execute_luau` call drops the MCP link (2026-12-11)
- **Symptom:** "Target is not reachable (ExecuteLuau.runCode, DMN_ID_EDIT). No OnInvoke handler responded"; Studio itself is fine and short calls work at once.
- **Cause:** one call ran three or more whole-world scans (about 3 s each) plus fixes: the call outlived the bridge's wait. Part of the work may already be applied when it drops.
- **Fix:** one or two passes a call, a `task.wait()` every few hundred items, and read the state back before the next call. [[70 Batches/2026-12-11 Creator Store Props Z-Fighting Day Night|2026-12-11 Creator Store Props Z-Fighting Day Night]]

## A pad under an Edit rig moves in Play (2026-12-11)
`EnemySpawner` (and the heist NPC spawners, through `Heist.EditRig.take`) moves each pad under its Edit rig when the server starts: the pad's top goes to the rig root's height − 3.2. A change made to the pad alone in Edit is undone in Play (the gang pad's z-fight fix came back). Move the rig, not the pad. [[70 Batches/2026-12-11 Creator Store Props Z-Fighting Day Night|2026-12-11 Creator Store Props Z-Fighting Day Night]]

## PrimaryPart after WorldPivot moved the pivot (2026-12-11)
- Setting a Model's `PrimaryPart` after its `WorldPivot` makes the pivot the part's own centre: 69 copies placed with `PivotTo(old pivot)` sank half their height. Set `PrimaryPart` first, then `PrimaryPart.PivotOffset` (here `CFrame.new(0, -H/2, 0)`, the base). [[70 Batches/2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry|2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry]]

## Flags that outlive the job they belonged to (2026-12-11)
- The crew's follow flags (`moving`, `toSpot`) stayed set after a rob started, and `rescue` (which runs first) read them as "stuck following": a robber was teleported beside its owner. Gate a check on the job the member is in now (`not member.rob`), not on leftovers. [[70 Batches/2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry|2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry]]

## Iterating a callable table calls it (2026-12-11 night)
- `for k in t do` over a table with a `__call` metamethod does not walk its keys: Luau treats it as an iterator function and calls `t(nil, last)` until it returns nil. `RunUnitTest` is such a table (since 2026-11-18), so a quick "list its keys" ran the whole suite forever in Play's server, passing each result table on as the timeout ("compare number < table"). Use `pairs(t)` to walk keys.
- A Studio `execute_luau` that never returns blocks that Studio's MCP queue: every later call (state, Stop) times out. Only Studio's own Stop ends it; never run an open-ended loop through MCP. Here Stop then hung Studio (hang detector) and the process ended; the developer's save just before kept the work.
- Run the city suite from a temporary Script (an `execute_luau` require gets its own `ProfileGateway` copy with no hydrators: 3 `ProfileAdoption_Test` failures), but the heist `RunAll` from `execute_luau` (`TestRunner.freshRequire` writes `Source`, plugin rights only). [[70 Batches/2026-12-11 Crew Levels Ryder Clips Car Hops Carry Grips Soft Alarm|2026-12-11 Crew Levels Ryder Clips Car Hops Carry Grips Soft Alarm]]

## Setting a state does not end a fight (2026-12-16)
- **Cause:** the crew's break-off set `EnemyAI` back to Patrol but left `ai.target`; the next think resumed the chase, so the member never followed or was rescued (it stayed 1,900 studs from its owner).
- **Fix:** `ai:_setTarget(nil)` with the state change. The same family as [[#Flags that outlive the job they belonged to (2026-12-11)]]. [[70 Batches/2026-12-16 Robbery Places Playtest and Polish|2026-12-16 Robbery Places Playtest and Polish]]

## An Instance key in a weak table can vanish (2026-12-17)
- **Symptom:** Gore off then on again left every wound hidden: `showAll` found nothing to restore.
- **Cause:** the table of hidden things was `{__mode = "k"}`; an Instance's Lua wrapper can be collected while the Instance lives, and its weak entry goes with it.
- **Fix:** a plain table, pruned of destroyed entries every 200 inserts. Keep weak keys for objects you own (tables), not Instances. [[70 Batches/2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables|2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]]

## The script profiler needs a plugin context; durations are seconds (2026-12-17 night)
- **Symptom:** `ScriptProfilerService.OnNewData:Connect` in a temporary Script threw "lacking capability Plugin"; first readings looked 1000 times too large.
- **Fix:** run the profiler from the MCP's Server `execute_luau` (it can drive the client too: `ClientStart(player, 1000)`). `TotalDuration` is in seconds (a 0.25 s busy loop read 0.248). `Workspace.StreamingTargetRadius` cannot be read by game scripts either (PluginOrOpenCloud): a test that needs it hard-codes the place's value. [[Performance Measurement]] [[70 Batches/2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation|2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation]]

## A far-away spec meets the far sleep (2026-12-17 night)
- **Symptom:** after far sleep, the heist spec "a guard walks a beat round its post" failed, and the balcony spec beside it passed for the wrong reason.
- **Cause:** spec posts stand at y 4000, far from every player, where a passive guard now sleeps instead of walking.
- **Fix:** the far check is a method (`GuardPost:_farAway`) that the spec's fresh copy (`TestRunner.freshRequire`) stubs to "a player is near"; the sleep has its own spec. Any new distance-gated behaviour needs the same seam, or every far-away spec silently stops testing. [[70 Batches/2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation|2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation]]

## Studio tool traps met in the combat audio batch (2026-12-17, later)
- **The city suite from `execute_luau` fails ProfileAdoption 3 times:** Script-registered hydrators (GoreSetting, CashService) are not in that call's module copy. Run the suite from a temporary Script in Play (535 / 535 that way). See "A plugin-context `execute_luau` holds its own module copies" above.
- **A server `WaitForChild` on something the client made never returns** (client objects do not replicate) and holds the MCP queue; Play had to be stopped. Give every wait a timeout.
- **`user_mouse_input` x / y are GUI space** (the same as `AbsolutePosition`, below the top bar): adding the 58 px inset pressed beside the slider. [[70 Batches/2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul|2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul]]

## `math.atan` takes one argument in Luau (2026-12-17)
- **Symptom:** a spring's peak calibration was off by 23 to 49 %, so presets hit harder than written.
- **Cause:** `math.atan(y, x)` silently ignores `x` in Luau (Lua 5.1 semantics).
- **Fix:** use `math.atan2(y, x)`.

## An edited module stays cached in Edit (2026-12-17)
In Edit mode, `require` in `execute_luau` keeps returning the first copy of a module for the whole session; edits made after it (and edits to the test case itself) do not show. A test run gave the same failures word for word after the fixes. Run tests of edited modules in Play (a fresh VM), or restart Studio. [[70 Batches/2026-12-17 Combat Camera Feedback Overhaul|2026-12-17 Combat Camera Feedback Overhaul]]

## A thread dies with the Script that started it (2026-12-17 night)
A module's `task.spawn` runs in the calling script's context: when that Script is destroyed, the thread is killed. Duffels dropped from a test's temporary Script never expired (their 120 s timer loop died with it), which looked like a game bug. Keep a temporary Script alive until what it started is finished, or drive the game through its own scripts. [[70 Batches/2026-12-17 Robbery AI Crew Bag Limit Crew Feuds|2026-12-17 Robbery AI Crew Bag Limit Crew Feuds]]

## EnemyAI never re-picks an NPC target mid-fight (2026-12-17 night)
`EnemyAI:_preferBetterTarget` returns early for a non-police NPC already on a Model target, so a crew member keeps its first NPC target until it drops; a `rank` hook only acts at the moment of picking. Re-targeting a crew member mid-fight is `CrewService.spreadStep`'s job (once a second). [[70 Batches/2026-12-17 Robbery AI Crew Bag Limit Crew Feuds|2026-12-17 Robbery AI Crew Bag Limit Crew Feuds]]

## 2026-12-19
- **Studio auto-update force-quits every Studio window:** save often; reopen with `open -a /Applications/RobloxStudio.app "<file>"` (the place id changes).
- **start_stop_play stuck ("Start play hasn't finished yet"):** `StudioTestService:ExecutePlayModeAsync({})` from Edit (task.spawn), `StudioTestService:EndTest("done")` from Server; the first try after an EndTest often fails, retry.
- **The plugin's require is cached:** after editing a ModuleScript, an Edit execute_luau require (and a unit run from there) can see the old copy; run suites in Play from a Script.
- **Studio caches an animation's updated version:** `upload_anims.py --update` keeps the id, but the session still plays the old clip; a new id to check it at once.
- **Blender EXACT booleans** can return nothing or a no-op on a body with self-touching parts: retry with the cutter nudged and `use_self`; never accept a result that lost most of the mesh. [[70 Batches/2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors|2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors]]

## Studio tooling finds (2026-12-20)
[[70 Batches/2026-12-20 UI 2.2 Polish Top Bar Level Bar Edit Sync|2026-12-20 UI 2.2 Polish Top Bar Level Bar Edit Sync]]
- **HttpService refuses `127.0.0.1`** ("private/reserved IP") but allows `http://localhost:<port>` from Edit (HttpEnabled on). A Play client can reach neither.
- **Moving Play instances to Edit:** serialize them in the client (SerializationService + EncodingService Base64) and `print` the result in 800-character chunks. Read the chunks back from the Studio log (longer lines are cut at about 920 characters), then let Edit fetch the file from localhost and `DeserializeInstancesAsync`.
- **A requiring test run from `execute_luau`** gets fresh module copies. ProfileAdoption_Test failed 3 there (the hydrators had not bound) and passes as a server Script. Run the city suite as a temp Script.
- **The repo can lag the place:** clips added in Studio and saved but never pulled are lost when the repo copy is pushed. Before pushing a script, compare it with the saved place using `tools/rbxl_sources.py`.


### NumberRange.new(min, max) with min > max errors the whole call
- **Symptom:** a particle layer with a negative `spin` (a counter-spinning swirl) built `NumberRange.new(-spin, spin)` = (260, -260): "NumberRange: invalid range", and the whole burst failed.
- **Fix:** build ranges from `math.abs` (`AnimeFX.emitter` now does). [[70 Batches/2026-12-21 Torso Wind Roll Crawl Hydrant Petrol Fire Sound Crate Finisher VFX|2026-12-21 Torso Wind Roll Crawl Hydrant Petrol Fire Sound Crate Finisher VFX]]

### A server os.clock() stamp read against GetServerTimeNow on a client never matches
- **Symptom:** `RollAuthority` stamps `RollingUntil = os.clock() + time` (the server's own clock, which `NpcFire` and `Stealth` read on the server). The client's roll effect checked `until > Workspace:GetServerTimeNow()`: a different clock, so no player roll ever played its effect, and nothing errored.
- **Fix:** a client treats any new stamp as the event (`GetAttributeChangedSignal`) and times itself. A stamp meant for clients uses `GetServerTimeNow()`. [[70 Batches/2026-12-21 Straight Lines Skid Roll Fix 3D Water Explosions HD|2026-12-21 Straight Lines Skid Roll Fix 3D Water Explosions HD]]

## Studio test finds (2026-12-22)
- **Play started right after a stop fails silently:** retry `StudioTestService:ExecutePlayModeAsync` every few seconds until it stays running, then wait about 10 s before calling the Client or Server.
- **Keys sent to Studio do nothing while another app is in front**, and `ContextActionService:CallFunction` is not allowed from the MCP. Drive the module behind the key instead, and say the key was not tested.
- **`StudioDeviceSimulatorService` switches the emulated device from Edit:** `SetDeviceAsync("iphone_7")` before Play, `StopSimulationAsync()` after. Phone layouts can be checked without the developer.
- **The Garage remote refuses fast calls** ("Too fast."): space buy, select and spawn.
[[70 Batches/2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices|2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices]]

- **`execute_luau` in Play requires its own copy of every module; a server Script shares the live one.** A unit test that swaps a function or a hook can pass from the tool and fail, or break the running game, from a Script. Save what was there, restore it, and run the suite once from a server Script before a commit.
- **`LogService:GetLogHistory()` keeps only the last few hundred lines.** Counting [PASS] lines there undercounts a full run: add up the runner's returned totals. [[70 Batches/2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up|2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up]]

## Tycoon test finds (2026-12-23)
- **A service that reaches for `script.Parent.X` breaks under the heist suite's `freshRequire`:** the copy has no siblings. Use the full path.
- **`task.wait(0.15)` can return before a 0.05 s tween took its first step:** one server frame of 0.62 s covers both. `HazardSpec` and `UITransitionsSpec` fail that way on a loaded Mac; run them alone before looking for a bug.
- **Decoding the same JSON attribute on every look** cost a fifth of all client script time. Cache by the text (`Tycoon.Shop.read`), frozen. [[70 Batches/2026-12-23 Tycoon Run 1|2026-12-23 Tycoon Run 1]]

## The unit suite dies silently on a loaded Mac (2026-12-23)
- **Symptom:** "Script timeout: exhausted allowed execution time" at `RunUnitTest`, no summary, after 445 passes: hundreds of cases without a yield count as one long script.
- **Fix:** run it module by module (`run("=" .. module.Name)`) with a `task.wait()` between, results in a workspace attribute. A module that only misses its 5 s limit under load is run again alone with `run(name, 15)`. One module can still die on its own when walking the whole world takes seconds (`NpcFaces_Test`, `ZFighting_Test` at load 80, 2026-12-24): `game:GetService("ScriptContext"):SetTimeout(120)` from a Server `execute_luau` lifts the limit for that Play only. In Edit a `require` stays cached: new cases only show in a fresh Play.

## A body taken away is not a death (2026-12-23)
- **Symptom:** an arrest (`LoadCharacterAsync`) kept what a death takes away, and the new body stood at home.
- **Fix:** whatever a player may lose on the way is dropped on `CharacterRemoving` as well as on `Died`. [[70 Batches/2026-12-23 Tycoon Stress Test Car Prices Gold Bar|2026-12-23 Tycoon Stress Test Car Prices Gold Bar]]

## Swapping a model's parts takes what hangs in them (2026-12-23)
- **Symptom:** new gold bars in, "GoldPile1 is not robbable" in the server's output, no test red: a burst emitter and a sound were children of one old bar.
- **Fix:** before replacing parts, list every descendant that is not a part and move it over; count classes before and after. Something gone already: `tools/rbxl_dump.py` reads any property out of a backup .rbxl without opening Studio. [[70 Batches/2026-12-23 Tycoon Stress Test Car Prices Gold Bar|2026-12-23 Tycoon Stress Test Car Prices Gold Bar]]

## A HUD button that moves is found through HudLayout.button (2026-12-23)
- **Symptom:** on a phone GARAGE did nothing; "Infinite yield possible on 'Custom Inventory:WaitForChild(\"playerCardButton\")'". `HudTouchLayout` had moved the tile into the MENU tray first.
- **Fix:** `UI.HudLayout.button(name)`, never `WaitForChild` on the inventory. [[70 Batches/2026-12-23 Tycoon Stress Test Car Prices Gold Bar|2026-12-23 Tycoon Stress Test Car Prices Gold Bar]]
