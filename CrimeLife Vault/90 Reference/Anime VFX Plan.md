---
type: reference
tags: [reference, vfx, plan, anime]
updated: 2026-12-21
sources: ["The developer's request: [[90 Reference/Original Prompts/Tycoon/2026-12-21 Anime VFX Study Unreal Niagara|2026-12-21 Anime VFX Study Unreal Niagara]]", "YouTube DKJsMwCeQRM (transcript + 1080p frames, studied 2026-12-21)", "Live read of `Crimelife city .rbxl` (Studio 8918f2f9), 2026-12-21: effect census, 57 effect scripts, Crew.Config, CrewAbilities.SIGNATURE, FinisherMoves, CameraFX.PRESETS, Heist.Components", "~/.claude/skills/roblox-vfx (vfx-design, vfx-craft, vfx-camera-world, vfx-rendered-flipbooks, vfx-reference)"]
---

# Anime VFX Plan

Every interaction in CrimeLife that should throw an effect, what it has today, and the anime effect it gets. **Built 2026-12-21** ([[70 Batches/2026-12-21 Anime VFX Built Unreal|2026-12-21 Anime VFX Built Unreal]]): every row has a recipe in `Combat.AnimeFX.RECIPES`; the rows still without a hook are listed in that batch note. Pipeline: [[Unreal Niagara VFX Pipeline]]. Picks: all four areas, **max chaos with phones scaled**, **Creator Store base layers with our handmade anime flipbook as the hero layer**. Batch: [[70 Batches/2026-12-21 Anime VFX Study and Plan|2026-12-21 Anime VFX Study and Plan]].

## The look (from the video, applied to CrimeLife)

What the video does, as rules for every CrimeLife effect:

1. **One anime material on every particle.** Three flat tones lit from one side: a white-yellow core, the colour, a dark edge. Each tone is a hard step, never a blend (`tone = d > Shade.z ? 1 : (d > -0.25 ? Shade.x : Shade.y)` on screen).
2. **Cools down in 5 colours** over its life: white, yellow, orange-red, dark red, almost black. Fire, blasts and muzzle flashes share this ramp; abilities swap the hue, keep the steps.
3. **Lumpy edge, holes eat in.** The outline gets noise (`edge = Shape.x + Shape.y * lobes + 0.06 * (fbm(q * 5) - 0.5)`) and holes grow through it, so smoke and fire break apart like clouds instead of fading.
4. **Full light on frame one, then a cut.** No fade-in, no fade-out: "fades in and out = weak, full at once then cut = hits hard". In Roblox: the sheet's first frame is the brightest, Transparency stays 0 and the last frames are empty.
5. **Real 3D, flattened.** Lobes, domes and petals built in 3D and filmed; the camera flattens it. Waves and slashes are 3D meshes that **switch shape every few frames** (flash, never bounce).
6. **Sub-effects sell the size:** shock rings, dust, wind lines and sparks around every hero shape.
7. **Black ink layer.** The explosion's build has 8 layers: Smoke, Outer fire, Inner fire, Dome, Tongues, **Ink** (black), Specks, Flash. Ink is our "black twin" (roblox-vfx `vfx-design` §3).
8. **Timing:** 16 frames per sheet (4 x 4), played at 20 to 30 fps. A one-shot starts on its **second** frame (the first is warm-up leftover). A loop blends its last frames into the first. A big effect is several sheets in a row (the explosion: 48 frames, 3 sheets).
9. **Size trap:** a Roblox particle's Size is half its width. A 4-stud sheet draws 8 studs wide (the video's aura sat under the floor twice its size). Every recipe states its width in studs and sets `Size = width / 2`.
10. **A slash rides the blade:** trace the weapon's tip and guard through the swing and lay the slash between them every frame, so there is never a gap.

How each CrimeLife effect is layered (roblox-vfx impact skeleton, CrimeLife numbers): anticipation (only on held moves) > **flash** (0 to 0.08 s, the white-hot shape, Brightness 15 to 50, bigger than what follows) > **hero flipbook** (ours, cel, 0.03 s after) > **ink twin** (same sheet, black, locked rotation) > **Store base** (smoke, dust, debris, sparks) > **sub-effects** (ring, wind lines, specks) > **camera** (CameraFX preset, impact frame on heavy hits). Intensity only goes down; the body outlives the flash.

