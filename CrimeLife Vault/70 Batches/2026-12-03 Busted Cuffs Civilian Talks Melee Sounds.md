---
type: batch
tags: [batch, police, arrests, busted, death-screen, civilians, dialog, overheads, melee, sound, tests]
updated: 2026-12-03
sources: ["90 Reference/Original Prompts/Tycoon/2026-12-03 Busted Cuffs Civilian Talks Melee Sounds.md (prompt, 4 + 3 picker answers, a follow-up)", "Studio session 2026-12-03 (local file Crimelife city.rbxl)"]
---

# Busted, Cuffs, Civilian Talks, Melee Sounds

## Asked for
Nine bugs after the arrests batch: the landmark overheads show during a dialog; civilians walk into a player's talk with another civilian; police round a cuffed player keep shooting; a bust kills (wanted: the BUSTED screen and a teleport, the police walking away, not vanishing); police target a player with no stars; robbery civilians lie prone (wanted: the surrender clip); no melee hit sound on police or civilians; the cuff puzzle feels undoable; a loud shotgun-like sound on hitting civilians. Picks: "Fix the pins", "Everywhere they lie down", "City spawn", "One clean weapon hit". Follow-up: "I am not a big fan of all them surrounding me in such a small clustered space, it looks unrealistic"; picks "Police at an arrest", "Loose ring 12-20 studs", "A miss costs 1 s". Prompt: [[90 Reference/Original Prompts/Tycoon/2026-12-03 Busted Cuffs Civilian Talks Melee Sounds|the original prompt]].

