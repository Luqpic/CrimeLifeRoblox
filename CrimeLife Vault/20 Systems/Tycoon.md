---
type: system
tags: [system, tycoon]
updated: 2026-12-23
sources: ["90 Reference/Original Prompts/Tycoon/2026-12-23 Build The Tycoon Run 1.md", "85 Tycoon Mechanism/Tycoon Plan.md", "tools/tycoon/pacing.py"]
---

# Tycoon

Run 1 "Corner Crew" of the plan in [[Tycoon Mechanism]], built 2026-12-23. The design and its reasons are there; this note says what runs in the city and where.

Skills: `roblox-game-systems`, `roblox-world-building`, `roblox-ui`, `roblox-data-stores`.

## What it does
- **A plot has a compound.** The rooms of the approved [[Compound Floor Plan]] at exact size (Foundry, Bar, Warehouse, Reception, Dispatch and the yard), painted concrete and steel with props of the old HQ. The builder's rooms replace them by name.
- **By hand first:** rip a part off the wreck, carry it to the press: $50. A friend who carries gets $50 too.
- **26 buys** from see-through ghosts in the room (hold the prompt, or tap BUY in the BUILD window from anywhere on the plot). One offer until the press stands, then the next three.
- **Crew at five posts** (press, loader, bar, sorter, radio) by rarity, stars and trade. Empty posts take the best free member by themselves; the post's prompt or CREW > WORK swaps them.
- **Loot makes it hot:** a stolen car on the drop or a robbery's rest brought to the press runs the machines at x3 for four minutes a load.
- **A haul:** half on the spot, the rest at the press, topped up to two minutes of income. Dying on the way loses the rest.
- **Shelf goods** from the Radio Desk on: a plate (50 damage), a round (each member gets up once), a tip (+25 % at one named place). They come along when you leave and go back on the shelf unused.
- **Cash box:** ten minutes of income while you are away (twenty with the bigger one), paid as you step on the plot. Offline: half the rate for two hours.
- **Go Bigger** at $360,000 with all 26 bought: rooms and cash go, income doubles, crew, cars, guns and skins stay. Run 2's rooms do not exist yet, so the second one reads SOON.

## Where it lives
| Part | Place |
|---|---|
| Buys, prices, gains | `ReplicatedStorage.Tycoon.Catalog` (from `tools/tycoon/pacing.py`) |
| Sums, pure | `ReplicatedStorage.Tycoon.Economy`, `.Goods`, `.Opening` |
| State, money, saving | `ServerScriptService.Tycoon.TycoonService` (profile key `tycoon`) |
| Scrap, hauls, goods, the opening | `ScrapService`, `HaulService`, `GoodsService`, `OpeningService` beside it |
| The compound | `ServerStorage.TycoonTemplate`, made by `ServerStorage.BuildScripts.BuildTycoonTemplate`; put on a plate by `PlotBuild` |
| In Edit | `Workspace.TycoonEditPreview` on Plot3 (removed when the game starts) |
| On screen | LocalScripts `TycoonClient` (ghosts, NEXT card), `TycoonFX` (machines), `TycoonWorkers` (people), `TycoonMenus` (BUILD, JOBS), `TycoonGoods` (racks, kit strip, wall map) |
| Test bench | `ServerStorage.DevTools.TycoonBench`, same file as `tools/tycoon/bench.luau` |
| Tests | `Tycoon_Test` (23) |

A built plot is `Workspace.Tycoons.<PlotName>` with the attributes Owner, Frame, Owned, Jobs, Goods, HotUntil, Run. The clients draw from those and from `Tycoon.Remotes.Beat`.

## How it works
- **One owner.** `TycoonService` holds the state; every other script asks it. Money goes through `CurrencyService` only.
- **Plan coordinates:** `Frame * CFrame.new(x - 180.5, y, z - 150)`.
- **Workers are local copies.** The server knows only who works where. Each post has a clip made for it and a step from its marker that puts the hands on the machine (`TycoonWorkers.POST`). Props: crate, shaker, mic, the loot being sorted.
- **The rip:** `CarryBox` and `TycoonRip` play together; the part comes away at 0.65 s (`ScrapService.OFF_AT`). Falling over before that leaves it on the wreck.
- **City pay counts in seconds of your income** (turfs, crew feuds, challenges, the police fine), never more than two minutes of it.

## Extend it
- **A new buy:** a row in `pacing.py` and `Catalog.BUYS`, a model with that id in the template's `Purchases` (BuyPoint, and Spot_1 for a post).
- **The builder's rooms:** see [[Builder Notes for the Tycoon]]. Same names, same markers, nothing else to change.
- **A new post:** `post`, `trade` and `job` in the row, then a `POST` entry with its clip.

## Watch out
- Rebuild the template through a clone of the build module, then refresh the Edit preview.
- `require` from `execute_luau` returns its own copies: drive the tycoon through the bench script.
- Coming home counts within 26 studs of the press, not at the gate.
- A bought machine drops in from 7 studs up for 0.42 s: anything placed on its marker in that time must be placed again ([[Streaming and Replication Traps]]).

## History
- 2026-12-23: built. [[70 Batches/2026-12-23 Tycoon Run 1|2026-12-23 Tycoon Run 1]]