The place's bloom (read 2026-12-21): `Lighting.Bloom` Intensity 0.55, Size 30, **Threshold 1.15**. Hard cel shapes at `LightEmission` 0 or below, Brightness 5 to 25; glows at `LightEmission` 1, Brightness 1 to 6.

## What the game has today (live read, 2026-12-21)

- **Instances:** 381 ParticleEmitters, 21 Trails, 7 Beams, 4 Smoke in the place. 110 of the emitters are muzzle rigs on the 61 viewmodels (each: `CircleEmitter` + `FlashEmitter`, plain stills). The rest: heist burst emitters on registers, safes and ATMs, 14 atmosphere emitters, police / guard marker emitters, `LevelUpBurst` (5 beams + 4 emitters).
- **57 scripts make or play effects.** The ones the plan replaces or feeds:
  - `ReplicatedStorage.Blaster.Effects.impactEffect`: bullet hits (`EnvironmentImpact` spark + circle + dust, `CharacterImpact` spark + circle, both one plain texture 405886187), bullet holes, the 8-emitter `MeleeImpact` rig (Flash, Debris, Shards, Crescents, Dots, Dust, Dust2, Waves). Caps: 12 at once, 250 studs.
  - `ReplicatedStorage.Blaster.Effects.projectileEffect` (RPG smoke + light), `ReplicatedStorage.Blaster.Objects.LaserBeam` (tracer: 2 beams).
  - `ReplicatedStorage.Combat.AnimeFX`: the 2026-12-08 Blender flipbooks (Explosion, Puff, Impact, Sparkle, Slash, Flame, Ring; 16 frames of 256 px) and 10 recipes (Blast, Hit, Flash, Smoke, Slash, Sparkles, Heal, Slam, Bloom, Bank, Card). Server drops a tagged marker, `AnimeFXRunner` plays it on each client. **All 7 sheets load now** (`CreateEditableImageAsync` succeeded on each, 2026-12-21; the Explosion sheet was held by moderation until now, so `Blast` still uses the Flame stand-in).
  - Called from: `Throwables` (grenade, molotov), `CrewService` (Sparkles, Heal, Smoke), `CrewAbilities` (Smoke, Flash, Blast, Slash, Hit, Slam, Card, Bloom, signatures), `Heist.Services.Net` (Bank), `ShotResolver` (RPG blast), `CarHealth` (car explosion).
  - Code-made emitters with built-in textures: `NpcHitReact` (sparkles_main + smoke_main), `VehicleFX` (smoke_main + fire_main), `Crouching` (dust), `CityLife`, `GoreClient`, `Injuries` (gore drip), `FinisherClient` (dazed stars), `TurfLook`, `CrateStage`, `StreetATMs`, `Safe`, `RobbableObject`, `LevelUpVFX`.
  - Camera side, kept and reused: `Combat.CameraFX` with 26 presets (blast, blastFar, block, crashNear, finisher, finisherHeavy, finisherNear, finisherStomp, flinch, headshot, heavySwing, hitConfirm, hurt, hurtHeavy, impactNear, jump, kill, land, landHard, meleeHeavyHit, meleeHit, parry, stagger, swing, swingBlocked, swingDown) and `hitStop`. `CameraFXClient` already owns blur and ColorCorrection.
- **What reads as "not anime" today:** plain still sprites (one texture for every bullet hit), Roblox's built-in smoke and fire, soft fades in and out, no ink layer, no flash frame bigger than the body, the gun's muzzle flash a single still.

## The runtime it all goes through

Extend what exists; no parallel system ([[Shared Code Extended by Attributes]]):

