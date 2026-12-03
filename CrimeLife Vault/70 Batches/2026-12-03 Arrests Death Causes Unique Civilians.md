---
type: batch
tags: [batch, police, arrests, death-screen, civilians, npc-ai, viewmodel, casino, animation, tests]
updated: 2026-12-03
sources: ["90 Reference/Original Prompts/Tycoon/2026-12-03 Arrests Death Causes Unique Civilians.md (prompt, 6 picker answers)", "Studio session 2026-12-03 (local file Crimelife city.rbxl)", "Blender/_skill/CrimeLife/Civilians/arrest_clips.py, Civilians_work.blend", "Roblox catalog v2 search (outfit items), Creator Store 8761671407 (handcuffs)"]
---

# Arrests, Death Causes, Unique Civilians

## Asked for
Bugs: the viewmodel hands are sometimes grey; NPCs "run and stop and run and stop" (picker: civilians, police and criminals, stopping only to emote). Changes: civilians that are all different (full classic shirt and pants, different accessories and hair, no two alike), each with a name shown only in the talk and varied dialogue; civilians' own hit and flinch clips (picker: 3 hits, 2 flinches, random); police arrests (Creator Store handcuffs, a cuffing clip, the cuffed pose, an E at the hands after 2 s, an escape puzzle Claude designs, BUSTED on a fail: a death with a fine, the death screen saying so, a fade to black, a respawn); described deaths (shot by the Police or a player, car crash, gave up, fell into a pit) with a slow cinematic camera rise, the banner fading in, then out to black; the developer's seven slot machine icons. Picks: 1 to 2 stars cuff and 3+ shoot; the fine is 5 % of cash per star; breaking free frees you, dazes the officers near you 3 s and keeps the stars; clips by Route C, uploaded, GIFs after.

