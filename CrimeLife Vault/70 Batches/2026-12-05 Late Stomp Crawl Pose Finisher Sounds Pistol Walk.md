---
type: batch
tags: [batch, combat, finishers, civilians, enemies, ragdoll, animation, weapons]
updated: 2026-12-05
sources: ["The developer's message, 2026-12-05 late, and one picker round: [[90 Reference/Original Prompts/Tycoon/2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk|the prompt]]", "Studio live reads and Play measurements, Crimelife city.rbxl, 2026-12-05 late", "Blender/_skill/CrimeLife/Weapons/make_ks.py"]
---

# 2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk

Place: Crimelife City, local file `Roblox Games/Crimelife city.rbxl`. **Not saved by Claude** (not asked this batch); the `CityScripts` mirrors wait for the save. Not published.

## Asked for
Five bugs from playing last night's batch: a stomp only on someone crawling; the stomped body was not in its crawl pose; a downing hit threw the body down, it got up, then dropped into the crawl ("if they need to crawl already, they immediately enter crawl mode; when you get back up is only used when you can walk"); finisher sounds out of sync; the pistol walk with a stiff left arm. Then more rounds of bug checks. Picks: "Only while crawling", "Free the left arm".

## What changed
- **Stomp only while crawling** (`Downed`, `Finishers`, `CombatActions`): new attribute `Crawling`, set only while the crawl clip plays (not while a thrown body lands, not while it gets up). "E  STOMP" and the server's `Finishers.onGround` read it (`Downed.isCrawling`); a knocked-down body that is not downed is never offered.
- **The crawl pose under the stomp** (`Downed.hold`): the stomp freezes the crawl where it is (speed 0, walk 0, root anchored); at the heel (0.43 s) the root is let go and the kill ragdolls it from that pose. Measured: anchored with the crawl at speed 0 from the request, dead at +0.47 s, then a ragdoll.
- **Straight into the crawl** (`HitReaction`, `Downed`, `CivilianService`, `RagdollController`): the hit that downs someone (`Downed.willDown`: civilians at 35 %, police and gangs at 30 %, once a life, not wounded) plays no fall, stagger or push; civilians start the crawl at once (they waited for a 9 s ragdoll before). A body already thrown (a car, a blast) gets `CrawlNext`: `RagdollController.recover` stands it up into the crawl's first pose (`Crawl` in `GETUP_HIPS_BEHIND` / `GETUP_HIPS_UP`, shared clip cache `RagdollController.clipCache`) instead of a get-up clip. The get-up clip plays only when the 8 s crawl ends and they walk on. `Downed.start` waits one frame before it looks: `ShotResolver.hurt` fires Damaged before it throws the body.
- **Finisher sounds** (`Finishers`, `FinisherClient`): the server sent one "Impact" per blow on its own timer, while each screen's copy of the clip started later (loading, the network). Now one "Blows" event per move (the use, the blow times); each screen plays a blow when its own copy of the finisher's clip reaches that time (by the clock if the clip is not found in 1 s), and the finisher, stomp, crawl and get-up clips are preloaded at join. The server also waits (0.6 s at most) for both clips to load before it starts. A stomp's hit lands on the torso (it was the crown of the head, 1.5 studs from the heel).
- **Pistol walk** (`make_ks.py` mask `upper_r`): the pistol hold (92236529238673, same id, new version) keys the torso, head and the right arm only; the left arm follows the walk. Measured walking with a Glock 17: left arm swings 35 degrees, the gun arm holds (2).
- **Bug rounds, found and fixed:** (1) the `loaded` helper sat below `finisher` in `Finishers`, so every finisher raised "attempt to call a nil value" and left the player `TakingDown` (shielded, no more finishers) until respawn: moved above (a known trap, it bit again). (2) A police car's gunner or a driver shot low would have started the crawl in the seat: `willDown` skips anyone seated.

## Decisions
- Stompable means crawling: the `Crawling` attribute, not `Downed` (bars and EnemyAI still read `Downed`) ([[Weapon and Combat Decisions]]).
- A downing hit never knocks down first; a body already in the air lands into the crawl; the get-up clip is only for walking on.
- Blow effects follow each screen's own copy of the clip, not a server timer.

## Asset sources
- Blender: no new keys. The pistol hold's existing export (`Blender/_skill/CrimeLife/Weapons/export`, 2026-12-02) repackaged by `make_ks.py` with the new `upper_r` mask and uploaded as a new version of 92236529238673 (group 4998611, `upload_anims.py --update Player_GunPI_Hold`).

## Statement check
- "You can only stomp them only when they are in crawl mode": met (client and server; not offered while landing or getting up).
- "they are not in their ground/crawl pose": met (held crawl, read back; screenshot of a civilian face down under the stomp).
- "they become low health and ragdoll, get back up then get back down to crawl": met for shots (crawl at 0.06 s, no ragdoll) and for car hits (ragdoll, then the crawl's first pose, no get-up clip).
- "sounds doesn't sync with finishers": met (stomp blow at clip time 0.438 for frame 0.433; finisher 2 at 0.400 / 1.517 for 0.400 / 1.500).
- "the left hand stays stagnant while you walk with a pistol": met (35 degree swing).
- "Do more rounds of bug-checking and fixing": two found and fixed above. [[Common Sense Completeness]]: no stomp prompt mid get-up; no crawling in car seats; the stomp's hit effect where the heel lands.

## Verified
- Play, real remotes from the client where the module copies matter: "E  STOMP" shown, the stomp, a full finisher ("E  FINISH", killed, player released); the server timelines above; get-up after 8 s for a civilian (then fleeing at 19) and a police member (back to Attack); a car-style hit on a civilian and a police member landing into the crawl.
- Suites: city 446 / 446 (one new test: stomp only while crawling, who goes down), heist RunAll 788 passed, 0 failed. Edited scripts compile; a scan for locals used above their declaration is clean; no new errors in the Play logs.

## Not verified
- By hand with real input: the stomp camera framing (the screenshot was taken as the shot ended), the sounds heard, the pistol walk seen up close, the crawl hold on a phone.
- The car path with the real `ShotResolver` (tested through a command-bar copy; the shared clip cache was confirmed by reading `Clips.track`). Two players (another player's screen syncing the blows).

## Left open
- Save the place, then the mirrors. See [[Open Items]].
- Fun check, Claude's notes: a body thrown by a car lies about 1.5 s before it crawls (the stagger and settle time); if that reads as a pause, it can be shortened.

## Links
[[Melee]] · [[Enemies and Spawner]] · [[Civilians]] · [[Ragdoll]] · [[Weapons and Blaster]] · [[Batch Log]]
