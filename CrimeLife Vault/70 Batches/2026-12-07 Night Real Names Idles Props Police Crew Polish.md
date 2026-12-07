---
type: batch
tags: [batch, crew, animation, police, props, crate, tycoon]
updated: 2026-12-08
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-07 Night Real Icons Animations Props Police Crew Polish|2026-12-07 Night Real Icons Animations Props Police Crew Polish (prompt)]]", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.Crew.Config.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.Crew.CrewAbilities.luau", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.HeldProps.luau", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.Crew.Portrait.luau", "Blender/_skill/CrimeLife/Civilians/crew_idle_clips.py"]
---

# 2026-12-07 Night Real Names Idles Props Police Crew Polish

Place: the local file `Roblox Games/Crimelife city.rbxl`, **saved by Claude after each verified part** (the developer's "Save after each part" pick). NOT published.

## Asked for
Seven lines, overnight, with the developer asleep after two picker rounds:
- all 35 crew as real TV, film and game criminals;
- an idle for every crew member;
- a signature ability with VFX for each Legendary;
- props in the animations;
- crew polish;
- the civilian run as the player's sprint;
- police animation sets.

Three more messages arrived mid-batch about the looks: 1:1 with the fictional selves, the most fitting shirt and pants in a cartoon style, and the skin matching between head and hands. Verbatim and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-07 Night Real Icons Animations Props Police Crew Polish|2026-12-07 Night Real Icons Animations Props Police Crew Polish (prompt)]].

## What changed

### 1. The roster: 35 real names ([[Crew]])
- **Names:** every character in `Crew.Config.CHARACTERS` carries its real name, per the developer's 35 list. Homage names come later.
  - **Common:** Lamar, Denver, Badger, Harry, Skinny Pete, Ryder, Fredo, Marv.
  - **Rare:** Jesse Pinkman, Arthur Shelby, Franklin, Saul Goodman, Berlin, Big Smoke, Tokyo, Niko Bellic.
  - **Epic:** Michael De Santa, Tommy Vercetti, The Professor, Tony Soprano, CJ, Gus Fring, Harley Quinn, Thomas Shelby, Danny Ocean, Dom Toretto, Jack Sparrow.
  - **Legendary:** Arthur Morgan, Agent 47, Trevor Philips, Joker, Heisenberg, Don Corleone, John Wick, Tony Montana.
  - **Keys did not change** (`Rookie` is Lamar, `Goldie` is Agent 47), so saved rosters need no remap.
- **Looks:** 26 new looks in `Config.LOOKS`, all Avatar Shop items.
  - Picked by name search and thumbnail contact sheets (the scratchpad `looks.py`), then checked on the rig in the admin CREW grid and in close line-ups.
  - Fixes after the developer's look messages:
    - Jesse Pinkman: hoodie, beanie and baggy jeans.
    - CJ: a white ribbed tank and blue jeans.
    - Thomas Shelby: no hair, which hid the Peaky Blinders flat cap.
    - Dom Toretto: skin 6 to 4 (6 read orange on the bare arms).
- **Skin on the head** (the developer: "ensure the skin tone matches with their heads, and hands"):
  - Every crew head stayed the template's light orange whatever the skin. The visible head is the template's block head welded over the mesh head (`Head.ClassicHead`, with the face), and `ApplyDescription` doesn't colour it.
  - `CrewService.dress` now paints `ClassicHead` with the look's skin.
  - All 35 shirts were checked on the mannequin: none paints skin, so bare hands show the character's own skin.

### 2. The Legendary eight: signature abilities ([[Crew]])
`Crew.CrewAbilities`, each under its own key. The VFX are made in code (parts, a ParticleEmitter, an Explosion, a Highlight, Fire, lights); the sounds come from the Creator Store, Roblox's library and the game. Tuning is in `CrewAbilities.TUNING`.

