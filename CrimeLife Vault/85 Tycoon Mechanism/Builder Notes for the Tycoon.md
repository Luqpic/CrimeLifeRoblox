---
type: reference
tags: [tycoon, plan, building, builder, tycoon-mechanism]
updated: 2026-12-22
sources: ["[[Compound Floor Plan]]", "CrimeLifeRoblox/docs/crimelife-compound-plan.html", "[[Tycoon Plan]]"]
---

# Builder Notes for the Tycoon

What the plan asks of the builder. **The layout does not change.** Rooms, sizes and levels stay as drawn in the compound plan. This adds a build order and a few invisible marker parts. Nothing here has been sent to the builder: the developer decides.

## Finish these rooms first
Players spend their first half hour here, so they matter more than all the rest together:
1. Scrap Foundry
2. Bar and Stage
3. Reception and Yard
4. Dispatch
5. Warehouse

Then the upper floor (Printers, Cash Counting, Tailor below), then the weapon rooms, then the garage side, then penthouse, bunker, roof and walls.

## Marker parts to add
All invisible, anchored, no collision, one stud thick. `CameraPoint` is already in the plan.

| Name | Where | Why |
|---|---|---|
| `Spot_1`, `Spot_2`, `Spot_3` | On the floor where a worker stands at a machine, front face towards the machine. Leave 4 × 4 studs clear around it. | A crew member stands there |
| `BuyPoint` | In front of each purchase, where a player can stand | The buy button appears there |
| `LoadPoint` | At each money line's intake | Loot goes in there |
| `CarDrop` | A flat 14 × 26 area outside the Foundry's north roll-up; a second one at the Chop Shop's east roll-up | Stolen cars are left there |
| `CashBox` | At the Reception desk | Where the money is collected |
| `StartSpot` | Outside the Foundry's north roll-up, about 14 studs in front of the wrecked car, facing the building | A brand-new player appears here: the yard's spawn pad is about 150 studs away, too far for the first ten seconds |

Added 2026-12-22 evening, for the goods and trophies of [[How It All Connects]] and [[Endgame Plan]] (cheap now, slow to add later):

| Name | Where | Why |
|---|---|---|
| `Shelf` | One flat place about 4 × 2 at table height, by the door, in the Foundry, Bar, Dispatch, Printers, Tailor, Weapon Shop, Chop Shop and Refinery | What the room makes for you lies there |
| `Trophy_1` to `Trophy_12` | Free floor of 5 × 5, or a wall 6 wide, in Reception and the Exec Hall, seen from the main door | The big things you stole stand there |
| `Board` | The City Map Wall in Dispatch, kept free 10 studs in front | The Crime Spree board |

| Room | Spots |
|---|---|
| Foundry, Printers, Chop Shop, Refinery | 3 each |
| Bar, Reception, Cash Counting, Range, Vault | 1 each |
| Dispatch | 2 |
| Gate and each tower | 1 each |

## One Model per purchase: run 1
These 26 are separate Models. Names in brackets are the ones on the drawing.
- **Foundry:** Power Press (new), Scrap Feeders 1 to 6 (Droppers D1 to D6), Conveyor, Moulder, Loader's spot, Sorter's spot, Bigger Cash Box, Hydraulic Press (a bigger press beside the first), Double Moulder.
- **Bar:** Bar Counter, Stools, Jukebox, Stage and Lights.
- **Warehouse:** Loot Shelves, Forklift, Second Shelves.
- **Dispatch:** Radio Desk, Runner's Van, City Map Wall.
- **Reception:** Order Board (wall board with a phone), Southside Sign.

Each room's floor, walls, ceiling and lights come free with its first purchase. Players must never pay for a wall, a lamp or a path on its own: it was the main complaint in the army games.

The Foundry's shell stands from the first second, before anything is bought.

## Two new props
- **A hand press** for the Foundry, about 6 × 6 × 8, with an open mouth at chest height.
- **A wrecked car** whose doors, bonnet, boot and wheels are separate parts. One of the game's own cars can be cut up for this; Claude can do it if the builder prefers.

## Keep clear
- The drive from the south gate up the east lane to the Foundry's north side, 14 studs wide, no steps.
- The line from the walk-in entrance to the cash box. Gang attackers run it, so give it cover to fight from.
- Room for three or four people around the Bar counter: new recruits arrive there.
