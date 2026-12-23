---
type: trap
tags: [trap, streaming, replication, network]
updated: 2026-12-23
sources: ["[[2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]", "CLAUDE.md (Known traps)", "70 Batches/FPS System/FPS-Monetization-Cosmetics-Spec.md", "70 Batches/FPS System/Notification-Blank-Card-ZIndexBehavior.md", "70 Batches/FPS System/FPS-RPG-Gamepass-Launcher.md", "70 Batches/FPS System/FPS-Persistence-Phase-3.md", "OBT Vault/50 Engine Traps/Streaming and Replication Traps.md (generic traps)", "70 Batches/2026-11-20 Admin Animations Third Person.md"]
---

# Streaming and Replication Traps

What replicates, who owns what, and instance streaming. Whether FPS System has `StreamingEnabled` on is **not recorded**: read `workspace.StreamingEnabled` before relying on the streaming traps below.

## Replication

### Client scripts that index a separately-arriving instance at start race under a heavier place
- **Symptom:** in a heavy place (the city, 30,541 client instances against 8,261 in the FPS place) a client script errors at its first lines with `X is not a valid member of ...` or never builds its UI, in some Plays and not others. Seen 2026-11-15: `Lean` errored at line 25 (`HumanoidRootPart is not a valid member of Model`) in every city Play; `WeaponaryShopController` line 20 failed in 2 of 3 Plays, so the weapon shop and skins card were never built (PlayerGui 19 children instead of 21). The same scripts ran clean in the FPS place.
- **Cause:** a LocalScript indexes with `.` an instance that reaches the client separately from the script: a sibling in `PlayerScripts`, a `PlayerGui` child, a character part. Replication order is not guaranteed and a heavier place stretches it. Measured: `Lean` starts about 39 ms before its `HumanoidRootPart` exists (from `CharacterAdded`: `Lean` 0.032 s, `LowerTorso` 0.064 s, `HumanoidRootPart` 0.071 s; the model had 0 children at `CharacterAdded`); in one Play `StarterGui`'s copy into `PlayerGui` arrived more than 5 s late (7 scripts logged `Infinite yield possible` on `PlayerGui:WaitForChild("Custom Inventory")`).
- **Fix:** `WaitForChild` (with a timeout and a quiet return where a missing part is acceptable) on every such lookup: `WaitForChild(name, 10)` in `Lean`, `require(script.Parent:WaitForChild("SkinsCardController"))` in `WeaponaryShopController`. Fix the class, not the instance.
- **The list:** `CrimeLifeRoblox/CityMerge/client-load-order-audit.md` has every client script row (138 rows: 4 FIX, 134 SAFE). The 85 `ReplicatedStorage` rows are SAFE by observation only (0 errors in 10 Plays); if one ever misses, the same change applies. Open: `Lean` line 41 `lowerTorso.Root` is still a direct index ([[Open Items]]).
- **Bit us:** [[2026-11-15 FPS Systems Into City]].

### ServerStorage does not replicate (Known trap)
- **Symptom:** a client cannot find a template.
- **Cause:** `ServerStorage` is server-only. Per-weapon models live in `ServerStorage.Weapons`, so a client needing a weapon model for a viewmodel or a shop preview cannot read it there.
- **Fix:** put client-needed templates in `ReplicatedStorage` (or send what the client needs). [[FPS-Monetization-Cosmetics-Spec]].

### A server-set attribute can land before a client HUD compares it
- Setting `Spraypaint` on the server produced no notification card: `SpraypaintHud` compares against a cached `previous`, and the replicated value had already landed before the comparison. Driving the attribute from the client fires the same handler and reproduces faithfully. Use the real trigger for attribute-driven HUD tests. [[Notification-Blank-Card-ZIndexBehavior]].

### Hydration that raises an attribute after the client seeded it replays a "changed" effect
- **Symptom:** rejoining with a saved quest completion showed a QUEST COMPLETE card and played its sound (measured, city, 2026-11-15).
- **Cause:** `QuestFeedbackController` seeds its last-seen completions count from the attribute at join (0); the quest hydrator then yields on the profile load and sets `Quest_<id>_Completions` to 1, which the client reads as a new completion. Same family as the HUD race above and the double reward in [[Luau and Scripting Traps]], on the client side.
- **Fix:** the server sets a player attribute (`QuestsRestored`) last in the hydrator, and the client treats changes before it as seeds. The client's own flag is set from the attribute's changed signal so same-frame changes keep their order. A client whose profile never restores never sees it (cannot happen while a failed load kicks).
- **Bit us:** [[2026-11-15 FPS Hardening In City]].

### An attribute set twice in one frame reaches the client once (2026-12-06 night)
- **Symptom:** two crew news lines sent back to back (`player:SetAttribute("CrewNews", ...)` twice) showed only the second; the client's `GetAttributeChangedSignal` fired once.
- **Cause:** replication sends the attribute's value at the end of the frame, not each write.
- **Fix:** queue the messages and set the attribute once a frame with all of them (`Crew.RosterService.news`, flushed from a Heartbeat), or use a RemoteEvent for messages that must each arrive. [[70 Batches/2026-12-06 Crew B6 Characters Looks Traits Abilities|2026-12-06 Crew B6 Characters Looks Traits Abilities]]

