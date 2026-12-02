---
type: reference
tags: [prompt, original, tycoon, animation, finishers]
updated: 2026-12-02
sources: ["The developer's message, 2026-12-02 afternoon (after the crates, thug facing and finishers batch)"]
---

# 2026-12-02 Rework Finisher and Dazed With Animation Skill

Verbatim:

> I want to rework some animations. First off I wanna rework the finisher and dazed animation, but we're gonna use the animate roblox character github skill we just installed. for CrimeLife Tycoon

## Picker answers (2026-12-02)

- Route: the `animate-roblox-characters` skill (Route C), named in the prompt.
- Finishers: the same 3 moves (skull crack, two blows with a charged second, home run), redone.
- Dazed: stumbling dizzy (a half step around its spot, arms out for balance, head shakes, back to the same spot).
- Scope: Dazed + finisher 1 (Finish1, Finished1) first; pairs 2 and 3 after the developer sees them.
- Review: GIF previews first, then upload and wire; new ids, the old ids kept in a comment.
- Rig route (the skill's pinned add-on v2.6.3 cannot read RBXMonkey's `.rbxm` rig export): update the Blender add-on to v3.1.3.
- Roblox login in Blender (OAuth `legacy-asset:manage`, token in Blender's config folder) to fetch the rig's meshes: yes, the developer logs in.

## Later message (2026-12-02, after the first GIFs)

Verbatim:

> Actually the initial aniamtion for the swings from the old animation was already wrong so when you try to replicate, you replicate wrong as well. Supposedly, teh swing is wrong, it looks like you hit starting from the rise and to teh bottom and you hold the bat downwards. That's wrong. This applies to the other finishers too. It's supposed to be more like this [Image #1], [Image #2], [Image #3], redo from your own ways

Images: (1) a baseball swing sequence: bat up behind the shoulder, stride, level swing, high follow-through over the other shoulder; (2) a golf follow-through, club high over the shoulder; (3) sword sweeps: arm extended, the blade continuing the arm line, horizontal arcs round the body, forehand and backhand, lunges.

Picker answers:
- Grip: bend the wrist to hold the bat along the arm line (the weld stays the game's gear weld); the arcs come from hips, shoulders and elbows, the wrist only holds the angle.
- Swings: 1 a one-handed forehand sweep at head height; 2 a forehand sweep, then a slow charged backhand sweep back the other way; 3 a two-handed home run with a high, golf-style finish over the shoulder. No top-to-bottom chops.
- Enemy: takes the hit standing; spun by the blow, then falls (face down or onto its back, varied).

## Later message (2026-12-02): animation quality audit brief

The developer pasted a brief, "Roblox Animation Quality Audit — Human Biomechanics, Joint Articulation & Collision Prevention" (kept in the session; its points): anatomically correct shoulders, elbows (a consistent hinge, never backwards, no impossible angles) and wrists (no excessive twisting, believable hand-to-object alignment, no sudden wrist changes, no unnecessary forearm roll); no limb or body clipping (arms through the torso, forearm into upper arm, hands inside the body, either character's limbs inside the other), checked from several angles; coordinated whole-body movement with weight, momentum and intention; two-character contact awareness (clear contact points, the victim reacting to the actual point of contact, coordinated rather than independent clips); anticipation, follow-through, overlapping action, weight, timing, recovery, no linear interpolation; inspect the real rig, its joints and local axes before rotating; a mandatory QC of every important keyframe from front, side and three-quarter views. Most important: "Prioritise believable biomechanics and clean joint articulation over simply achieving the intended pose."

Picker answer: real wrist limits win over the earlier "bat along the arm line" pick (the bat sits about 55 degrees off the arm line, like a real grip; the swing arcs stay).

## Later message (2026-12-02, after the wrist-limit picker)

Verbatim:

> continue

Picker answer (after the round 3 report): finisher 3 grip: keep one-handed (the called-shot home run as built).

## Later message (2026-12-02 night, after the round 3 report)

Verbatim:

> export and wire in until finish