| Character | Ability | What it does | Cooldown |
|---|---|---|---|
| Joker (`Jester`) | Laughing gas | A canister lobbed at the target; everyone hostile in the green cloud (radius 14) is stunned and can't shoot for 4 s | 30 s |
| Heisenberg (`Chemist`) | Blue flask | A chemical blast: 40 damage and a 1.5 s stun, radius 10 | 25 s |
| Don Corleone (`TheDon`) | The offer | The nearest gang member fighting him joins the crew for 15 s | 45 s |
| John Wick (`BabaYaga`) | Dash | Dashes through up to 3 hostiles and downs them | 30 s |
| Tony Montana (`BigTony`) | Little friend | 4 grenades, 30 damage each with a push, radius 9 | 25 s |
| Trevor Philips (`Titan`) | Rampage | A ground slam, then 8 s of red rage: 2x damage, nearby hostiles pushed off | 35 s |
| Agent 47 (`Goldie`) | Ghost | While you're wanted with police near, you and he are unseen by police and cameras for 10 s | 60 s |
| Arthur Morgan (`TheBoss`) | Dead Eye | Marks up to 4 hostiles in sight, then a 3x shot at each that never misses | 30 s |

Each ability also posts a crew news line ("Jester: why so serious?").

**Hooks:**
- The ghost is the character's `Ghosted` attribute. `Movement.Stealth.noticeRange` returns 0 for it, and cameras use the existing `CameraHidden`.
- The Boss's old rally, which no character had any more, is removed (`rallyAt`, `RALLY_*` and its `GOLD` colour).
- The double ATM and robbery share moved from Goldie to Thomas Shelby (`RosterService`, by key `RazorTom`).

### 3. Crew idles ([[Crew]])
- **Idles:** `Config.IDLE` gives each of the 35 an idle from Roblox's own 18 avatar animation packs, which play in any experience. Each was picked on a crew rig in side-by-side line-ups. Examples:
  - Werewolf for Trevor;
  - Pirate for Jack Sparrow;
  - Elder for the Don;
  - Ninja for John Wick.
- **Playback:**
  - Members play their idle through EnemyAI's `AnimIdle` attribute.
  - The crate reveal, the crew menu line-up and the admin viewer play it through `Config.idleAnimation`.
