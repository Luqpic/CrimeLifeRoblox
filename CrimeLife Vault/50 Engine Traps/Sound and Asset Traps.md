---
type: trap
tags: [trap, sound, assets, animation, images]
updated: 2026-12-24
sources: ["[[2026-12-09 Sound Overhaul earshot Voices]]", "[[2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]", "CLAUDE.md (Known traps)", "70 Batches/FPS System/FPS-Fall-Animation-Dead-Asset.md", "70 Batches/FPS System/FPS-Figma-1to1-Image-Export-And-Font-Fix.md", "70 Batches/FPS System/FPS-Skins-Card-Preview-Hover-Feedback-Vip-On-Hold.md", "70 Batches/FPS System/FPS-Viewmodel-KeyframeSequence-Export.md", "70 Batches/Robbery System/Slice-Transparency-And-Anchor-Fixes.md", "70 Batches/FPS System/FPS-Weapon-Icon-Decals.md", "CrimeLifeRoblox/FPSSystem/ViewmodelAnimations/README.md", "OBT Vault/50 Engine Traps/Sound and Asset Traps.md (generic traps)", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/task-3-report.md", "CrimeLifeRoblox/.superpowers/sdd/2026-11-18-open-items-pass/progress.md", "70 Batches/2026-11-20 Admin Animations Third Person.md"]
---

# Sound and Asset Traps

Audio, images, decals and animation assets. Pipelines: [[Icon Pipeline]], [[Figma and UI Art Pipeline]], [[Animation Pipeline]].

## Sound

### Open Cloud cannot update an Audio asset (2026-12-09)
- **Symptom:** `PATCH /assets/v1/assets/<id>` with a new file answers 400 "Updating Audio is not supported yet".
- **Fix:** upload the changed file as a new asset and re-point everything (`Art/Audio/upload_audio.py --update` does this and keeps the old id in `ids_replaced.json`; then `gen_luau.py`). [[2026-12-09 Sound Overhaul earshot Voices]]

### PreloadAsync callbacks count content ids, not instances (2026-12-20)
- A MeshPart gives 2 ids (mesh and texture), so counting callbacks overshot (2,348 of 1,708). Count the wanted ids once each (`finished[contentId]`). Sounds and animations held only as id strings must go in as Sound / Animation instances, or they load as images. [[70 Batches/2026-12-20 UI 2.2 Polish Top Bar Level Bar Edit Sync|2026-12-20 UI 2.2 Polish Top Bar Level Bar Edit Sync]]

### PreloadAsync on a sound id string fails as an image (2026-12-09)
- **Symptom:** "ContentId: rbxassetid://... failed due to: Asset type does not match requested type" for sound ids every Play.
- **Cause:** `ContentProvider:PreloadAsync({ "rbxassetid://..." })` fetches a bare string as an image.
- **Fix:** preload Sound instances (`FinisherClient` since 2026-12-09). [[2026-12-09 Sound Overhaul earshot Voices]]

### A region-played Sound reads TimePosition 0 after it ends (2026-12-09)
- **Symptom:** a voice line checked a moment later shows `IsPlaying` false at `TimePosition` 0, as if it never played.
- **Cause:** with `PlaybackRegionsEnabled`, a Sound that reaches the region's end stops and resets to 0.
- **Fix:** judge by `Played` / `Ended` or sample `TimePosition` while it plays. [[2026-12-09 Sound Overhaul earshot Voices]]

### PlaybackLoudness ignores Volume (Known trap)
- **Symptom:** a quieter sound measures as loud as before.
- **Cause:** `Sound.PlaybackLoudness` reports the raw waveform and ignores `Volume`.
- **Fix:** use it to compare assets, never to measure applied gain.

### "User is not authorized to access Asset"
- **Symptom:** about 9 weapon sounds fail to load in Studio, every session.
- **Cause:** asset ownership and experience access, not wiring.
- **Fix:** re-upload under the place owner or swap the asset; until then, treat the warning as known noise and do not chase it as a code bug.
- **Bit us:** [[FPS-Figma-1to1-Image-Export-And-Font-Fix]], [[FPS-Figma-UI-Bugfix-Pass]], [[FPS-Quest-Overflow-And-Dead-Code-Removal]], [[FPS-Skins-Card-Preview-Hover-Feedback-Vip-On-Hold]], the viewmodel motion README.

### A Sound parented to a non-part plays to everyone (OBT)
- A Sound under a Folder or Model plays 2D for every client. A sound for one player plays on their client; a world sound hangs on a part.

## Animation

### The Tools' hold clips fail to load in Studio, so a Studio hold pose is the default hold
- Measured 2026-11-18: the third-person hold clips 6170771161 (rifle idle) and 6170792878 (pistol idle) fail to load on the unpublished file ("Requester does not have permission", `serverplaceid=0`). Every hold pose or muzzle distance measured in Studio is therefore the default tool hold, which points guns down and to the right; a published place may hold them differently and was not measured. Same class as the weapon-sound warning above. [[2026-11-18 Open Items Pass]], [[Weapons and Blaster]]. **Update 2026-11-20:** in the cloud place "Crimelife Tycoon" the AK47 hold clip 6170771161 loads and played at weight 1.00; the failure belonged to the unpublished file (see the group-place trap below).

### Group animation assets load only in a group-owned (published) place
- **Symptom:** every clip owned by the SolarArc Studios group (the city's idle 70581846281736, walk 122749871988730, run 136801098480203, jump, crouch, `LandAnim`, and OBT's `Player_` set) fails in the unpublished city file: "Animation failed to load ... serverplaceid=0", the `Animator` track has `Length` 0, the character stands in the default pose.
- **Cause:** the animation service only serves a group's animation to a place that group owns. A local `.rbxl` has no owner. In OBT's group place the same ids loaded (read-only probe). Clips owned by other accounts or by Roblox (the Tool hold clips, `CrouchWalkAnim` 107107589904731, the default fall 507767968 and climb 507765644) loaded in the city file.
- **Fix:** the developer published the city privately into the group (cloud place "Crimelife Tycoon", 2026-11-20); 41 clips then loaded. The movement script keeps a Roblox-default fallback for any clip that still fails ([[Character Movement and Animation]]). A copy of the file on disk plays the fallbacks. This also explains the 2026-11-18 "hold clips fail to load in Studio" entry above, which was about the unpublished file.
- **Bit us:** [[2026-11-20 Admin Animations Third Person]]

### A dead animation asset plays as nothing
- **Symptom:** no fall animation, no climb animation.
- **Cause:** after an explicit `ContentProvider:PreloadAsync`, `FallAnim` (79120124804027) and `ClimbAnim` (132969691712833) report a track length of 0.000 s: they never resolve, and a zero-length track plays and ends in the same frame.
- **Fix:** preload, then poll `Length` until non-zero or a deadline. The dead ids were replaced with the Roblox default R15 fall (507767968, 0.792 s) and climb (507765644, 1.042 s).
- **Bit us:** [[FPS-Fall-Animation-Dead-Asset]].

### The Animation Editor only loads from the rig's AnimSaves
- **Symptom:** exported KeyframeSequences are invisible in the Animation Editor's Load list.
- **Cause:** the list is populated solely from an `AnimSaves` **ObjectValue** (not a Folder) under the selected rig; it never looks in `ServerStorage`. The viewmodel templates ship an empty one.
- **Fix:** copy each rig's clip set into its `AnimSaves` (49 sequences); keep `ServerStorage.ViewmodelKeyframeSequences` as the master. [[FPS-Viewmodel-KeyframeSequence-Export]].

### A just-uploaded animation plays its old version (OBT)
- Wait a minute before the Play that tests it.

### Registered keyframe sequences die when collected (OBT)
- `KeyframeSequenceProvider:RegisterKeyframeSequence` ids die when the sequence is garbage-collected, and a fresh track reports `Length` 0 for a moment. Keep a reference; wait for `Length > 0`.

## Images

### Free Store VFX packs hide a loader disguised as qPerfectionWeld (2026-12-21)
- **Symptom:** a free "VFX Pack" model carries a 13,558-character script named `qPerfectionWeld` (described inside as a "TextureConfigurationLoader ... Advanced Texture Management System"). Nothing looks wrong in the Explorer.
- **What it does:** it writes a hidden `NumberPose` holding asset id 18734688458 under itself, then `require(script:WaitForChild("Pose").Value)`: it loads and runs someone else's module by id. It then prints 500 empty lines and calls `LogService:ClearOutput()` to wipe the Output so nobody sees what ran. A textures pack does the same through a `PoseLink` script parented under an `AudioPitchShifter`.
- **Found in:** 138274836177012, 97601146093349, 91873959755976, 74077094469662 (all "godofhammersz" packs) and 97916561734524 / 107418154852772 / 76275973977127 ("VFX Textures!" packs). [[70 Batches/2026-12-21 Anime VFX Study and Plan|2026-12-21 Anime VFX Study and Plan]]
- **Rule:** vet a Store model in memory first (`game:GetObjects("rbxassetid://id")` in Edit, never parented, destroyed after; `InsertService:LoadAsset` answers "no permission" for others' assets). Flag any script with `require(` of a value or number, `ClearOutput`, a print loop or a long number literal. Copy only emitters, beams, trails and meshes into the place, destroy every `LuaSourceContainer`, and check the copy script-free.

### A freshly uploaded image logs "No asset content representation found" (2026-12-21)
- **Symptom:** in a Play right after `upload_image`, the output fills with "ContentId: rbxassetid://... failed due to: No asset content representation found while do_not_fallback_to_baseline is set to true" for the new sheets.
- **What it is:** a preload probe for a format the new asset does not have yet. The images load (`CreateEditableImageAsync` 38 / 38; `ContentProvider:GetAssetFetchStatus` Success 38 / 38) and the particles show. Not an error to chase. [[70 Batches/2026-12-21 Anime VFX Built Unreal|2026-12-21 Anime VFX Built Unreal]]

### A slice can have an alpha channel that is 255 everywhere
- **Symptom:** white boxes behind every badge and ribbon panel; a lockpick success arc rendered as a solid green rectangle.
- **Cause:** Figma's export baked the export page's background into each image as opaque. The PNGs had an alpha channel, but it was 255 everywhere, so a tint filled the whole rectangle. A `hasAlpha` check does not catch it.
- **Fix:** clear the export page's background, re-export (all 23 slices), and decode real pixel alpha before upload. [[Slice-Transparency-And-Anchor-Fixes]] (Robbery System, 2026-09-18).

### Source file names do not match Tool names
- `FN-P90` vs `FN P-90`, `Scar-L` vs `Scar L`: check each icon lands on the right weapon after upload. [[FPS-Weapon-Icon-Decals]].

### A decal id is not an image id (OBT)
- Resolve a Decal asset with `InsertService:LoadAsset(id)` and read its `Decal.Texture`.

### The CDN can be flaky (OBT)
- PreloadAsync can say Failure and then Success a minute later. Retry before calling an asset broken; confirm loads in Play, since an Edit preload of web images can fail even for good ones.

### Free-model packs can carry malware (OBT)
- Several Creator Store packs carried hidden malicious scripts. Review rules: [[Safety and Security Rules]].

### Cube3D "stylised" store models do not generate (CrimeLife, 2026-11-30)
- Many Creator Store results for "stylized gun" are ProceduralModels made by Cube3D: inserted, they stay empty, because their generator runs sandboxed and fails here. Pick static Models (check `ClassName` before staging). [[2026-11-30 Casino Redo Gacha UI Weapons Redo Guards]]

### A free prop can hide scripts and GUIs (CrimeLife, 2026-11-30)
- An alarm-light model (108259453712638) carried a Script, a LocalScript, a RemoteFunction and a ScreenGui under its parts. Strip every store model to geometry (BaseParts, meshes, lights, sounds you mean to keep) before it goes in the world. See [[Luau and Scripting Traps]] (free-model backdoors). [[2026-11-30 Casino Redo Gacha UI Weapons Redo Guards]]

Related: [[Engine Traps MOC]] · [[Studio MCP Gotchas]] (`upload_image` takes URLs only)

## A textured MeshPart ignores Color; recolouring needs owned images (2026-12-01)
A MeshPart with a TextureID shows the texture, not its Color (Color only shows through transparent texels), so a paint job is a new texture. `AssetService:CreateEditableImageAsync` only opens images associated with the experience's creator, so a store texture cannot be recoloured at runtime: recolour offline and upload. In Edit it opened fine, which hides the problem. [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]]

- **A clip loaded for the first time at the moment it should play shows nothing for about a second** (2026-12-02): a gun's Hold played under its 0.6 s draw on later equips but was missing for the first 0.84 s of the first one. Preload new clips at spawn (`ContentProvider:PreloadAsync` with Animation objects; `BackHolsterClient` does it for `Blaster.CategoryClips`). [[2026-12-02 Weapon Clips Per Category and Sprint Remake]]

## Creator Store models bundle scripts and GUIs (2026-12-03)
The food tray and shopping bag models came with scripts and GUIs inside. Take the geometry only: copy the parts into a script-free model in `ServerStorage`, and never parent a free model's scripts into the game. [[2026-12-03 Civilians Round 2 Weapons Cars]]

## A hair in another colour is the same mesh (2026-12-03)
Catalog hairs come in colour variants that share `MeshId` and `TextureID` (the colour sits in a SurfaceAppearance), so "different hair ids" still look like the same hair. Compare hairs by mesh (`MeshPart.MeshId`, a SpecialMesh's `MeshId`), not by asset id. [[70 Batches/2026-12-03 Arrests Death Causes Unique Civilians|2026-12-03 Arrests Death Causes Unique Civilians]]

## Catalog search: v2 with assetTypeIds; details in Studio (2026-12-03)
The catalog v1 search with `Category` / `Subcategory` answered 400; v2 with `assetTypeIds` works. The batch item-details POST answered 429 again and again: read prices in Studio with `MarketplaceService:GetProductInfoAsync` instead. [[70 Batches/2026-12-03 Arrests Death Causes Unique Civilians|2026-12-03 Arrests Death Causes Unique Civilians]]

## Uploads answer 401 after a network drop (2026-12-08)
After Studio lost Roblox for a while (SslConnectFail, timeouts), its uploads (`upload_image`) answered 401 "User is not authenticated" while everything else worked; the fix is signing in to Studio again. The Open Cloud route needs the file's folder approved in Assistant Settings, MCP Permissions. Never copy files around either rule. [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]

## A Roblox outage skips ApplyDescription silently (2026-12-08)
While roblox.com is unreachable, `ApplyDescription` leaves the template's clothes on with no warning, and sounds fail to load. Check from the shell (`curl` to roblox.com) before debugging the code. [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]

## The catalog web API throttles a sweep; Studio's search doesn't (2026-12-08)
`catalog.roblox.com` answered 429 for 30 min after a sweep. `AvatarEditorService:SearchCatalog` in Studio worked (about 12 to 16 searches, then a pause; 4 s apart) and its results carry each bundle's items, so no detail calls are needed. [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]

## Bench every UGC pack before using it (2026-12-08)
Of the marketplace packs tried: one idle failed to load entirely (a thief pack), a cat pack walked on all fours, a grandpa pack leaned 30° and ran at walking pace, one "Realistic Male" walked with the arms up. Some old clothing images exist but never render on the rig. Pose every pack's idle, walk and run on a rig and look before writing an id. [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]

## A signed-out Studio plays no clip and says little (2026-12-08 late)
When Studio's login lapses, animations, most sounds and uploads answer 401 ("User is not authenticated", "Authentication required to access Asset"). An `AnimationTrack` still loads and "plays" at `Length` 0, so code that waits on `TimePosition` waits forever: `FinisherClient` took such a track as found and never stamped or played a cue. Take a track only once `Length > 0`, else fall back to the clock. `KeyframeSequenceProvider:RegisterKeyframeSequence` tracks also stay at 0 there, and `InsertService:LoadLocalAsset` is refused to MCP code (RobloxScript capability): to read a clip's pose, parse its `.rbxmx` keyframes and chain the rig's Motor6Ds (`part1 = part0 * C0 * pose * C1:Inverse()`). [[70 Batches/2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation|2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation]]

## A held image keeps its id on a re-upload (2026-12-09)
The Explosion sheet (115996111330046) never loaded, while the six sheets uploaded with it did: `CreateEditableImageAsync` says "Failed to load texture". Uploading the same file again returned the same id, because uploads are matched by content. Never alter the bytes to get a new id past moderation. Fall back to an approved asset and ask the developer to check Creator Dashboard. Test a texture in Edit with `AssetService:CreateEditableImageAsync(Content.fromUri(id))`. [[70 Batches/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage|2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage]]

## Sculta booleans: disjoint, touching and mixed (2026-12-10)
- An `add` of a volume that does not overlap the body (a roof sign 0.1 above the roof) repaints the whole body in that volume's material: sink every add 0.2 into what it sits on.
- `union([...])` of a list with mixed materials keeps only some materials: cut or add the pieces one by one.
- Volumes that only touch (a face on a face) stay separate shells after a union: they read as floating parts once welded. `to_fbx.py` drops and reports them; fix the cause when a dropped shell is a real part (the muscle car's dash ended 0.1 short of the firewall).
- Prism lengths are absolute: a front-view prism of ±12 cut a 30-stud limo's nose and tail off. Use the car's length.
- A batch export in one Blender session names parts `Body.008`: the rig strips `.NNN`. [[70 Batches/2026-12-10 Sculta Car Fleet From Blueprints|2026-12-10 Sculta Car Fleet From Blueprints]]

## Sculta bevel, lamp panels and probes (2026-12-11)
- Sculta's `bevel(sharp, w)` clamps ONE width for the whole body to fit its shortest edge: 0.12 became 0.002 on the sedan. Chamfer in Blender instead (`bmesh.ops.bevel`, `clamp_overlap`, per edge).
- A lamp panel cut from the face out to the car's end also lies on any surface in front of the lamp (a bumper's sloping top): a second pair of lamps seen from above. Reach only 0.4 past the face, measured at the lamp's middle.
- `[] | mat(...)` is an error; one such line early in a script made every later `proven()` probe fail. Leave empty lists bare.
- A probe judged on the whole script's warnings fails for a warning an earlier line made: count only what the probe adds.
- Simplifying the silhouettes moved the body's sides in: mirror stalks of a fixed length no longer reached it and were dropped as loose shells. Size the stalk from the body's half-width at the mirror.
- In a Play test, a car unanchored with no driver drops onto its belly with the wheels sunk into the road; when the springs wake they throw it over. Spawn it anchored and unanchor when the driver sits, as `VehicleService` does. [[70 Batches/2026-12-11 Low-Poly Car Fleet From Design Review|2026-12-11 Low-Poly Car Fleet From Design Review]]

## CLAP cannot tell a shotgun from a rifle; Openverse tags lie (2026-12-12)
- earshot's CLAP scores most gunshots higher for "assault rifle" than for "shotgun", whatever they are: as the only judge it let a 9mm pistol, a machine gun, two bullet impacts and a silenced shot into the shotgun pool. Use the uploader's title first.
- Openverse tags are loose ("Machine Gun.wav" is tagged Shotgun), so a title that names a type wins; tags count only for a generic title, and joined tags must be split ("gun-shot gunshot" contains "shot gun").
- Most CC0 gunshot recordings hold one shot: three different shots of one gun usually need the same session's other recordings, else pitch.
- Openverse's anonymous API answers HTTP 403 after a burst of searches; a failed query is not cached, so a later run fills it. [[70 Batches/2026-12-12 Gunshot Sounds Recheck|2026-12-12 Gunshot Sounds Recheck]]

## A sub thump levelled to the same loudness darkens a shot (2026-12-12)
- Adding a strong low layer and then levelling every file to the same RMS pushes the crack down: at -6 dB under the peak the 40-120 Hz share went 0.036 to 0.261 and shotguns, battle rifles and heavy pistols got darker, the opposite of "sharper". Keep the thump around -14 to -20 dB and boost presence (3 to 5 kHz) where Freesound previews still have content; check the share over 3 kHz per class, not by ear-guess. CLAP's "punchy" does not track this. [[70 Batches/2026-12-12 Sharper Punchier Gunshots and Hits|2026-12-12 Sharper Punchier Gunshots and Hits]]

## A sound id in an animation slot (2026-12-17 night)
- **Symptom:** weapons slid on and off the back with no hand reaching for them; the log said "Asset type does not match" for three sound ids (open since 2026-12-16).
- **Cause:** a sound overhaul (commit 690e6d9, 2026-12-09) replaced `BackHolsterClient`'s four reach clip ids with `HouseSounds` ids; `LoadAnimation` fails on a sound and the code fell back to the bare slide.
- **Fix:** the clip ids restored. A bulk id swap must only touch the slots of its own asset type: grep the changed ids' uses before committing. [[70 Batches/2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation|2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation]]

## Combat audio traps (2026-12-17, later)
### EqualizerSoundEffect has no MidRange
- **Symptom:** a script building the mix groups stopped halfway ("MidRange is not a valid member").
- **Fix:** set `LowGain`, `MidGain`, `HighGain` only (the bands are fixed). [[70 Batches/2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul|2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul]]

### The toolbox v1 search leaves out Roblox's licensed audio
- **Symptom:** the public marketplace search returned only user uploads (many ripped from other games); `verifiedCreatorsOnly` did not help.
- **Fix:** `https://apis.roblox.com/toolbox-service/v2/assets:search?searchCategoryType=Audio&query=...` and keep creator ProSoundEffects or Roblox (`Art/Audio/store.py`). [[70 Batches/2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul|2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul]]

### The Open Cloud key cannot download Store audio
- **Symptom:** asset delivery answers 403 "Scope not authorized", so a Store sound cannot be ranked offline with earshot.
- **Fix:** measure it in Studio: an `AudioPlayer` (Asset) wired to an `AudioAnalyzer` only (not the speakers), played in Edit, `PeakLevel` / `RmsLevel` sampled each Heartbeat (length, rms, onset, attack). [[70 Batches/2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul|2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul]]

### PreloadAsync on id strings, hit again
- The 2026-12-09 entry above: the new module first preloaded bare id strings and logged "Asset type does not match" for all 61. Preload Sound instances. [[70 Batches/2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul|2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul]]

### upload_image answers 401 "User is not authenticated" after Studio has been open long
- **Symptom:** both sheet uploads failed with 401 in Play and in Edit; Studio then restarted itself and the reopened instance (new studio id) uploaded at once.
- **Fix:** if an upload answers 401, check `list_roblox_studios` for a new instance; a freshly opened Studio signs in again. Re-check the place's scripts by length before pushing (the restart kept the last save). [[70 Batches/2026-12-21 Torso Wind Roll Crawl Hydrant Petrol Fire Sound Crate Finisher VFX|2026-12-21 Torso Wind Roll Crawl Hydrant Petrol Fire Sound Crate Finisher VFX]]

## Mesh upload needs asset:write; a local file has none (2026-12-21, late)
`AssetService:CreateAssetAsync` from the MCP: "NotAllowed ... needs the asset:write permission ... Declined"; `get_permissions` says PLACE_NOT_PUBLISHED for a local file. So a Blender or Sculta mesh cannot go in from here. Runtime `EditableMesh` meshes work in Edit and on the client (published games need Game Settings > Security > "Allow Mesh / Image APIs"). Image uploads also went 401 again the same afternoon (see "Uploads answer 401" above). [[70 Batches/2026-12-21 Straight Lines Skid Roll Fix 3D Water Explosions HD|2026-12-21 Straight Lines Skid Roll Fix 3D Water Explosions HD]]

## A refused mesh is invisible and still solid (2026-12-23)
- A MeshPart whose mesh this place may not load draws nothing, keeps its collision and counts in `GetBoundingBox`. A prop placed by its box then floats, and players bump into air. Before reusing an old prop, test each mesh: `AssetService:CreateMeshPartAsync(Content.fromUri(...))` fails for a refused one.
- `ContentProvider:PreloadAsync` with a bare mesh id as text answers "Failure" for good meshes too. Pass the part.
- "could not fetch" for many of our own meshes at once is a bad download in that session, not a permission: they load after a restart of Play. [[70 Batches/2026-12-23 Tycoon Run 1|2026-12-23 Tycoon Run 1]]

## 3D clothes for the crew: skin them, skip the WrapLayer (2026-12-23)
- The crew's body is not the plain block body: `BodyTypeScale` .3 with `BodyProportionScale` 1 makes the torso 1.698 tall and the arms sit at x 1.472. Clothes fitted to Roblox's `BlockyCharacter.fbx` come out bent at the cuffs and hips. Fit to the sizes in `Art/Crew/kit/build.py`.
- A `WrapLayer` still pulled the cuffs and shoulders out of shape with matching cages. Without one, a skinned MeshPart in an Accessory follows the body parts by bone name, with each **bone at its part's centre** (at the joints, every piece shows up shifted).
- Resizing an accessory does nothing while its Handle keeps `OriginalSize`: scale that value too, and the attachment's `OriginalPosition`.
- The classic shirt draws over the trousers: leave the shirt's lower 62 rows of the torso empty or a white band shows at the waist. [[70 Batches/2026-12-23 Crew 3D Clothing Test Thomas Shelby|2026-12-23 Crew 3D Clothing Test Thomas Shelby]]
- `AddAccessory` scales the piece with the body (x .9716, up 1.0613, depth 1.0040 here, times the look's width and height): divide that out when building.
- To raise a hair or hat, move its attachment **down**.
- Classic templates: paint about 12 px past every face, or thin skin-coloured lines show at the edges from afar.
- `ContentProvider:PreloadAsync` reports Failure for shirts and trousers that show fine. [[70 Batches/2026-12-23 Crew 3D Clothes All 45|2026-12-23 Crew 3D Clothes All 45]]
- **Blurry clothes:** a classic shirt or trousers has 64 px per stud and is baked down again on the character; nothing painted on it gets sharp. Put trousers, shoes and shirt front in the skinned mesh. [[70 Batches/2026-12-23 Crew Sharp Clothes Names And 30 Newcomers|2026-12-23 Crew Sharp Clothes Names And 30 Newcomers]]
- **A character's body part ignores its own `Color`:** only the `BodyColors` object is drawn.
- **The `Head` bone of a skin hangs at the neck**, .66 below where the mesh was built: lift head pieces (hood, face scar) by .66 at export.
- **An accessory's forward and back offset can be reversed** from one Creator Store piece to the next: look from behind after every move, or a head goes bald at the back.
- **A mask sold as a Hat in a Face slot is left out without an error** ("1 of 2 accessories"): check the item's `AssetTypeId`.
- Mesh shoes need a closing face under the sole, .025 below the foot, or the leg's colour flashes at every step; a boot shaft that crosses the knee tears when the leg bends. The body's corners are square: a tube of half width h and corner radius r shows the leg's colour at the corner unless h - .293 r is above .5. [[70 Batches/2026-12-23 Crew Sharp Clothes Names And 30 Newcomers|2026-12-23 Crew Sharp Clothes Names And 30 Newcomers]]
- A mesh whose picture failed to load stays grey after uploading it again: Roblox gives an identical picture file the same id. Change one pixel of the texture, export and upload again. Check a whole set with `ContentProvider:PreloadAsync(ids, function(id, status) end)`; grey for some seconds after stopping Play is only loading.

## Headless Blender can empty an add-on's library (2026-12-23)
- **Symptom:** after `blender --background --factory-startup` runs, the installed add-on `roblox_animations_importer_exporter` had lost its unpacked Python library (`extensions/.local/.../backports`).
- **Fix:** it was put back from the add-on's own wheel. Run Blender scripts with their own `BLENDER_USER_RESOURCES` folder, as `Art/Crew/kit/make.sh` does. [[70 Batches/2026-12-23 Crew 3D Clothes All 45|2026-12-23 Crew 3D Clothes All 45]]

## Loading and testing 75 dressed bodies (2026-12-24)
- **A body shown for the first time is undressed.** The mesh takes about 0.5 s, its picture 1 to 4 s (grey). It also loads behind the camera, so build it early out of sight. Setting `MeshPart.Color` to the average colour does not help: the grey stays until the picture is there.
- **The whole unit suite can exceed the script time limit in one thread:** give each module its own thread and wait for the last.
- **A script that stops between `TryBeginRecording` and `FinishRecording` leaves the undo recording open** and the next `TryBeginRecording` answers nil. Finish it in a `pcall`. [[70 Batches/2026-12-24 Newcomer Animation Sets And Crew Skill|2026-12-24 Newcomer Animation Sets And Crew Skill]]
