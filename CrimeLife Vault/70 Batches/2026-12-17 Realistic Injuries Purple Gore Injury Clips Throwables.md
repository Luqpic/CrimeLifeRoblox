---
type: batch
tags: [batch, combat, ragdoll, gore, faces, animation, vfx, npc]
updated: 2026-12-17
sources: ["the developer's three messages, 2026-12-17: [[90 Reference/Original Prompts/Tycoon/2026-12-17 Realistic Injuries Purple Blood Limb Loss Wound Faces|prompt]]", "Blender/_skill/CrimeLife/Civilians/injury_clips.py", "tools/vfx/gore_textures.py", "tools/vfx/throw_warning_textures.py", "Art/Props/Molotov/molotov.sculta"]
---

# 2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables

## Asked for
1. "Analyse and study those ragdoll games where they simulate real injuries with purple blood. Apply those realistic ragdoll engine to our NPCs (enemies, polices and civilians). Limbs can also be cut with the right melee weapons, and you can see gunshot wounds on the people you shoot, their animated faces also react to it too." Pickers: stylised purple, cutters Machete / Fire Axe / Knife / blasts and point-blank shotguns, limbs off alive or dead, per-limb injuries, full pain faces, spurts / drips / pools / splats, every NPC incl. the crew, a Gore setting on by default, Claude saves; the note "Apply for finishers too."
2. Mid-batch: "Add any injured animation to ensure the injury transition becomes seamless and consider situations where you cut their hands that holds weapons or both legs where they can't walk ... Get creative and explore possibilities, then create animations for that."
3. Mid-batch: "improve the VFX for the projectile warning, the player should be flinged from the explosion while ragdolled, use a low poly grenade or molotov from creator store but if you can't find, sculpt using sculta".

## What changed
**Study** (Hyper Realistic Ragdoll: no health bar, each body part hurt, a shot leg limps, a broken leg crawls, a broken arm hangs, a head hit faints; MEAT System: slicing; Roblox ratings: heavy *unrealistic* blood is Mild, bodies "with blood and wounds" count as realistic violence, graphic dismemberment is Restricted 18+): [[Injury Ragdoll Study]].