- **Relaxed:** a calm member standing still puts its gun away (`EnemyAI:setHolstered`; the Hold clip fades so the idle shows) and draws it the moment it moves or fights (`CrewService` `relax`, `RELAX_AFTER` 1.5 s).
- **Prop idles** (Route C: Blender `crew_idle_clips.py`, arm layers looped over the idle, uploaded):

  | Who | Prop | Clip |
  |---|---|---|
  | Tony Montana | Counts a cash stack | `124016184747627` |
  | Thomas Shelby | Flips a coin (a `Coin` Motor6D flies it 2 studs up and back) | `84730596679991` |
  | Danny Ocean | Cuts a deck of cards | `91526035001411` |
  | Heisenberg | Lifts a blue flask to the eye | `100335728267416` |
  | Saul Goodman, The Professor | Read a phone (the civilians' DeviceBrowse) | `115684067438169` |

  `Config.PROP_IDLE` holds them; the grips were measured on the clip in Studio.

### 4. The player's sprint ([[Character Movement and Animation]])
- `PlayerMovement.Animations.Sprint` is the civilians' run, `136801098480203`.
- `SprintLegs` is its legs-only copy, `123002738490403`, uploaded to the group. It plays at Action4 under a held tool.
- It plays at the civilians' own speed ratio (`BaseSpeed.Sprint` 19), so 2x at the 38 studs/s sprint. A feet-true rate would have been 3.7x, about 10 steps a second.

### 5. Police and Armed Police sets ([[Police and Wanted]])
- **Template clips:** EnemyAI reads per-template attributes (extended by attribute, no code per template):
  - `AnimIdle`, `AnimWalk`, `AnimRun`;
  - `AnimHit` (comma-separated; played on a flinch);
  - `Holster`.

  | Template | Idle | Walk and run | Hit clips |
  |---|---|---|---|
  | `Police` | Superhero, `616111295` | Rthro, `2510202577` / `2510198475` | `85933268132047`, `126077796148090`, `133193844201567` |
  | `Armed Police` | Knight, `657595757` | Knight, `657552124` / `657564596` | the same three |

- **Holster:** Police (`Holster`) patrol with the gun away and draw it when they chase.
- **Unchanged:**
  - shoot and reload stay the weapons' clips;
  - cuffing stays the Arrests clip;
  - the death stays the ragdoll (see Decisions).

### 6. Props in the animations ([[Robbery Prompts]], [[Police and Wanted]])
- **`ReplicatedStorage.HeldProps`:** seven prop models built from parts (cartoon SmoothPlastic, every part welded): Cash, IdCard, C4, Phone, Notepad, Radio, Flashlight. Each has a grip measured on its clip; the module adds `attach` and `clear`.
- **Robbing** (the client asks through `HeldPropsServer`: a known robbery prop or nil, a live character, rate limited; everyone sees the prop):
  - cash at registers;
  - the ID card, then cash, at ATMs;
  - the C4 on the kneel;
  - a phone on a hack;
  - slot machines (Crack Open) pried and scooped like a register, with the cash;
  - a correct safe code: a 1.6 s cash scoop.
- **Police:**
  - the radio at the mouth on the radio emote and the backup call (gun away for the call);
  - the ticket notepad (holstered Police only);
  - the flashlight on the patrol look-around;
  - the handcuffs were already there (Arrests).
- **Crew idles:** see 3.
- **Civilians:** verify only. They already carry coffee, bags, handbags, umbrellas, a phone and a newspaper (`ServerStorage.CivilianProps`).

### 7. Crew polish ([[Crew]], [[Admin Panel]])
- **Shared helper `ReplicatedStorage.Crew.Portrait`:** look, copy, aim, animate and fill a ViewportFrame. The crate, the crew menu and the admin CREW tab all go through it.
- **Crate reveal** (`Gacha.CrateStage`, `CrateGui.CrateController`):
  - **Hero step:** after a single roll, or a ten whose best is Epic or better, the recruit rises 5.5 studs onto the pedestal playing its own idle and prop. With it:
    - the tier light;
    - the tier-coloured sparks and flash;
    - a tier sting (APM Music on the Creator Store: Common `9039712090`, Rare `9039712094`, Epic `9045298695`, Legendary `9045751375`);
    - shake and a coin rain for a Legendary.
  - **Panels:** the reveal card shows the animated character; the ten grid shows still busts.
- **Follow and fights** (`CrewService`):
  - The prop goes away the moment a member sets off: 0.6 to 0.7 s after the owner moves, down from over a second waiting for the walk clip.
  - In a fight: the gun is out, the props are gone, and the fire clips play over the member's own idle.
- **Crew menu** (`CrewGui.CrewController`, `UI.Panels`, `Crew.CrewStage`):
  - round 3D busts in the five slot cards and the picker tiles;
  - `CrewFightGui` (how-to card, turf card) steps aside for every menu;
  - the line-up's `>` / `<` arrows hide while the picker covers the line-up;
  - the line-up lamps were softened (key 2.2 to 1.4, top 4 to 2.2): a white suit burnt out to a glow.
- **New `StarterPlayerScripts.CrewFade`:** your own crew member that covers a twelfth or more of your character on screen, nearer the camera, fades to 0.7 for you only (`LocalTransparencyModifier`), and its name plate hides. Both come back as it steps aside.
- **TenReveal heading:** "TEN ROLLS" is centred; it sat under the RECRUITS banner.
- **Audit:**
  - The session log has no crew, crate or prop errors. The sound failures are the known water footstep ids (Open Items).
  - No debug prints or `_G` use in the crew, crate and prop scripts.
  - A stale `_G.__ogSaved` (46 parts, all at their saved values) was cleared.
  - `Crew_Test` gained the Portrait case.

### Tests
- New:
  - `PoliceAnims_Test` (template attributes, `setHolstered` restores each part);
  - `HeldProps_Test`;
  - `Crew_Test` cases for idles, the prop table and Portrait.
- City: 456 to 463.

## Decisions
Claude's calls to confirm, also in [[CrimeLife Tycoon Decisions]] and [[Enemy and World Decisions]]:
- **Keys kept, names changed:** saved rosters keep working, and the homage rename later is a data edit.
- **Agent 47 took Goldie's Legendary slot; Thomas Shelby took Goldie's money passive.** The Boss's rally is gone: Arthur Morgan has Dead Eye.
- **Idles come from Roblox's own packs**, which play in any experience. Prop idles are Route C layers over them.
- **Police death is the ragdoll:** a dead Humanoid's Animator stops, so a death clip never plays (trap below).
- **Crack Open uses the register clip and cash.** The hack uses a phone. The flashlight shows only on the patrol look-around (the city has no night). The radio is in the right hand with the gun away. The notepad is for holstered Police only. Spamming the prop remote ends with no prop.
- **The safe's cash scoop lasts 1.6 s.**
- **The hero step runs only for single rolls, and for tens with an Epic or better best.** A ten of Commons doesn't stop on a pedestal.
- **The APM stings,** one per tier.
- **The stage card keeps letters:** a ViewportFrame draws nothing in that SurfaceGui (trap below). The 3D character shows on the pedestal and in the reveal panel instead.
- **CrewFightGui steps aside for every menu,** not only the crew menu.
- **CrewFade:** your own crew only, only while it covers you, and the plate goes with it.

## Asset sources
- **World:**
  - the civilians' run and DeviceBrowse clips;
  - the civilians' phone;
  - the heists' C4 and Explosion sound;
  - the cars' whoosh;
  - the game's ding;
  - the Arrests handcuffs;
  - Roblox's look-around idle (`507766666`).
- **Avatar Shop:** the 26 new looks and the four look fixes (ids in `Config.LOOKS`).
- **Roblox animation packs:** the 35 crew idles, and the police and armed police idle, walk and run.
- **Creator Store and Roblox library:**
  - "Evil Laugh" `1601659619`;
  - "Slow Heartbeat" `176554627`;
  - Pro Sound Effects "Glass Break 1" `9114590297`;
  - the four APM stings.
- **Blender (Route C):** CrewCountCash, CrewCoinFlip, CrewCards, CrewFlask (`Blender/_skill/CrimeLife/Civilians/crew_idle_clips.py`), and the SprintLegs copy (keyframes from the civilian run).
- **Made in Studio:** the seven HeldProps models; every ability VFX.

## Statement check
- "switch all the crew into real tv show, movies and game criminals": all 35, the developer's list.
- "Add an animation for all idles of the crew": 35 of 35, plus 6 prop layers.
- "Each legendary have their own special abilities with VFX": 8 of 8, each fired live (below).
- "Add props to animation such as cash to robbing registers, id cards to atms": both, plus C4, phone, safe and slot cash, the police props and the crew props.
- "Polish up the crew module": the four picked areas (crate reveal, follow and fights, crew menu, audit).
- "Remake the sprinting animation of the player, I like the civilian's runs": done, with a legs copy under a held tool.
- "Police force all have their own respective animations (idle, shoot, run, ect.)": idle, walk, run and hit per template, plus the holster. Shoot, reload and cuffing kept their existing clips, and the death stays the ragdoll.
- "ensure they look as 1:1 to their fictional self ... No awkward designs", "the most accurate or appropiate shirt and pants ... cartoon like", "the skin tone matches with their heads, and hands": the line-up screenshots, the four fixes and the head paint. The developer's own look is the real test (Left open).
- [[Common Sense Completeness]]:
  - props go away on the move and in fights;
  - the busts show wherever names show;
  - the fade keeps your own character visible;
  - the arrows stay off the picker;
  - the hint stays off menus.
- [[Phones First and Keep Optimised]]:
  - one animated copy per screen, still busts elsewhere;
  - CrewFade works on the screen box, so it fits any screen size;
  - NOT seen in a phone emulator.

## Verified
- **Abilities**, fired live through a temporary server Script with real police and gang NPCs:
  - Joker stunned a foe;
  - Heisenberg left a foe at 60/100 and stunned;
  - Tony Montana left one at 10/100;
  - John Wick downed 3 of 3;
  - Arthur Morgan marked 3 of 3 and hit each (88/100);
  - Trevor went from 4 to 8 damage with fire and a red outline, and back after 8 s;
  - the Don converted a gang member to faction Crew, no longer hostile to its owner, and back after 15 s;
  - Agent 47 set `Ghosted` with notice 0 and `CameraHidden`, and cleared both after 10 s.
- **Looks:** all 35 built with every accessory and no warnings, viewed in the admin grid and close line-ups. The head colour fix is visible on the darker-skinned characters.
- **Idles and props:**
  - The props hold whole in the hand (coin, flask, cards, cash, two phones).
  - The coin flies about 2 studs and lands flat (up axis 0.99).
  - The props clear on the move; the gun is hidden while relaxed (0 of 6 parts) and back while moving (5 of 6).
- **Sprint:** the civilian run at 1.9x and 38 studs/s, full weight; with a tool out, the legs copy at Action4 in step.
- **Police:**
  - Patrol officers walk with the gun hidden (5/5 parts), their own walk at full weight and three hit clips loaded. They draw when chasing and holster when calm.
  - The radio, notepad and flashlight appear on their emotes.
- **Robbery props:** a register hold shows cash; an ATM hold shows the card, then cash, and the prop goes on release. The remote refuses other names and clears on nil.
- **Crate:**
  - A real free roll: the recruit rose at 1.7 s, then the reveal card showed Skinny Pete in 3D playing his own idle.
  - The ten grid showed 10 busts. A forced Epic ten cleared the cards before the hero.
  - Legendary (Heisenberg, gold) and Rare (blue) heroes were seen.
- **Crew menu:**
  - busts in the slot cards and picker tiles (3 of 3);
  - the arrows hidden while the picker is up and back after BACK;
  - the hint off-screen and not interactable under the menu, back after closing;
  - the line-up lamps compared before and after by screenshot.
- **CrewFade:** Heisenberg, covering 24 % of the player's box, faded to 0.70 with his plate off. The others stayed solid; all three were back solid with plates after the player walked aside.
- **Suites:** city 463 / 463; heist `RunAll` 788 / 0.
  - Earlier heist runs failed one different real-time timing test each time (lights fade, UI slide, supply timer), then passed on rerun.
  - A run from inside a Script also fails the tests that read `Source`.
- **Mirrors:** all 24 changed or new script mirrors match the saved place byte for byte (`tools/rbxl_sources.py`, a compare of every mirror).

## Not verified
- Phone, tablet and pad: Claude can't switch the device emulator.
- The ViewportFrame bust on the stage card: it draws nothing there, so letters stay.
- Gamepad navigation of the new busts and tiles.
- Another player's crew under CrewFade (a solo Play only).
- The legs copy under every weapon class: only the crowbar was checked.

## Left open
- The developer's look at all 35 faces and outfits, the eight abilities, the idles, the sprint and the police sets.
- Homage names, when the developer asks: a data edit of `name` in `Config.CHARACTERS`.
- The flaky heist timing tests (a different one fails now and then).
- The stale quest mirrors in `CityScripts` (the scripts were quarantined in B7) and the space-padded mirror file names: older than this batch.

## Links
[[Crew]] · [[Police and Wanted]] · [[Character Movement and Animation]] · [[Robbery Prompts]] · [[Admin Panel]] · [[CrimeLife Tycoon Decisions]] · [[Enemy and World Decisions]] · [[Billboard and World GUI Traps]] · [[Physics and Character Traps]] · [[Unit Test Runner]] · [[Animation Skill and Blender MCP]]
