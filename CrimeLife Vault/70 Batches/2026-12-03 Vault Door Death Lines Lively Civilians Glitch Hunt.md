---
type: batch
tags: [batch, bank, vault, death-screen, overheads, hud, civilians, landmarks, seats, gunfire, network-ownership, dialog, supplier, glitches, tests]
updated: 2026-12-03
sources: ["90 Reference/Original Prompts/Tycoon/2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt.md (prompt, 7 images, 3 picker answers)", "Studio session 2026-12-03 (local file Crimelife city.rbxl)"]
---

# Vault Door Death Lines Lively Civilians Glitch Hunt

## Asked for
Thirteen lines with seven images: the Bank vault door does nothing after the code is cracked; the cause of death in the yellow banner with "ragebait" lines under it; civilians standing inside each other (Gas2Go counter); civilians at Gas2Go's shelves more often; civilians already inside a landmark when you arrive; no blur when you die while running; a plain + on the duffel upgrade button; overheads hidden on the death screen; civilians reacting to nearby gunshots and to where bullets land; civilians flipping between run and walk near a wanted player ("They need to only run from you"); use small seating areas and the Bank's waiting chairs; dying in the illegal supplier's talk while carrying left a broken GUI, "please run more glitch tests". Picks: "Playful roasts", "2 to 4 per place", "Flinch, duck, flee". Prompt: [[90 Reference/Original Prompts/Tycoon/2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt|the original prompt]].

