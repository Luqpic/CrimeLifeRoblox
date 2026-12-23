---
type: tool
tags: [tools, mcp, testing, gotchas]
updated: 2026-12-24
sources: ["docs/superpowers/plans/2026-09-23-persistence-phase-3.md (The medium)", "70 Batches/FPS System/FPS-Skins-Card-Detached-And-Palette-Expansion.md", "70 Batches/FPS System/Notification-Card-Fix-And-Weapon-HUD-Move.md", "70 Batches/FPS System/FPS-Hotbar-Icon-Clash-And-Drag-Drop-Feel.md", "70 Batches/FPS System/FPS-Quest-Givers-Law-Enforcement-Outfits.md", "70 Batches/FPS System/FPS-Skins-Card-Sticky-Fix-Responsive-Scale-Budget.md", ".superpowers/sdd/uploaded-asset-ids.md", "OBT Vault/40 Tools/Studio MCP Gotchas.md (generic parts)"]
---

# Studio MCP Gotchas

Quirks of the `Roblox_Studio` MCP harness itself: `execute_luau`, `user_mouse_input`, `user_keyboard_input`, `screen_capture`, `upload_image`. Engine behaviour that would also hit real players is in [[Engine Traps MOC]]; capture quirks are in [[Screen Captures]]. Items marked "(OBT)" were found on the developer's other project with the same MCP server and have not been re-tested on CrimeLife.

## execute_luau

- **It runs in its own Luau VM with its own `require` cache, on the client as well as in Edit.** A manual `require` of the already-loaded `SkinsCardController` from `execute_luau` built a second, independent `SkinsCardGui` in the same PlayerGui ([[FPS-Skins-Card-Detached-And-Palette-Expansion]]). Do not monkey-patch a module and expect running scripts to see it; do not call a module directly to "test" it. Drive verification through real engine events, or add a temporary diagnostic inside the real script, then remove it and re-diff against the mirror.
- **Instances are shared.** Property reads on real instances are reliable from any call; module state is not.
- **An Edit `require` serves a stale module after an in-session edit** and does not invalidate on its own. Suites run that way gave false failures (127 / 132) and passed in a fresh Play ([[Unit Test Runner]], [[FPS-Viewmodel-Hands-Off-Weapon]]). Require a `:Clone()` or read `Source` in Edit.
- **Separate calls miss short-lived things.** One call to fire a gain and a later call to poll the card missed its ~4.4 s lifecycle entirely. Fire and poll inside a **single** call ([[Notification-Card-Fix-And-Weapon-HUD-Move]]).
- **Calls run one at a time.** A `user_mouse_input` call cannot be merged into an `execute_luau` call; a check that needs a click in between must widen its own windows (that pass widened `HOLD_TIME` to 25 s temporarily).
- **`datamodel_type` is `"Edit"`, `"Server"` or `"Client"`**, capitalised.
- **Source edits:** after any edit, read `Source` back, check its length moved as expected, find the new text with `string.find(src, needle, 1, true)` and confirm the old text is gone. `string.gsub` with `(`, `)`, `.` or `-` in the pattern silently replaces nothing ([[Luau and Scripting Traps]]).
- **Checksums:** compare Studio and the mirror with Adler-32. An FNV-1a attempt in Luau gave different hashes for identical text (`bit32` products past 2^53 lose precision) ([[FPS-Skins-Card-Sticky-Fix-Responsive-Scale-Budget]]).
- One reply is capped near 100k characters; a script's `Source` cannot reach 200,000 characters through the call (OBT).

## user_mouse_input and keyboard

