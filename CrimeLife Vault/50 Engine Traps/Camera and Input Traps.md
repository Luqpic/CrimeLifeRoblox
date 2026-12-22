---
type: trap
tags: [trap, camera, input, prompts, mouse]
updated: 2026-12-22
sources: ["[[2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]", "CLAUDE.md (Known traps)", "70 Batches/FPS System/Enemy-Spread-Spawn-Rate-And-Slot-Click-Equip.md", "70 Batches/FPS System/Enemies-Climbing-Each-Other-And-Nameplate-Gap.md", "70 Batches/FPS System/FPS-Hotbar-Icon-Clash-And-Drag-Drop-Feel.md", "70 Batches/FPS System/FPS-Landing-Jolt-Root-Cause.md", "70 Batches/FPS System/FPS-Dialogue-Responses-Clickable-Fix.md", "OBT Vault/50 Engine Traps/Camera and Input Traps.md (generic traps)", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-3-report.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/progress.md", "70 Batches/2026-11-20 Admin Animations Third Person.md"]
---

# Camera and Input Traps

Engine behaviour of cameras, the mouse, keys, touch and ProximityPrompts. Harness quirks are in [[Studio MCP Gotchas]]. Systems: [[Camera Authority]], [[Inventory and Hotbar]], [[Movement and Stamina]].

## Mouse

### Equipping locks the cursor at screen centre (Known trap)
- **Symptom:** clicking a hotbar slot often refused to equip, and played no equip sound ("the equip never ran at all").
- **Cause:** equipping sets `MouseBehavior` to `LockCenter`. The click-versus-drag test measured the cursor against the frame's `AbsolutePosition` corner within 60 px: a click in the middle of a 56 px slot is already ~39 px from that corner, and with a weapon out the cursor sat ~237 px away.
- **Fix:** capture the cursor position on press and measure how far the mouse actually moved. Any click-versus-drag test must measure cursor movement, never a distance to a frame.
- **Bit us:** [[Enemy-Spread-Spawn-Rate-And-Slot-Click-Equip]]; a slot click could not be exercised by the harness either ([[Enemies-Climbing-Each-Other-And-Nameplate-Gap]]).

### A single stray mouse-move starts a "drag"
- **Symptom:** an ordinary click to equip triggered the failed-drop snap-back.
- **Cause:** the drag flag is set by one mouse-move event even when the cursor has not moved.
- **Fix:** reuse the inventory's movement-distance threshold to tell a click from a drag. [[FPS-Hotbar-Icon-Clash-And-Drag-Drop-Feel]].

### Focus loss drops the mouse lock (OBT)
- After alt-tab, a TextBox or the Esc menu the cursor is free while a gun is out, and a same-value write does not restore it. Re-arm (Default for one frame, then LockCenter) on `WindowFocused`, `TextBoxFocusReleased` and menu close.

## Camera

### A divide-by-zero guard became a 2500x amplifier
- **Symptom:** a violent camera jolt on landing.
- **Cause:** `StarterGui.Bobbing Camera` divides velocity by `math.max(WalkSpeed, 0.01)`. A landing change set WalkSpeed to exactly 0 at touchdown while the character still moved ~25 studs/s: leanTarget measured -18.542 where about 0.02 is normal.
- **Fix:** divide by `math.max(humanoid.WalkSpeed, MovementConstants.WALK_SPEED_BASELINE)`, a reference pace that cannot collapse. A frame-time clamp tried first in the same session was correct on its own but **not** the cause. **Bit us:** [[FPS-Landing-Jolt-Root-Cause]] (after [[FPS-Landing-Camera-Jolt]]).

### A camera claim must be released with the thing that took it
- The dialogue reply panel and the conversation's camera are released at the same moment; a panel rebuilt on respawn while the engine kept the old one left the player "stuck zoomed in after dying". Route camera claims through `Modules.CameraAuthority`. [[FPS-Dialogue-Responses-Clickable-Fix]].

### In third person the gun muzzle is too far from the root part to be a shot origin
- **Symptom:** in third person, standing still, shots with long guns were refused (AK47 ammo 30 to 30; Itacha Mag-10 4 to 4, while a control origin 2 studs ahead was accepted).
- **Cause:** `BlasterController` sent the Tool's muzzle as the shot origin, and `validateShot` refuses an origin more than 5 + 0.4 x speed studs from the root part. In Studio's hold pose the muzzle sits 5.16 to 7.06 studs from the root part on 11 long guns (AK47 5.47, AMB-17 5.16, Benelli M4 5.22, HCAR 5.24, M16A1 6.11, MP-153 5.85, Mossberg 590 5.55, RPG 7.06, Remington 870 5.18, SPAS-13 5.58, Spas 12 5.58); every pistol is 2.5 to 3.4. Moving 5 more muzzles to their barrel ends would have refused those guns too.
- **Fix:** a head origin: third-person shots start at the head and aim at the crosshair hit point (`Blaster.Utility.thirdPersonAim`); the server check was not loosened. Measured: AK47, Spas 12, Itacha Mag-10, Glock 18 and RPG accepted and hit a target 50 studs ahead from an origin 1.40 to 1.42 studs from the root part. The hold pose is Studio's default tool hold ([[Sound and Asset Traps]]), so a published place may differ. [[2026-11-18 Open Items Pass]], [[Camera Authority]].

### Every Tool's BlasterController hears global key input
- **Symptom:** pressing Z (the shoulder swap) with one gun did nothing: two guns in the backpack each ran the swap, so the offset flipped twice and ended where it began.
- **Cause:** each Tool has its own `BlasterController` and each binds the same keys, so every controller handles a key press, equipped or not.
- **Fix:** a per-key action checks `self.equipped` (the equipped controller only). Same rule for V (guarded by `ViewModelController.enabled`), Z and R3. [[Weapons and Blaster]]
- **Bit us:** [[2026-11-20 Admin Animations Third Person]]

### A character PivotTo does not turn the camera (OBT)
- Move the camera yourself, or pass a camera to the capture.

### Widening the zoom limits leaves the camera where it is (OBT)
- Restoring `CameraMinZoomDistance` / `Max` after a first-person pin keeps the current zoom; push it out by raising the min for a moment.

### A server body swap leaves CameraSubject on the old body (OBT)
- Setting `player.Character` on the server does not move `CurrentCamera.CameraSubject`; move it on `CharacterAdded`.

## ProximityPrompts

### The prompt service takes the key first (OBT)
- `PromptTriggered` fires first, then `InputBegan` arrives with `processed = true`. A "pressed but nothing triggered" watcher must count triggers too.

### An off-screen prompt never shows (OBT)
- Pressing its key does nothing. In tests hold the camera on it in the same call.

### A prompt's `HoldDuration` is enforced on the client, so the server must pace attempts
- **Symptom (by reading and a spec, not exploited live):** the NewsStation safe's 8 s hold did nothing against a client that fires the remote itself: each `SubmitSafeCode` was judged on its own, so codes could be tried about twice a second.
- **Cause:** the hold timer runs in the player's `ProximityPromptService`; the server only sees `Triggered` (or the remote), never how long the key was held.
- **Fix:** keep a per-player last-attempt time on the server and refuse an attempt closer than the prompt's own `HoldDuration` (`Safe` `enforceHold`, shared across a player's safes). Also: an automated hold works only while the prompt's part is on screen, so aim the camera first (the entry above). [[2026-11-16 Robbery Systems Into City]]