### A Player attribute replicates to every client: do not mark staff with one
- **Symptom (security review, 2026-11-20, not run):** the admin role was published as `Player:SetAttribute("AdminRole", ...)`, so any client could read `Players:GetPlayers()[i]:GetAttribute("AdminRole")` and learn who is an owner or helper, including an invisible admin silently spectating. An exploiter could switch its cheats off while staff was present.
- **Cause:** attributes on a Player (and on a Character) replicate to everyone.
- **Fix:** keep the role on the server (`Roles` cache) and put the value on the GUI the server clones only into that admin's `PlayerGui`. The per-life states (`AdminInvisible`, `AdminGod`, `AdminFly` and so on) still ride on the character because the nameplate script reads one; hide things on the server instead of marking them if that matters. [[Admin Panel]]
- **Bit us:** [[2026-11-20 Admin Animations Third Person]]

### The client owns its character
- A server push or `PivotTo` on a player can be overwritten by their client. RPG knockback on another player is unverified for this reason ([[FPS-RPG-Gamepass-Launcher]]).

### Network ownership goes back to automatic (OBT)
- `SetNetworkOwner(nil)` holds only for that assembly; a ragdoll's rebuilt joints make a new assembly owned by the nearest client. Re-claim after such moments. Ragdoll and stagger code restores ownership to a player for their own character ([[FPS-Baton-Stun-Becomes-A-Stagger]]).

### Ping is about 0 in Studio (OBT)
- `GetNetworkPing` reads about 0 even with `IncomingReplicationLag` set; lag-aware code needs a Studio-only override.

### A busy server reads a burst of remotes in one frame (OBT)
- After a server hitch, everything a client sent arrives together; rate checks timed by the server's clock refuse honest input. Stamp client actions with `workspace:GetServerTimeNow()` and clamp on the server.

## Persistence across servers

### Session locking and restart durability cannot be tested unpublished
- `StartSessionAsync` returns nil when another server holds the key (the policy is to kick). Cross-server locking, durability across a real restart, and the 30 s load deadline were all DEFERRED: "unmeasurable on an unpublished place". [[FPS-Persistence-Phase-3]], [[Persistence and Saves]].

## Streaming (OBT, if enabled)

- A streamed model can arrive empty: parts replicate after the model; wait for them.
- A `CollectionService` tag can arrive before its model's children; wait in a spawned thread.
- A RemoteEvent naming a just-spawned model can reach the client before its parts.
- Taking a part out inside its own stream-in is refused: `task.defer` the re-parent.
- A model moved every frame on the client must be Atomic, or late parts stay behind.
- Teleporting onto an unstreamed spot falls through: `RequestStreamAroundAsync` first, and hold the body until ground is near.
- Streaming properties cannot be read by script ("lacking capability"); read them in Properties.

Related: [[Engine Traps MOC]] · [[Two-Player Test]] · [[Physics and Character Traps]]

## A far shooter's Tool streams in before its Handle (2026-12-03)
`ShotReplication` indexed `blaster.Handle` for a shot replicated from a far NPC and errored: the Tool had streamed in, its Handle part not yet. Use `FindFirstChild` on a replicated tool's parts and skip what is missing. [[2026-12-03 Eight Bug Fixes and Street Civilians]]

## The server's part update can run a step behind an unequip (2026-12-03)
Cloning the back / pocket copy of a melee tool one step after the unequip read the bat's Body 5 studs off its Handle (the server's out-of-step update had moved it): the copy floated. Clone at `ChildRemoved`, while the parts are still where the hand had them. [[2026-12-03 Eight Bug Fixes and Street Civilians]]

## A death's stamp can reach the client late (2026-12-03)
The server's cause attributes usually arrived 56 ms after the client's `Died`, but once a busy server put the stamp outside a "within 1 s of the death" window and the screen fell back to YOU DIED. Key freshness to something that can't race (the life's spawn time: a stamp from this life is this death's), not to a narrow window round the event. [[70 Batches/2026-12-03 Arrests Death Causes Unique Civilians|2026-12-03 Arrests Death Causes Unique Civilians]]

## CharacterAppearanceLoaded never fires on the client for a dressed character (2026-12-05 evening)
By the time a client sees another player's (or its own) character, the server has usually dressed it already, and the client gets no `CharacterAppearanceLoaded`. Client code that waits for the outfit waits for the WrapLayers or Accessories to arrive (`DescendantAdded`) and settles a moment instead. [[70 Batches/2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians|2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians]]

## A server ParticleEmitter:Emit() never reaches the clients (2026-12-08)
A burst emitted from server code shows nothing for players; only an emitter left `Enabled` with a `Rate` replicates its particles. For one-shot effects the server drops a tagged marker part with attributes and each client builds the emitters and emits (`Combat.AnimeFX`). [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]

## A client can't read a far turf's ground (2026-12-08)
A client only has the streamed-in map, so raycasts for a far turf's floor miss. The server measures it once at start and publishes it (`TurfService` `Floor`). [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]

## A service that republishes from its own state overwrites a test write (2026-12-08)
`TurfService` rewrites `OwnerId` from its own table each tick, so setting it on the Configuration from the server undoes itself. Test a holder's colours by setting the attribute on the client. [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]

## A client-side property write hides the server's next equal write (2026-12-18)
If this screen sets a replicated property (a Light's `Enabled` false) and the server later sets the same value, the client sees no change and no event: the client cannot learn the server's state and restores the wrong one (an alarm light came back on). For client-only level of detail, write a property the server never writes (`Range` 0 for map lights). [[70 Batches/2026-12-18 Bug Round Lift Crew Roles Optimisation|2026-12-18 Bug Round Lift Crew Roles Optimisation]]

## Something placed on a marker while its machine drops in stays in the air (2026-12-23)
A bought machine comes in from 7 studs up for 0.42 s on this screen. A worker placed on its marker in that time stood 7 studs high for good. Place again when the marker has moved (`TycoonWorkers`, more than 0.05 studs). [[70 Batches/2026-12-23 Tycoon Run 1|2026-12-23 Tycoon Run 1]]
