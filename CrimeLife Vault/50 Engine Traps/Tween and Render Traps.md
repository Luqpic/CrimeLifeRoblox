---
type: trap
tags: [trap, render, tween, viewport, mesh]
updated: 2026-12-24
sources: ["CLAUDE.md (Known traps)", "70 Batches/FPS System/FPS-Skins-Card-Detached-And-Palette-Expansion.md", "70 Batches/FPS System/FPS-Spraypaint-Phase-2.md", "70 Batches/FPS System/FPS-Weaponary-Persistence-Sorting-Sounds-3D-Display.md", "70 Batches/FPS System/FPS-Monetization-Cosmetics-Spec.md", "OBT Vault/50 Engine Traps/Tween and Render Traps.md (generic traps)", "70 Batches/2026-11-20 Admin Animations Third Person.md"]
---

# Tween and Render Traps

Render-driven animation, viewport previews, materials and meshes.

## Render loop

### Tweens stop when Studio stops rendering (Known trap)
- **Symptom:** a card's entrance tween never progresses (`card.Position` caught still at its start, target + 40 px); clicks do not land; RenderStepped reports 0 FPS.
- **Cause:** TweenService and RenderStepped are render-driven. With the Studio viewport collapsed (`ViewportSize` 1, 1), nothing renders; Heartbeat still runs.
- **Fix:** none in code: an environmental failure, not a code fault. Check `ViewportSize` first and report the tween as not verified ([[Studio Host and Instance Id]]).
- **Bit us:** [[FPS-Skins-Card-Detached-And-Palette-Expansion]], [[FPS-Spraypaint-Phase-2]] (for "this whole session").

### A sleeping Mac display stops Studio Play rendering (bit CrimeLife 2026-11-20)
- **Symptom:** in a Play session, cameras do not move, virtual keyboard and mouse input never reach the game, `screen_capture` times out. Measured: `RenderStepped` fired 0 times a second while `Heartbeat` ran at 59. The admin panel's last Plays lost their virtual input this way (the GIVE WEAPON list click was never exercised).
- **Cause:** the Mac display slept. Nothing renders, so every render-driven thing stops (the same family as the collapsed viewport above, but the viewport reads a normal size).
- **Fix:** `caffeinate -u` wakes the display; `caffeinate -d -u -t N` keeps it awake for N seconds during a check. Read `RenderStepped` against `Heartbeat` first when input or captures fail. Mac-side notes: [[Studio Host and Instance Id]], [[Screen Captures]].
- **Bit us:** [[2026-11-20 Admin Animations Third Person]]

### Writing a property does not stop a tween on it (OBT)
- A running tween keeps writing every frame; a plain assignment does not cancel it. Cancel the tween, or put the value back with a 0 s tween.

### A RenderStepped follower of a tween runs a frame behind (OBT)
- Update a follower when the value changes, not in a per-frame pass that reads the tween's output.

### An unfocused Studio renders 9 to 16 FPS (OBT)
- Frame-count thresholds and per-frame loops run slower than on a real device.

## Viewport previews

### Spinning about a weapon's authored pivot makes it orbit
- **Symptom:** large rifles in the shop's 3D preview swung round instead of turning in place; pistols looked fine.
- **Cause:** a weapon's authored pivot is not its centre.
- **Fix:** spin about the centred origin; reuse the existing viewport code and tear the spin down when the panel closes. **Bit us:** [[FPS-Weaponary-Persistence-Sorting-Sounds-3D-Display]]; restated in [[FPS-Monetization-Cosmetics-Spec]].

### The preview is oriented from the muzzle marker
- The detail panel's preview faces the weapon by its `MuzzleAttachment`; a weapon without one has no orientation ([[Building Rules]], [[Weapon Shop and Upgrades]]).

## Materials and meshes (OBT)

### A FileMesh SpecialMesh draws as plastic
- A SpecialMesh FileMesh ignores the part's Material; skins that rely on Material need MeshParts.

### A SpecialMesh part's Size says nothing about what it draws
- Do not measure a mesh with its part box.

### Metal turns light greys near-black or blue
- Metal and Reflectance mirror the sky. A metal look is SmoothPlastic without reflectance.

### Roblox draws one side of a face
- Blender renders both sides; render with backface culling to see holes before Studio.

### A Decal or Texture draws on a part with Transparency 1
- Hide a part's Decals and Textures with it.

### A float property never equals what you wrote
- Match your own writes within 0.001, never exactly.

### Particle Rate is capped near 450
- Cost = capped emitters x lifetime; particles draw even behind walls.

Related: [[Engine Traps MOC]] · [[Screen Captures]] · [[Viewmodels and Weapon Animation]]

## One tween's Completed is not the whole fade (2026-11-30)
A fade made of one tween per element and an `onDone` on the last tween's `Completed` can run before the other tweens finish; they finish a frame later and write their goal back over anything set in `onDone`. Cancel the tree's running tweens (`Tween:Cancel()` stops where it is) before setting values directly. [[2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles]]