### Two prompts on one key: only one shows (OBT)
- With `Exclusivity = OnePerButton`, the nearer prompt wins. Give a prop's prompt its own key.

### PromptShown misses a prompt already showing (OBT)
- Judge a prompt by its result, not by a late listener.

### MaxActivationDistance should match what the player can see
- The stat billboard is visible to 20 studs; its prompt's `MaxActivationDistance` was raised from 10 to 20 to match. [[FPS-Damage-Direction-Indicator-And-Prompt-Range]].

## Touch

### Touch controls hidden until the first touch (OBT)
- After an emulator switch the last input is keyboard, so the PlayerModule hides the thumbstick until a real touch. Not a bug ([[Phone Testing]]).

### The input type is wrong at load (OBT)
- The emulator reports mouse and keyboard for a moment after Play starts. Read the input type at layout time and on change.

Related: [[Engine Traps MOC]] · [[Physics and Character Traps]]

## The number keys are the hotbar's (2026-12-01)
An UserInputService listener for 1 to 9 sees them as processed (the hotbar sinks them) and the hotbar equips a weapon instead. Bind them with ContextActionService:BindActionAtPriority above the hotbar and return Sink while a menu needs them, and unbind after. [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]

## A drag changes the angle between frames (2026-12-01)
Input events (InputChanged) move a DragSpin's yaw between RenderSteps. Reading `yaw` before and after `step()` catches only the release spin, so the garage car turned only after letting go. Take the change since the last frame. [[2026-12-01 Inner Frames Cash Icons Rarity Radar NPC Bars Gun Swap]]