## What changed
**Vault door** (`Heist.Components.VaultDoor`): after the fingerprint match the door still wanted a second, silent hold of the same E (`HOLD_DURATION` 10 s) before it rolled; proven live (it opened only on the second trigger). The match's `done` now calls `Toggle()`: the door rolls at once. Closing is still the hold. Test: `VaultDoorSpec` "a fingerprint match rolls the locked door open at once, no second hold".
**Death banner and roasts** (`Wanted.DeathCause`): `TEXT[kind]` is { banner, banner with the killer ("SHOT BY %s"), your own doing (or nil), roasts, own roasts }. The banner names the cause and the killer in capitals ("SHOT BY THE POLICE", "RUN OVER BY NAME", "BLEW YOURSELF UP", "CAR CRASH", "GAVE UP ON LIFE"); `DeathLine` is a kid-safe roast picked at random per cause ("Bullets 1, you 0.", "Maybe don't bring a crowbar to a gunfight next time."). `DeathCause._deps.random` for tests. `Arrests_Test` checks banners are capitals (apart from the `%s` slot), no " - " anywhere, and every line comes from the cause's list.
**Death blur while running** (`DeathScreen`): last batch's soft far blur set `DepthOfField.FocusDistance` 80; the death tween moved only `FarIntensity` and `InFocusRadius`, so everything within about 80 studs of the camera (the body after a run) stayed sharp. The tween now takes `FocusDistance` to 0 (`DEATH_FOCUS_DISTANCE`) and the cleanup restores the value read at start.
**Overheads off on the death screen** (`DeathScreen`, `UI.CinematicBars.hideOverheads`): `CinematicBars.hideOverheads("DeathScreen", true)` (the robbery badges read `hiding()`), and every `BillboardGui` in the workspace is held off: its wanted state recorded, `Enabled` kept false while the screen is up (a script turning it back on is undone; new ones are caught through `DescendantAdded`), and each restored to what it wanted at the end.
**A plain + on the duffel button** (`HeistClient`, `UpgradeButton`): the lumpy cross (a stroked glyph) is two bar crosses: an outline cross 18 x 7 under a white one 14 x 3, square ends (`UICorner` 1 px), no `UIStroke`.
**Supplier talk death** (`DialogModule.endTalk`): the death screen puts back at respawn every GUI that was on at the death; the supplier's late answer (or any `hideGui`) closed the talk while the screen was up, so its LEAVE Q came back over the new life. Every `endTalk` now waits while `DeathScreenUp` is set (one waiter per talk) and then closes at once; `endOnDeath` just calls it.
**Civilians, one place each** (`CivilianService`):
- Not inside each other: a civilian never stops within `CROWD` 2.2 studs of another. Free spots, shelf spots and inside spots skip crowded ones; a place in a line waits behind whoever stands in it (a talk at the counter); `walkTo` stops short when someone already stands on its goal; `separate()` (1 Hz) steps one of two standing together aside.
- Stuck walkers give up: `walkTo` quits after `STALL_SECONDS` 1.5 s without 0.5 studs of progress, or at once when slow beside another civilian. Gas2Go's freezer aisle (low trim parts the 4-stud nav voxels miss) stacked three browsers on one point. A shelf spot whose walk stalls rests `SHELF_REST` 120 s; the browse fallback never walks into a crowded spot.
- Gas2Go shelves: `shelves = { "Cans1", "IceCreams" }`, steps browse, browse, browse?, queue; one stand per open side of each shelf model (spots 2.5+ apart), facing it, `browse` clip.
- Busy landmarks: an open landmark within `ACTIVE` 260 studs of a player keeps 2 to 4 visitors (`SEED_MIN`/`SEED_MAX`, one target per approach), spawned inside out of sight (`spawnAt(point, seedLoc)`); a full crowd frees the city's furthest calm civilian (`removeFarthest`), so the budget of 40 holds. Seeded visitors start their steps inside.
- Gunfire: `ShotResolver` fires `Shot(shooter, origin, impacts)` with the first 8 ray ends. Within `SHOT_NEAR` 40 studs a civilian flinches (faces the shot, scared clip 0.5 to 0.9 s) and runs; a bullet landing within `IMPACT_RANGE` 8 makes it jump 6 studs back from the hit with the scared clip (0.7 s) and a `dodge` line ("Whoa! That almost hit me!"), then run.
- Running from a wanted player: three causes. (1) Fear set avoid at `HURRY_SPEED` 11, right on the old walk/run clip line (`WALK_SPEED` + 4), and only every 15 s; now every second while near it is flee or avoid with `run` (`RUN_SPEED` 19), the line and the grudge once per `FEAR_AGAIN`. (2) The clip has hysteresis: run above `RUN_FROM` 14, walk again below `RUN_UNTIL` 12. (3) The real stutter: a weld (a prop in the hand, a `Seat:Sit`) handed the body back to automatic network ownership; 24 of 40 civilians were run by the player's client, the server's `MoveTo` stuttered at every waypoint (19 to 0 to 19 studs/s) and the replicated speed flipped the clips. The 0.15 s loop now re-claims (`SetNetworkOwner(nil)` when `GetNetworkOwnershipAuto()`). `walkTo` also aims at the next waypoint 2.5 + 0.05 x speed studs out and checks every 0.03 s above walking pace.
- Seats in small places: the city's own "Table And Chairs" sets (not the Casino's) are `seatsOf("Public")`: a calm walker sits at one within `SIT_RANGE` 100 (`SIT_CHANCE` 0.2 of legs, `sitOut`); two at one table trade a few lines (`seatedChat`). The Bank's waiting chairs: `chairs = "Chairs"`, Bank steps seat, queue, look?.
**Tests:** `VaultDoorSpec` + 1; `Arrests_Test` "the death screen names the cause" rewritten (it failed once on its own uppercase check: `string.upper("SHOT BY %s")` is `%S`; the check now ignores the slot).

## Decisions
- A fingerprint match opens the vault at once; closing it is still a hold.
- The death banner is the cause (with the killer) in capitals; under it one random kid-safe roast per cause.
- On the death screen every world overhead is off; each comes back as it was.
- Civilians are always server-owned; the loop re-claims them after any weld.
- No civilian stops within 2.2 studs of another; a walk with no progress gives up.
- Open landmarks near a player hold 2 to 4 visitors from the same budget of 40.
- Gunfire: flinch and run within 40 studs; a bullet within 8 studs: a jump back and a line, then run.

## Asset sources
World only: the city's "Table And Chairs" sets and the Bank's "Chairs", Gas2Go's `Cans1` and `IceCreams` shelf models, the clips already uploaded (scared, browse, sit). Nothing from the Creator Store or Blender.