- **`Combat.AnimeFX` stays the one player.** New sheets go in `AnimeFX.SHEETS`, new effects in `AnimeFX.RECIPES`. Layer fields it needs added (all optional, so the 10 recipes keep working): `frames` (sheets played in a row, for the 48-frame explosion), `fps` (sets `Lifetime` = 16 / fps, so timing is in frames), `startFrame2` (skip the warm-up frame), `width` (studs; `Size = width / 2`), `ink` (adds the black twin: same sheet, `Color` black, `LightEmission` 0, locked `Rotation`), `orient` (`VelocityPerpendicular` / `VelocityParallel` for rings and streaks), `store` (a Creator Store base template name in `ReplicatedStorage.VFX.Store`), `camera` (a `CameraFX` preset played for whoever is near), `phone` (a count multiplier, default 0.5).
- **Client-only effects** (your own muzzle, your own swing) call `AnimeFX.local(recipe, cframe, ...)`: the same recipe, no server marker. Everything other players should see keeps the server marker (`AnimeFX.at`).
- **Phones:** the 2026-12-17 tier rule (`UserInputService.PreferredInput` Touch, never `TouchEnabled`): counts x0.5, Store base layers dropped first, sheets at 128 px cells (a second, 512 px copy of each sheet), no ink twin on small hits. Caps stay: 12 gun impacts and 12 melee impacts alive, 250 studs.
- **Pooling:** muzzle flashes, tracers and bullet hits fire constantly; they reuse a pool of emitters per weapon instead of cloning (roblox-vfx `vfx-craft` §5).

## The effects, one per interaction

Each row: the interaction, where it fires today, the new effect's layers (hero = our Unreal flipbook; base = Creator Store; sub = small extras), and its camera. Sheet counts are 4 x 4, 512 px per cell for the hero, 1 sheet unless noted.

### 1. Guns (55 guns: 20 pistols, 23 auto rifles, 11 shotguns, 1 launcher; the 6 melee are in section 2)

| # | Interaction | Today | New anime effect | Camera |
|---|---|---|---|---|
| G1 | Pistol shot (muzzle) | viewmodel `FlashEmitter` + `CircleEmitter`, stills | hero **MuzzlePistol**: a 3-petal star flash, white core, orange rim, 6 frames at 30 fps, starts frame 2; sub: 2 ink streaks, a puff of grey smoke (base), 3 specks | existing recoil |
| G2 | Rifle shot (auto) | same | hero **MuzzleRifle**: a longer 4-petal cone flash, 3 variants cycled per shot so a burst never repeats; sub: a side-vent spark pair; pooled | existing |
| G3 | Shotgun shot | same | hero **MuzzleShotgun**: a wide fan of 5 flame tongues + a smoke ring pushed forward; sub: 8 pellet streaks (`VelocityParallel`) | existing + small kick |
| G4 | Silenced shot (MP5-SD, Silenced Pistol) | same | hero **MuzzleSilenced**: no flame, a pale ring of gas and a thin wisp | none |
| G5 | Tracer | `LaserBeam` (2 beams) | a hot white core beam with an orange anime edge, a 2-frame flicker texture, 10-stud streak kept | none |
| G6 | Shell eject | none | sub **Shell**: a brass glint still, thrown right and down, 0.4 s (no physics part) | none |
| G7 | Bullet hits a wall / floor | `EnvironmentImpact` spark + circle + dust | hero **HitSurface**: a spiky 4-point impact star (cel, 6 frames) + ink twin; base: dust puff and 2 to 4 debris chips tinted by the surface's colour; sub: 6 spark streaks; the bullet hole stays | `impactNear` (others' rounds) |
| G8 | Bullet hits metal (car, rail, sign) | same | **HitMetal**: the star in white-blue, 10 sparks with gravity, no dust | same |
| G9 | Bullet hits wood / glass | same | **HitWood** (splinters, brown base), **HitGlass** (shard specks, blue-white glint) | same |
| G10 | Bullet hits a body | `CharacterImpact` spark + circle | hero **HitBody**: an anime blood burst in the game's purple (Gore rule), 6 frames + ink; sub: 4 droplets (`GoreClient` keeps the marks) | `hitConfirm` (yours) |
| G11 | Headshot | label + sound | hero **HitHead**: a bigger crimson-purple crown burst, a white ring, a 1-frame white impact frame for the shooter only | `headshot` |
| G12 | Kill confirmed | `KillConfirmed` label | sub **KillPop**: a red-black ink X over the body for 0.4 s, 2 sparks | `kill` |
| G13 | Reload / dry fire / low ammo | sound | none (UI only; keeps the view clear) | none |
| G14 | RPG launch | `projectileEffect` smoke + light | hero **RocketLaunch**: a back-blast cone (orange tongues) + a ground dust ring (base); the rocket gets a flame trail sheet looping and a smoke trail (base) | small kick |
| G15 | RPG blast | `AnimeFX Blast` (Flame stand-in) | **Explosion48**, the video's 8 layers: Flash, Dome, Inner fire, Outer fire, Tongues, Ink, Specks, Smoke; 48 frames over 3 sheets; base: debris chunks + rising smoke column; sub: shock ring (mesh), wind lines, a scorch decal (6 s) | `blast` / `blastFar`, a black+white impact frame within 40 studs |

