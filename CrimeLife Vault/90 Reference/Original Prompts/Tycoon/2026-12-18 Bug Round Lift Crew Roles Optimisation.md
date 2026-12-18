---
type: reference
tags: [prompt, bugs, crew, gore, ragdoll, casino, lift, optimisation]
updated: 2026-12-18
sources: ["The developer's request, 2026-12-18, with three screenshots (assets/2026-12-18 *.png)"]
---

# 2026-12-18 Bug Round Lift Crew Roles Optimisation

## The prompt (verbatim)

> For crimelife, tehre's a bug
> [Image #1] Duffel bag is small
> [Image #2] Bullet shot decals float on face and body, I want it ON teh surface of the body [Image #3]
> When I die, teh player just hangs rather than ragdoll to teh ground
> When I am in gunfight, my bullets would land on my crew which tends to block the fight, make my bullets noclip to the crew
> The elevator on the casino is filled with gaps and holes, i need it in a clean build. Use sculta to model teh elevator using ethe xisiting elevator
> When npc dies in an exploding car, make their limbs all detached using our gore system
> Hide my crew whenever I am in a dialogue menu
> We don't need crew drivers, change their traits to something else
> for casino's hack, reduce 30 seconds to 15 seconds
>
> Optimisation
> Reserahc how open worlds and GTA like games ted to optimsie theeir games, and how roblox otpimised their heavy open words and apply to thsi game. it gets laggy when you have fights

Screenshots: ![[assets/2026-12-18 duffel small.png]] ![[assets/2026-12-18 wound decals floating face.png]] ![[assets/2026-12-18 wound decals floating body.png]]

## Found before asking
- The casino lift's top cab (`Workspace.Lifts.CasinoTop`, behind the vault door) is only a back wall, a handrail, a light and a panel: open sides, no floor, no doors. The underground cab (`Lifts.CasinoUnder` + `CasinoUnderground.CasinoLiftDown.Elevator`) is complete.
- The "hack" timer is the upload hold after each computer's puzzle: `CasinoShared.Config.UploadSeconds = 30`.
- The driver-class crew: Fredo (`Mumbles`, "Driver", text only), CJ (`Rocket`, "Getaway ace", the police-car shake-off in `CrewAbilities`), Dom Toretto (`Nitro`, reuses Rocket's ability), Badger (`Twitch`, "Runner", in the DRIVER class).
- Map: 110k parts, 1,426 lights, 46,700 shadow-casting parts; StreamingEnabled on (target 512, min 128).

## The pickers

| Question | Answer |
|---|---|
| Crew drivers | Fit each one: Fredo Bag man (THIEF, bigger bag share), CJ Street soldier (FIGHTER, smoke grenade), Dom Bodyguard (TANK, covers you); Badger a THIEF |
| Duffel | Full size, high on the back |
| Lift | Both cabs, one design (Sculta, on the underground cab's look) |
| Optimisation trade-offs | Shadows off small props, Lights only near you, Far NPCs animate less, Simpler far meshes |
| Save | Yes, save after each part |
| Car gore | In the car + its blast: arms, legs and head |
| Dialogue | Every crew + the crew strip hide on your screen |