- **Nothing can be clicked while the viewport is collapsed.** With `ViewportSize` 1, 1 and 0 RenderStepped per second, simulated clicks do not land, `screen_capture` hangs or returns magenta, and tweens freeze ([[FPS-Skins-Card-Detached-And-Palette-Expansion]], [[FPS-Spraypaint-Phase-2]]). Read `workspace.CurrentCamera.ViewportSize` first; recorded working sizes include 1120 x 719, 812 x 719, 900 x 719 and 1208 x 719.
- **An equipped weapon locks the cursor at screen centre** (`MouseBehavior` `LockCenter`). A click test measures cursor movement, never a distance to a frame ([[Camera and Input Traps]]).
- **Drags are unreliable.** "Simulated mouse input drives drags unreliably": a long drag released over empty space could not be re-confirmed on demand ([[FPS-Hotbar-Icon-Clash-And-Drag-Drop-Feel]]).
- **Quest prompts could not be triggered by automated input** on 2026-09-24, with or without an outfit; talking to a quest giver needs a person pressing E ([[FPS-Quest-Givers-Law-Enforcement-Outfits]]).
- Coordinates are viewport coordinates, already below the top-bar inset: use `AbsolutePosition` directly (OBT).
- A failed call can leave the virtual button down ("duplicate button state"); send a `mouseButtonUp` first. A click off-screen hangs the harness (OBT).
- `user_keyboard_input` takes `key_code`; it cannot press Esc to close Roblox's menu, and every key fails while `GuiService.MenuIsOpen` (OBT).
- A TextBox is typed from a Client call: `box:CaptureFocus()`, set `Text`, `box:ReleaseFocus(true)` (OBT).
- A fake purchase prompt leaves an invisible dialog that eats later clicks: record prompts through a seam in tests (OBT).