### 2. Melee (Crowbar, Knife, Baton, Baseball Bat, Fire Axe, Machete; combo x3, heavy, block, parry)

| # | Interaction | Today | New anime effect | Camera |
|---|---|---|---|---|
| M1 | Swing step 1 to 3 | Tool `Trail` (Axe, Crowbar, Baton) | hero **SwingArc**: a crescent slash laid between the blade's tip and guard every frame (the video's sword rule), white edge into the weapon's colour, 4 frames lingering; step 3 bigger and downward | `swing` / `swingDown` |
| M2 | Heavy coil (hold) | camera only | anticipation **Coil**: energy pulled in to the weapon (inward particles, a shrinking spiky ring twice) | `meleeCoil` (exists) |
| M3 | Heavy release | camera | hero **HeavyArc**: a double-width slash + wind lines | `heavySwing` |
| M4 | Melee hit (blade) | `MeleeImpact` 8-emitter rig | hero **SlashHit**: a cross-cut ink slash + purple spray burst; base: the rig's Debris + Dust; sub: crescents | `meleeHit` |
| M5 | Melee hit (blunt: bat, crowbar, baton) | same rig | hero **BluntHit**: a round anime "pow" shock with a dented ring, impact lines out; sub: dust | `meleeHit` |
| M6 | Heavy hit | rig | **HeavyHit**: BluntHit or SlashHit x1.6 + a ground crack decal + shock ring; a 0.06 s hit-stop (exists) | `meleeHeavyHit` + impact frame |
| M7 | Block | camera | **Block**: a blue-white hex shield flash on the guard side + 6 sparks | `block` |
| M8 | Parry | camera | **Parry**: a gold starburst + a ring that snaps out, 1-frame white impact frame | `parry` |
| M9 | Baton stun | stagger | **StunStars**: the existing dazed stars redrawn as an anime spinning ring of 3 stars + small lightning ticks | none |
| M10 | Knife bleed tick | `BloodParticle` | small purple drip pops (reuse HitBody, count 2) | none |
| M11 | Limb off / decapitation | `Injuries` decals + gore drip | **Sever**: a purple anime arc spray + ink streaks + a white cut flash at the joint | `finisherNear` if close |

### 3. Finishers and takedowns (13 moves + 6 ground moves)

One effect per finisher, played on its existing `Kill` frame marker (`FinisherClient`):

