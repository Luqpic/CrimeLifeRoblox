---
type: reference
tags: [prompt, crew, animation, vehicles, world, audio]
updated: 2026-12-11
sources: ["The developer's request, 2026-12-11 (after the day-night batch), with one screenshot"]
---

# 2026-12-11 Ryder, Street Variants, Alarm, Car Stuck, Crew Teleport, Driving, Carry

## The prompt (verbatim)

> Some bugs:
> - Rework Ryder's idle animation and idk if it's me or not but I didn't see Ryder's running and jumping animation
> - I notice there's some duplicate variants of the same street objects such as the fire hydrant, stick with the original low poly designs. Apply this to all teh street objects that has a second variant
> - I don't like teh robbery alarm backround noise
> - Soemtimes when I get run over by a car and I am underneath it, I get stuck[Image #1]
> - Sometimes when my crew is robbing something, they still teleport to me while playing tehir robbing animation which is awkward
> - Driving aniamtion looks awkward, take inspo from OBT's driving aniamtion
> - Add a carry objects aniamtion (for carrying illegal supplies)

Image #1: the player's character wedged under a blue van between its wheels, a crew member's plate (Saul Goodman, Healer) and a Disrupters gang badge above.

## The pickers

| Question | Answer |
|---|---|
| Which place to work in and save | "Crimelife Map (Recommended)": the open cloud place (placeId 127108882026285, the developer's own account), saved after each verified part, never published |
| The robbery alarm | "A different, softer loop" (a quieter CC0 alarm from Openverse, still looping during a heist) |
| Driving | "The OBT way (Recommended)": hop in with a jump arc, a dip and bounce on the seat, a calm sit with both hands on the wheel, a climb out over the side; the lean, boost and look-back clips go |
| Ryder | "Jump + fall for all crew", "New idle for Ryder", "New run for Ryder", "New walk for Ryder" (all four) |

## Found before asking
- Ryder (`Sparky`) plays his own pack run in Play (127895163284884 at 1.3x while moving 20 studs/s, the pistol hold on the arms only). No crew member has a jump or fall clip: `EnemyMoves.checkJump` sets `Humanoid.Jump` and the body hops in its run or idle.
- The map's own street set (`Map.City.Props`): 22 `FireHydrant`, 23 `BinDesign_1`, 11 `Bench`. The Creator Store `Hydrant` and `TrashCan` placed on 2026-12-11 are the second variants; the meters, bollards, bike racks, vending machines and bus stops have no original.
- The alarm: `BankVault.AlarmSpeaker.AlarmSound` (cloned to every location's hosts while a heist runs, RollOffMaxDistance 10000) and the vault door's `Alarm` on its spinning light, both "ALERT.flac" (86264239118051).
- Stuck under a car: a moving car's Chassis is in group `CarFast` (off with people); below 8 studs/s it goes back to `Car` (solid) even with a body inside its box.
- The crew teleport: `rescue`'s stuck check reads `member.moving` / `member.toSpot`, which only `follow` sets; while a member robs they stay from its last follow, so it is "not closing on its spot" for 3 s and is put beside the owner, its rob clip still playing.

Batch: [[70 Batches/2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry|2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry]]
