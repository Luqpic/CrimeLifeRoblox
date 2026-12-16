---
type: reference
tags: [prompt, robbery, crew, police, testing, skills]
updated: 2026-12-16
sources: ["The developer's request, 2026-12-16"]
---

# 2026-12-16 Robbery Places Polish Playtest Agent New Skills

## The prompt (verbatim)

> For crimelife, I want you polish up the robbery places, I notice that my crew won't attack ready made polices that are in the new station place for example. I need you to assign an agent that will play test and try to break the robbery systems, you will review and overcome them and then play test it again to ensure it's been fixed. I believe the robbery places have alot of bugs right now. Do one by one for each ofthem
>
> I want you to also try out this skill for crimelife development:
> unzip roblox-vfx.zip -d ~/.claude/skills//Users/luqpic/Downloads/roblox-trailer.zip /Users/luqpic/Downloads/roblox-vfx.zip /Users/luqpic/Downloads/roblox-game-pipeline.zip /Users/luqpic/Downloads/roblox-ui-maker.zip /Users/luqpic/Downloads/studify.zip /Users/luqpic/Downloads/roblox-game-score.zip

## Found before asking
- The crew may fight a posted guard (`WitnessRole` Guard: the News Station's Police posts, the Bank and Casino guards) only while its owner is a participant (`EnemyAI:_hostileTo` -> `EnemyAI.crewInHeist`, player attribute `InHeist` from `BankInstance.markHeist`). A guard that fights the player before the robbery starts, or a player who is not yet a participant, leaves the crew watching.
- The six skills were read before install (scripts run only local ffmpeg, ffprobe and a local Chrome; nothing sends data out) and copied to `~/.claude/skills/`.

## The pickers

| Question | Answer |
|---|---|
| When the crew fight posted guards | "When they fight you (Recommended)": a guard that shoots or targets you or a member, or one you order ATTACK on, is fair game, even before the robbery |
| Playtest agent model | "Sonnet 5.5 (Recommended)": one agent per place, resumed for the retest; Claude checks every finding and makes every fix |
| Saving | "Yes, save after each place (Recommended)": the local file after each place passes its retest; never published |
| New skills this batch | roblox-game-pipeline, roblox-vfx, roblox-ui-maker; "I don't want stud style" (studify out; ui-maker without its stud default) |

## Added mid-batch (verbatim)

> Also just task but ensure the cursor is always a free cursor when there's a frame GUI on the screen while you are equiping a weapon so your screen is not stuck on your camera. Apply this to future modukes (save to memory)

## Answered mid-batch
- News Station "way up" picker: "There's a ladder that you can go to teh end of teh news station that leads you up" (the rung ladder at x -678.6, z 1104.5).

Batch: [[70 Batches/2026-12-16 Robbery Places Playtest and Polish|2026-12-16 Robbery Places Playtest and Polish]]