## Statement check
- "Thsi bank vault door doesn't work when I crack the code": met (live: Bank started, a match answered, the real door rolled open in 8.3 s with prompts off; then "Close the Vault").
- "write teh cause of death in teh yellow banner and the ragebait lines below it": met (live: "SHOT BY THE POLICE" over "Bullets 1, you 0.").
- "I don't want civilians to collide with each other like this": met (Gas2Go, 90 s at 0.5 s samples: no standing pair closer than 1.5 studs except one shoulder touch at 1.46 for 2.5 s; before: 0.1 to 0.3 studs apart, three on one point).
- "Make the civilians come to the shelf area in the gas2go more often": met (8 different civilians at a shelf in 48 s).
- "when you visit a landmark, there's already civilians inside": met (4 inside Gas2Go within 30 s of arriving; Bank lobby 3 to 9).
- "When you run while dying, the death screen doesn't show teh blur": met (killed at 38 studs/s: far 1.0, focus 0, radius 2; after respawn 0.1, 80, 150).
- "change this to + icon": met (screenshot: a white plus with a dark outline on the green button).
- "During the death screen, hide all teh overhead GUIs as well": met (32 of 32 off at 1.5 s; after respawn back as before).
- "react to surrounding gunshots and also where the bullet hits": met (a bullet 3 studs off: 6.8 studs back in 0.25 s with the scared clip, then running from the shooter; the 2 others within 45 studs fled).
- "They need to only run from you": met (3 runs from a 2-star player: 18 to 19 studs/s the whole way, 0 clip flips; before: 30 % of samples under 12 studs/s, 13 to 17 flips).
- "Utilise civilians interactions in small areas like these to0": met in part (17 public seats from the city's table sets, civilians sit and chat there); not checked that the place in image #15 is one of them.
- "You can use the chairs here for teh civlians to sit": met (18 Bank waiting-chair seats; sitters seen).
- "I died while carrying the item, this caused a broken GUI glitch, please run more glitch tests": met (the exact case live, carrying the camera; plus deaths in the fingerprint puzzle and in a civilian talk: all clean, see Verified).
- [[Developer Statements]]: no dash punctuation in new lines (tested); kid-safe roasts; reuse world assets; Edit is the truth (scripts pushed and read back, saved).

## Common sense extras
The fingerprint path re-labels the prompt before the roll; roasts for your own doing (a blast you set off); overheads that a script turns back on mid-death stay off; the supplier fix covers every talk close during a death, not only the supplier's; stuck walkers give up instead of standing in each other; shelf spots that can't be reached rest; seeded visitors never pop in where a player can see; civilians stay server-owned after props and seats (it also fixed walking stutter).

## Verified
Play (local file), measured on the server or client: the vault roll (above); the death banner, roast, blur and overheads while running, and their restore; the plus (screenshot); 4 seeded inside Gas2Go; shelf browsing; the overlap counts; 18 Bank seats, 17 public seats, sitters; the gunfire flinch and jump back; ownership 24 of 40 client-owned before, 0 of 14 after; runs at 18 to 19 studs/s. Glitch deaths, each compared with a clean-life baseline of enabled ScreenGuis and modal roots: in the supplier talk carrying (no LEAVE Q, no badge, no tool, carry cleared, camera Custom), in the fingerprint puzzle, in a civilian talk (FOV 70, no cinematic bars, the civilian back to normal): no extra or missing GUI. City 441 / 441, heist 786 / 0 after the last change. All changed scripts pushed with a checksum and compiled; probes removed; saved.

## Not verified
Phones and two players. The plus at phone size. A real fingerprint solved by hand (the match was answered server-side; the puzzle's own success path is unchanged). Deaths while driving, in a crate roll, in the cuff puzzle, the lockpick or the safe, and with a menu open (death closes the panel since 2026-12-02). Image #15's own seating area. Server cost of the 0.03 s look-ahead with many runners (a few at a time in play).

## Left open
See [[Open Items]]: the remaining glitch deaths; whether image #15's area has "Table And Chairs" sets.

## Links
[[Civilians]] · [[Death Screen]] · [[Robbery Heists and Getaway]] · [[Quests and Dialogue]] · [[Weapons and Blaster]] · [[World Look and Lighting]] · [[70 Batches/2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle|the cinematic batch]]
