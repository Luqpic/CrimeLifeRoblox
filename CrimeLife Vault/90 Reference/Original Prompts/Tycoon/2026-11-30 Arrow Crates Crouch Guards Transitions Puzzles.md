---
type: reference
tags: [prompt, bugs, ui, transitions, puzzles, npc]
updated: 2026-11-30
sources: ["The developer's request, 2026-11-30 (night), after the Phase 1 report"]
---

# 2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles

The developer's request, verbatim (typos kept):

> Bugs:
> - Fix the guide beam arrow, just make it like OBT's arrow
> - Add a new button for crates where I can access immediately
> - I cannot uncrouch when I crouch especially when I silent kill a cop
> - The security guard keep s backing away from me despite them havig a melee weapon. It should be teh cops that back away as tehy have a firearm
>
> Changes:
> - I need teh transition between each GUI to be have like a interactive transition, not just a sudden cut here and there.
> - Can you properly adjust teh GUI layout in the studio viewport, the admin GUI also has some problem
> - For melee criminals, tehy can go off their port for a bit if they want to attack you. Because, making them limit from not walking away from their own spot will allow players to abuse and shoot them from afar
>
> Additions:
> - Add new puzzle GUIs (You research, then create them), ensure it follows our design GUI rules

## Survey before the questions (2026-11-30)
- **Arrow:** OBT's `GuideBeam` (`studio-mirror/StarterPlayer/StarterPlayerScripts/GuideBeam.lua`, final 2026-11-25 form): an HDR line from the upper torso straight to the target over a soft glow strip, neon chevrons flowing along it (one every 4 studs, 7 studs a second), both ends fading (4 studs in, 10 out), a pulsing ring and halo flat on the ground at the target. CrimeLife's Phase 1 trail is a flat lime Beam strip along the route on the ground.
- **Crates:** the crate screen opens only from CRATES on an unowned weapon (the `ReplicatedStorage.Gacha.OpenCrates` BindableEvent).
- **Crouch:** `StarterCharacterScripts.Crouching` stands you up only when a 1.5-stud ray above the head is clear; the takedown (`Enemy.Scripts.Finishers` chokehold) anchors both roots and pivots the player behind the cop for 1.6 s.
- **Guard:** `Heist.Components.GuardPost` sends a baton guard back to its post whenever its target is more than `MELEE_LEASH` 20 studs from the post, turned to face the target: it walks backwards. Gun enemies (`EnemyAI`) back away only below 30 % health.
- **Edit view:** in Edit the minimap covers the HUD buttons (it is placed only at run time) and the map pin templates show cut at the top-left (in Play too, a Folder does not hide them). 22 GUIs exist only in Play.
- **Admin:** uneven row widths and right edges, empty space under the BAN row with a scrollbar, the ADMIN button enabled in Edit.
- **Melee gangs:** `EnemyAI:_leashed` holds every gang member to its 70-stud circle.
- **Puzzles:** the city has lockpick, word scramble, hack code, safe keypad and the casino word hack; the Bank terminals are a plain press. Genre: Jailbreak's power plant and museum puzzles, Criminal Tycoon's PIN pad, GTA Online's casino keypad memory and fingerprint match, wire cutting in FiveM heist packs and Among Us.

## Picker answers (2026-11-30)
- **Arrow:** "OBT shape, CrimeLife lime" (OBT's line, chevrons, ring and fades, lime #CBF23C).
- **Crate button:** "HUD column, box icon (Recommended)" (a sixth button at the top of the column, ADMIN moves up; the Creator Store 'Open Box' outline icon tinted lime).
- **Transitions:** "Pop and fade (Recommended)" (panels 0.92 -> 1.03 -> 1 with a fade in 0.22 s, close reversed 0.15 s, one panel fades as the next pops, HUD buttons slide out to the edge and back).
- **Edit layout:** "Edit matches Play (Recommended)" (fix the overlap and the cut templates; every Play-only GUI gets an Edit copy at its Play position; panels and modals stay hidden in Edit).
- **Admin GUI:** "Audit and fix all of it (Recommended)" (all four tabs: cut text, overlaps, uneven sizes and edges; plus the transition).
- **Melee gangs:** "Chase while they see you (Recommended)" (up to 60 studs past the circle's edge; home after 6 s without sight or when the player is further out; gun members stay inside).
- **Guards and cops:** "Cops keep 15 to 40 studs (Recommended)" (gun police step back inside 15, close in beyond 40; baton guards chase anywhere inside their building, back to their beat after 6 s without sight).
- **Puzzles:** "Wire splice", "Fingerprint match", "Pattern memory" (not "Power reroute").
- **Placement:** "Bank and casino, fixed (Recommended)" (Bank Terminal 1 wire splice, Terminal 2 pattern memory, the vault door a fingerprint match before its 10 s roll; casino computers 1, 2, 3 word hack, wire splice, pattern memory, each still followed by the held upload; small stores unchanged).
- **Saving:** "Local file, Claude saves (Recommended)".

Batch note: [[2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles]].