## What changed
**Arrests** (`ServerScriptService.Wanted.Arrests` new, `StarterPlayerScripts.ArrestClient` new, `StarterGui.ArrestGui` and `ArrestPrompt` new, `EnemyAI`, `PoliceBrain`, `WantedRunner`, `Wanted.Constants`, `UI.KitMap`): at 1 to 2 stars an officer the suspect has not attacked or threatened puts its gun away, takes out the handcuffs (Creator Store 8761671407, geometry only, `ServerStorage.ArrestKit.Handcuffs`, on its right hand), shouts ("Stop right there!") and walks up (tactic Arrest, no firing); within 5 studs it plays the cuffing clip and cuffs the suspect: the suspect is held still (root anchored, tools put away and kept away), the cuffs move to the wrists, the Cuffed loop plays and the controls stop. 2 s later an E (gamepad X, "TAP" on touch) shows at the right hand with a 10 s bar. E opens **SLIP THE CUFFS**, a pin tumbler: four pins bob in their slots, each faster than the last; PICK (tap, E, Space or A) while the active pin's top sits on the gold shear line sets it, a miss drops the last set pin; all four within 9 s frees you. Freed: the cuffs drop, the officers within 16 studs are dazed 3 s (the stun EnemyAI obeys, with the stagger clip; "They slipped the cuffs!"), the stars stay, no new cuffs for 8 s. A miss of the clock or no pick in time is BUSTED: 5 % of cash per star (capped at 5 stars, whole dollars) is taken, the stars and the haul go (`WantedService.markHurt`), and the player dies with the banner BUSTED! and "You got busted! The police fined you $X.". The server times both answers (no answer sooner than 0.8 s after the pick or later than 11 s); at 3+ stars nothing changes (they shoot).
**Described deaths** (`ServerScriptService.Wanted.DeathCause` new; notes from `ShotResolver`, `CasinoServer`, `HeistServer`, `NewsStationServer`, `Arrests`): every damage path notes what is about to hit a body; when a player dies, a note from the last second names it: SHOT DOWN "You were shot by the Police." (or a player's display name, a thug, a security guard ...), BEATEN, BLOWN UP (your own blast: "You blew yourself up."), BLED OUT, RUN OVER, CAR CRASH, FELL "You fell into a pit." (the robbery pits), FRIED (lasers), BUSTED!, and no note at all is GAVE UP "You gave up on life." (a reset). Published as player attributes `DeathTitle`, `DeathLine`, `DeathAt`.
**Death screen** (`DeathScreen`): the camera rises slowly over the ragdoll, the HUD hides, the banner and sentence fade in after 0.8 s with the countdown, then fade into black before the respawn; after it the camera starts behind the new character (it stayed looking down before). The cause is fresh when stamped during this life (keyed to the spawn, not to the death moment: a busy server can deliver the stamp later than 1 s). Two parse errors fixed on the way (`DeathScreen`'s `(string, string)?`, `CasinoClient`'s doubled table): each had stopped its whole LocalScript.
**Out of the world:** a body below `FallenPartsDestroyHeight` lost its parts but, with `RequiresNeck` off (the ragdolls), its Humanoid lived on and the player never respawned; `DeathCause` now kills a living character whose root leaves the world: FELL "You fell off the edge of the city.".
**Unique civilians** (`Civilians.AvatarPool` regenerated, `CivilianService`, `CivilianClient`): the pool is 48 screened players who wear a classic shirt, classic pants and a hair (2,770 random ids tried) plus 144 outfits composed from the catalog (each shirt and each pants used once, a hair, one or two accessories, a skin tone of 10, a masc or fem style, at least one Robux item, every one built in Studio). Sixty looks are built ahead; a new civilian never takes a look or a hair mesh a live civilian has (a hair in another colour is the same mesh), least recently seen first. Each civilian gets a full name (style-matched first names, 38 + 38 + 24 neutral, 60 last names), unique among the living, shown only as the talk's name tag (the prompt reads just "Talk"), and a mood (friendly, grumpy, shy, chatty) that picks the greeting and the goodbye. The talk: a greeting by mood, then easy money (a robbery tip), cops (where the nearest patrol is), "How's your day going?" (24 small-talk lines), more talk (6), and goodbyes by mood; 2+ stars gets a refusal (5 lines).
**Civilian hits** (`Enemy.Scripts.HitReaction`, `Combat.Clips`): a hit civilian plays one of three hits (back, spin, gut) on a stagger or a knockdown, or one of two flinches (duck, turn) on a light hit, at random, never the enemies' stagger. A scope bug (the civilian function was declared below its caller, so every civilian hit raised "attempt to call a nil value") was found in Play and fixed, with a test.
**Walking without pauses** (`EnemyAI`, `PolicePatrols`, `Enemy.Constants`, `CivilianService`): police and criminals pick and path their next patrol point while still walking the last few studs (police take the next road leg straight from the AI); 20 % of arrivals stop for 4 s with an emote (police: the radio or a look round; criminals: the look round, Roblox's 507766666); the next point is ahead, not back the way they came. Civilians walk leg into leg along the footpaths (4 studs short of each goal), 25 % of legs end in an emote.
**Grey hands** (`Blaster.Scripts.ViewModelController`): the sleeves take the character's arm colour and shirt on build, on every equip and once a second while held (the tools are given at spawn, often before the avatar's appearance loads, and the old one-time read stayed grey all life).
**Slot machine icons** (`CasinoClient.SYMBOL_IMAGES`): the developer's seven Google Flow pictures (transparent, 256 px) uploaded and in place of the stand-ins: BAR 97292584909248, CHERRY 134002458853282, BELL 133149359125640, LEMON 80413336462869, STAR 109811298705594, GRAPE 103341595573452, DIAMOND 81192081407455.
**Clips** (Route C, `Blender/_skill/CrimeLife/Civilians/arrest_clips.py`, group 4998611): CopCuff 111557688699725 (a lean in, both hands at the suspect's wrists, a click), Cuffed 85175879336618 (hands behind the back, head down, glancing round, loop), CivHitBack 140167554675583, CivHitSpin 105498019780427, CivHitGut 86654085487809, CivFlinchDuck 102169056844314, CivFlinchTurn 83221896138120. GIFs: `Blender/_skill/CrimeLife/Civilians/gif/<Clip>.gif` (front, side, 3/4).
**Tests:** `Arrests_Test` new (fine, money text, causes: reset, shot by the Police, a stale note, own blast, busted, wreck, no dash in any line); `Civilians_Test` + 4 (distinct pool, no live look or hair twice, names unique and fitting the look, a hit civilian plays only its own clips).

## Decisions
- At 1 to 2 stars police arrest (cuffs out, gun away); they draw only when attacked or threatened; 3+ stars they shoot.
- Busted costs 5 % of cash per star (up to 5 stars), on top of the death rules (haul and stars gone).
- Slipping the cuffs frees you, dazes the officers within 16 studs for 3 s, keeps your stars, and blocks a new arrest for 8 s.
- The escape puzzle is a four-pin tumbler with a 9 s clock; the server times the answer (a forged win only frees a 1 to 2 star suspect; a server-run puzzle is the upgrade if abused).
- Every death names its cause; no note is a reset; falling out of the world is a death.
- No two live civilians share a look or a hair mesh; names show only in the talk.
- NPCs walk point to point without stopping; a stop is an emote (20 % of patrol arrivals, 25 % of civilian legs) or a talk, queue or fight.

## Asset sources
Creator Store: handcuffs 8761671407 ("Handcuffs Model" by s1ix6, geometry only, scripts out). Catalog (v2 search): 144 shirts, 144 pants, hairs and accessories for the outfits (worn, not bought). Developer: the seven slot pictures (Google Flow, uploaded this batch). Blender: the seven Route C clips. World: the heist sounds (`LockpickSuccessSound` for a set pin), the existing ArrestKit folder.

## Statement check
- Grey hands: met (sleeves at the skin colour; a late colour change reached them in 0.26 s; back again on restore).
- Run and stop: met for visible stops (walk-stop-walk pauses of 0.5 s or more per NPC-minute: civilians 0.4, police 0.8, criminals 3.0; median stop 1.2 s to 0.1 to 0.2 s; table below).
- Unique civilians: met (35 live: shirt and pants on every one, 0 shared hair meshes, names full and unique, prompt text empty; a talk showed "Parker Dubois").
- Name only in the talk: met (ObjectText empty; the name tag on the talk bubble).
- Varied dialogue: met (greeting, small talk, more talk and goodbye by mood seen in a live talk).
- Civilian hits: met (flinch played CivFlinchTurn, stagger CivHitSpin; test).
- Arrests: met on PC (cuffed in 2.6 s at 3 studs; E at the hand; puzzle; busted fine and banner; freed: 1 officer dazed and still for the daze, stars kept, no re-cuff).
- Described deaths: met (FELL pit, FELL void, GAVE UP reset, BUSTED! with the fine, SHOT DOWN by the Police; on screen for pit, busted and reset).
- Pan up, fade in, fade to black: met (a 20 s recording: rise, banner, countdown, black, respawn behind the character).
- Slot icons: met (all seven load).
- [[Developer Statements]]: no dash punctuation in any new line (test); phones first (the puzzle scales to the viewport, the prompt says TAP); Creator Store before making (cuffs); Edit is the truth (ArrestGui, ArrestPrompt and ArrestKit live in Edit).

## Common sense extras
Tools can't be pulled out while cuffed; the cuffs come off on death and on leaving; the officer says a line on cuffing, on escape and on the bust; a second officer doesn't cuff a cuffed suspect (it watches from beside them); the busted fine is named on the screen; the camera starts behind the character after any respawn; falling out of the world now kills (it soft-locked before); the E prompt shows the right key for keyboard, pad and touch; the puzzle closes on death; the far civilians beyond 260 studs still stand (unchanged rule, to save the server).

## Verified
Play (local file): two arrests end to end (bust: fine, stars 0, banner; escape: daze 1 officer, stars kept); death causes for pit, void (died 0.09 s after leaving the world, respawned at 6.6 s), reset, busted, shot; a 20 s recording of a reset death; the cause stamp reaches the client 56 ms after its Died (clock skew 10 to 30 ms); civilian hit clips; a full civilian talk; grey hands with a late colour change; slot pictures load. NPC stops (40 s, every NPC):

| NPCs | Stops per NPC-minute | Median stop | Pauses of 0.5 s+ per minute |
|---|---|---|---|
| Criminals | 15.3 to 10.7 | 1.2 s to 0.2 s | 3.0 |
| Police | 9.9 to 5.7 | 1.2 s to 0.1 s | 0.8 |
| Civilians | 2.8 to 4.3 | 3.0 s to 0.1 s | 0.4 |

Tests: city 437 / 437, heist `RunAll` 784 passed, 0 failed. Console: no script errors (the known footstep sounds only). Mirrors: 24 changed or new scripts match Studio by length and Adler-32. Saved to the local file. Camera home.

## Not verified
A phone or the emulator (the puzzle at phone size, TAP on the prompt; by code only); two players (a second player watching an arrest, the daze); a real police chase ending in an arrest with the squad around (the arrest was set up with the officer placed near); BLED OUT, RUN OVER and CAR CRASH on screen (the notes are in the damage paths, the test covers the text); the handcuffs' placement by eye on other avatars.

## Left open
- Civilians stand still about half the time: queues, visits and chats inside landmarks, plus every civilian beyond 260 studs from all players (the existing server-saving rule). Say if far ones should walk too (server cost).
- After a bust, the officer stays in Attack aiming at the empty spot for a moment.
- The arrest result comes from the client (ponytail note in `Arrests`).

## Links
[[90 Reference/Original Prompts/Tycoon/2026-12-03 Arrests Death Causes Unique Civilians|the prompt]] · [[Police and Wanted]] · [[Death Screen]] · [[Civilians]] · [[Enemies and Spawner]] · [[Viewmodels and Weapon Animation]] · [[Robbery Heists and Getaway]] · [[Animation Pipeline]] · [[Animation Skill and Blender MCP]] · [[2026-12-03 Civilians Round 2 Weapons Cars]]