## A closing GUI reads Enabled = true during its fade-out (2026-12-02)
`UI.Transitions` switches a closed ScreenGui back on to play its exit fade (0.15 to 0.24 s). Anything that snapshots `Enabled` in that window (DeathScreen did, to restore at respawn) records "on" and later switches the closed GUI back on: the puzzles came back after death. Read the logical state, `Transitions.shown(gui)`, which is false from the moment of the close. [[2026-12-02 Puzzle Death Slot Reels Glued Overheads Combat Feel]]

- **`LocalTransparencyModifier` on a newly added Tool does not stick** (2026-12-02). Roblox's camera transparency controller rewrites it on the character's new parts at its next update (a hip-drawn gun set to 1 read 0 by 0.06 s). To hide a held tool for a moment on one screen, set `Transparency` locally (a client write does not replicate) and give back only values still at 1. `BackHolsterClient.hideUntilGrab`. [[2026-12-02 Weapon Clips Per Category and Sprint Remake]]

## A ViewportFrame shows only plain parts until meshes load (2026-12-03)
In a grid of every weapon preview, six guns showed empty tiles and one showed a single piece: only their plain Parts rendered. The meshes were still loading. Shown again a little later, all rendered. A `PreloadAsync` test on mesh ids is no proof either way (it reports failures for meshes that render). Wait, or check the weapon in game, before calling a model broken. [[2026-12-03 Civilians Round 2 Weapons Cars]]

