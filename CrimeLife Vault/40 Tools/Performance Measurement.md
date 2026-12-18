---
type: tool
tags: [tools, performance, measurement]
updated: 2026-12-18
sources: ["70 Batches/Robbery System/Performance-Optimization-And-Unification.md", "OBT Vault/40 Tools/Performance Measurement.md (generic parts)"]
---

# Performance Measurement

How to measure CrimeLife performance in Studio. The rule is [[Phones First and Keep Optimised]].

## What CrimeLife has measured so far

- [[Performance-Optimization-And-Unification]] (Robbery System, 2026-09-12): a structural read-through, **not a live profiler pass**. Bank / BankVault models had 572 / 624 descendants against 18 to 51 for SlowFoods, Gas2Go and NewsStation; the per-location orchestration scripts were about 85% duplicated. Status: Part 1 confirmed; Parts 0 and 2 to 4 not independently verified.
- No FPS System profiler pass is recorded.
- **First city profiler pass (2026-12-02 night), Play at the spawn, 20 s windows:** server script time 4,064 ms, of it 3,515 ms in the robbery zones' overlap queries (`ZoneService.Update` > `Zone.GetOccupants` > `GetPartsInPart`, 0.94 ms a call); after box math 318 ms (EnemyAI 86 ms, EnemySpawner 118 ms the largest). Client: about 10 ms of Lua a second in all (GuideArrow 2.4 ms/s, the character `Movement` script 2.2 ms/s, Footsteps 0.9 ms/s), not worth changing. Method: `ServerStart(1000)` after an 8 s boot, `ServerRequestData` 20 s later, sum the categories' node durations; functions sorted by `TotalDuration`. [[2026-12-02 Police Squad AI Golden Hour Robbery Triggers]]
- **Big fight pass (2026-12-17 night), the developer felt lag in big fights.** A fixed fight: a temporary server Script keeps 16 enemies alive round the player (spawns counted while pending: spawns yield, the first try over-spawned to 43) and lands 5 hits a second through `Injuries.hit` and `HitReaction.react`, the player shielded by a ForceField. Server, same session, far sleep off then on: Lua 3.44 to 2.84 s per 20 s, heartbeat 3.22 to 2.85 ms, physics 7.74 to 6.85 ms, contacts 518 to 393. Quiet city physics 4.85 to 1.68 ms (anchoring 79 far NPC roots alone took 4.85 to 2.81). Client in the fight 2.73 to 2.35 s per 20 s. Leaders left: Roblox's Poppercam, OverheadFixedSize, SolarAudio Movement, crew Faces, VehicleClient (client); Spherecast, GetAttribute, pathfinding, Clone, GetPartBoundsInBox (server). [[70 Batches/2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation|2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation]]

## First: is it the Mac? (OBT, same Mac)

1. Read `game.Stats.PerformanceStats.Memory:GetValueString()`. Past about 10 GB, ask the developer to save and restart Studio before any hunt.
2. A whole-process stall shows no Lua time: check `vm_stat` and `sample <studio pid>` before blaming game code.
3. A collapsed viewport renders nothing at all (`ViewportSize` 1, 1): no frame or render number means anything then ([[Studio Host and Instance Id]]).

## Frame time is unreliable here

An unfocused Studio renders at about 9 to 16 FPS and GPU time reads 0 on this Mac; real phones cannot be measured. Read instead:

- `Stats.FrameRateManager` (PerformAverage, RenderThreadAverage, Batches) and `Stats.RenderBreakdown`.
- Instance and part counts for what you added (`#model:GetDescendants()`), before and after.
- The script profiler. Server: `ScriptProfilerService:ServerStart(1000)`, wait, `ServerRequestData()`, `ServerStop()`; `OnNewData` fires only on request. Client: `ClientStart(LocalPlayer, 1000)`.
- The script profiler from the MCP: run it from a **Server `execute_luau`** in Play. A temporary Script cannot (`OnNewData` needs Plugin capability). `TotalDuration` is in **seconds** (a 0.25 s busy loop read 0.248). The client side from the same call: `ClientStart(player, 1000)`, `ClientRequestData(player)`, `OnNewData(player, json)` with the player set; `ClientStop(player)`. `DeserializeJSON` gives Categories {Name, NodeId}, Nodes {TotalDuration, Duration (self), Children} and Functions {Name, Source, Line, TotalDuration}. `StudioNetworking` lines are the MCP itself.
- `gcinfo()` in an MCP call reads the tool's VM, not the game's: per-VM numbers need an in-game probe (a temporary Script or LocalScript that measures and writes an attribute).

## Measuring right

- In a Studio Play, client and server run in one process: a long client frame shows as a long server frame. Profile both sides before blaming the server.
- Compare two versions in the same spot; take 3 readings a few seconds apart, single RenderBreakdown readings jump.
- The Luau "threads" stat counts dead threads until the GC runs, and "Infinite yield possible" prints even for a cancelled `WaitForChild`: neither is a leak signal.
- A ParticleEmitter's Rate is capped near 450; cost = capped emitters x lifetime.

Related: [[Tools MOC]] · [[Measure Before and After]]

## Fight lag pass (2026-12-17, evening)
[[70 Batches/2026-12-17 Fight Lag Camera Gaps Impact Cap|2026-12-17 Fight Lag Camera Gaps Impact Cap]].
- **The Mac first, every time:** `top -l 2 -s 2 -o cpu`. A second Studio in Play (OBT) took 1.5 cores, `kernel_task` 1.6 to 2.5 cores (memory compression or heat), and swap was full. The same scene then swung from 50 fps to under 10 fps, so live before / after numbers were not comparable.
- **Compare logic by a fixed replay:** drive the real module with a seeded event stream at a fixed 60 Hz in real time (its gaps read `os.clock`), with the old and the new values. This was the only reliable check here.
- **A per-script self-time table:** walk the profiler tree. `Nodes[i].Children` maps a function index (string key) to a node index; give each node's `Duration` to the nearest function with a `Source`, else to its caller. A top-level `Name nil:0` entry is a script.
- **"asset nil:0" in the server profile** is Studio's own plugins (the Assistant's `StudioNetworking`, which carries the MCP calls, and the Explorer); leave it out. About 0.7 to 0.9 s per 20 s.
- **CameraFX's own share:** read `camera.CFrame` at Camera+1 and Camera+3 (CameraFX applies at +2). Their difference is its offset, and its frame-to-frame change is its jitter. Total camera motion also holds knockback, teleports and crowd shoves.
- **The render stats** `Stats.FrameRateManager` (RenderAverage, RenderThreadAverage, AverageGPU, AverageQualityLevel, AutoQuality) showed the client render-bound. `Lighting.Technology` cannot be read from the MCP client (RobloxScript capability).

## World level of detail (2026-12-18)
- Counted in Edit: 1,425 lights (1,400 on, 2 shadowed), 46,600 visible shadow casters, 198 Precise meshes, 114 characters with 2,400 shadow-casting parts. After: 23,831 casters; at a downtown camera 2 map lights on within 175 studs, 158 off; far characters cast none.
- Unfocused Studio held 22.7 fps and 16.7 ms render before and after: frame time cannot show such a change here. Count what the renderer has to draw instead, and use the client script profiler for the script's own cost (WorldLOD 0.14 s per 15 s).
- The MCP resets a Scriptable camera to Custom after every execute_luau call: set it and measure inside one call. [[70 Batches/2026-12-18 Bug Round Lift Crew Roles Optimisation|2026-12-18 Bug Round Lift Crew Roles Optimisation]]