## In front of an NPC is half the map (2026-12-01)
A look-direction check alone let a late server reply open a talk from the spawn, 2,000 studs away. Check distance and that the humanoid is alive too. [[2026-12-01 Inner Frames Cash Icons Rarity Radar NPC Bars Gun Swap]]

## The death screen puts back what was on at the death (2026-12-01)
`DeathScreen` hides every GUI and later restores each one's Enabled as it was when you died, so anything switched off during the death sequence comes back on. Wait for PlayerGui attribute `DeathScreenUp` to clear before closing something because of a death. [[2026-12-01 Inner Frames Cash Icons Rarity Radar NPC Bars Gun Swap]]

## A server equip starts the weapon's own camera (2026-12-02)
`Humanoid:EquipTool` on a Blaster weapon starts its client side: the shoulder camera, the crosshair, `MouseBehavior` lock and, for a player who picked first person, `LockFirstPerson` and the viewmodel arms, which would sit in front of a scripted cinematic camera. For a cutscene with a weapon in the hand, weld a copy of the tool's parts (C0 = RightGripAttachment.CFrame, C1 = tool.Grip: the engine's own grip) and unequip the real one. [[2026-12-02 Crates Thug Facing Guard Baton Finishers]]

## Invisible road slabs catch cursor rays (2026-12-03)
The roads carry invisible, non-colliding light slabs (`SurfaceLightRoad`) about 12 studs up. Tree canopies and zones are also non-colliding. A cursor raycast stopped on them, and the ground test under that point found nothing, so a car could not be placed on grass beside a road. Cast placement and ground rays with `RespectCanCollide = true` (or filter by CanQuery). [[2026-12-03 Civilians Round 2 Weapons Cars]]

## Activated fires on the release (2026-12-03)
`GuiButton.Activated` fires when the click or tap is released, so a timing game read the press late (the developer saw a red miss after clicking on the line). For a timed press, count `InputBegan` (MouseButton1 or Touch) on the button. [[70 Batches/2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle|2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle]]

## First person hides the body under a Scriptable camera (2026-12-03)
In first person the PlayerModule sets every body part's `LocalTransparencyModifier` to 1; switching to a Scriptable talk camera does not reset it, so the player's body stayed invisible in the talk shot. Set the modifier to 0 for the camera's run (and leave it to the PlayerModule after). [[70 Batches/2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan|2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan]]