- **A server ProximityPrompt that checks the player (the Bank's vault door) did not fire** from a Client `prompt:InputHoldBegin()` or from a real E hold through `user_keyboard_input`, with a player teleported to it. Likely the player was not a participant (the vault teleporter makes them one). Test such prompts with a player who came the real way. [[2026-11-20 Walking Bank Guards and Edit Rigs]]

- **Hit tests through real input work** with the display awake: `user_keyboard_input` keyDown W, then `user_mouse_input` clicks (the first action needs a position: reuse the last one so the camera does not turn), then keyUp. Mouse moves pitched the shoulder camera once and then stopped doing so: place the target on the crosshair line instead (read `ViewportPointToRay` on the client). A client `Humanoid:Move` loop moves the player without input tools. [[2026-11-20 Hit Registration]]

## Subagents (2026-11-20)

- **A subagent's Write into the gitignored `.superpowers/` folder can be refused by the harness** (it happened to the heist-police and combat-balance implementers). Tell a subagent to return its report as text; the controller saves it. [[2026-11-20 Heist Police and Bank Guards]] [[2026-11-20 Readable Gunfights and Level Toughness]]
- **Specs that read or write `Source` fail from a temp server Script** (no `PluginOrOpenCloud` capability): run the heist suite from the Server command bar ([[Luau and Scripting Traps]]).

## Other tools

- **`upload_image` takes http / https URLs only, never a local path.** Serve the PNGs from a temporary localhost HTTP server and stop it straight after ([[Icon Pipeline]]; asset ids in `CrimeLifeRoblox/.superpowers/sdd/uploaded-asset-ids.md`).
- **`start_stop_play`** runs solo Play only; a multiplayer test needs the developer ([[Two-Player Test]]).
- The MCP cannot press Studio's own toolbar (device emulator, Test > Clients and Servers) ([[Phone Testing]]).
- `script_grep`, `script_search`, `script_read`, `search_game_tree`, `inspect_instance` read the live place: the cheapest way to "read before you edit" ([[Code Graph]]).

## Moving instances between two Studio windows (2026-11-15)

- **`SerializationService` + `EncodingService` Base64 + `HttpService:RequestAsync` to a localhost store.** The source window serializes (`SerializationService:SerializeInstancesAsync`), encodes (`EncodingService` Base64) and posts to a localhost-only store on this Mac (`CrimeLifeRoblox/CityMerge/transfer/server.py`); the other window fetches, decodes and deserializes (`export.luau`, `import.luau` in the same folder). Nothing passes through the agent's context and no source is retyped, so the copy is exact. Proven: `ReplicatedStorage.Blaster` serialized to 873,531 bytes and posted as a 1,164,708-character Base64 body, and arrived as 1,554 descendants and 21 scripts; 88 roots (3,559,520 Base64 bytes) moved this way. Keep one root over 100,000 bytes per `execute_luau` call and yield between roots. A service itself (`StarterGui`) cannot be serialized; its children can.
- **The Studio MCP refuses HTTP to 127.0.0.1, so mirror exports go disk-first or as patch pairs (2026-11-20).** The city is now a cloud place, and its window answers "domain 127.0.0.1:8765 is not in the Assistant HTTP allowlist", so the transfer server below is unreachable from it. The route that worked: write each source on disk, push it into the place, and compare length and Adler-32 on both sides (every push 9 / 9, 16 / 16, 20 / 20, 5 / 5, 4 / 4 and 6 / 6 equal); a large script can go as old-text and new-text patch pairs applied the same way on both sides. Remember the Write tool strips trailing whitespace ([[Luau and Scripting Traps]]). [[2026-11-20 Admin Animations Third Person]]
- **A cloud place's window can refuse `127.0.0.1`.** Test30.4's window answered that localhost is not in the Assistant HTTP allowlist, while the local-file windows (the FPS and city places) accepted it. It was not worked around: the developer pasted the instance by hand ([[2026-11-15 FPS Systems Into City]]).
- **`screen_capture` timed out repeatedly late in the 2026-11-15 session** (several tries, with and without markers, for the implementer and for the controller). Why is not recorded. Property read-back stood in for the look ([[Screen Captures]]).

## Studio updates itself mid-batch (2026-11-18)

- Studio can auto-update and restart while a task runs. On 2026-11-18 it restarted at 19:52:50 and the updater wrote the place file one second before (19:52:49), mid-task, so the file on disk held a half-applied change and the Studio id changed (82377353-... to de451648-...).
- After any restart: re-resolve the instance by name, then compare every `CityScripts/` file with Studio by Adler-32 (152 / 152 matched that day) and spot-check the instance edits before going on. Tell the developer to save again: the updater's write is not a checkpoint you chose. [[2026-11-18 Open Items Pass]]
- `RunAll` (heist suite) returns its result: read the return value. The console and `LogService` are flooded with asset-permission lines, so a printed `TOTAL:` line can be lost.

## Moving the tester

- The client owns its character: a server `PivotTo` of a player is overwritten; move it from the Client (OBT; [[Physics and Character Traps]]).
- Enemies walk: a target placed and shot a beat later has moved. Place with position only, not the shooter's full `CFrame` (which put a target at Y = -0.65 under the floor) ([[FPS-Shotgun-Kill-Knockback]]).

Related: [[Tools MOC]] · [[Screen Captures]] · [[Studio Host and Instance Id]]

- **`screen_capture` needs one camera at a time and a fresh frame** (2026-11-28). Parallel captures hang (the second and third waited past 120 s) or return another call's camera. The first capture after a big camera move can return the previous frame (a "black backdrop" shot came back grey): set `workspace.CurrentCamera.CFrame` in `execute_luau`, `task.wait(1.5)`, then capture with the same position. Mid-session every capture hung, in Edit and Play, while the developer was away (likely the display slept): plan read-back checks that do not need the viewport. [[2026-11-28 New Guns and Casino Heist]]
- **Script Sources from a saved place without the chat** (2026-11-29): `python3 -I tools/rbxl_sources.py "Roblox Games/Crimelife city.rbxl" "ServerScriptService.CasinoServer=out.luau"` (repo `CrimeLifeRoblox/tools/`; `--list <text>` lists paths). Save the place first; it decodes LZ4 in Python and zstd through the `zstd` CLI (about 20 s for the 8 MB city file). Use it to refresh `CityScripts/` mirrors instead of pulling Sources through `execute_luau`.
- **`user_mouse_input` takes an `instance_path` for GUI buttons** (2026-11-30): `LocalPlayer.PlayerGui.CrateGui.Panel.Select.Standard.One` (and names with spaces, `LocalPlayer.PlayerGui.Custom Inventory.weaponaryButton`), then `mouseButtonClick`: a real `Activated` with the button effects and sounds, no coordinate maths through `UIScale`. [[2026-11-30 Casino Redo Gacha UI Weapons Redo Guards]]
- **The game's camera script wins over a scripted camera in Play** (2026-11-29): setting `CameraType` Scriptable and a CFrame from the Client VM is overridden the next frame, so `screen_capture` in Play shows the game's own view. Judge a held weapon by numbers in its Body space, or shoot it in Edit.
- **Transparent product shots by difference matte** (2026-11-28): shoot the object twice in Edit against an unlit white and an unlit black `SurfaceGui` (`LightInfluence` 0) backdrop at the same framing (two copies of the rig 400 studs apart; a directional sun lights both alike), post effects and Atmosphere off, HUD hidden (`StarterGui.ShowDevelopmentGui`), FOV 12; alpha = 1 - (W - B) / (backdropW - backdropB). The "white" backdrop renders about 205 to 223 grey; read it from the corners. Restore every Lighting change after.

## Prompts and the shell (2026-11-30)
- `user_keyboard_input` holding E did not trigger a ProximityPrompt; from a Client `execute_luau`, `prompt:InputHoldBegin()`, wait the hold, `prompt:InputHoldEnd()` does, through the real server events.
- Two `execute_luau` calls run one after the other: a server listener that waits inside one call has finished before the client call that should trip it. Put the listener in a temporary Script that writes an attribute.
- In zsh never name a loop variable `path`: it is tied to `PATH` and the next command is "not found". [[2026-11-30 Phase 1 First Minute]]

## Testing as the game, not as the plugin (2026-11-30)
- A police officer spawned from `execute_luau` (`PoliceDispatcher.spawnLoose` required in the plugin context) is run by the plugin's own copy of `EnemyAI`: the game's `Finishers` cannot find its AI and refuses takedowns. Spawn through the game (the admin remote `spawnPolice`) and call game modules from a temporary Script.
- A temporary Script cannot read or write `Source` (capability PluginOrOpenCloud): two heist specs fail that way. Run the heist suite from `execute_luau` (783 / 0) and the city suite from a temporary Script.
- Several police share the name `Enemy` in `workspace.Police`; `FindFirstChild("Enemy")` returns a far, streamed-out one. Pick by distance.
- After a long pause the machine may have lost the network: `HttpError: DnsResolve` in the output, and `ContentProvider:PreloadAsync` fails for images that loaded earlier. Not a code fault; restart Play once the network is back.

## One screen capture at a time (2026-11-30)
Several `screen_capture` calls sent together: one returns, the rest stall past 120 s and move to the background. Send captures one after another. For contact sheets set `workspace.CurrentCamera.FieldOfView` low (30) for a near-flat view and `StarterGui.ShowDevelopmentGui = false` to hide the GUIs, then restore both. [[2026-11-30 GUI Kit Revamp Part 2 Map Corners Weapon Sideshots]]

## Mirror a script through the Studio log (2026-12-01)
`execute_luau` output is cut on long sources, so mirror a changed script by printing its `Source` as hex in chunks of at most 800 characters (`print("TAG|name|n|" .. hex)`), then read `~/Library/Logs/Roblox/*.log` and decode. A log line is cut at 1022 characters: 900-character chunks lost one digit once the chunk number had two digits. Check length and the `h = (h*31 + byte) % 2147483647` checksum against Studio before writing. [[2026-12-01 Weapon Icons and Gacha Card Ring]]

## Push big scripts over local HTTP (2026-12-01)
Write the script in the mirror (`CityScripts/<Path>.luau`), serve the folder (`python3 -m http.server 8774 --bind 127.0.0.1`), then in an Edit `execute_luau` turn `HttpService.HttpEnabled` on, `GetAsync` the file, set `Source`, turn it back off, and compare length and checksum. Pulling sources out works the same way in reverse (`PostAsync` the hex to a small local receiver), faster than the log dump. [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]]