| # | Finisher | New anime effect |
|---|---|---|
| F1 | LIGHTS OUT | a black flash + "lights out" star burst, the screen dims for 0.2 s |
| F2 | CHARGED BACKHAND | charge sparks on the hand, then a sideways blast arc |
| F3 | CALLED SHOT | a red aim glint, then HitHead x1.5 |
| F4 | SLAP OF SHAME | a pink anime hand-shock ring + specks (comic) |
| F5 | TO THE MOON | an upward launch column of wind lines + dust ring at the feet |
| F6 | HEADBUTT x3 | three escalating BluntHit pops on the head, the last with an impact frame |
| F7 | SPARTAN KICK | a forward shock cone + the target's flight trail |
| F8 | ONE INCH PUNCH | a tiny charge then a 10x release ring (the Reversal Red rule) |
| F9 | FLICK OF DISRESPECT | a small white flick star + a big comic shock ring |
| F10 | TIMBER! | a tree-fall dust slam on landing + debris |
| F11 | SLICE AND DICE | 4 SwingArcs at 4 angles in 0.4 s + Sever |
| F12 | SPIN TO WIN | a spinning slash ring (looping sheet) round the player |
| F13 | AURA FARM | the player's aura (A3 style) + a gold sparkle column |
| F14 | Ground moves (stomp, HAMMER TIME, KNEE DROP, TAKE A SEAT, TAP DANCE, SUPERHERO LANDING) | **GroundSlam**: a cracked ground decal + dust ring + upward debris; SUPERHERO LANDING gets the big version with a shock ring |
| F15 | Tackle (police, 2026-12-19) | a dust skid trail + a BluntHit on contact |
| F16 | Cuffs / arrest close-up | a blue-red police light glint sweep over the cuffs + "BUSTED" ink pop |

### 4. Throwables, cars, world damage

| # | Interaction | Today | New anime effect | Camera |
|---|---|---|---|---|
| T1 | Grenade throw | warning decal + trail (`ThrowableWarningClient`) | the pin's spark, a thin anime trail | none |
| T2 | Grenade blast | `AnimeFX Blast` | **Explosion48** at grenade size (radius x1.2) | `blast` |
| T3 | Molotov blast and burn | `AnimeFX Blast` orange | hero **MolotovBurst** (a splash of fire tongues) then a looping **GroundFire** sheet for the burn time; base: smoke; sub: embers | `blast` small |
| T4 | Smoke grenade (CJ, Michael) | `AnimeFX Smoke` | **SmokeScreen**: cel smoke with lumpy edges and holes, looping 2 sheets, grey-green | none |
| V1 | Car tyre smoke / drift | `VehicleFX` smoke_main | **TyreSmoke**: cel white-grey puffs + a skid streak | none |
| V2 | Car damage smoke / fire | `CarHealth` smoke + fire | **EngineSmoke** (dark cel, looping) then **EngineFire** (anime flame loop) | none |
| V3 | Car explosion | `AnimeFX Blast` | **Explosion48** car size + 3 flying debris pieces (Store) + a scorch decal | `blast`, impact frame |
| V4 | Car crash (hit a wall, a car) | sound + `crashNear` | **CrashHit**: a metal spark burst + glass specks + dust ring | `crashNear` |
| V5 | Car runs over a person | sound (2026-12-20) | BluntHit + a dust skid | none |
| V6 | Nitro / boost (if driven fast) | none | sub **SpeedLines**: anime speed lines on screen edges past 90 studs/s (client, own car only) | FOV +6 |
| W1 | C4 on a vault / door | `C4Charge` emitter | **Explosion48** small + door debris + a dust wave through the doorway | `blast` |
| W2 | Glass break (store windows) | none | **GlassShatter**: shard specks + a white glint ring | none |

### 5. Crew abilities (45 characters, 34 with live abilities)

Every ability keeps its server rule; only the look changes. Each Legendary gets its own hero sheet in its colour.

