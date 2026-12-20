---
type: batch
tags: [batch, vfx, anime, unreal, study]
updated: 2026-12-21
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-21 Anime VFX Study Unreal Niagara|2026-12-21 Anime VFX Study Unreal Niagara]]", "YouTube DKJsMwCeQRM (transcript through the watch-youtube skill, 480p contact sheets, 1080p frames of the code screens)", "Live read of `Crimelife city .rbxl` (Studio 8918f2f9), 2026-12-21", "~/.claude/skills/roblox-vfx"]
---

# 2026-12-21 Anime VFX Study and Plan

## Asked for

Study the video (DKJsMwCeQRM, named with `/watch-youtube`) on making VFX; study the game in depth and note every particle and effect it needs; take 3D VFX from the Creator Store and combine them with our handmade VFX; an **anime** look so every interaction feels chaotic and immersive; one effect per interaction; import them into the game. Questions asked first (the developer was going to sleep). Picks: **Wait for Unreal** (Unreal is not installed: tonight is the study and the full list; the effects are built once Unreal is in), all four areas (combat, crew abilities, robbery and world, moves / police / rewards), **max chaos, phones scaled**, **Store base, ours on top**.

## What changed

Nothing in the place. The batch is the study and the plan, by the developer's pick.

- **Video studied** (9 min 2 s): transcript, 4 contact sheets every 6 s, and 1080p frames of the code screens (the explosion's `settings.json`, its 8-layer build script, the one anime material). Its pipeline and look rules are in [[Unreal Niagara VFX Pipeline]] and the first section of [[Anime VFX Plan]].
- **Game studied (live read):** an effect census (381 ParticleEmitters, 21 Trails, 7 Beams, 4 Smoke), the 57 scripts that make or play effects, `Combat.AnimeFX` (7 sheets, 10 recipes, every caller), the impact templates, the viewmodel muzzle rigs, `CameraFX`'s 26 presets, the 45 crew characters and their abilities, the 10 signature hits, the 13 finishers, the 25 heist components and the place's bloom.
- **[[Anime VFX Plan]]** (new): the look in 10 rules, what exists today, how the runtime extends `Combat.AnimeFX` (no parallel system), and **one effect per interaction**: 15 gun, 11 melee, 16 finisher / takedown, 12 throwable / car / world, 25 crew, 13 robbery, 18 moves / police / rewards rows (110 in all), with today's effect, the new layers and the camera preset for each; budget, sheet counts and the build order.
- **[[Unreal Niagara VFX Pipeline]]** (new): what the developer installs, the bake step by step (Cascade converter, the anime material, black and white filming, 4 x 4 sheets, second-frame start, loop blend, Size = width / 2), and the video's traps.
- **Engine trap** (new): free Store VFX packs hide a loader disguised as `qPerfectionWeld` ([[Sound and Asset Traps]]).

## Decisions

- **Build waits for Unreal** (developer). Claude does not install Unreal: it needs the developer's Epic sign-in and 40 to 60 GB.
- **`Combat.AnimeFX` stays the one effect player** (Claude, by [[Shared Code Extended by Attributes]]): new optional layer fields (`frames`, `fps`, `startFrame2`, `width`, `ink`, `orient`, `store`, `camera`, `phone`) so today's 10 recipes keep working; a client-only `AnimeFX.local` for your own muzzle and swing.
- **Phones by the 2026-12-17 tier rule** (`PreferredInput` Touch): counts x0.5, Store base layers dropped first, no ink twin on small hits.
- **Sheets stay 1024 px (256 px cells)**, Roblox's image limit; the video baked 512 px frames.
- **Purple stays the blood colour** in the new hits ([[Injuries and Gore]] rule).

## Asset sources

- **World:** the 7 Blender sheets in `AnimeFX.SHEETS` (2026-12-08) stay as the fallback; the coin image, `CameraFX` presets and the existing heist burst emitters are reused.
- **Creator Store (vetted in memory only, nothing added to the place):**

| Id | Name | Emitters | Scripts | Verdict |
|---|---|---|---|---|
| 13295712552 | Anime VFX Pack | 916 (231 textures, 439 beams, 964 meshes) | 29: spin parts, re-emit every second | **Usable** for base layers once scripts are stripped |
| 12529893220 | SUPREME HAKI PUNCH | 23 (10 flipbook), 13 beams | none | **Usable** (shock / haki hit base) |
| 18181615152 | VFX Anime roblox pack | 23 (8 flipbook) | 6: tweens, a fireball tool | Usable for its Flame and Orb only |
| 138274836177012, 97601146093349 | VFX Pack Effects Particles Magic Combat Anime | 281 (131 flipbook) | `qPerfectionWeld` **loader** | **Rejected**: hidden `require` by id |
| 91873959755976 | VFX Pack Anime Hit Combat | meshes only | `qPerfectionWeld` loader | **Rejected** |
| 74077094469662 | Yona VFX Pack (blood, hits, explosions, fire) | 261 (83 flipbook) | `qPerfectionWeld` loader | **Rejected** |
| 97916561734524 (+107418154852772, 76275973977127) | VFX Textures! Fire Smoke Explosion | 5 + 74 beams | `PoseLink` loader | **Rejected** |

- **Blender / Unreal:** every hero sheet, by [[Unreal Niagara VFX Pipeline]] (none made yet).

## Statement check

| Request line / statement | Result |
|---|---|
| "study this video ... /watch-youtube" | Met: transcript through the skill, plus frames of the code screens (the transcript alone misses the settings and the material) |
| "study and analyse our game in a deep manner. Take note for each particles, and vfx needed" | Met: live census and 57 scripts read; [[Anime VFX Plan]] lists every interaction with today's effect and the new one |
| "get 3d vfx from creator store and combine with our handmade vfx" | Partly: packs found and vetted (2 clean, 5 rejected as malware); combining waits for the hero sheets |
| "anime VFX ... every interaction feels chaotic and immersive" | Planned: the video's anime rules, max chaos with phones scaled |
| "Create each individually vfx for each interaction. and then import to our game" | **Not done, by the pick "Wait for Unreal"** |
| "Ask me questions now as I want to sleep" | Met: one picker round of 4 questions first |
| 2026-12-08: "I don't like the roblox particles ... anime VFX" | The plan replaces every built-in texture (smoke_main, fire_main, sparkles_main) still in use |
| 2026-12-17: "Lower effects on phones" | Phones tier written into the runtime plan |
| 2026-12-11: Store first, Blender only for what the Store lacks | Kept as Store base + our hero layer, the developer's pick |

## Verified

- All 8 entries of `AnimeFX.SHEETS` load (`AssetService:CreateEditableImageAsync`), including Explosion (held by moderation on 2026-12-09).
- The 10 Store packs' contents and scripts, read in memory and destroyed (no instance added to the place; nothing saved).
- Bloom read: Intensity 0.55, Size 30, Threshold 1.15.

## Not verified

- Nothing built, so nothing played in Play, on a phone or in a fight.
- The video's exact anime material beyond the three lines on screen (the rest is cut off in the video).

## Left open

- The developer installs Unreal Engine 5 (Epic Games Launcher, sign-in, 40 to 60 GB; plugins: Python Editor Script Plugin, Niagara, Cascade To Niagara Converter), then says go.
- `AnimeFX.RECIPES.Blast` still uses the Flame stand-in although the Explosion sheet now loads: swap it back in the first build batch (needs a look in Play).

## Links

[[Anime VFX Plan]] · [[Unreal Niagara VFX Pipeline]] · [[Sound and Asset Traps]] · [[Batch Log]] · [[Open Items]]
