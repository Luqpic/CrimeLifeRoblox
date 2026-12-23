---
type: trap
tags: [trap, physics, character, humanoid, raycast]
updated: 2026-12-24
sources: ["[[2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]", "70 Batches/FPS System/FPS-Carried-Weapons-Absorbed-Hits.md", "70 Batches/FPS System/FPS-Clustered-Enemies-Stop-Attacking.md", "70 Batches/FPS System/Enemies-Climbing-Each-Other-And-Nameplate-Gap.md", "70 Batches/FPS System/FPS-Shotgun-Kill-Knockback.md", "70 Batches/FPS System/FPS-RPG-Gamepass-Launcher.md", "70 Batches/FPS System/FPS-Viewmodel-KeyframeSequence-Export.md", "70 Batches/FPS System/FPS-Knife-Bleed-Melee.md", "70 Batches/FPS System/FPS-Baton-Stun-Becomes-A-Stagger.md", "OBT Vault/50 Engine Traps/Physics and Character Traps.md (generic traps)", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-1-report.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-2-report.md", "70 Batches/2026-11-20 Admin Animations Third Person.md"]
---

# Physics and Character Traps

Humanoids, raycasts, collision groups, rigs and knockback. Systems: [[Weapons and Blaster]], [[Melee]], [[Enemies and Spawner]], [[Ragdoll]].

## Raycasts and hits

### A ledge probe past a wall finds what is behind it
- **Symptom:** armed police walked through a lobby wall (two potted palms behind it).
- **Cause:** the climb / vault check probed for a top 0.7 studs past the face its knee ray hit; past a thin wall taller than the climb limit that point was over a planter, so the planter's top read as a 2.5-stud vault, and the anchored tween carried the body through the wall.
- **Fix:** check the way over is open at the top's height (a level ray to the top) before going over (`EnemyMoves.measureLedge`). [[2026-11-21 Vault Police Realistic Heat Quest HUD Patrols Sneak Camera Cleanup Underground]]

### A big part's Position is only its centre
- An "outside the map" filter by Position put the 2048-stud baseplate (centre at the origin) outside the city, though it reaches z 1024 and is ground under the city's south edge. Filter by extent (Position plus the size). [[2026-11-21 Vault Police Realistic Heat Quest HUD Patrols Sneak Camera Cleanup Underground]]

### A hit on a carried weapon finds no Humanoid
- **Symptom:** a baton swing failed to land 20 times in a row; shots on armed enemies did nothing.
- **Cause:** the hit code did `raycastResult.Instance.Parent:FindFirstChildOfClass("Humanoid")`. A body part's parent is the character, but a Tool's visible geometry sits in its own Model inside the Tool, so the hop lands on the weapon's Model (`...Enemy.Mossberg 590.Blaster.TrimD`, tagged nil): no damage, no knockback, no stun.
- **Fix:** `ReplicatedStorage.Blaster.Utility.findOwningHumanoid` walks up from the hit part to the owning character, through a carried Tool; `castRays` and `ShotResolver` both use it (one owner). Walls, props and dropped Tools still resolve to nil. **Bit us:** [[FPS-Carried-Weapons-Absorbed-Hits]].

### An occlusion cast blocked by an ally freezes the AI
- **Symptom:** clustered enemies "hit, stop, and stall, and it repeats when I move".
- **Cause:** `castRays` excluded only the shooter's own character. Another enemy (or its weapon) in front stopped the cast; enemies cannot damage enemies, so `taggedHumanoid` came back nil and `ShotResolver.hasLineOfSight` read it as blocked. `_thinkAttack` drops to Chase on lost sight; `_thinkChase` only returns to Attack with sight; an enemy on top of its target has nowhere to path.
- **Fix:** `hasLineOfSight` became a bounded loop: a cast stopped by anything with a humanoid above it steps past that blocker (`LINE_OF_SIGHT_ALLY_STEP` 2.5 studs) and looks again; a wall still returns false. **Bit us:** [[FPS-Clustered-Enemies-Stop-Attacking]].

### A ray starting inside a part never meets it (OBT)
- A muzzle pushed into a body misses that body. Cast the head-to-muzzle stretch first.

### Raycasts obey collision groups (OBT)
- A ray meets only parts whose group collides with its `RaycastParams.CollisionGroup`; a group that collides with nothing is invisible to every ray.

### An NPC semi-auto that fires faster than its recoil decays climbs over the target's head
- **Symptom:** two Offenders at 35 studs hit a standing player 8 times in 42 shots (7.2 damage a second); Police landed 12 of 24. The same guns at a slower cadence hit far more.
- **Cause:** each NPC shot kicked the aim up 18 to 34 degrees and the AI's recoil decay was 69 degrees a second. At a 0.25 s cadence the kick had not decayed before the next shot, so the aim climbed over the target's head. At 0.45 s it settles: 15 of 26 hit.
- **Fix:** cap semi-automatic NPC fire at one shot per 0.45 s (`Combat.shotInterval`). Side effect: the same guns became deadlier (Offender standing 7.2 to 14.0 dps), so retune `DamageOverride` after any cadence change, not before. **Bit us:** [[2026-11-20 Readable Gunfights and Level Toughness]].

### A melee guard that measured its reach before turning never struck
- **Symptom:** a Security guard with a Baton did nothing to a player at 3.5 studs, in Play (the specs passed).
- **Cause:** the reach test measured from the Baton's muzzle while the guard still faced away, so the muzzle was 6.1 studs from the target, just outside the 6-stud reach. The guard only turned when it struck.
- **Fix:** turn to the target first, then measure the reach from the muzzle. A regression case in `GuardSpec` ("4 studs: it strikes") failed first and then passed. **Bit us:** [[2026-11-20 Readable Gunfights and Level Toughness]].

- **An angle tolerance to a body's centre fails up close.** atan(10 / distance) to the pivot refused real hits at 5 to 7 studs while moving (71 to 73 degrees). Measure the sideways distance from the ray instead. [[2026-11-20 Hit Registration]]
- **Bullets pass through a player's accessories** (`RayExclude` from `AccessoryFiltering`): a shot through hair or a coat looks like a hit and deals nothing. [[2026-11-20 Hit Registration]]

## Humanoids

### Interpenetrating Humanoids climb each other
- **Symptom:** enemies stacking on top of each other; closest pair a constant 1.56 to 1.59 studs apart over a 45 s, 60-enemy run.
- **Cause:** two interpenetrating Humanoids each treat the other as ground and step up onto it, indefinitely. They interpenetrated because every enemy type spawned from a single point.
- **Fix:** an `EnemyCharacter` collision group that does not collide with itself (only the self-pairing off), plus spawn scatter. After: peak rise 0.3 studs, all 679 enemy parts in the group. **Bit us:** [[Enemies-Climbing-Each-Other-And-Nameplate-Gap]].

### Movement locks do not change the pose
- A stun that only zeroes `WalkSpeed` leaves the rig idling on the spot; a stagger needs an animation or ragdoll state. [[FPS-Baton-Stun-Becomes-A-Stagger]].

### A client's partial `Humanoid.Health` changes never reach the server, only the death does
- Measured 2026-11-18 ([[2026-11-18 Open Items Pass]]): the client set `Health = 50` and called `TakeDamage(20)`, the server stayed at 100 with no `HealthChanged`. A client `Health = 0` (what the reset button does) reached the server as `HealthChanged 0` at +4.875 s and `Died` at +4.876 s (`Died` fired three times). A server `TakeDamage(500)` gave `HC -400` in the same frame, then `HC 0` and `Died` on the next. So the server cannot tell a self-reset from a lethal blow that came with no other record; keep a server-side damage record ([[Police and Wanted]]).

### `CanQuery = false` does nothing while `CanCollide` is true
- Measured 2026-11-18 in Edit on a probe part in collision group `CarrierLedge`: a ray in group `Carrier` hit it before and after setting `CanQuery = false`; the Default-group ray and `GetPartBoundsInBox` already missed it, because of the collision group. Only the group keeps queries off. `Mouse.Target` was not measured. The Bank's carrier ledges carry both settings for that reason ([[Robbery Heists and Getaway]], [[2026-11-18 Open Items Pass]]).

### A Humanoid restores its limbs' CanCollide (OBT)
- To stop a body colliding, move its parts to a collision group, not `CanCollide = false`.

### CharacterRemoving is not a death; lowering MaxHealth fires HealthChanged (OBT)
- End things on `Died` or a health check; ignore a Health drop caused by a MaxHealth clamp.

### `CFrame.lookAt(p, p)` is NaN (OBT)
- A part set to it lands at (0, -1,000,000, 0) with no error. Guard the look point.

## Knockback and ownership

### A velocity on the frame of a shot proves an impulse, not a fling
- An earlier claim that the shotgun kill fling worked was wrong. Measure the settled distance; it also varies with terrain (16.5 vs 41 studs in two batches). [[FPS-Shotgun-Kill-Knockback]].

### A server push on a player lands softer
- A player's character is physics-owned by their own client, so a server-applied knockback may be overridden. Not verified for the RPG ([[FPS-RPG-Gamepass-Launcher]]); needs a [[Two-Player Test]].

### The client owns its character (OBT)
- A server `PivotTo` of a player does not stick. Move it from the Client.

## Getting up out of a ragdoll with a clip (2026-12-04)
- **The Animator writes only enabled AnimationConstraints**, and a joint switched on rebuilds the body from its rest pose until the next physics step applies its `Transform`: switched on after a step (Heartbeat), the body stood for that whole frame (the hips 1.6 to 2.6 studs up, then back). Write each joint's `Transform` (it is writable) to the clip's first pose, wait for `RunService.PreSimulation`, then switch them on. Waiting a frame or switching them on with no strength did not help. [[70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]
- **A humanoid left in the Physics state does not balance** once its root is unanchored: after a clip-held get-up the root tipped flat; `ChangeState(GettingUp)` at the hand-back. [[70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]
- **Measure in PostSimulation.** A Heartbeat or PreSimulation sampler also sees states inside a frame that no client is sent; read what the physics step produced. [[70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]

## Physics movers on NPC cars (2026-12-04)
- **A server hitch drags a moving pull point ahead.** A mover target advanced by `speed x dt` jumps many studs in one long frame; a distance check then reads a knock (seven traffic cars went loose together). Cap the step (1/30 s). [[70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]
- **Don't guess hits from the car's own motion.** The pull's lag (11 studs at 34 studs/s with responsiveness 35) and the path's small kinks read as knocks with nothing near, while a stiff pull swallowed a real side ram. `BasePart:BindToCollisionSummaries` on the server-owned Chassis tells who hit it and how hard. [[70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]
- **A pull into something that will not give flings.** AlignPosition into a client-owned player car or another pulled car threw cars at 143 to 225 studs/s: set `MaxVelocity` (110). A wedged car's suspension springs (OBT's Chassis stepped on the server) threw a parked one at 367: stop and anchor past 120. [[70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]
- **A road car's collider sits 1.7 studs over the road** (the rigs' Chassis box; wheels are visual): with its movers off and no suspension stepped, it drops onto its belly. [[70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]

## Rigs

### The character's joints are AnimationConstraints: tilt them by moving `Attachment0.CFrame`
- **Symptom:** code written for Motor6Ds (`Motor6D.C0`, `Transform`) does nothing, or errors, on the current R15 rig; `Lean` and `Turning` returned early for this reason since 2026-09-11.
- **Cause:** the rig's joints (`Waist`, `Neck`, hips, `Root`) are `AnimationConstraint`s, and their `C0` can be read but not assigned.
- **Fix:** move the joint's `Attachment0.CFrame` (cache the rest value per attachment and put it back exactly). The shoulder camera tilts the waist and the neck this way (neck 18 degrees for a 45-degree look up). [[Ragdoll]], [[Weapons and Blaster]]
- **Bit us:** [[2026-11-20 Admin Animations Third Person]]

### Anchoring a Motor6D-driven part freezes it
- Anchor only a rig's root part. [[FPS-Viewmodel-KeyframeSequence-Export]].

### Replace the mesh, never the core part
- The weapon rig's core part is the hub: arm Motor6Ds, the tool weld, `MuzzleAttachment` and the trail hang off it. Swapping the part breaks all of them; swapping the mesh breaks none. [[FPS-Knife-Bleed-Melee]], [[Building Rules]].

### A clip played before it has loaded shows the rest pose (OBT)
- Preload animations when the character spawns.

### AutomaticScalingEnabled writes values onto the rig (OBT)
- Deleted `OriginalSize` values come back while scaling is on.

### MoveTo waypoints from a think loop stop and go (CrimeLife, 2026-11-20)
- An NPC that issues `Humanoid:MoveTo` to the next path waypoint only on a periodic think (0.25 s) stands still after each 4-stud waypoint: a runner reaches it in 0.2 s. Chasing Thugs spent 13 to 35 % of frames nearly still, which players read as lag ("as if they have high ping"). Issue the next waypoint on `Humanoid.MoveToFinished`, and start moving before a first `ComputeAsync` returns. [[2026-11-20 Enemy Movement and Store Police]]

### A navmesh agent radius of 2 misses 4-stud doors (CrimeLife, 2026-11-20)
- `CreatePath({ AgentRadius = 2 })` found no path into SlowFoods (a double door with 4-stud leaves); 1.75 and below got in. Check every agent table (EnemyAI's own and `Wanted.Constants.POLICE_AGENT`): one left at 2 kept saying "unreachable". [[2026-11-20 Enemy Movement and Store Police]]

### A walk clip at rate 1 slides the feet of a slow walker (CrimeLife, 2026-11-30)
- The run and walk clips are authored for the player's speeds. EnemyAI played walk at rate 1 for guards pacing at 6 studs/s, so their feet slid and they looked stiff. Scale the walk clip by speed / 14.5 (what Animate does, clamped 0.35 to 1.6) and keep a turn on a constraint (AlignOrientation) instead of `PivotTo` snaps against `AutoRotate`. [[2026-11-30 Casino Redo Gacha UI Weapons Redo Guards]]

### `Model:GetBoundingBox` is in the pivot's frame (CrimeLife, 2026-11-30)
- The box and its size follow `WorldPivot`'s orientation, not the world axes: after rotating a staged source, an old pivot gave a tilted, oversized box and wrong scale factors. Reset `WorldPivot` axis-aligned (`CFrame.new(model:GetPivot().Position)`) after rotating, or read the sizes through the pivot's axes on purpose (the shop's and crate screen's pose derivation relies on that). [[2026-11-30 Casino Redo Gacha UI Weapons Redo Guards]]

### Copying a marker copies its Edit rig (CrimeLife, 2026-11-20)
- Heist police markers carry their Edit rig as a child Model. A copy of a marker brings the rig along, still standing at the original, and `EditRig.take` moves the copy onto it at boot: four new store markers all stood up at NewsStation. Move or remove the rig on a copied marker. [[2026-11-20 Enemy Movement and Store Police]]
- A whole-body clip at a higher priority than a held tool's pose takes the arms too: the crouch idle (Action2) and walk (Action3) buried Blaster's hold `Idle` (Action) and the gun pointed at the floor. Drop such a clip under the hold while a tool is held (or make it legs-only). [[2026-11-20 Smooth Enemies Patrols and Dropped Duffels]]
- Invisible marker parts left CanCollide on are steps: the Bank's cover point markers (2x1x2, 2.7 studs up) were climbed by the guards walking to them, who then stood in the air. Markers: CanCollide and CanTouch off. [[2026-11-20 Bank Guards Vault Shots Patrol Paths Park and Faces]]
- A Spherecast (and Raycast) hits any CanQuery part it ENTERS, invisible or not; it misses the one it starts inside. Two zone boxes meeting at a doorway block every shot out of the first. Skip ghosts in the shared cast (`castRays`) or set CanQuery off. [[2026-11-20 Bank Guards Vault Shots Patrol Paths Park and Faces]]
- A Decal on a MeshPart follows the mesh's UVs: a classic face on the dynamic head showed as a fragment in a corner, and the head's eyes and mouth are geometry. Hide the head and weld a classic head (Part + Head SpecialMesh) for a classic face. [[2026-11-20 Bank Guards Vault Shots Patrol Paths Park and Faces]]

Related: [[Engine Traps MOC]] · [[Camera and Input Traps]] · [[Streaming and Replication Traps]]

- **Invisible solid walls block casts and shots** (2026-11-28): the casino balconies carried a `Transparency` 1, `CanCollide` true wall (150 x 23 x 3) on their inner edges. It stopped players reaching the balcony, a camera's line-of-sight ray (`RespectCanCollide`) and the guards' shots (only invisible non-solid ghost parts are passed by `castRays`). Search a building for `Transparency >= 0.99` and `CanCollide` before building line-of-sight features in it. [[2026-11-28 New Guns and Casino Heist]]
- **A floor raycast lands on invisible, non-solid parts** (2026-11-29): snapping markers to "the floor below" with a plain `Raycast` put six casino guard posts on `CasinoMain.Model.Part` (157 x 1 x 68, `Transparency` 1, `CanCollide` false, `CanQuery` true, top y 9.0), 5.6 studs above the carpet; the guards floated. When placing on a floor, skip hits that are not `CanCollide` or are fully transparent (re-cast with the hit excluded), or set `CanQuery` false on such decor. [[2026-11-29 Casino Polish and Ten More Guns]]
- **A sliding platform over a railed catwalk jams** (2026-11-28): a servo `PrismaticConstraint` platform moving sideways across a catwalk gap stopped 1.2 studs out against the railing pipes; turning the attachments' axis to world Y (bobbing in the gap) cleared them.

## CharacterAdded fires before the character is in the world (2026-11-30)
A server `PivotTo` in `CharacterAdded` right after `WaitForChild("HumanoidRootPart")` is undone: the character is not yet parented (position 0, 0, 0 for the first quarter second, measured) and the spawn then places it at the SpawnLocation. Wait until `character:IsDescendantOf(workspace)` (loop on `AncestryChanged`), then one `task.wait()`, then move it. [[2026-11-30 Phase 1 First Minute]]

## An invisible Handle inflates a weapon's box (2026-12-01)
Tools carry a transparent `Handle` (the crowbar's is a 0.92 stud cube, thicker than the bar). A pose sized from all parts' bounds held the back weapon off the body by the difference. Size such fits from visible parts only. [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]

## Newer rigs have AnimationConstraint necks (2026-12-01)
The city's NPCs (R15) use AnimationConstraint joints: Head.Neck is not a Motor6D, so code that looks for a Motor6D finds nothing and poses nothing (silently). Pose through `ShoulderCamera.joint`, which handles both (Motor6D C0, or the constraint's Attachment0 CFrame). Studio's execute tool also cannot write a Motor6D C0 ("read only"): test poses from game code. [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]

## The roads' night light panel is a huge invisible part (2026-12-02)
`Map.City.Roads.NIghtLights.SurfaceLightRoad` parts (one is 933 x 1 x 1816) float at y 13.5 over the roads, non-colliding but queryable: a plain downward ray finds "ground" at y 14. Use `RespectCanCollide` for ground probes (the toppling trees). [[2026-12-02 Car Crashes Car Health Menu Lock Buy Celebrations]]

## A client joint offset on a server-owned rig shows nothing (2026-12-02)
NPC rigs the server simulates (network owner nil, AnimationConstraint joints): a LocalScript writing `joint.Transform = joint.Transform * offset` each frame moved the neck about 3° on screen, nothing to see; the same offset written on the server in `RunService.PreSimulation` turned the head -41° and replicated to every player. Procedural poses on NPCs (hit springs, flinches) go on the server; the client keeps only effects (sparks, sounds). [[2026-12-02 Police Squad AI Golden Hour Robbery Triggers]]

## An overlap query visits every part in a big box, filter or not (2026-12-02)
`GetPartsInPart(zone, params)` and `GetPartBoundsInBox(cf, size, params)` with an Include filter of the player characters both cost about 0.94 ms a call on the robbery zones (blocks up to 127 x 37 x 99 studs full of walls and props): the engine walks the volume's parts before it filters. Eleven zones at 10 Hz were 3.5 s of server script time in 20 s. To ask "is a player in this box", test each player's root with `box.CFrame:PointToObjectSpace` against half the size (plus a margin); keep overlap queries for small volumes. [[2026-12-02 Police Squad AI Golden Hour Robbery Triggers]]

## Unanchoring a root gives its physics to a client (2026-12-02)
`root.Anchored = false` resets the assembly's network ownership to automatic, so a server NPC that climbed, vaulted or was held (anchored, then let go) became client-owned, and the server's joint-spring hit reactions (`Motor6D.Transform` on `PreSimulation`) stopped showing. Call `root:SetNetworkOwner(nil)` right after every unanchor of a server NPC. [[2026-12-02 Crates Thug Facing Guard Baton Finishers]]

## Taking a player's ownership for a stagger rubber-bands them (2026-12-02)
`RagdollController` set the staggered player's root to server ownership for the second it lasted, and the player snapped back and forth; recovery also restored the WalkSpeed the server had read, which was stale. Keep a player's own ownership (`keepOwner`) and restore at least the movement baseline. [[2026-12-02 Crates Thug Facing Guard Baton Finishers]]

## R15 arms are blocks: a two-handed hold or a rolled bent elbow clips (2026-12-02)
A 1-stud forearm or fist in front of the 2-stud torso needs its centre about a stud off the chest; two fists on one held object (a bat) always sink a forearm 0.19-0.45 studs into the chest or head somewhere, and the Baseball Bat's knob leaves no handle below the right fist. A forearm rolled more than ~10 degrees with the elbow bent past ~50 sinks its corner into the upper arm (0.17+). Blending a hand's facing between two keys as a direction flips the roll in one frame when the keys roll far apart: interpolate the roll as a number. Measure with the working folder's `qc.audit`. [[Animation Skill and Blender MCP]] [[2026-12-02 Finisher and Dazed Rework With Animation Skill]]

## A collision group a script registers collides with everything, CarrierLedge too (2026-12-03)
A group created at run time by `RegisterCollisionGroup` collides with every group by default, including `CarrierLedge` (the carrier-only Bank ledges): the heist suite's WorldSpec failed ("Corpse passes through the ledges"). Register such groups in the place itself with their whole matrix (done for `Corpse` and `Civilians`), as `HeistServer` does for EnemyCharacter and Ragdoll. [[2026-12-03 Eight Bug Fixes and Street Civilians]]

## A Humanoid writes its torso's CanCollide back every step (re-hit 2026-12-03)
Measured on a corpse: a client `CanCollide = false` held on the arms, but UpperTorso and LowerTorso came back on, without a changed signal. Use a collision group (`CorpseClient`). [[2026-12-03 Eight Bug Fixes and Street Civilians]]

## A landmark model's box is not its inside (2026-12-03)
The robbery landmark models also hold their lots, trees and parking (SlowFoods: 177 by 233 studs), so "inside the box" caught nearly every passer-by. Indoors = a roof above (a ray up into the model) and staff nearby. [[2026-12-03 Eight Bug Fixes and Street Civilians]]

## The R15 arm cannot fold onto its own head: the ear is aimed at, not reached (2026-12-03)
With the elbow's 78-degree crease the wrist comes no closer than about 1.3 studs to the shoulder, so a hand at the ear (a phone) or on the crown sits inside the shortest reach and an IK target there clamps. Aim it: put the wrist on the shoulder-to-target line at the reach of a chosen bend (`civ.py`'s `flex`). [[Animation Skill and Blender MCP]] [[2026-12-03 Eight Bug Fixes and Street Civilians]]

## The landmark chairs are meshes, and a stand box beside one meets the table (2026-12-03)
The SlowFoods and Bank chairs are meshes inside "Table And Chairs" models, with no Seat parts, so an NPC "sitting" by clip alone sat on the floor beside the chair. Give each chair an invisible `Seat` (CanTouch off; seat the NPC with `Seat:Sit`). Finding a free stand point with `GetPartBoundsInBox` fails straight beside a chair: the query uses bounding boxes, and the table's box (5.3 wide) and the chair's own box fill that space. Stand behind and beside it, and exclude the chair itself. [[2026-12-03 Civilians Round 2 Weapons Cars]]

## A fixed prop grip doesn't fit every avatar (2026-12-03)
A tray welded to the UpperTorso at one offset sank 0.2 to 0.5 studs into the hands on real avatars: arm lengths and scales differ. Once the hold clip has faded in, measure the hands' tops and move the prop onto them, per avatar. The same goes for anything that rests on the hands. Blocky R15 forearms also can't cross the belly without clipping (see the R15 arms trap above), so hold clips keep the arms beside the body. [[2026-12-03 Civilians Round 2 Weapons Cars]]

## Out of the world with RequiresNeck off, the player never respawns (2026-12-03)
Below `Workspace.FallenPartsDestroyHeight` the engine destroys the body's parts, but a Humanoid with `RequiresNeck = false` (the ragdoll setup) keeps its health with no body: no `Died`, no respawn, the player stuck on a black void. Kill it yourself when the root leaves the world while the character is still in it (`DeathCause.watch`: `root.AncestryChanged`). [[70 Batches/2026-12-03 Arrests Death Causes Unique Civilians|2026-12-03 Arrests Death Causes Unique Civilians]]

## R15 hands can't meet cleanly behind the back (2026-12-03)
Every hand target searched for a cuffed pose leaves about 0.1 stud of forearm and upper arm inside the back block (rest-relative); an 18° forward lean hides it best. Keep cuffs and other behind-the-back poses to that lean. [[70 Batches/2026-12-03 Arrests Death Causes Unique Civilians|2026-12-03 Arrests Death Causes Unique Civilians]]

## The avatar's colours load after the tools (2026-12-03)
Tools (and so the viewmodel) are built at spawn, often before `HumanoidDescription` has coloured the body: a one-time read of the arm colour gets the default grey and keeps it. Re-read while in use (the viewmodel re-dresses once a second). [[70 Batches/2026-12-03 Arrests Death Causes Unique Civilians|2026-12-03 Arrests Death Causes Unique Civilians]]

## A walk-off point behind a building stalls the officer (2026-12-03)
Leaving officers were sent `LEAVE_DISTANCE` straight away from the player. Two that had cuffed a suspect against a wall got a point inside the building; pathfinding found no path, so they stood beside the suspect until `LEAVE_TIMEOUT` (60 s). Pick the goal by raycast: the most open of 8 bearings, short of what it hits (`PoliceDispatcher._leavePoint`). Any NPC goal picked by distance alone needs the same check. [[70 Batches/2026-12-03 Busted Cuffs Civilian Talks Melee Sounds|2026-12-03 Busted Cuffs Civilian Talks Melee Sounds]]

## A mesh's bounding box covers its whole interior (2026-12-03)
`GetPartBoundsInRadius` / `GetPartBoundsInBox` test bounding boxes: inside a building made of one mesh or union, every point is "inside" it. To ask whether a point is inside a solid, use `GetPartsInPart` with a small ball (exact geometry). The first light pass flagged every casino light as inside a wall. [[70 Batches/2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle|2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle]]

## A ray down from above a building hits the roof (2026-12-03)
One ray down from a zone's top stops on the roof, so "the floor below" is the roof's top. Walk down through every surface (cast again from just under each hit) and treat a surface as a floor only when the first visible surface above it is 6+ studs up. Skip invisible blockers (`Transparency` 0.95+) on both rays. [[70 Batches/2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle|2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle]]

## A shapecast over 1024 studs throws, and float maths can make 1024 into 1024.000122 (2026-12-03)
`Spherecast` / `Blockcast` refuse a direction longer than 1024 studs. A length clamped to 1024 and rebuilt from a unit vector can come out 1024.000122 and throw; clamp to 1023. [[70 Batches/2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle|2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle]]

## A weld into an NPC hands it back to automatic ownership (2026-12-03)
`SetNetworkOwner(nil)` at spawn did not hold for civilians: a prop welded to the hand or `Seat:Sit` changes the assembly and its ownership goes back to automatic, so the nearest player's client ran 24 of 40. Symptoms: the server's `MoveTo` stuttered at every waypoint (19 to 0 to 19 studs/s, `MoveDirection` 0 for a frame with the goal 7 studs ahead) and the server's `AssemblyLinearVelocity` (replicated) jittered, so clips picked from it flipped. Re-claim in the NPC loop: `if root:GetNetworkOwnershipAuto() then root:SetNetworkOwner(nil) end` (pcall both). Check with `GetNetworkOwner()` on the server. Same family: unanchoring (above) and ragdolls ([[Streaming and Replication Traps]]). [[70 Batches/2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt|2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt]]

## The nav mesh threads gaps a body can't pass (2026-12-03)
`ComputeAsync` (4-stud voxels, `AgentRadius` 1.5) routed civilians through Gas2Go's freezer aisle, where low trim parts stop a humanoid; each stood there until the 5 s waypoint timeout and the next walked into it, three on one point. Give up on no progress (1.5 s without 0.5 studs) instead of a long timeout, and rest the goal a while. [[70 Batches/2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt|2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt]]

## A `MoveTo` per waypoint polled at 0.1 s stops a runner at each one (2026-12-03)
At 19 studs/s a humanoid covers the 2.5-stud "near enough" in 0.13 s, reaches the waypoint and stops before a 0.1 s poll issues the next `MoveTo`. Aim at the next waypoint from further out (2.5 + 0.05 x speed) and poll faster (0.03 s) above walking pace. [[70 Batches/2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt|2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt]]

## A jump at a Jump waypoint throws a walker off a step (2026-12-03)
`ComputeAsync` marks a Jump waypoint at the Bank's 2-stud steps; `Humanoid.Jump` there threw walkers back to the bottom (13 walk-ins in 30 s, none got in). Walk Jump waypoints: a humanoid steps up 2 studs by itself (6.9 s up, no stall). [[70 Batches/2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan|2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan]]

## The nav mesh plans climbs onto furniture and along wall tops (2026-12-03)
With `AgentCanJump` on, the casino's paths to its south lounges jumped onto couches (2.5 studs) and ran along the tops of 11-stud divider walls (waypoints at Y 15 over a floor at 4). With it off the Bank's route fails (its steps plan as 1.5 to 2.3-stud jumps). Keep jumping on and reject a path whose waypoints rise more than 1.5 studs over both its ends. A `PathfindingModifier` region placed during Play did not change these paths within 6 s (cause not found). [[70 Batches/2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan|2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan]]

## Random points round a post land past a balcony edge (2026-12-03)
A beat point within 8 to 14 studs of an upstairs post can be in the air over the floor below; the path goes down there and the guard stays below for good. Ray down from the point (floor within a few studs) and keep the path within a band of the post's height. [[70 Batches/2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan|2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan]]

## Cars that two machines simulate (2026-12-05)
- **A part another machine simulates is a wall to yours.** The player's car (their client) ran into server-owned bodies and an NPC car as if into immovable objects: thrown 68 to 89 studs/s up by three civilians, 72 to 1 studs/s in 0.2 s against a stopped car that never moved. Collision groups (cars pass through characters while moving) and handing the NPC car to the same client fixed both. [[70 Batches/2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos|2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos]]
- **A local CollisionGroup change counts where that machine simulates.** The driver's client switching its own car's group takes effect at once in its physics; the server makes the same switch so its copy (and other machines) agree. [[70 Batches/2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos|2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos]]
- **A suspension started from the belly throws the car.** An NPC car let go on the client but stepped only once "Loose" replicated sat on its belly, then its springs threw it 6 studs up; step it from the moment it is let go. [[70 Batches/2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos|2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos]]

## Tonight's traps (2026-12-05 night)
- **The road light panel took a ray again**: any ground ray into `workspace.Map` without `RespectCanCollide` lands on the invisible panel at y 14 (PoliceCars' chase targets). [[70 Batches/2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props|2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props]]
- **A bounding-box query reads a rotated part by its axis box**: `GetPartBoundsInBox` knocked trees up to 9 studs before the car reached them; `GetPartsInPart` with a probe part (CanQuery off is fine) tests real shapes. [[70 Batches/2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props|2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props]]
- **A wheel sphere meeting a wall is not the road**: weighted out to nothing, the wheel lost its spring and the car sagged into the wall; cast a thin ray under the hub instead. [[70 Batches/2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props|2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props]]
- **A car's hold-still makes it a wall**: the parked branch cancels any speed under 1.5 studs/s, so a pushed car never starts moving; knocked cars need a free roll. [[70 Batches/2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props|2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props]]
- **A standing humanoid cancels a velocity set on its root**: a 45 studs/s knockback on an NPC's `AssemblyLinearVelocity` read 4 a moment later (the humanoid's ground control). Push by stepping `PivotTo` over a few frames (ray-checked for walls), or change its state first. [[70 Batches/2026-12-06 Crew Ability Clips|2026-12-06 Crew Ability Clips]]

## Animation and rig traps (2026-12-07 night)
- **A dead Humanoid's Animator plays nothing.** A death clip started in `_enterDead` stayed at time 0 and weight 0. The death is the ragdoll and the shot's push ([[Police and Wanted]]).
- **`ApplyDescription` doesn't colour a part welded onto the head.** The crew rig's visible head is a block (`Head.ClassicHead`, with the face) welded over the mesh head, so every skin kept a light orange face. Paint it after applying the description (`CrewService.dress`).
- **Blocky fists are a stud wide, so a prop gripped inside the fist vanishes.** A radio showed only its antenna, and a flashlight disappeared into the pistol grip. Grip the prop in front of or on top of the fist, measured at the clip's hold frame with the clip frozen on a bench rig (`HeldProps.GRIPS`).
- **A prop model with unwelded parts falls apart in the hand.** Only the part welded to the hand follows; the rest stays behind or drops. `HeldProps.attach` welds every part to the main part and makes them massless and non-colliding.
[[70 Batches/2026-12-07 Night Real Names Idles Props Police Crew Polish|2026-12-07 Night Real Names Idles Props Police Crew Polish]]

## FaceControls names are per side (2026-12-08)
A dynamic head's `FaceControls` has `LeftNoseWrinkler`, `LeftLipCornerPuller`, `LeftEyeClosed` and so on (with the Right twins), not `NoseWrinkler`; `JawDrop` and `LipPresser` are single. [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]

## Full-body idles freeze a walker's legs (2026-12-08)
The UGC phone idles move the whole body: played as an Action on a walking character they hold its legs. Play them only while it stands relaxed (the crew's `relax`), or as the character's whole gait (civilians' `PHONE_GAIT`). [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]

## A FaceCamera-off Beam's width runs along its attachments' Y axis (2026-12-08)
A turf wall built as a Beam lay flat on the floor until each attachment's Y axis pointed along the edge: the width spreads along that axis, and the Beam faces its Z. [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]

## A turf pad jumps back to its preview rig at runtime (2026-12-08 evening)
`EditRig.take(marker, lift)` moves each `EnemySpawns` pad onto its preview rig's pivot when the server starts. A pad moved in Edit without its rig snaps back (the Offender pad did). Move the rig, or snap the pad to it. [[70 Batches/2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces|2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces]]

## A floor taken as the median of points lands on a roof (2026-12-08 evening)
A city block's edges are lined with buildings: the median height of its points was a roof 37 studs up. Raycast down under a known ground point (the pad) instead, with `RespectCanCollide = true` so the invisible road light strips (`SurfaceLightRoad`, CanCollide off) don't count.

## A melee weapon on a gun template never swings (2026-12-08 evening)
`engageRange = range x engageRangeFraction`: the gunman template's 0.1 suits a 100+ stud gun but gives a 6-stud crowbar 0.6 studs, so the NPC stands off and never swings. Melee now uses at least `MELEE_ENGAGE_FRACTION`.

## A dynamic head applied outside the Workspace keeps its asset's position (2026-12-08 night)
`Humanoid:ApplyDescription` on a model in ServerStorage swaps in the new head where its asset file left it: the 45 crew looks' heads sat 3.6 to 745 studs from the neck. A clone that is unanchored and simulated snaps back through its joints. An anchored copy (a ViewportFrame bust) keeps the head adrift, along with its hats, which hang on `AccessoryRigidConstraint`s (attachment pairs, no `Part0`), not welds. Fix: `head.CFrame = torso.CFrame * torsoNeck.CFrame * headNeck.CFrame:Inverse()`, then move every part joined to the head by the same delta (`CrewService.settleHead`). `ApplyDescriptionAsync` works on Edit rigs from `execute_luau`. [[70 Batches/2026-12-08 Night Marketplace Heads Civilians Workers Crew Sweet Moves|2026-12-08 Night Marketplace Heads Civilians Workers Crew Sweet Moves]]

## Swapping a live NPC's head (2026-12-08 late)
`ApplyDescriptionAsync` with a new dynamic head makes a new `Head` instance and takes about 0.4 s: AI that holds the old head breaks, so heads are swapped in Edit (`NpcFaces.dress`), never on a live NPC. A head welded over a hidden one renders its texture white: the skin tint only reaches a real body part. [[70 Batches/2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation|2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation]]

## An NPC's Tool Idle and Shoot play half and half (2026-12-09)
On an NPC, `CharacterAnimationController`'s generic path loads every child of `Tool.Animations` at one priority (CombatAction). The fallback shot plays a random `Shoot*` track with `Play(0)` and ignores speed. So during a shot the Idle (the hold) and the Shoot blend 50/50: a Shoot drawn as a different pose lands halfway between the two. Draw an NPC's Shoot as its hold plus a kick (`Crew.WeaponAnims`). [[70 Batches/2026-12-09 Crew Weapon Animations|2026-12-09 Crew Weapon Animations]]

## TakeDamage does nothing through a ForceField (2026-12-10)
- **Symptom:** a test's lethal hit left the player at full health yet the knock-down logic had run.
- **Cause:** `Humanoid:TakeDamage` respects a ForceField (the spawn shield).
- **Fix:** skip side effects when the character has a ForceField (`PlayerRevive.absorb`). [[70 Batches/2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines|2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines]]

## The roads' invisible NightLights catch rays (2026-12-11)
`Map.City.Roads.NIghtLights` holds 23 huge invisible parts (up to 978 x 1,816 studs) at y 14 over the roads, carrying disabled SurfaceLights. A ray down from above, or up from the street, hits them first: the grime's ground finder, the pigeons' landing ray and the rain's roof test all read them as ground or roof. Skip hits with `Transparency` above 0.9 and cast again (`CityLife.solidHit`). [[70 Batches/2026-12-11 Map Atmosphere Realism Lively|2026-12-11 Map Atmosphere Realism Lively]]

## A force set once a frame is held for the whole frame (2026-12-11)
- **Symptom:** the cars hopped off kerbs, bounced on landings and bobbed when set down, much worse at low frame rates (at 15-20 updates a second a 6-stud drop came back at up to 72 studs/s; forcing updates every other frame: 80-300 studs/s, the body's collider hitting the ground).
- **Cause:** a VectorForce set in a frame callback stays constant through all of that frame's physics steps; a stiff spring's push worked out at the frame's start overshoots, and a bump stop that should engage mid-frame never does.
- **Fix:** run the stiff part (each corner's spring, damper, bump stop) in 1/240 s steps inside the callback and apply the push that gives the same change of speed over the frame (`Chassis.cornerPush`); keep any other controller's gain x dt under 1 (the self-righting).

## Benches in Studio: measure in simulated time, compare side by side (2026-12-11)
- **Symptom:** two runs of the same chassis gave launch speeds of 28, 55 and 74 studs/s.
- **Cause:** Studio unfocused drops to about 17 fps and the simulation slows with it; `task.wait(3)` is wall time, and the frame rate changes how the forces behave.
- **Fix:** time tests by summing the frame callback's dt; run the old and the new version side by side in the same frames (`ServerStorage.DevTools.DriveBench`), and report the update rate.

## A part is at most 2048 studs on a side (2026-12-11)
- A 2600-stud test slab was silently 2048: every car started off its edge and fell to the kill height. Build big floors from tiles.

## Parking a car on its roof froze it there (2026-12-11)
- **Cause:** `Placement.park` set a car upright only when it was in the air; a car on its roof touches the ground, so it was anchored upside down for good.
- **Fix:** also when `UpVector.Y` < `Placement.UPRIGHT` (0.7). [[70 Batches/2026-12-11 Driving Polish Reset Self-Righting Drive Animations|2026-12-11 Driving Polish Reset Self-Righting Drive Animations]]

## A stopped car turned solid around the body under it (2026-12-11)
- **Cause:** the car went back to its solid group by speed alone, with a player inside its box: stuck under it for good.
- **Fix:** `Placement.carGroup` keeps it pass-through while a living, unseated humanoid is inside the Chassis box. [[70 Batches/2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry|2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry]]

## Tool grips are made for one hand at the side (2026-12-11 night)
- A Tool welds its Handle to the right hand: `Handle = RightHand * RightGripAttachment * Grip:Inverse()`. A two-hand carry clip moves that hand in front of the chest, so the old grips left items off-centre and low. Solve the grip from the clip's frozen pose: `Grip = (box target * Handle offset):Inverse() * RightHand.CFrame * RightGripAttachment.CFrame`. [[70 Batches/2026-12-11 Crew Levels Ryder Clips Car Hops Carry Grips Soft Alarm|2026-12-11 Crew Levels Ryder Clips Car Hops Carry Grips Soft Alarm]]

## Pathfinding cannot use a ladder of plain parts (2026-12-16)
- The News Station's roof ladder (rungs every 2 studs, x -678.6, z 1104.5) is plain Parts: `AgentCanClimb` follows TrussParts only, so `ComputeAsync` finds no route up and the crew cannot follow a player who climbs it. A player climbs it fine. The crew's stuck rescue puts members beside their owner. Measured: ground to roof NoPath, roof to ground a path (a drop).
- **Also:** a cover point closer than a body's radius to a box (0.93 studs) makes a guard climb into the box and stick there; keep cover points 3+ studs clear. [[70 Batches/2026-12-16 Robbery Places Playtest and Polish|2026-12-16 Robbery Places Playtest and Polish]]

## A player's ragdoll ignores the server's velocity (2026-12-17)
- A player stagger keeps the player's own network ownership (keepOwner, no rubber-band), so `AssemblyLinearVelocity` written on the server is overwritten by the client: blasts never threw players (0.9 studs). Send the velocity to that client (`RagdollController.push`). [[70 Batches/2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables|2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]]

## Position a welded clone after parenting it (2026-12-17)
- A template's WeldConstraint takes its offset when the clone enters the world: `part.Position = from` before `part.Parent = Workspace` left the molotov's rag 2,084 studs behind. Parent first, then set the CFrame. [[70 Batches/2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables|2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]]

## Wounds under layered clothing (2026-12-17)
- A ray against the body parts alone puts a decal on the skin, hidden under a coat or vest. Ray against the whole model for the visible surface (skipping tools and hats far from the skin) and the body parts for which limb was hit. [[70 Batches/2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables|2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]]

## A cut or an unanchor hands a body back to automatic ownership (2026-12-17 night)
- **Symptom:** every body cut by a blade or a blast was gone in 2 s (fell through the world); an NPC woken from far sleep could jitter near a player.
- **Cause:** breaking a joint splits the body into two assemblies, and unanchoring a root makes a new one: each goes back to automatic network ownership, a near player's client takes it, and on that client a body in the Corpse group does not collide with the floor.
- **Fix:** `SetNetworkOwner(nil)` on each new root right after the cut or the unanchor (pcall, only while in the Workspace), and again once the split settles. [[70 Batches/2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation|2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation]]

## Invisible, non-collidable parts still stop raycasts (2026-12-17 night)
- **Symptom:** a bag dropped over a road landed 13 studs up, on nothing you could see.
- **Cause:** a part with `CanCollide` false and `Transparency` 1 still has `CanQuery` true by default, so `workspace:Raycast` hits it. The city's `SurfaceLightRoad` planes (one 694 x 669 studs) sat 13 studs over the roads.
- **Fix:** ground and drop rays use `RaycastParams.RespectCanCollide = true`; decorative light planes get `CanQuery = false`. Never turn `CanQuery` off on invisible zone parts: spatial queries need it. [[70 Batches/2026-12-17 Robbery AI Crew Bag Limit Crew Feuds|2026-12-17 Robbery AI Crew Bag Limit Crew Feuds]]

## Anchoring a falling body freezes it in the air (2026-12-17 night)
- **Symptom:** a bandit hung anchored 1.4 studs above the ground, in Freefall.
- **Cause:** far sleep anchored a "calm" NPC that was still falling.
- **Fix:** `FarSleep.sleep` refuses an airborne body (Freefall, FallingDown, Ragdoll, Physics, Jumping, or falling faster than 4 studs/s); its owner asks again after it lands. [[70 Batches/2026-12-17 Robbery AI Crew Bag Limit Crew Feuds|2026-12-17 Robbery AI Crew Bag Limit Crew Feuds]]

## A ragdoll that turns every part collidable props itself up on its accessories (2026-12-18)
Switching `CanCollide` on for every descendant of a limp character includes the accessories: a scythe or a gun on the back dug into the floor and held a dead body upright (upper torso up-vector 1.00, hips leaning 30 degrees). Collide only the body parts (the character's direct BasePart children) and make accessories non-colliding.

## A standing ragdoll with no push stays standing; a push alone slides it (2026-12-18)
With knees limited to 5 degrees a limp R15 body balances on its feet: a 7 studs/s shove on the chest died away in 0.13 s, and a rotation about the feet mostly slid the whole body (feet sliding 0.5 to 0.9 studs) when it had to tip sideways over two feet. Lean it past the outer edge of the soles (CFrame steps of a few degrees, `BulkMoveTo`) and let gravity finish. A tip given in the death frame of a player is wiped by the client's last physics update: give it a beat later.

## Limp bodies lean on whoever stands beside them (2026-12-18)
A crew member a step behind propped the player's corpse at 30 to 48 degrees: the `Ragdoll` group collided with `EnemyCharacter` and `Players`. Set those pairs non-collidable once the groups exist.

## Car drivers have CanQuery off; joints under a car die with it (2026-12-18)
An NPC driver's parts have `CanQuery` false (shots hit the car), so any rule that reads CanQuery to mean "already cut" refuses them; use a tag. `CarHealth`'s `breakApart` destroys every joint under the car model, a seated NPC's too: lift riders out first. [[70 Batches/2026-12-18 Bug Round Lift Crew Roles Optimisation|2026-12-18 Bug Round Lift Crew Roles Optimisation]]

## 2026-12-19
- **Same-priority tracks blend by weight:** Movement's legs layer (IdleLegs etc.) plays at Action4 under any held Tool, so a full-body Action4 one-shot came out at half depth; give the one-shot a large weight (50).
- **A Tool's Grip fits one pose:** through a pick-up the hand turns and the item swings through the legs and floor; set the RightGrip's C1 each frame from both hands instead (`CarryGrips`).
- **A scripted `Humanoid:Move` is overridden** by the ControlModule every frame in a test: hold the key (user_keyboard_input) instead.
- **The Corpse group must collide with the world:** off with Default, client-owned cut pieces fell through the floor.
- **`Model:GetBoundingBox()` is the model's own axes:** for a turned model, size.Y is not its height; measure part corners. [[70 Batches/2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors|2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors]]

## 2026-12-22
- **A Seat sits a humanoid that touches it:** a scripted carry onto a seat ended with the Seat's own SeatWeld before the code's `Seat:Sit`, so a check "`seat.Occupant` set -> someone else took it" failed the member's own boarding, and it boarded again while welded (the car flung, the driver thrown out). Accept `Occupant == own humanoid`; break a SeatWeld whose Part1 is the root before a new carry.
- **Anchoring a root welded into a car anchors the car:** a seated root is one assembly with the car. Destroy the SeatWeld and set `Sit = false` first.
- **An anchored root does not replicate from its owning client:** hold a player's body through a scripted beat with `PlatformStand` and a per-frame carry, not `Anchored`.
- **A clip's first play in a server starts late:** about 0.8 s while it loads, and its `Length` reads 0 meanwhile, so `task.delay(track.Length)` and wall-clock holds fire early. Time holds and hand-offs by the track's own `TimePosition` (`Carjack`). [[70 Batches/2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage|2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage]]

## 2026-12-22 (later): IKControl on a body whose joints move
- **Moving any joint or weld offset of a body drops all its IKControls for a frame:** the raw clip pose flashes. Measured 9 of 90 frames when changed in render, 6 of 62 in PreAnimation, 6 of 87 in PreSimulation, 0 of 90 when nothing moves. Characters here use AnimationConstraint joints. Keep the body still and move only the IK target.
- **A bent arm has two solutions:** a target close to the shoulder makes the elbow jump between them. Keep the target near full reach and fade with `Weight`.
- **A two-handed weapon clip under a one-arm IK** makes both hands flicker: play no weapon clip at the wheel.
- **`Humanoid.Died` fires three times per player death here** (0.01, 0.03 and 0.04 s, with any cause): use `:Once`. [[70 Batches/2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings|2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings]]

- **A loose car is flung when people stand up inside it:** anchor it first (`Placement.park`), let them out, then free it.
- **The plots beside the roads can have no floor.** The pavement starts 19 studs from a road's centre line; past it, raycast before driving or placing anything. Two police cars fell out of the world near (-184, 2319). [[70 Batches/2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up|2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up]]

## 2026-12-24: one skinned clothes mesh over a rig
- **A severed limb leaves its sleeve behind.** A crew member's `Clothes3D` is one skinned mesh whose bones follow the body parts through their joints. With a joint on (AnimationConstraint) or limp (BallSocketConstraint, our ragdoll) the cloth follows. With **no** joint left the arm flies off bare, the sleeve stays on the body and a coat's hem stretches to a lost leg. The neck alone looks right. So `Injuries.sever` refuses every joint but `Neck` on a model with `Clothes3D`.
- **`RiderFit.headwear` hid it.** It hides any accessory that hangs below the seat; the clothes do, so a dressed member sat bare in a car. It skips `Clothes3D`.
- **The cloth must bend exactly where the body bends.** A soft blend looks nicer standing still, but the hard R15 blocks come through in every step and twist: thighs through a coat, the waist's corners through a jacket, shoes through the cuffs. Now in `Art/Crew/kit/kit.py`: a sharp bend at the waist (`WAIST`), the skirt goes wholly with the thigh from 0.2 studs under the hip, each half with its own leg and a folded strip of cloth between, a shoe's top edge stays with the shin, and garment corners are squarer than the body's corners need (`round`). Stills hide all of this: check a run and a leaning idle from 9 studs.
- **OriginalSize and OriginalPosition too.** An accessory resized in code goes back to its old size when the body scales, unless both values are changed with it (`CrewService.refit`).