| # | Character (ability) | Today | New anime effect |
|---|---|---|---|
| C1 | Arthur Morgan (Dead Eye: 4 marked shots) | `Hit` | red sepia **DeadEyeMark** over each target (a looping ring with a cross), then HitHead on each shot |
| C2 | Agent 47 (Ghost) | `Sparkles` | a barcode-white **Vanish**: the body dissolves in square specks, ink outline last |
| C3 | Trevor Philips (Rampage) | `aura` red + `Slam` | red-black **RageAura** loop (spiky, crackling edge new every frame) + **GroundSlam** red |
| C4 | Joker (laughing gas) | `Smoke` green | **LaughGas**: green-purple cel smoke loop with "HA" ink glyph specks |
| C5 | Heisenberg (blue flask) | `Flash` + `Blast` blue | **BlueBlast**: a crystal-blue Explosion48 recolour + crystal shard specks |
| C6 | Don Corleone (the offer) | `Sparkles` | a gold **Offer** ring + a rose petal spiral round the recruit |
| C7 | John Wick (dash, downs 3) | `Slash` | **DashStrike**: an afterimage trail (3 ink silhouettes) + a SlashHit on each target |
| C8 | Tony Montana (grenade volley) | `Blast` | 3 small Explosion48 + muzzle smoke |
| C9 | Kiryu Kazuma (Heat: dragon aura, throws) | `aura` blue + `Hit` | **DragonAura**: a blue flame aura loop with a dragon-head shaped flare on Heat start; throws get a blue HeavyHit |
| C10 | Lupin III (calling card) | `Card` | **CardBomb**: a pink smoke pop + 8 spinning card stills + a glint |
| C11 | Poison Ivy (Bloom: heal + root) | `Bloom` | **Bloom**: a green petal ring growing out of the ground + vine root decals under rooted enemies |
| C12 | Healers (Saul, Polly Gray, Nairobi: heal, revive) | `Heal` | **Heal**: a green cross-shaped ring rising + sparkles; **Revive**: a gold column + ring |
| C13 | Brawlers (Arthur Shelby, Harley Quinn: stun on 3rd hit) | `Hit` | BluntHit + StunStars on the 3rd |
| C14 | Denver (shove police back) | `Hit` | a push **ShockCone** + dust |
| C15 | Tommy Vercetti, Goro Majima (dash strike) | `Slash` | DashStrike in pink (Tommy) and snake-yellow (Majima) |
| C16 | Gus Fring, Jack Sparrow (invisible briefly) | `Sparkles` | Vanish in their colour; **Reappear** reversed |
| C17 | Mike Ehrmantraut, Jesse Pinkman (blind a camera) | none visible | a **CameraJam**: static glitch specks + a red X over the camera |
| C18 | The Professor, Hans Gruber (vault code) | none visible | a code glyph ring over the vault keypad |
| C19 | Tokyo, Danny Ocean, Catwoman (hidden from cameras) | none | a faint dark shimmer loop (phones: off) |
| C20 | Thomas Shelby (doubles an ATM) | none | Bank recipe x2 with a coin flip glint |
| C21 | Marv (draws police fire) | taunt | a red **Taunt** ring pulse |
| C22 | Franklin (decoy noise) | `Sparkles` decoy | a sound-wave ring loop on the decoy |
| C23 | Signature hits (every 3rd hit: BABA YAGA, SAY HELLO, 99.1%, DRAGON, SILENT, HA HA HA, CALLING CARD, DEAD EYE, AN OFFER, RAMPAGE) | `sig.fx` | each Legendary's hero sheet at hit size, with its label |
| C24 | Crew feud KO / WON / LOST | label | a team-colour burst on the KO'd member; WON = gold confetti column over the winner |
| C25 | Recruit / fire a member | stage animation | Recruit: a rarity-coloured column (Common grey, Rare blue, Epic purple, Legendary gold); Fire: a dust walk-off puff |

### 6. Robbery and world

