---
type: reference
tags: [prompt, original, tycoon, vehicles, traffic, police, civilians, ragdoll, rea-games]
updated: 2026-12-04
sources: ["The developer's message, 2026-12-04, and two picker rounds the same day"]
---

# 2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians

Verbatim:

> For crimelife, I want to ask, could you replicate the car system and the ragdoll civilians from this Roblox game https://www.roblox.com/games/116897693409327/Criminal-Life
> Using this skill https://github.com/morluto/rea (install under this folder)
>
> What I want from this game is the driving/car system and teh civilians system

Claude's answer before the pickers: REA (morluto/rea) analyses programs on the local disk (native, JS/Electron, .NET, websites). A Roblox game's server scripts never leave Roblox, and its client scripts can only be pulled out with an exploit injected into the Roblox client: against Roblox's Terms of Use (account and group ban risk) and a copy of Criminal Gun Studio's work (their place has `copyingAllowed` false). Not done. Building our own version of the same mechanics is fine.

Criminal Life (universe 10775543660, Criminal Gun Studio group 335917198) describes itself as: open world, 20+ vehicles to steal, buy and customise, police, SWAT and helicopter chases, street races, gangs.

Picker answers, round 1 (2026-12-04):
- Reference: "You play, I build (Recommended)" (the developer plays Criminal Life and sends notes or recordings of what they like; Claude builds CrimeLife's own version).
- Tool: "Actually use this one: https://github.com/erkamyaman/rea-games.git" (installed: cloned to `Documents/Roblox/rea-games`, skill linked at `Documents/Roblox/.claude/skills/rea-games`). Its record and verify loop needs a game it can run locally with a fake clock and seeded random numbers; it says network games "need more work". Used for its clean-room method and the GAME.md spec format: [[Cars and Civilians Behavior Spec]].
- Cars: "NPC traffic", "Handling feel", "Police car chases" (not "Steal cars").
- Ragdoll: "Thrown by cars", "Knocked down by hits", "Stumble and fall", "Fall from heights" (all four).

Picker answers, round 2 (2026-12-04):
- Keys: "Space drift, Shift boost, F out (Recommended)" (phones: DRIFT, BOOST and GET OUT buttons; pads their own buttons).
- Boost: "Nitro bar that refills (Recommended)" (about 4 s of boost, refills in about 8 s).
- Get-up clip: "Animation skill, GIF first (Recommended)" (animate-roblox-characters, Route C, uploaded to group 4998611 and wired, a GIF for review).
- Police cars: "Only at 3+ stars" (2 cars at 3 stars, 3 at 4, 4 at 5; leave the car and the officers get out on foot).

Follow-up (2026-12-04, later): "I have opened Blender". Plan picker for the two get-up clips: "Go with this plan (Recommended)" (about 1.4 s each; from the back: sit-up on the hands, sit with knees up, roll forward into a crouch, stand; face down: push-up, hands and knees, one knee with the right foot forward, stand; both end on the idle pose).
