---
type: system
tags: [system, tycoon]
updated: 2026-12-24
sources: ["90 Reference/Original Prompts/Tycoon/2026-12-23 Build The Tycoon Run 1.md", "85 Tycoon Mechanism/Tycoon Plan.md", "tools/tycoon/pacing.py"]
---

# Tycoon

Run 1 "Corner Crew" of the plan in [[Tycoon Mechanism]], built 2026-12-23. The design and its reasons are there; this note says what runs in the city and where.

Skills: `roblox-game-systems`, `roblox-world-building`, `roblox-ui`, `roblox-data-stores`.

## What it does
- **A plot has a compound.** The rooms of the approved [[Compound Floor Plan]] at exact size (Foundry, Bar, Warehouse, Reception, Dispatch and the yard), painted concrete and steel with props of the old HQ. The builder's rooms replace them by name.
- **By hand first:** rip a part off the wreck, carry it to the press: $50. A friend who carries gets $50 too.
- **26 buys** from see-through ghosts in the room (hold the prompt, or tap BUY in the BUILD window from anywhere on the plot). One offer until the press stands, then the next three.
- **The first roll (2026-12-24):** a new player opens a free recruit crate before anything else (goal "roll", the crate's real odds); a cab drops the member off, they walk along and take the press once it is bought. Given once.
- **Crew at five posts** (press, loader, bar, sorter, radio) by rarity, stars and trade. Empty posts take the best free member by themselves; the post's prompt or CREW > WORK swaps them. **Whoever works stays there** until COME WITH ME, a swap or FIRE; training and Go Bigger keep the post for them (`state.was`).
- **Loot makes it hot:** a stolen car on the drop or a robbery's rest brought to the press runs the machines at x3 for four minutes a load.
- **A haul:** half on the spot, the rest at the press, topped up by income: two minutes for $2,000 of loot, 20 s more for each $1,000 past that, less for less (`Economy.haulSeconds`). A full Bank bag is worth 6:20, a full Casino bag 9:40. Trips from one robbery add up to what one big bag pays. Dying or being arrested on the way loses the rest, and the player is told how much.
- **Shelf goods** from the Radio Desk on: a plate (50 damage), a round (each member gets up once), a tip (+25 % at one named place). They come along when you leave and go back on the shelf unused; a plate that took a hit or a round somebody used is gone, by quitting too.
- **Cash box:** ten minutes of income while you are away (twenty with the bigger one), paid as you step on the plot. Offline: half the rate for two hours.
- **Go Bigger** at $360,000 with all 26 bought: rooms and cash go, income doubles, crew, cars, guns and skins stay. Run 2's rooms do not exist yet, so the second one reads SOON.

- **The opening ends** with the first robbery brought home, or at the 16th buy (`Opening.OVER_AT`), and with it the shield and the short HUD. `UI.OpeningHud` holds the HUD pieces back and finds them wherever they stand in their gui (on touch the tiles move into the MENU tray).
- **No plot left** (more players than six): no opening, no shield, no cash box, hauls pay in full on the spot, and the next plot that comes free is theirs at once.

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
| The cheater | `ServerStorage.DevTools.TycoonAbuse`, same file as `tools/tycoon/abuse.luau`: plays the known loopholes, result in the workspace attribute `Abuse`; a line that starts with BAD is a hole that opened again |
| Tests | `Tycoon_Test` (27) |

A built plot is `Workspace.Tycoons.<PlotName>` with the attributes Owner, Frame, Owned, Jobs, Goods, HotUntil, Run. The clients draw from those and from `Tycoon.Remotes.Beat`.

## How it works
- **One owner.** `TycoonService` holds the state; every other script asks it. Money goes through `CurrencyService` only.
- **Plan coordinates:** `Frame * CFrame.new(x - 180.5, y, z - 150)`.
- **Workers are local copies.** The server knows only who works where. Each post has a clip made for it and a step from its marker that puts the hands on the machine (`TycoonWorkers.POST`). Props: crate, shaker, mic, the loot being sorted.
- **They walk to their post** from where they were last seen, along a path (`TycoonWorkers.wayTo`), five seconds at most. A path's points hover about a stud, so each is dropped to the floor by a ray.
- **The cab** is drawn by the player's own screen, which tells the server once the crates are closed (`Tycoon.Remotes.Arrive`); without that it comes `CAB_LATEST` (90 s) after the roll.
- **`CrateFirst`** on the player hides the scrap prompts while the crate waits: both answer to E. `HideIfPlayerAttribute` takes several names, "A,B".
- **The rip:** `CarryBox` and `TycoonRip` play together; the part comes away at 0.65 s (`ScrapService.OFF_AT`). Falling over before that leaves it on the wreck.
- **City pay counts in seconds of your income** (turfs, crew feuds, challenges, the police fine), never more than two minutes of it.

- **The shield is one rule,** `Crew.Rivals.shielded`: a new player's side (the player and their crew) and any other player's side cannot hurt each other. Damage, crew targeting, feuds and turfs all ask it; challenges refuse a new player.
- **One robbery is one job.** `HeistEvents` counts what each player banked at a place until it is robbed anew and hands on `before`. XP for the player and the crew comes with the first bag only.
- **A tip** is on the bag of its own robbery (`HaulService.tipFor`), not on everything that waits.
- **The Legendary's eight minutes** are in the save (`loan`): leaving and coming back does not start them again.
- **Scrap needs both hands:** a tool in hand, a seat or a robbery's carry drops the part.
- **A stranger's empty car** on the drop goes after 15 s.

## Extend it
- **A new buy:** a row in `pacing.py` and `Catalog.BUYS`, a model with that id in the template's `Purchases` (BuyPoint, and Spot_1 for a post).
- **The builder's rooms:** see [[Builder Notes for the Tycoon]]. Same names, same markers, nothing else to change.
- **A new post:** `post`, `trade` and `job` in the row, then a `POST` entry with its clip.

## Watch out
- The crew's save loads before the tycoon's: `RosterService.staff` is nil until then, and nil means "ask again", not "nobody works".
- Rebuild the template through a clone of the build module, then refresh the Edit preview.
- `require` from `execute_luau` returns its own copies: drive the tycoon through the bench script.
- Coming home counts within 26 studs of the press, not at the gate.
- A bought machine drops in from 7 studs up for 0.42 s: anything placed on its marker in that time must be placed again ([[Streaming and Replication Traps]]).

## History
- 2026-12-24: crew stay at work and walk there, the first member is rolled, 13 bugs fixed. [[70 Batches/2026-12-24 Crew Stays At Work And First Roll|2026-12-24 Crew Stays At Work And First Roll]]
- 2026-12-23 (evening): stress test, loopholes closed, car prices by run, new gold bars. [[70 Batches/2026-12-23 Tycoon Stress Test Car Prices Gold Bar|2026-12-23 Tycoon Stress Test Car Prices Gold Bar]]
- 2026-12-23: built. [[70 Batches/2026-12-23 Tycoon Run 1|2026-12-23 Tycoon Run 1]]
