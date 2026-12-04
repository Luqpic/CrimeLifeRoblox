---
type: decision
tags: [decision, vehicles, traffic, police, civilians]
updated: 2026-12-04
sources: ["The developer's pickers, 2026-12-04: [[90 Reference/Original Prompts/Tycoon/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|the prompt]]"]
---

# Vehicle and Traffic Decisions

## 2026-12-04: another game's systems are rebuilt from what they do, never copied
The developer asked for Criminal Life's car system and ragdoll civilians "using" REA, then rea-games. Neither can read a Roblox game; pulling its client scripts would need an exploit in the Roblox client (against the Terms of Use, a ban risk for the account and the group) and would copy another studio's work (their place has copying off). The developer picked "You play, I build": they play the game and send notes or recordings, Claude builds CrimeLife's own version and writes the behaviour down in the GAME.md format ([[Cars and Civilians Behavior Spec]]).

## 2026-12-04: what was picked
- Cars: NPC traffic, handling feel, police car chases. Not stealing cars.
- Ragdoll civilians: thrown by cars, knocked down by hits, stumble and fall, fall from heights.
- Keys: Space drift, Shift boost, F out (phones DRIFT, BOOST, OUT; pads X, R1, B).
- Boost: a nitro bar that refills (4 s, 8 s to refill).
- Get-up clip: the animation skill, GIF first.
- Police cars: only at 3+ stars (2 / 3 / 4 cars).

## 2026-12-04: how NPC cars move (Claude's call)
Physics movers (an AlignPosition and an AlignOrientation) on server-owned rigs, along a road graph read from the map: smooth on every screen, a few property writes a frame, and a ram can still knock one loose. Not a stepped suspension for every NPC car (server cost) and not anchored CFrames (jerky on clients, nothing to ram). Police drive the centre line, clear of both traffic lanes; traffic pulls over for a siren.

Related: [[Traffic and Police Cars]] · [[Vehicles and Garage]] · [[Decisions MOC]]
