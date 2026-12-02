---
type: reference
tags: [prompt, original, tycoon, animation]
updated: 2026-12-02
sources: ["The developer's message, 2026-12-02 (evening, after the combat feel batch and the strafe correction)"]
---

# 2026-12-02 Sprint and Weapon Animations Remake

Verbatim:

> Actually I want to remake the sprint animation, alongside with all teh weaponary animations  (equip, hold, draw out (aim) fire, reload) for each gun category.
> Please do consider the rules that was mentioned to make the "finish off" animations (the roblox aniamtion quality audit)

The rules referred to: the "Roblox Animation Quality Audit" brief in [[2026-12-02 Rework Finisher and Dazed With Animation Skill]] (anatomical shoulders, elbows and wrists; no limb or body clipping; whole-body weight and intention; anticipation, follow-through, no linear interpolation; inspect the real rig; QC of every key from front, side and three-quarter; "Prioritise believable biomechanics and clean joint articulation over simply achieving the intended pose"), and the round 3 tooling and limits in [[Animation Skill and Blender MCP]].

Found before asking (live read): gun categories Pistol (20), AutoRifle (23), Shotgun (11), Launcher (1, the RPG), plus Melee (6). Every gun's third-person clips are Roblox Laser Tag template kits: rifle kit Idle 6170771161, Shoot 6170777118, Reload 6170781695; pistol kit Idle 6170792878, Shoot 6170800119, Reload 6170804621 (`Tool.Animations`, played by `Blaster.Scripts.CharacterAnimationController` at CombatAction). No equip clip (the draw is code: OBT's slot-1 back holster and hip draw, `Weapons.Scripts.BackHolster`); no aim clip (aim = camera zoom and the head lean). Sprint = OBT's `Sprint` clip in `PlayerMovement.Animations`; with a tool out the legs layer plays under the gun's hold. First person is procedural code (`WeaponViewmodelMotion`).

Picker answers (two rounds):
- Route: "Skill in Blender (Route C)" (animate-roblox-characters, the finisher audit tools).
- View: "Third person only" (first person keeps the procedural viewmodel).
- Sprint: "Unarmed + one per gun category" (5 clips: the empty-handed sprint and an armed sprint per category, gun carried low across the body).
- Equip source: "Keep the current rule" (slot 1 off the back, the rest from the hip); then "Back + hip per category" (8 equip clips).
- Review: "One category first": AutoRifle (equip back, equip hip, hold, aim, fire, reload, armed sprint) plus the unarmed sprint as GIFs from front, side and three-quarter; the developer's notes then carry to Pistol, Shotgun and Launcher.
- Upload: "Yes, upload after approval" (new ids to the SolarArc Studios group 4998611, then wired).
- Saving: "Yes, save the local file" after each finished part; never publish.
Claude's defaults (not asked): guns only (the request says "each gun category"; melee keeps its OBT sword clips); one representative gun per category for the hand placement (AutoRifle AK47, Pistol Glock 17, Shotgun Remington 870, Launcher RPG); pump shotguns get a fire clip with the pump rack.

Third round (after Claude measured the guns, 2026-12-02): the long guns are bigger than the character (AK47 6.87 studs, Remington 870 7.06, RPG 8.50 on a 5.3-stud Offender; butt 2.58 / 2.88 / 2.60 studs behind the grip against an arm that reaches 1.66 studs shoulder to wrist; Glock 17 1.80, 0.65). Picker: "Keep sizes, shoulder anyway" (the stock passing through the right shoulder is accepted; every other audit rule stands). Found while planning: with the right hand on the grip the left hand reaches at most about 0.4 to 0.5 studs ahead of it, so on the long guns the left hand cups the magazine well, not the handguard.

Fourth round (after Claude fixed the clip test and searched about 300 rifle stances, 2026-12-02): the audit helper had counted the gun's meshes as part of the right hand (they hang on that bone), which inflated the arm clipping; with body-only geometry the mesh audit's floor for any two-handed long-gun hold is about 0.15 studs of right forearm in the chest and about 0.1 of left forearm against the right hand (finisher limit 0.06). Pickers: "Allow 0.15 brush (Recommended)" (two-handed rifle, shotgun and launcher holds may brush forearm to chest and forearm to hand by up to 0.15 studs; every other audit rule stays at 0.06) and Hold "High ready (Recommended)" (the bladed aim stance with the muzzle 8 degrees down; the low-ready carry sank the forearm 0.3 to 0.44).

Fifth round (after the AutoRifle GIFs, 2026-12-02 night): review "Show me in Studio first" (upload only the AutoRifle set and wire it on a test basis to judge in Play before the other categories); reload "Swap only is fine" (the magazine swap without a cocking-handle rack).

Sixth round (after trying the AutoRifle set in Play, 2026-12-02 night): "Good, do the rest" (build Pistol, Shotgun with the pump rack, and Launcher the same way, review them as GIFs, then upload and add their rows to CategoryClips; NPCs stay on the Laser Tag kits).

Seventh round (Claude measured the other three guns first, 2026-12-02 night): Pistol "Two-handed (Recommended)" (left hand cupping the right, bladed, tuned toward the 0.15 brush; the first probe had 0.24 of left forearm in the chest); Shotgun "Pump at reach (Recommended)" (the pump sleeve starts ~1.2 studs ahead of the trigger hand, the left hand falls 0.41 short in the clean stance: the left hand racks from just ahead of the trigger guard); Launcher "On the tube at reach (Recommended)" (the RPG's front grip is ~2 studs further forward: the left hand steadies the tube just ahead of the trigger grip).

Mid-build message (2026-12-02 night, while the pistol was being searched): "For the pistol, I suggest when you are not shooting, hands down (while holding gun) and only when you aim (hands up)". Eighth round (after the Pistol, Shotgun and Launcher GIFs): "Approved, wire them in".
