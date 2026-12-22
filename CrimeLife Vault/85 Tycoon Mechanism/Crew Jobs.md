---
type: reference
tags: [tycoon, plan, crew, performance, tycoon-mechanism]
updated: 2026-12-22
sources: ["[[Tycoon Plan]]", "[[Crew]]", "[[Compound Floor Plan]]", "CrimeLifeRoblox/CityScripts/ReplicatedStorage.Crew.Config.luau (the 45 characters)"]
---

# Crew Jobs

How the 45 characters run the base. Part of [[Tycoon Plan]], approved 2026-12-22.

**One job at a time** *(picked)*: every member is on **Work**, **Guard** or **With you**. Today only five slots do anything and the rest of a collection stands idle; with jobs, every pull has a place to go.

## What a worker does for a station
| Station has | It runs at |
|---|---|
| Nobody | 40% |
| One Common | 100% |
| Each further worker | +20% |
| You, working it by hand as well | +50% while you are there |
| Loot in it | x3 on all of that, 4 minutes |

A worker's part is multiplied by rarity (Common 1, Rare 1.25, Epic 1.6, Legendary 2), by 10% a star, and by **1.5 at their own trade**. An empty spot never lowers anything, so buying one is never a mistake.

## Where they work
| Room | Spots | Trade | What it does |
|---|---|---|---|
| Scrap Foundry | 3 | Scrap | Money line 1 |
| Bar | 1 | Bar | Hurt crew heal faster; brings buyers |
| Dispatch | 1, later 2 | Runner | Fetches a small load every few minutes |
| Reception | 1 | Fixer | Collects the cash box; better buyer orders |
| Printers | 3 | Paper | Money line 2 |
| Cash Counting | 1 | Paper | Raises the cap |
| Shooting Range | 1 | Fighter | Two others gain XP while they work |
| Chop Shop | 3 | Cars | Money line 3 |
| Gold Refinery | 3 | Gold | Money line 4 |
| Vault | 1 | Gold | More offline hours |
| Gate, towers, watchtower | 1 to 5 | Guard | Defend; see an attack coming |
| **Total** | about 20, plus 3 with you | | Out of 45 |

## Trades (first draft, one field per character)
| Trade | Who |
|---|---|
| Scrap | Ryder, Lamar, Denver, Marv, Tony Soprano, Trevor Philips |
| Paper | Nairobi, Harry, Jesse Pinkman, Polly Gray, Tommy Vercetti, The Professor, Thomas Shelby, Tony Montana |
| Cars | Franklin, Niko Bellic, CJ, Dom Toretto |
| Gold | Berlin, Danny Ocean, Hans Gruber, Jack Sparrow, Heisenberg, Lupin III |
| Bar | Fredo, Big Smoke, Arthur Shelby, Harley Quinn, Poison Ivy |
| Runner | Badger, Tokyo, Catwoman, Michael De Santa, Arthur Morgan |
| Fixer | Saul Goodman, Gus Fring, Don Corleone |
| Guard, Fighter | Skinny Pete, Sweet, Mike Ehrmantraut, Goro Majima, Agent 47, John Wick, Kiryu Kazuma, Joker |

## Changing jobs
- **At the spot:** walk up to it, one tap, pick a face. The game suggests the best free member first.
- **In the crew menu:** a job line on each card.
- **New recruits go to an empty spot by themselves** (the existing autofill, pointed at jobs first).
- **"Come with me"** at any worker swaps them with someone who is with you.

The existing slots stay for the three who walk with you. Slots 4 and 5 become the first two guard posts.

## Life at the station
- Each trade has one work clip and one idle; the character's own walk and idle packs carry the personality.
- They talk (`Crew.Lines`), sit in the Bar on a break, and cheer when loot comes in.
- **Crew trouble** *(picked)*: asleep on the job, two who dislike each other in one room, hurt after a robbery, one skimming the box who runs when you come near. Resolved in ten seconds, in person.

## The index
All 45 as shadows on the wall of the Bar. Counted goals (5, 10, 20, 30, 45) each open something real: a third crew member with you, a second Dispatch van, a bar act, a building skin. Counted goals that open new areas are what drives Build a Bakery's recipe book.

## Performance: workers are pictures, not NPCs
A following member costs the server about 0.25 ms a second ([[Crew]]). Six players with twenty workers each as full NPCs would be 120 of them. So:
- **The server keeps only the assignment** (who, which spot) and does the income sum from time stamps.
- **Each phone or PC draws the workers itself,** only for plots nearby, from the stripped looks in `ReplicatedStorage.CrewLooks` that the crew menu already uses. A work clip, no physics, no AI. Far away they stand still, further away they are gone.
- **Only guards and the three with you are real NPCs.** In a gang attack the workers duck.
- Budget to prove in phase T2: no more than 12 animated workers at once on a phone.