## Materials and lighting (2026-12-11)
[[70 Batches/2026-12-11 Map Atmosphere Realism Lively|2026-12-11 Map Atmosphere Realism Lively]]
- **A part's `Color` multiplies its MaterialVariant's colour map.** The roads were "Black" (27, 42, 53): a grey asphalt scan rendered near black and showed no grain. Give scanned surfaces a light neutral tint (roads 140 grey), or a bright neutral map when the part colour must stay (the walls' CL_Plaster, mean 0.9).
- **A glossy scan mirrors the sky.** With `EnvironmentSpecularScale` 1, an asphalt roughness map averaging 0.52 turned a whole road navy at a low camera angle; real asphalt is about 0.9.
- **A variant made while its image is still in moderation review stays blank** after the image is approved: clone the MaterialVariant (or set the map again) to reload it.
- **`ContentProvider:PreloadAsync` on a raw `rbxassetid://` string reports Failure for Image assets that load fine;** preload a Decal carrying the id instead.
- **Neon ignores the light.** A Neon wall is flat and full colour in sun and shade alike; as SmoothPlastic it is lit, and a pure yellow (1, 1, 0) in the blue-sky shade reads olive.

## Z-fighting fixes and icons (2026-12-11)
[[70 Batches/2026-12-11 Creator Store Props Z-Fighting Day Night|2026-12-11 Creator Store Props Z-Fighting Day Night]]
- **Stepping every layer of a stack cascades.** Fixing coplanar faces by growing the smaller face 0.06 pass after pass pushed a pile of 0.033-stud sheets apart until one was 1 stud thick, and 19,337 parts grew. Cap the growth (0.25 per part), recede the face past it, and count only pairs a player can see (exact, or big faces under 0.05, not covered by a third part).
- **A part pair can fight on two faces at once** (a stripe sunk in a floor: top and bottom). A scan that lists each pair of parts once reports only one; list per pair of parts and facing.
- **A Decal inserted by `insert_asset` reads back `Texture = rbxassetid://<the decal id>`,** which an ImageLabel cannot load (`PreloadAsync` Failure). `rbxthumb://type=Asset&id=<decal id>&w=150&h=150` loads the decal's picture.

## A Texture on a MeshPart does not tile by the face's studs (2026-12-18)
On a Part a Texture's origin is the face's top-left corner seen from outside (U right, V down; the image centre at tile / 2 - offset). On an R15 MeshPart the same Texture lands about half a face off, three Textures on one face drew one, and limb faces drew nothing: the mapping follows the mesh, not the part's box. Do not use Textures to put a mark at a point on a body; use a thin part with a Decal, flush on the face. A Texture or Decal does project onto a dynamic head's curve, but placement is not controllable. [[70 Batches/2026-12-18 Bug Round Lift Crew Roles Optimisation|2026-12-18 Bug Round Lift Crew Roles Optimisation]]

## The neon night (2026-12-18)
[[70 Batches/2026-12-18 Neon Night Ambience Revamp|2026-12-18 Neon Night Ambience Revamp]]
- **SLIM draws a far model from a composite baked from the Edit look, even in Studio Play of a local file (PlaceId 0) and even while the model is streamed in.** Past about 330 studs the city's SLIM buildings kept their day neon at night: a building tinted green or hidden by script still drew as before from afar, and setting `LevelOfDetail` on the client at runtime changed nothing. A model whose look changes at runtime needs `LevelOfDetail` Disabled in Edit, with `ModelStreamingMode` Persistent so it stays drawn far off.
- **A Texture's `Color3` above 1 glows** (with bloom): (2.2 × a window colour) at transparency 0.25 reads as a lit window without a light.
- **A giant light part needs its nearest point, not its centre, for a distance check.** The road SurfaceLight planes are hundreds of studs long; `WorldLOD` measuring from the centre turned them off while you stood on them.
- **0.06 studs between coplanar faces still flickers a few hundred studs off** on building slabs, trims and roof caps; hold buildings and skyline to 0.2 ([[No Coplanar Faces]]).
- **Edit's Lighting is `DayNight`'s GOLDEN keyframe:** a night preview in Edit must put Edit's light back before saving.

## Textures, meshes and loops for VFX (2026-12-21, late)
- **A texture is shown at 1024 px at most.** A 4096 upload came back 1024 x 1024 (`CreateEditableImageAsync`). A 4x4 flipbook's frame is 256 px however big the particle is drawn: a 60-stud blast from it looks blurry. Sharper: 512 px frames in `Grid2x2` sheets played in a row, or more, smaller particles.
- **A MeshPart from an EditableMesh vanishes when the EditableMesh is destroyed** if it was made straight from `Content.fromObject(em)`. Go through `AssetService:CreateDataModelContentAsync(Content.fromObject(em))` first, then `CreateMeshPartAsync(content)`: that part survives `em:Destroy()` and clones.
- **EditableMesh vertex colours tint (times the part's `Color`), but their alpha is ignored:** a face's alpha 0 still draws solid. Fade a mesh by its part's `Transparency` and taper the geometry to nothing at the ends.
- **A looping flipbook runs at `FlipbookFramerate`, default 1 a second:** a fire particle living 0.55 s showed one frame. Set the framerate to frames ÷ life (30 at most) and `FlipbookStartRandom`.
- **A Trail draws the path of its attachments:** on a limb or a swaying torso it zigzags; on the `HumanoidRootPart` (which does not bob or lean) it is the body's real path, straight when running straight. [[70 Batches/2026-12-21 Straight Lines Skid Roll Fix 3D Water Explosions HD|2026-12-21 Straight Lines Skid Roll Fix 3D Water Explosions HD]]
- **A flipbook longer than one sheet, played as a row of emitters, pulses at each hand-over** if every sheet fades in and out on its own, and blinks if their lifetimes are randomised. Fade only the first in and the last out, pin each sheet's life to its slot, and do it only for one still particle: a moving or growing particle jumps when the next emitter takes over (`AnimeFX.steady`, `sequenceFade`, 2026-12-21).
- **A particle's `Rotation` range of 0 to 360 turns sheets drawn standing up** (a smoke column, a tall fire, a geyser) sideways or upside down. Keep those at 0 (`AnimeFX.UPRIGHT`); only round sheets turn (2026-12-21).

## Runtime 3D effects (2026-12-22)
- **A see-through MeshPart shows its own far side**, so an inked shape (an inverted hull baked into the same mesh) turns to black patches as it fades. **Fix:** split it into a plain body and its outline just before the fade and fade the outline first (`MeshFX.split`, `INK_FADE` 0.15 s).
- **A sheet filmed too tight ends in a straight cut.** Check a new flipbook's cells for paint on their borders before upload (`ReadPixelsBuffer` on each cell's edge).
- **A gun's `MuzzleAttachment` need not face down the barrel.** Measure it against the gun's middle; `muzzleFx.aimed` does.
- **Trail fade:** to end a line, fade its Transparency, then disable it, then `Clear`. Turning `Enabled` off or clearing at once pops.
[[70 Batches/2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices|2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices]]

## A particle's Transparency is sampled coarsely (2026-12-22)
- **A step shorter than about a tenth of the particle's life is smeared:** a star meant to show for 3 of 16 flipbook frames came out half see-through, with a trace of the next frames. To stop a flipbook early, give the particle the longer life and call `emitter:Clear()` at the cut (`AnimeFX`, layer field `cut`). [[70 Batches/2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings|2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings]]

## Metal goes brown in a dim room (2026-12-23)
- **Symptom:** the vault's gold bars (Material Metal, colour ffb000) read as wood. Metal shows what it reflects, and a vault reflects dark walls.
- **Fix:** paint the metal: SmoothPlastic with a texture that has its own highlights. Judge it in the room, not in Blender. [[70 Batches/2026-12-23 Tycoon Stress Test Car Prices Gold Bar|2026-12-23 Tycoon Stress Test Car Prices Gold Bar]]

## A ViewportFrame does not fade with its parents (2026-12-24)
- **Symptom:** on a small phone the crew strip's three 3D faces lay over the crew page and every other menu, though the strip was "away".
- **Cause:** `UI.Transitions` tweens each element's own transparency and did not know `ViewportFrame` (its `ImageTransparency`). On PC the strip also slides off the screen, so nobody saw it; a piece in the middle third of a small screen only fades.
- **Fix:** `fadeProps` includes ViewportFrame. A new kind of GUI object with a picture needs a line there too. [[70 Batches/2026-12-24 Newcomer Animation Sets And Crew Skill|2026-12-24 Newcomer Animation Sets And Crew Skill]]