## What changed
**Overheads in a dialog** (`UI.CinematicBars.hiding()` new, `HeistClient`): every robbery badge hides while any moment holds `CinematicBars.hideOthers` (the NPC and civilian talks through `DialogModule`, the finisher), and comes back after.
**Talks kept clear** (`CivilianService`): a calm walker whose next leg runs within `TALK_CLEAR` of a player's talk stops there and turns off (`_talkInWay`, `civ.avoidFrom`); the pair stands still facing each other.
**No fire at a cuffed suspect** (`Arrests.wants`, `EnemyAI:_thinkArrest`): a cuffed player is held, whatever the stars or the provoking; every officer on them lowers its gun and watches.
**The ring** (`Arrests.isArrester`, `Arrests.ringSpot`, `EnemyAI:_holdRing`): one officer walks up and cuffs (the nearest with cuffs out; another takes over only when `CLAIM_MARGIN` 6 studs nearer; the cuffing officer once the cuffs are on). Every other officer on the suspect takes a ring slot: 8 bearings `RING_NEAR` 14 studs out, 8 between them `RING_FAR` 19 out, each the free slot nearest its own bearing, a wall pulling a slot in (never under 4; walled slots last). They run to catch up, walk the last studs, stand facing the suspect. `_thinkChase` holds the ring too (one officer chasing a suspect hidden behind another's body crept to 1.7 studs). Slipping the cuffs dazes the whole ring (`DAZE_RADIUS` 22, was 16).
**BUSTED without dying** (`Arrests.bust`, `DeathScreen`, `Wanted.Constants.BUSTED_HOLD` 5): the fine goes and the stars clear at once; the player stays cuffed and alive under the BUSTED screen (attributes `BustedLine`, `BustedAt`, the countdown reads "Released in N"), then gets a fresh body at their spawn under the black (`LoadCharacterAsync`). A removed character forfeits a carried haul like a death. `DeathCause` has no busted cause any more. The puzzle and the prompt close on the bust; late picks and results are ignored (`cuff.busted`).
**Police walk away** (`Wanted.Constants.LEAVE_MIN` 10, `PoliceDispatcher`): a leaving officer stays at least 10 s and walks off (a dead or busted player sees nobody, so they vanished at once). Radio backups (`PoliceDispatcher.spawnBackup`, from `PoliceBrain.callBackup`) leave with the suspect too (loose, eight of them had closed to 1 to 8 studs under the BUSTED screen). A leaving officer heads the most open of 8 bearings, leaning away from the player, short of what it hits (`PoliceDispatcher._leavePoint`; two sent through a building had stood beside the suspect till the 60 s timeout).
**No stars, no police** (`EnemyAI` provoke filter, `PoliceDispatcher`, `PoliceBrain`): officers engage wanted players only; a player whose heat reaches 0 is forgotten by every AI's provoke memory (it outlived a death and a bust); backups no longer come provoked and accepting any stars.
**Surrender** (`CivilianService` `MODES.cower`, `heldAt`): robbery bystanders and civilians a gun is on from further off play the hands-up surrender clip (114053985703924), not the prone get-down; braced at a counter or a machine they keep the desk clip.
**Melee sound** (`HitReaction.react`, `NpcHitReact`, the weapons' `Sounds.Hit`): `Enemy.NpcHit` carries `melee` (a weapon with the Blaster's meleeHitEffect); a melee hit plays no body thud ("Boxing Hits 9", 9113568338, which stacked with the weapon's hit), only the weapon's own hit, raised: Crowbar 0.7, Baseball Bat 0.7, Fire Axe 0.5, Machete 0.65, Baton 0.45, Knife 0.45. Bullet hits keep the thud.
**The cuff puzzle** (`ArrestClient`, `StarterGui.ArrestGui`): slower pins (0.45 to 0.75 bobs a second), a see-through 28 px gold band (`TOLERANCE` 14), the active pin glows gold exactly while a PICK sets it, the hint "PICK when the pin glows gold"; windows about 0.3 s down to 0.2 s (were 0.09 to 0.05 s behind a 6 px line the tall pins half covered). A miss shakes the lock and costs `MISS_COST` 1 s of the 9 s clock (round 2; free misses let a mash of E win in about 2 s).
**Tests:** `Arrests_Test` + 1 (one arrester, takeover margin, ring spots 12 to 20 out, spread, kept, the next claimant when the arrester dies; no busted cause), `PoliceSpawnPoint_Test` + 1 (`_leavePoint`: open sky full reach, a wall turns it), `Civilians_Test` + 1 (`_talkInWay`).

## Decisions
- A bust is not a death: the BUSTED screen over the cuffed player for 5 s, then a fresh body at their spawn (their plot: PlotService places every spawn there); fine and stars at once, the haul forfeited.
- Police engage wanted players only; heat at 0 clears every provoke memory; backups leave with their suspect.
- At an arrest one officer walks up; the rest stand on a ring 14 and 19 studs out, guns lowered.
- A puzzle miss costs 1 s of the clock.
- A melee hit plays only the weapon's own hit; the body thud is for bullets.

## Asset sources
World: the surrender clip from the civilians batch (114053985703924), the weapons' own hit sounds (volumes only). Nothing new from the Creator Store or Blender.

## Statement check
- "Hide the landmarks overheadGUIs when in dialog mode": met (5 of 5 badges shown, 0 of 5 under `hideOthers`, 5 of 5 after; the talks go through `DialogModule`, which calls it).
- "Civilians tried to crash on us": met by code and test (`_talkInWay`); not watched live.
- "The surrounding police still try to shoot at me while I am handcuffed": met (no officer fire while cuffed, live).
- "I died while being busted, don't make me die ... make them walk away": met (HP 100 through the bust, `DeathAt` unset, the BUSTED screen, released on the plot; every officer walked off, all past 60 studs by +8 s, none stuck).
- "Police still target me even when I have no stars": met (provoke filter false at 0 stars; backups no longer provoked).
- "Make the civilians use the surrender aniamtion": met (a gun on a civilian from 32 studs played 114053985703924 in duck; cower calls the same clip, not watched in a live robbery).
- "There's no melee hit impact sound": met (the weapon's hit louder; the hit event marks melee).
- "the cuff minigame was undoable": met (real E presses won 3 of 3 with the band and glow); the 1 s miss cost not tried live.
- "loud shotgun like sound when I hit civilians": inferred, not heard: the body thud stacked with the weapon hit; a melee hit now sends `melee=true` and no thud plays (a gun hit still plays it). The swing sounds are all swings ("Sword Swing Metal Heavy", "swing", wood whooshes).
- Crowd follow-up: met (arrester 2 to 3.4 studs, the others 11.8 to 15.2, steady).
- [[Developer Statements]]: no dash punctuation in the new lines; phones first (the band and glow scale with the puzzle); Edit is the truth (the GUI band and hint live in Edit).

## Common sense extras
Backups engage wanted players only and cuff 1 to 2 star suspects (they could never cuff before); backups leave with their suspect; leaving officers pick an open way out; the ring holds in Chase too; the escape daze reaches the whole ring (22 studs); the BUSTED countdown says "Released in"; the melee hits are louder; the provoke memory is cleared when the heat runs out; the puzzle and prompt close on the bust; a late pick after the bust is ignored.

## Verified
Play (local file), with planted game Scripts reading the real modules (plugin `require` gives separate copies, see [[Luau and Scripting Traps]]) and real key presses: cuffs at 1 and 2 stars; no fire while cuffed; three busts (fines $50, $100, $90; stars 0; HP 100; the 5 s hold; respawn on the plot); the puzzle won 3 of 3 with real E presses; the ring (arrester 2 to 3.4 studs, others 11.8 to 15.2); everyone walked off after the bust (all past 60 studs by +8 s); provoke false at 0 stars; the civilian surrender clip under a gun; badges hidden under a dialog; melee hit without the thud, gun hit with it. City suite 440 / 440, heist suite 784 / 0. All 16 changed scripts in Edit match the repo.

## Not verified
The 1 s miss cost live; cower in a live robbery (same clip as duck); the talk keep-clear watched live; any of it on a phone; two players.

## Left open
A player standing on their plot at 1 star got no cuffs in 60 s once (one probe, not looked into). Water footstep sounds are not authorized for the place. See [[Open Items]].

## Links
[[Police and Wanted]] · [[Death Screen]] · [[Civilians]] · [[Enemies and Spawner]] · [[Robbery Heists and Getaway]] · [[Melee]] · [[70 Batches/2026-12-03 Arrests Death Causes Unique Civilians|the arrests batch]]