## One prompt per key is shown (2026-12-05)
With the default `Exclusivity` (OnePerButton) the engine shows one ProximityPrompt per key, and a scripted `InputHoldBegin` on a prompt it is not showing does nothing: inside a lift cab the call button's E outside (no line of sight needed) won over the panel's E. Hide prompts that should not compete (`RequiresLineOfSight` behind shut doors) and do not hang a needed action on one prompt alone (the lift also leaves on its own). [[70 Batches/2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts|2026-12-05 Police Stacking Stomp Cam Rob Clips Muggings Fleeing Drivers Lifts]]

## A camera sweep stops on every body near you (2026-12-05 evening)
A Spherecast for camera collision with only the players' characters excluded also hits NPCs, cars and props: an officer 2 studs from a busted player held the death camera inside the player's head. Treat only anchored world as a wall (`AssemblyRootPart.Anchored`) and add anything else to the filter and cast again. [[70 Batches/2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians|2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians]]
- **A scripted camera that lerps from `camera.CFrame` inherits any shake**: `UI.CameraShake` adds its offset at `Camera + 2`, so a menu camera stepping from the current CFrame drifts with it. Keep the camera's own CFrame and assign it each frame. [[70 Batches/2026-12-06 Crew Preview Line-Up|2026-12-06 Crew Preview Line-Up]]
- **A mouse button's `InputObject.Position` can stay where it went down**: a synthetic drag ended with the press position, so a swipe read as a tap. Track the pointer with `InputChanged` (MouseMovement or Touch) during the press. [[70 Batches/2026-12-06 Crew Preview Line-Up|2026-12-06 Crew Preview Line-Up]]

## Studio may not render an MCP Play session (2026-12-08)
Some Play sessions run with the client camera stuck near (0, 8, 5) and `screen_capture` hanging or "Target is not reachable"; a session can also lose its player (the server sees none). Set the camera Scriptable near the subject from the Client datamodel, verify by data, and restart Play for a dead session. [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]

## First person leaves your body invisible in a Scriptable shot (2026-12-09)
In first person, Roblox's camera fades the character through `LocalTransparencyModifier`. It stops updating that once `Camera.CameraType` is Scriptable, so the fade stays at 1 and the player films an invisible self. This hit finishers, dialogue and every other cutscene shot. `CameraAuthority` puts the fade back to 0 on the character's own parts, accessories and face for as long as the camera is Scriptable. A new Scriptable shot needs nothing more. [[70 Batches/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage|2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage]]

## A camera offset must be taken off before the default camera runs (2026-12-17)
- **Symptom:** a recoil or shake written into `Camera.CFrame` stays on the aim (the old recoiler climbed for good).
- **Cause:** Roblox's camera (Camera priority 200) builds each frame from the current `camera.CFrame`, so whatever was added last frame is carried on.
- **Fix:** add the visual offset after the camera (Camera+2) and take it off before it (Camera-2), only if the camera is still where it was left (a scripted shot may have set it). Only the part meant to stay (the recoil climb) is written without an undo. Anything that reads the view after the offset, such as the viewmodel, binds later (Camera+3).

## Health replicates before the attributes set with it (2026-12-17)
- **Symptom:** the hurt effect found no hit direction although the server set `HitFrom` / `HitAt` on the Humanoid just before the damage.
- **Measured:** the client's `HealthChanged` fired 2 ms before the attribute change, in the same frame.
- **Fix:** a health drop with no new note waits for the note (`HitAt` changed), with a short fallback (0.15 s) for damage that never gets one; a used note is never reused. [[70 Batches/2026-12-17 Combat Camera Feedback Overhaul|2026-12-17 Combat Camera Feedback Overhaul]]

## Roblox's jump button comes back (2026-12-22)
- `TouchGui.TouchControlFrame.JumpButton` is shown again whenever the Jumping state is allowed again (`SetStateEnabled`), so hiding it once is not enough. `VehicleClient.layoutTouch` hides it again on each change while you sit in a car. A tap meant for fire threw the player out. [[70 Batches/2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings|2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings]]
