---
type: batch
tags: [batch, enemies, crew, combat, npc-ai]
updated: 2026-12-09
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-09 AI Combat Responsive Chaotic Entertaining]] (prompt, the recording, picker answers)", "Studio session 2026-12-09 afternoon (local file Crimelife city.rbxl): three Play probes (_TempCombatProbe) of the crew against the Smugglers"]
---

# 2026-12-09 AI Combat Speed Movement Spectacle

## Asked for
[[90 Reference/Original Prompts/Tycoon/2026-12-09 AI Combat Responsive Chaotic Entertaining|Prompt]]:

> "You need study and improve teh AI combat system, it feels sluggish, unresponsive and not chaotic enough. Take a look into this video ... I need you to improve teh responsiveness of the combat between AI, find more ideas on how we can make teh ai combat feel more entertaining to watch"

**The recording (17 s):**
- Two Smugglers stood stacked into each other at their turf's edge, at 57 and 78 health the whole time.
- Agent 47 walked beside the player with the pistol up and never fired.
- No one took damage.

**Picker answers:**
- Speed: "Instant reactions", "Everyone shoots", "Hit reactions between NPCs".
- Movement: all four ("Strafe and dodge", "Melee lunges", "Gangs leave turf in a fight", "Spread out, no stacking").
- Spectacle: "Crew finishers", "Callouts and taunts", "Throwables" (not gang wars).
- Kill time: "About 4 s".

## What was wrong (measured before)
In Play, with Agent 47, Vinnie and Brick against the Smugglers at their turf edge:

| What | Measured | Why |
|---|---|---|
| First shot after spotting | 2 to 3 s; Brick's first swing 9 s | The red wind-up line every new target (0.6 to 0.8 s); 4 thinks a second; Brick chased a gunman for seconds |
| Fire rate | Agent 47: 0.75 shots a second | Bursts of 3 to 5, then about 1 s pause; semi-automatics no faster than 0.45 s a shot |
| Shooters on one target | at most 2 | The player's shooter tokens applied between NPCs too |
| Kill time | an 85-health Smuggler took 9 to 12 s against 3 crew | About 5 damage a hit |
| Movement | gunmen stood still once in range | The hold branch only stopped |
| Reactions | none between NPCs | `HitReaction` ran only for a player's hits |
| Stacking | two Smugglers in one spot at the edge | Gun gang members never left their turf box; the personal-space push worked only on patrol |

## What changed
**Speed** (`ReplicatedStorage.Enemy.Combat`, `EnemyAI`, Blaster `ShotResolver`):
- **Against an NPC target** (`Combat.atPlayer` false), using the `NPC_` numbers:
  - no aim line and no shooter tokens;
  - `NPC_REACTION` 0.15 s before the first shot;
  - semi-automatics fire every 0.25 s or slower;
  - bursts pause 0.25 to 0.5 s.
  - **Players keep everything they had:** the red line, at most 2 shooters, the 0.6 to 0.8 s wind-up.
- **Thinking faster:** a fighting NPC (Chase or Attack) thinks every `FIGHT_THINK_INTERVAL` 0.1 s (0.25 s otherwise).
- **Cover against NPCs:** taken less often and for less time (`Tactics.NPC_COVER_CHANCE` 0.3, `NPC_COVER_SECONDS` 1).
- **Damage between NPCs:**
  - an NPC's hit on another NPC deals `NPC_VS_NPC_DAMAGE` x2.5;
  - a hit on a player's crew member deals `NPC_ON_CREW_DAMAGE` x1.5, because at x2.5 four Smugglers wiped the crew in 10 s.
- **Hit reactions between NPCs:** an NPC's hit on an NPC gets the full `HitReaction`: the flinch springs, sparks, thud, grunt, headshot stagger and close shotgun knockdown. A gang member or officer shot to 30 % goes down and crawls (`Downed`, Blaster's Tagged). Never a crew member: `Downed.willDown` leaves the crew out.
- **Out of the fight** (`EnemyAI.outOfFight`): a body that is down, dazed or being finished is left alone, as if dead, so the crew can finish it.

**Movement:**
- **Strafing:** a gunman holding its ground strafes (`EnemyAI:_strafe`): a 4.5 to 6.75 stud step every 0.9 to 1.8 s where there is room, run 30 % of the time. The police suppressor uses the same code.
- **Dodging** (when shot) and rolling to cover were already there.
- **Melee lunges** (`EnemyMoves.lunge`):
  - a melee fighter 5 to 16 studs from its target dashes in over 0.3 s, with the CrewDash clip, to 2.8 studs short;
  - it swings at once; an NPC it lands on staggers 0.45 s (a shoulder charge);
  - at most once every 2.2 s.
- **Leaving the turf in a fight:** a gun gang member chases up to `Tactics.GUN_CHASE_SLACK` 40 studs out of its block (melee: 60, as before).
- **No stacking in a fight** (`EnemyAI:_keepApart`): within 3 studs of a fighter on its own side, it steps 3.5 studs away for 0.35 s, still shooting.

**Spectacle:**
- **Crew finishers:**
  - `CrewService.finishStep`: a member claims a hostile within 30 studs that is down and crawling or dazed (75 % a body, rolled once), runs to it, and finishes it.
  - `Finishers.npcFinish` does the move:
    - a ground move (the six) on a crawler, or a standing move paired with the victim's clip on a dazed one;
    - a gun goes away for an unarmed move; a melee weapon may get its own move;
    - the kill is the member's.
  - Everyone sees and hears it: `FinishFx` "Move" now accepts a model, and `FinisherClient` follows the member's clip. Nearby civilians film it.