## The viewport collapses while the display sleeps (2026-12-01)
With the developer away the Mac's display slept: `CurrentCamera.ViewportSize` read 1, 1, RenderStepped stopped, and `screen_capture` and `user_mouse_input` hung past 120 s (stop them with TaskStop). `caffeinate -u -t 3` woke it and `caffeinate -d -u -t 7200` in the background kept it awake. Check `ViewportSize` before blaming code. [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]]

## Close panels with their close button in a test (2026-12-02)
Setting a panel's `Visible = false` from the command bar hides it but leaves the menu lock on (the world blurred, the HUD hidden, controls off), and every ProximityPrompt stays hidden with it: a quest giver's prompt never showed and E did nothing. Close panels through their close button (`user_mouse_input` on `...Panel.Select.Close`). With `Exclusivity = OnePerButton` a nearer E prompt (a robbery's) also hides another. [[2026-12-02 Police Squad AI Golden Hour Robbery Triggers]]

## Real cars for crash tests (2026-12-02)
The crash checks need a car tagged `PlayerCar` with attribute `Owner` = the tester's UserId and the tester in its `DriveSeat` (`CarCrash.drivenBy`); a clone without the tag is ignored by the server. A test profile without cash cannot buy one through the garage. Push the car by setting the `Chassis` velocity from the client (the driver owns it). [[2026-12-02 Police Squad AI Golden Hour Robbery Triggers]]

## A camera change during an execute_luau is undone (2026-12-02)
When the client's `CameraType` changes while an `execute_luau` call is still running (a remote fired from inside it starts a scripted camera), Studio's assistant puts it back to `Custom` when the call ends. Fire the remote from a `task.delay` and return at once; sample with a spawned loop into `_G` and read it in a later call. Capture timing is loose (a capture lands 0.5 to 1.5 s after the call): freeze the tracks client-side (`AdjustSpeed(0)` on the local copies) to capture a given frame. [[2026-12-02 Crates Thug Facing Guard Baton Finishers]]

## A sleeping display stalls screen_capture (2026-12-03)
Once the Mac's display slept (04:03 at night), every `screen_capture` hung past 120 s. `caffeinate -u` woke the display, but captures still hung, likely behind the lock screen, which Claude can't undo. When the developer is away, start `caffeinate -d` early in the batch, or switch to numeric checks (positions, playing tracks, property read-back) and list the missing screenshots under Not verified. [[2026-12-03 Civilians Round 2 Weapons Cars]]

## Run the heist suite in Play, not Edit (2026-12-03)
From Edit, WorldSpec fails "cashiers: expected 3, got 0": `SlowFoodsServer` tags the Cashier rigs at runtime. Run `Heist.Tests.RunAll` from `execute_luau` in the Server context during Play (784 / 0). [[2026-12-03 Civilians Round 2 Weapons Cars]]

## Keys arrive late; the CAS can't be pressed from code (2026-12-03)
- `user_keyboard_input` keys reached the game 15 to 23 s after the call, then about 0.2 to 0.27 s apart. To time a real key test (the cuff puzzle), plant a LocalScript (in a `ResetOnSpawn = false` ScreenGui) that fires a test RemoteEvent on the first key, and let the server start the timed part from that remote.
- `ContextActionService:CallFunction` needs the RobloxScript capability: it fails from game scripts and from `execute_luau` after a yield, so a bot cannot press CAS-bound keys. Use real keys.
- The heist suite: `TestRunner.freshRequire(ServerScriptService.Heist.Tests.RunAll)()` from `ReplicatedStorage.HeistShared.TestRunner` (the module returns a function to call), in Server during Play, gives 784 / 0. [[70 Batches/2026-12-03 Busted Cuffs Civilian Talks Melee Sounds|2026-12-03 Busted Cuffs Civilian Talks Melee Sounds]]

## Catalog heads, parallel captures, screen sides (2026-12-08 night)
- **Marketplace heads are bundles.** `CatalogSearchParams.AssetTypes = { DynamicHead }` returns nothing; use `BundleTypes = { Enum.BundleType.DynamicHead }` (`Animations` for packs). The head asset is the bundle item whose `GetProductInfoAsync(id, Enum.InfoType.Asset).AssetTypeId` is 79. Thumbnails: `thumbnails.roblox.com/v1/bundles/thumbnails` (50 ids a call).
- **Several `screen_capture` calls at once hang** (over 120 s, sent to the background), and a stopped one can leave the camera where it put it. Take captures one at a time.
- **Looking along +Z, screen right is -X.** A line-up placed by X reads right to left; this once made the wrong pack look broken. Read part positions before judging a frame.
- **`WaitForChild` on a client model that has not streamed in hangs `execute_luau`.** Pick a model the client already has (check its distance first), or pass a timeout. [[70 Batches/2026-12-08 Night Marketplace Heads Civilians Workers Crew Sweet Moves|2026-12-08 Night Marketplace Heads Civilians Workers Crew Sweet Moves]]

## screen_capture can hang for the whole session (2026-12-09)
`screen_capture` timed out after 120 s in Play, with or without a camera position. After that it hung in Edit too, and a Client `execute_luau` that preloaded images hung as well. The Server and Edit calls kept working. Stop the capture task, stop Play, and verify by read-back instead (accessory names, `CreateEditableImageAsync` on a texture, attribute and position reads). Note in the batch that nothing was seen on screen. [[70 Batches/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage|2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage]]

## A suite case that needs the game's own modules fails from the MCP thread (2026-12-09)
Three `ProfileAdoption_Test` cases (a Police kill, and the two `CashService.hydrate` cases) read hydrators that the game's Scripts register. Run from `execute_luau` they get the MCP thread's module copies and fail. Run the suite from a temporary Script in ServerScriptService (it writes its result to an attribute), and it passes 473 / 473. Run in Edit, 16 Play-only cases fail by design. [[70 Batches/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage|2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage]]

## HttpService in a Play server context (2026-12-10)
`execute_luau` in the Server datamodel during Play cannot fetch from the local mirror server ("Assistant HTTP permissions are not configured"); Edit can. Push in Edit, or paste a probe's source inline. [[70 Batches/2026-12-10 Openverse Sound Revamp|2026-12-10 Openverse Sound Revamp]]

## Localhost push refused; no network, no clips (2026-12-11, later)
- `HttpService:GetAsync("http://127.0.0.1:...")` from `execute_luau` now fails: "domain 127.0.0.1:8774 is not in the Assistant HTTP allowlist". Push big scripts with `multi_edit` (new script: `className` and an empty `old_string`), then compare Adler-32 with the mirror.
- `open_cloud_invoke` uploads only from folders approved in Assistant Settings > MCP Permissions (`Art/Audio/SFX/World` is not). Never copy a file elsewhere to get round it.
- With the Mac's DNS down, Studio loads no animation at all (every track Length 0, TimePosition 0, "Failed to load animation ... DnsResolve"): judge no clip in that state. [[70 Batches/2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry|2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry]]

## Playtest agents and prompt holds (2026-12-16)
- A character placed in mid-air falls, and the fall cancels a prompt hold (HoldBegan, HoldEnded 0.6 s later): raycast down and stand at the hit + 3. No PivotTo loop during a hold.
- `PromptShown` does not fire again for a prompt already shown: a "never shown" check that connects after you arrived lies. Hold it and read `PromptButtonHoldBegan` instead.
- Same-key prompts with `OnePerButton` show one at a time; `InputHoldBegin` on the hidden one does nothing (the SlowFoods Take Key and the registers share E).
- Client `Humanoid:MoveTo` is overridden by the default controls (`PlayerModule:GetControls():Disable()` first); a character holding a gun ignores it anyway.
- `Humanoid.MaxHealth = 1e6` on the server keeps a tester alive and lets hits land; a ForceField stops the hits that make crew threats. Admin `clearAllStars` avoids busts (and before this batch also stopped the crew from fighting police).
- A puzzle opened from a test script closes at once if its host part is far from the player: pass a part at the player's feet.
- `screen_capture` worked in Play this batch (the fingerprint panel, the how-to card). [[70 Batches/2026-12-16 Robbery Places Playtest and Polish|2026-12-16 Robbery Places Playtest and Polish]]

- **Captures in Play (2026-12-17):** `screen_capture` ignores its camera arguments in Play (the game's camera wins): pin the client camera with `BindToRenderStep` at Last + 10 (Scriptable) and unbind after. It takes about 10 s, so slow a timed effect down for the photo. It does not show `AlwaysOnTop` BillboardGuis (switch them off for a photo; they draw in game). [[70 Batches/2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables|2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]]

## 2026-12-18
- **The camera resets after every call:** `execute_luau` sets a Scriptable camera back to Custom when the call ends. Set the camera and measure inside one call.
- **CollisionFidelity cannot be set from `execute_luau`** (the write fails; a pcall hides it). Imported MeshParts keep Default; `GetPartsInPart` then flags a neighbour 0.015 studs away. Measure extents instead.
- **Sculta GLBs import 1:1 in studs** through `InsertService:LoadAsset` (a group Model): Sculta X becomes Roblox -X, Sculta Z (up) Roblox Y, Sculta Y Roblox Z (a rotation, not a mirror); each named part is a MeshPart in a `<name>_Node` Model.
- **Sculta has no install on this Mac:** `npx -y sculta-3d eval --strict --scene --out x.glb --render x.png` works (WASM); a `+` list continuation over lines is an error (only `|` continues), and a stray mesh list is refused. [[70 Batches/2026-12-18 Bug Round Lift Crew Roles Optimisation|2026-12-18 Bug Round Lift Crew Roles Optimisation]]

## Play-test finds (2026-12-22)
- **`execute_luau` calls during Play start about 10 s apart:** a 2 s event cannot be caught by separate calls. Run the whole scenario in one call and log replicated state (positions, `SeatPart`, `Animator:GetPlayingAnimationTracks()` with `TimePosition` and `WeightCurrent`).
- **Police arrest an idle tester:** after a star (a carjack), officers anchor the root (`Arrests`) and respawn the character at spawn, undoing a test setup. Clear stars (admin `setStars` 0) or finish within one call.
- **Stars from a test:** the Client can call `ReplicatedStorage.AdminRemote:InvokeServer("setStars", { target = userId, stars = n })` (owner role in Studio).
- **`start_stop_play` can hang past 120 s:** stop that task, then start Play from Edit with `task.spawn(function() pcall(StudioTestService.ExecutePlayModeAsync, StudioTestService, {}) end)`. [[70 Batches/2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage|2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage]]

## Drive-by test finds (2026-12-22)
- **Test cars on a platform** (y 900): on the street police and gangs arrest you or burn the car. Keep the foes away until the crew is seated: they fight on foot first.
- **`user_mouse_input` with x and y misses on the device simulator:** use `instance_path`. With several `BlasterTouchGui`s the path finds the first, hidden one: rename the live one first.
- **Camera writes do not stick on the simulator:** turn the view with a real drag.
- **Unit tests in groups:** one group for the cases that use the live player, three for the rest: 23 s instead of over 120 s in Edit. Run them in Play: some modules wait for remotes that exist only there. [[70 Batches/2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings|2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings]]

## Icon set finds (2026-12-22 night)
- **`upload_image` answers 401 "User is not authenticated":** a Studio restart does not help; the developer logs out of Studio and back in.
- **`start_stop_play` can hang on start:** from Edit, `task.spawn` a `StudioTestService:ExecutePlayModeAsync({})`; end it with `StudioTestService:EndTest("done")` on the Server.
- **Checking that images load:** `ContentProvider:PreloadAsync` with ImageLabels in Edit, plus a made-up id as control. With plain id strings on the Play client it answered Failure for pictures that were on screen.
- **`user_mouse_input` x and y** leave out the 58 px top bar that screenshots include. [[70 Batches/2026-12-22 New GUI Icon Set Logo and Mascot|2026-12-22 New GUI Icon Set Logo and Mascot]]

## Tycoon test finds (2026-12-23)
- **`start_stop_play` right after a stop falls back to Edit**, and once hung for minutes. From Edit, `StudioTestService:ExecutePlayModeAsync({})` in a `task.spawn` starts it; `EndTest` from the Server ends it. After a switch of the simulated device use `start_stop_play` again.
- **Clicks and captures differ in scale:** click x = picture x × 0.629, y = picture y × 0.629 − 58 on the PC view. On the simulator use `instance_path`.
- **A test in Play uses the mock save:** leaving and rejoining cannot be checked there. [[70 Batches/2026-12-23 Tycoon Run 1|2026-12-23 Tycoon Run 1]]

## Comic GUI test finds (2026-12-24)
- **Switch the device in the middle of a Play:** from the Edit data model, `StudioDeviceSimulatorService:SetDeviceAsync("iphone_7")`, `SetOrientationAsync(Enum.ScreenOrientation.LandscapeLeft)`, `StopSimulationAsync()` for the PC view. One Play covers every size; no restart.
- **Calling a live server module:** `require` from `execute_luau` gets its own copy. Put a temporary `Script` with the call in `.Source` under `ServerScriptService`, read the result from an attribute, delete it.
- **`save_place` fails while the auto save runs:** send it again a few seconds later. [[70 Batches/2026-12-24 Getaway Comic GUI Revamp|2026-12-24 Getaway Comic GUI Revamp]]