**Injuries** (`ServerScriptService.Enemy.Scripts.Injuries`, new; [[Injuries and Gore]]). Every NPC hit, per ray from `ShotResolver.applyDamage`, plus `explode` (blasts) and the finishers (`Injuries.finish`):
- a wound decal where the round met the outermost surface (a coat, a vest: layered clothes covered the skin wounds), a hole for a shot, a slash for a blade, a bruise for blunt; a shotgun up to 3; drips; at most 10 a body;
- per-limb hurt (damage / MaxHealth x 1.6, 1 = ruined): a hurt leg limps (every walk speed written x the limp), a ruined or broken leg drops it to the crawl for good (Maimed); a hurt arm spoils the aim (`AimPenalty`, EnemyAI); a ruined or broken gun arm drops the gun (`Disarmed`, EnemyAI never fires) and the AI runs (`Fleeing`, 7 s) then collapses; bats, crowbars and batons (`BreaksBones`) let the elbow or knee go (the limb hangs); a heavy head hit dazes;
- limbs cut (`SeversLimbs`: Machete 1, Fire Axe 1.25, Knife 0.6) at the joint above the part hit once the limb's hurt reaches 0.75 / power, alive or dead; any killing blade blow may take it; a shotgun kill within 7 studs tears it; a close blast kill tears one or two; one cut per swing; never the head, never a crew member's limb alive; clean purple caps both sides (stylised, no bone); the body side spurts;
- a limb lost alive: a leg collapses it (a real ragdoll fall into the crawl), an arm disarms it only if it was the gun hand, then it runs; a Maimed body bleeds out after 25 s (the kill is the attacker's);
- civilians hold a torso or leg wound with the hand on that side (IKControl);
- healed back to full: hurt, limp, broken bones and wounds go.

**Purple blood** (`StarterPlayerScripts.GoreClient`, new): spurts out of the wound and out the far side of a shot, splats on the wall behind and the floor below, a pool spreading under every NPC body and stump once still; at most 40 marks a screen, fading after 30 s. The knife's red `BloodParticle` is purple now.

**Gore setting** (picker "on by default"): the GORE button beside SOUND CREDITS on your own player card (`PlayerCardController`), saved in the profile (`goreOff`, `Persistence.Scripts.GoreSetting`, remote `SetGore` checked and rate-limited). Off: every Gore-tagged wound, cap and bleeding emitter hidden on that screen, marks cleared, and each cut limb piece held where it sat on the body (CutFrom / CutOffset), so limbs never come off.

**Faces** (`Crew.Faces`): the hit's wince is a real grimace; a big hit (20 % of its health) or a lost limb screams; a lasting pained face under half health, down or with a hurt limb; terror when a limb is lost, maimed, running disarmed or being finished; the dead face (eyes half shut, jaw slack) on every NPC body.

**Injury clips** (Route C, `animate-roblox-characters`, `Blender/_skill/CrimeLife/Civilians/injury_clips.py` on `Injury_work.blend`; GIFs in `Civilians/gif/`; Combat.Clips `Inj*`):
- ArmLossR / L (upper body, 1 s): the jolt off the cut, curled over it with the free hand up guarding, the hand to the back of the bowed head in horror, a glance back; ends on MaimedRun's first pose.
- MaimedRunR / L (upper body loop, 0.8 s): hunched and turned to shield the hurt side, the dead arm swinging behind, the free arm pumping, the head glancing back (over the AI's run legs).
- LimpR / L (legs and hips loop, 0.67 s): a short dip onto the hurt leg, a long stance on the good one; played at the body's speed / 3.6 while it moves.
- DragCrawl (full loop, 1.5 s): no legs: dragged by the arms, legs dead. ArmlessWorm (full loop, 1.3 s): no arms: knees drawn up, a push.
- BleedOut (full, 1.8 s): from the crawl's first pose, a last weak reach, the head down on its cheek, a last breath; then the death.
- Downed plays `CrawlClip` (DragCrawl or ArmlessWorm) and `Downed.restyle` swaps the crawl live when the second leg goes.

**Throwables** (`Enemy.Scripts.Throwables`, `StarterPlayerScripts.ThrowableWarningClient` new): the thrown thing is Combat.ThrowableModels' Grenade (a Creator Store frag mesh) or Molotov (Sculta, a burning rag), tumbling, with a streak; the grenade lies where it lands through its fuse, blinking faster. The warning (was a flat neon disc) is a marker each client draws: a hazard ring turning faster, a fill reaching the rim at the blast, a pulsing light, a warning sign (a flame for a molotov) over it seen through walls; the molotov's fire patch a flickering orange ring.

**Players thrown by blasts** (`RagdollController.push`, `StarterPlayerScripts.RagdollPushClient` new, remote `RagdollPush`): a player's ragdoll keeps the player's own physics (keepOwner), so the server's velocity writes never showed. The push now goes to the player's own client, which applies it once limp. `ShotResolver.flingRagdoll` and `stagger`'s push go through it. The grenade pushes up as well as out (`GRENADE_LIFT` 0.9, weaker at the rim).

## Decisions
- Picker answers above ([[Weapon and Combat Decisions]]).
- Claude's calls: SEVER_AT 0.75 (0.6 took an 85-health smuggler's arm in one machete chop); the head is never cut; crew lose no limb alive (their revive would bring them back short of one); a lost off-hand arm keeps the gun; no hand clutches a stump (any hand across the chest sinks the R15 forearm 0.19-0.34 studs into it, searched and baked; the free hand guards in front of the face or goes to the head instead), so the IK hold uses the wound's own side only; losing a leg is a physics ragdoll fall, not a clip; a Maimed body bleeds out after 25 s, credited to the attacker.
- Mid-batch (prompt 3): "sculta" read first as Studio's mesh generator (a generated molotov, 135023356668569, unused); then the repo showed Sculta is the developer's modelling tool (`Art/Cars/Sculta`), so the molotov was remade there and the generated one dropped.

## Asset sources
- Wound, slash, splat, pool, drop, spray and stump textures: drawn (`tools/vfx/gore_textures.py`), 7 uploads, ids in `tools/vfx/gore/asset-ids.md`.
- Warning ring, fill, warning sign, flame: drawn (`tools/vfx/throw_warning_textures.py`), 4 uploads, `tools/vfx/throw/asset-ids.md`.
- Grenade: Creator Store 77128131305240 ("MESH-grenade", the mesh 431532852 + texture 431532899), stripped to its MeshPart: its `LightConfig` Script was a disguised backdoor (a `MarketplaceService.GetProductInfo` reach, a `JobId ~= ''` live-server check, byte-encoding helpers) and never ran (review folder). Rejected: "Brutal Grenade" 5129436092 (an old gear with 5 scripts), the Creator Store "Molotov Cocktail" 137274973509234 (a procedural generator's wireframe and a hidden "OOF!" mesh).
- Molotov: Sculta (`Art/Props/Molotov/molotov.sculta`, 8-sided bottle and a rag), uploaded as a group Model 128108358948431 (`Art/Props/upload_props.py`, `Art/Props/ids.json`), colours and the flame set in Studio.
- 9 animation clips: Blender (Route C), uploaded to group 4998611 as `Player_Inj*` (ids in `Blender/_enemies/ids.json` and Combat.Clips).

## Statement check
- "Analyse and study those ragdoll games": [[Injury Ragdoll Study]]; its per-part damage, limp, crawl, hanging arm and daze are in.
- "purple blood": every blood effect purple, the knife's red bleed included. Met.
- "Apply ... to our NPCs (enemies, polices and civilians)": the one hit path every NPC takes (crew and robbery workers too, picker). Met; players untouched.
- "Limbs can also be cut with the right melee weapons": Machete, Fire Axe, Knife; blasts and point-blank shotguns. Met, measured live.
- "see gunshot wounds on the people you shoot": a wound on the outermost surface, seen on screen. Met.
- "their animated faces also react": scream, grimace, lasting pain, terror, dead face, read off a civilian's FaceControls live. Met.
- "Apply for finishers too": a finisher's blow wounds and a blade may take a limb; the victim's face shows terror. Met (called directly; not seen inside a real finisher on screen).
- "injury transition becomes seamless ... cut their hands that holds weapons or both legs where they can't walk": ArmLoss into MaimedRun, the gun dropped only from the gun hand, a ragdoll fall into the crawl, DragCrawl when both legs go, BleedOut from the crawl. Met.
- "improve the VFX for the projectile warning": the new ring, fill, light, icon and streak. Met (seen in Play).
- "the player should be flinged from the explosion while ragdolled": measured: 0.9 studs before, 12.7 studs and 2.8 up after. Met.
- "use a low poly grenade or molotov from creator store but if you can't find, sculpt using sculta": grenade from the store, molotov in Sculta. Met.
- [[Content Maturity Rules]]: asked first (picker), stylised; the label is the developer's step.
- [[GUI Rules]]: the GORE button splits the card's bottom row, no new frame.

## Verified
- Tests: `Injuries_Test` 11 / 11 (every mutant caught: SEVER_AT, LIMP_MAX, SHOTGUN_WOUNDS, AIM_PENALTY); the city suite 511 / 511 twice from a temporary Script in Play (the last after every change).
- Live, through the real `ShotResolver` on gang NPCs: 3 AK leg shots = 3 wounds, leg hurt 0.56; a machete cut an arm on the second chop (the gun stayed in the cut hand on the floor); a bat broke the gun arm, the NPC dropped the gun and ran 40 studs in 3 s; an axe one cut per swing; a civilian held its wound (IKControl on); 10 machete finishes made 10 slashes and 4 cuts; an RPG kill tore off 2 limbs.
- Clips live: ArmLossR plays, MaimedRunR at 1.9 s at 15 studs/s, collapse into the crawl at 9.9 s with the run stopped; the second leg swapped the crawl to DragCrawl at 1.43 studs/s; BleedOut played and the NPC died after it; all 9 clips load (0.67 to 1.77 s).
- Faces on the client: scream (jaw 1.0) on a 35-damage hit, hurt pose after, dead face 0.06 s after death.
- Gore setting through the real remote: off hid 5 / 5 decals and 4 / 4 caps, cleared the marks, held the cut arm on the shoulder (seen); on restored all (a first run left them hidden: the weak-table trap below).
- Throwables: the warning drawn (seen), its icon read back (88 px, loaded); the molotov's rag 0.41 studs from the bottle in flight; the grenade threw a player 12.7 studs and 2.8 up.
- Blender: every clip's FINAL audit clean; limps' treadmill drift 0.00002 / 0.011 studs; GIFs for all 9.

## Not verified
- Not played by a person on PC or phone; nothing seen in a two-player server (another player's gore setting, another player's view of a fling).
- A real finisher on screen with a blade cutting; ArmlessWorm and the limp seen live on screen (both verified as playing tracks only).
- Performance under a large fight (40 marks a screen cap, 10 wounds a body; not measured).
- The 4 s corpse linger (an older setting) removes bodies, cut limbs and caps quickly; pools stay 30 s.

## Left open
- The maturity questionnaire: blood (unrealistic, heavy), violence with wounds and dismemberment (stylised): the developer's step before publishing.
- The unused generated molotov stays in the developer's inventory (asset 135023356668569).
- Body-check leftovers accepted: DragCrawl's and BleedOut's elbow crease 0.11 (as CivCrawl), ArmlessWorm's thighs brushing 0.13 for a few frames, BleedOut 0.10.

## Links
[[Injuries and Gore]] · [[Ragdoll]] · [[Enemies and Spawner]] · [[Melee]] · [[Weapons and Blaster]] · [[Civilians]] · [[Player Card]] · [[Persistence and Saves]] · [[Animation Skill and Blender MCP]] · [[Weapon and Combat Decisions]] · [[Content Maturity Rules]]