- **Callouts and taunts** (`Enemy.Scripts.Callouts`, new):
  - **Gang lines:** spot, taunt, reload, hurt, kill, throw, man down.
  - **Crew lines:** spot, taunt, reload, hurt, kill, finisher, a cheer when its fight is over.
  - They use the officers' bubble (`PoliceBrain.sayModel`, one line per 3.2 s a speaker) on a red plate for gangs and a green one for the crew (`PoliceClient`).
  - Kid-safe, no dash as punctuation.
- **Throwables** (`Enemy.Scripts.Throwables`, new):
  - **When:** a gang member in Attack checks every 2 s. It throws when the target is 12 to 55 studs off: 45 % at a group (2 or more hostiles within 10 studs), 20 % at a lone target. At most one throw per member every 14 s and per gang every 5 s.
  - **The throw:** the gang member stops, shouts, and throws overarm (the CrewThrow clip). A ring on the ground shows where it lands for the whole flight: red for a grenade, orange for a molotov.
  - **Grenade:** goes off 0.45 s after landing (anime Blast, boom, camera shake): 35 damage down to 40 % at its 11-stud rim, a throw and a stagger (`ShotResolver.hurt`).
  - **Molotov:** a 7-stud fire patch for 4.5 s, 5 damage every 0.5 s.
  - `Throwables.lob` is now the one arc for the crew's flasks and grenades too (`CrewAbilities`).
- **Tests:** `NpcFights_Test`, 7 cases: the pace, the slack, the lunge reach, the throw odds, the lines, the rules on who is out of a fight and who goes down, and what a crew member may finish.

## Decisions
See [[Weapon and Combat Decisions]] (NPC fights, 2026-12-09 afternoon). In short:
- The player-facing rules stay for players.
- The crew takes x1.5 rather than x2.5.
- Downed and dazed bodies are left to the finishers.
- Gangs strafe, lunge and throw at players too.

## Asset sources
- **Nothing new:**
  - the CrewDash and CrewThrow clips (crew abilities, made through animate-roblox-characters);
  - the finisher clips;
  - the anime Blast and Flame (Combat.AnimeFX);
  - the heists' boom.
- **Glass break:** 9114590297, the same as CrewAbilities.
- **Car whoosh:** from Vehicles.VehicleFX.

## Statement check

| Statement | Result |
|---|---|
| "sluggish, unresponsive" | Met by measure, see Verified. |
| "not chaotic enough" | Met by measure: 26 to 28 hit reactions, 2 to 3 downed, 5 rolls, 2 lunges, 4 throws and about 30 shouted lines in a 30 s fight that had none of these before. |
| "find more ideas ... entertaining to watch" | Ten ideas offered in the pickers; the seven picked are built. |
| Kill time "About 4 s" | Met: 4.0 s for a fresh Smuggler against 3 crew. Later kills ran 0.3 to 3.2 s on Smugglers already downed or caught by a grenade. |
| Blood stays non-realistic ([[Content Maturity Rules]]) | Met: sparks, dust, flame; no blood. |
| No dash in player text | Met (the test checks every line). |
| Phones first | Nothing new on the HUD. The bubbles are the officers' world bubbles; the rings are world parts. |

## Verified
**Suite:** 481 of 481 in Play (474 before, plus 7).

**Play probes** (3 crew against the Smugglers at their turf edge, the player standing by):

| | Before | After |
|---|---|---|
| Agent 47's first shot | 3.0 s | 1.6 s |
| Vinnie's first shot | 5.1 s | 2.1 s |
| Brick's first swing | 9.1 s | 4.2 s (2 lunges) |
| Kill time, fresh Smuggler | 9 to 12 s | 4.0 s (first run, crew at x2.5: 1.8 s) |
| Crew after 30 s | 2 kills in 16 s, all alive | all alive, 6 kills |
| Same-side fighters under 1.5 studs | (the recording's stack) | 0 of 178 samples |
| Smugglers out of their block | 0 | up to 35 studs |

- **Throws:** 2 natural and 2 forced; the grenade hurt and threw a crew member, two civilians and the player standing in it. No errors and no think errors.
- **Bubbles on the client:** 11 in 16 s, gang lines on the red plate ([120, 28, 34]).
- **Server frame time:** 16.9 ms idle, 17.3 ms in a five-fighter fight (worst spikes 82 and 140 ms, the second right after a 300-stud teleport).
- **Mirror:** `diff.py` against the saved place: 0 changed.

## Not verified
- **Nothing watched on screen:** `screen_capture` hangs. The strafing, lunges, finishers, rings and bubbles were checked by read-back and counters, not by eye.
- **Not exercised:**
  - a crew finisher on a dazed (standing) victim: the probes' one finisher was on a crawler;
  - police against gangs under the new pace;
  - heist guards, which keep their own `GuardPost` and are unchanged.
- **Phone layout:** no new HUD.

## Left open
- **Your look:** watch your crew take a turf; say whether the pace, the strafing, the lunges and the finishers read right.
- **Your call:**
  - gangs now also strafe, lunge and throw grenades and molotovs at players (red ring first);
  - a gang grenade hurts civilians standing in it.

## Links
- [[Enemies and Spawner]]
- [[Crew]]
- [[Weapon and Combat Decisions]]
- [[Melee]]