| # | Interaction | Today | New anime effect |
|---|---|---|---|
| R1 | Rob a register / ATM / safe (each take) | `RobbableObject` `CashBurstEmitter` (coin still) | **CashPop**: a gold flash + 8 coin stills with spin (keep the game's coin) + a green "$" ink glyph |
| R2 | Bank the haul at the getaway | `AnimeFX Bank` | Bank recipe redone: gold Explosion48-style burst without fire, coin rain, ring |
| R3 | ATM rip-out (Gas2Go) | `ATMRipOut` | metal sparks + dust + CashPop |
| R4 | Safe crack open / vault door | `Safe` burst, `VaultDoor` | a gold light-blast out of the opening + dust ring |
| R5 | Laser tripped / alarm | `LaserHazard`, `AlarmEffects` lights | a red **AlarmPulse** ring on the floor + red flash over the HUD edge (client) |
| R6 | Hack / keypad / puzzle solved | GUI | a green **Solved** glyph burst on the terminal |
| R7 | Casino jackpot win | `CasinoJackpot` highlight | gold coin fountain + sparkle column |
| R8 | Gold bar / jewel picked up (carry) | highlight | a glint flash + 4 sparkles |
| R9 | Supply crate opened / dropped | none | a dust puff + item glint |
| R10 | Turf claimed | `TurfLook` (Rei's motes, light wall) | a claim **TurfBurst**: a ring in the holder's colour climbing the light wall + the tag stamp ink pop |
| R11 | Spraypaint tag | decal | a paint mist puff in the tag colour |
| R12 | Door kicked / opened by force | none | dust + wood splinters |
| R13 | Street ATM use | `StreetATMs` burst | CashPop small |

### 7. Moves, police, rewards

| # | Interaction | Today | New anime effect | Camera |
|---|---|---|---|---|
| P1 | Sprint start | none | a dust kick at the feet + 2 wind lines (own character only on phones) | none |
| P2 | Hard landing | `landHard` | **LandDust**: a cel dust ring + crack decal on big falls | `landHard` |
| P3 | Roll / dive | none | a dust skid trail | none |
| P4 | Crouch slide | `CrouchDust` | cel dust streak | none |
| P5 | Ledge climb / jump | `jump` | a tiny dust puff | `jump` |
| P6 | Get hit / low health | `hurt`, `hurtHeavy`, damage direction | HitBody on you (others see it), a red ink vignette crack at low health (client) | `hurt` |
| P7 | Death / ragdoll | `DeathScreen` | a slow-mo ink burst + dust where you fall | existing |
| P8 | Respawn | none | a white **Spawn** column + ring | none |
| W3 | Wanted star gained | `WantedHud` | a red-blue siren flash on the star + a screen-edge pulse (client) | none |
| W4 | Wanted cleared / escaped | none | a blue sparkle burst | none |
| W5 | Police siren car | `PoliceCars` lights | anime light flare cards on the light bar (red, blue, alternating) | none |
| W6 | Arrested (BUSTED) | busted screen | F16 | `finisher` |
| L1 | Level up | `LevelUpVFX` (`LevelUpBurst`, 9 parts) | **LevelUp**: a gold column of light, a ring, star specks, the number in ink; replaces `LevelUpBurst` | small FOV punch |
| L2 | Store purchase / gamepass | UI | a gold **Purchase** burst over the bought tile (UI particles) + a world sparkle on the player | none |
| L3 | Crate (gacha) open | `CrateStage` sparks + flash | rarity-coloured **CrateReveal**: Common puff, Rare blue ring, Epic purple lightning, Legendary gold column + confetti | existing |
| L4 | Weapon upgrade | UI | a forge spark burst on the weapon preview | none |
| L5 | Quest complete / kill streak | toast | a small gold star pop over the player | none |
| L6 | Equip / holster (61 weapons) | clip | a quick ink glint along the weapon on draw (own view only) | none |

## Budget and counts

- **Hero flipbooks to make in Unreal:** about 70 sheets (most effects 1 sheet; Explosion48 3; loops 2). Recolours (abilities, metal / wood hits) reuse a white sheet tinted by `Color`, so the unique sheets are about 45.
- **Upload size:** 512 px cells = 2048 px sheets; Roblox caps images at 1024, so cells are **256 px** for the upload (the video used 512 x 512 frames; same as the 2026-12-08 sheets). Phones get a 128 px-cell copy only if frame rate needs it.
- **Particles per hit:** small hits stay under 30 particles and 8 emitters; Explosion48 up to 60 emitters for 1.5 s, at most 3 alive at once (more play sound + flash only).
- **Store base packs** (checked in memory, nothing added to the place; the list and the malware finding are in the batch note, [[70 Batches/2026-12-21 Anime VFX Study and Plan|2026-12-21 Anime VFX Study and Plan]]): the clean ones are `13295712552` "Anime VFX Pack" (916 emitters; its 29 scripts only spin parts and re-emit) and `12529893220` "SUPREME HAKI PUNCH" (no scripts). Only the emitters, beams and meshes are copied in; every `LuaSourceContainer` is destroyed and the copy is checked script-free before it enters the place ([[Sound and Asset Traps]], disguised weld scripts).

## Build order (once Unreal is in)

1. Pipeline proof: one effect end to end (HitSurface), in game, PC + phone, before anything else.
2. Guns (G1 to G15): the most frequent effects; pooled; measured frame rate in a 30-attacker fight against the 2026-12-17 numbers.
3. Melee and finishers (M, F).
4. Explosions and cars (T, V, W1, W2).
5. Crew abilities (C), one Legendary at a time.
6. Robbery and world (R), moves, police, rewards (P, W, L).
Each step: capture at 4 to 6 moments close and from the player's camera (roblox-vfx `vfx-craft` §6), phone check, tests, save.

## Round 3 (2026-12-21, later): Store layers, bigger fire, gore, crates, robbery

- **Creator Store layers under ours** (picker): `ReplicatedStorage.VFX.Store`, 90 script-free emitter copies in 14 groups, harvested in memory from three vetted packs: `71206469044927` "Resources explosion" (ExplosionBase), `13295712552` "Anime VFX Pack" (HeavyPunch, Punch, SlashBase, GuardBreak, ParryBase, ParryBurst, BlockBase, Shockwave, HealRing, FireJet, CrushLines, Lightning), `12529893220` "SUPREME HAKI PUNCH" (HakiImpact). A recipe layer `store = "<Group>"` clones the group under the Unreal layer (sizes x `size/6`, `rich`: off on phones). 54 of 56 textures fetch in Play; the 2 that fail were removed. Rejected again: the `CoreTextureSystem` / `PoseLink` loader packs (81825714545401, 104982552691165, 129837626900475, 120030780551589, 119023626224662, 123067658950569).
- **Explosions 2.5x** (picker): `R.Explosion` size 1.6 to 4 (a grenade's marker 13.2 studs: about 53 wide), a smoke column (`USmokeColumn`), Store fire and rings, an 8 s scorch, a 90-stud light; `CameraFX.BLAST_REACH` 110 to 170; molotov splash 2x and its burn the tall fire loop (`UFireTall`) at 2x; car fire 2x.
- **Gore:** `UGoreSpray` (a directional spurt) on every shot / slash hit from `GoreClient`, `UGoreBurst` for a blast kill, `Decap` for a head off, `Sever` for a limb; Gore off swaps each gory recipe for a clean one (`AnimeFX.NO_GORE`).
- **Crates** (picker "Charge, burst, beam"): `CrateCharge` while it shakes, `CrateBurst` and `CrateBeam` in the best roll's colour when the lid blows, `GoldRain` and a screen flash on a Legendary, then the per-card rarity reveals.
- **Fades** (developer, mid-round: "ensure all VFX and particles fade in and out. Keep it optimised"): `AnimeFX.soften` fades every particle in over 8 % of its life and out after 75 %; once per emitter. This replaces the look rule 4 above ("full light on frame one, then a cut").
- **Robbery:** `RobberyStart` (the alarm), `LaserZap`, `VaultDoor`, `LootGrab` (deposit box, supply, gold bar, jewel), `RipOut` (ATM), `DropLoot`, `Jackpot`, `BagBanked`, plus the earlier `CashPop`, `VaultOpen`, `Solved`, `Splinters`.

## 2026-12-21 (late): 3D layers and HD
- `Combat.MeshFX` styles: `Grenade`, `RPG`, `Car`, `Pump`, `C4`, `Geyser`, `RollWind`, `Shock`; a recipe layer `{ mesh = "Style", size, life }`. Recipes `BlastRPG`, `BlastCar`, `BlastC4`, `CrouchSkid` new.
- HD sheets: `pack.py --hd <effect>` (512 px 2x2), mapped in `AnimeFX.HD`; ids go in `AnimeFX.HD_SHEETS` (empty until uploaded). [[70 Batches/2026-12-21 Straight Lines Skid Roll Fix 3D Water Explosions HD|2026-12-21 Straight Lines Skid Roll Fix 3D Water Explosions HD]]
