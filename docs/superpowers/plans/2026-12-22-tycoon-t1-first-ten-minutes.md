# Tycoon T1: The First Ten Minutes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

> **ON HOLD (developer, 2026-12-22): "Don't build in the studio yet, remember that I still don't have the buildings yet."** Start no task until the developer says so. When the builder's rooms are in, Task 1 uses them instead of the graybox.

**Goal:** A new player crushes a car by hand, buys twelve things, gets Ryder as a worker, steals a car, robs SlowFoods with a Legendary on loan, and finds it all saved when they come back.

**Architecture:** Pure rules (catalogue, income, opening goals) live in `ReplicatedStorage.Tycoon` and are tested alone. One server service owns the state, the save and the money; plots are built from one template by model name, so the builder's rooms replace the graybox without a script change. Everything that only has to be seen (ghosts, workers, falling scrap) is drawn by each client from attributes on the plot.

**Tech Stack:** Luau in Roblox Studio (place Crimelife City), `Roblox_Studio` MCP, `ServerStorage.UnitTest.RunUnitTest`, script mirrors in `CityScripts/`.

**Spec:** `CrimeLife Vault/85 Tycoon Mechanism/`: `First Ten Minutes.md` (the beats), `Tycoon Plan.md` (rules, approved 2026-12-22), `Tycoon Economy.md` (numbers), `Crew Jobs.md` (workers), `Builder Notes for the Tycoon.md` (marker names).

## Global Constraints

- Write only to the Crimelife City place (the local file `Roblox Games/Crimelife city.rbxl`, the newest copy as of 2026-12-22), resolved by name before every write. FPS System, Robbery System and OBT are never edited. **One session writes to the place at a time:** check that no other chat is mid-batch there first.
- Never publish. Save the local file as the last batches did.
- After each `Source` edit read it back, then update its mirror `CityScripts/<path>.luau`. One commit per task, `Batch: <topic>`, own files only.
- No floor pads. Buying is a ghost in the room with one tap (hold time 0). The BUILD menu is T2.
- Money is `leaderstats.Cash` through `ServerScriptService.PlayerData.CurrencyService` only. Clients send wishes; the server checks each one.
- Workers are drawn by clients. Only guards and the three crew who walk with the player are real NPCs.
- Touch first: placed through `UI.HudLayout`, nothing over the thumbstick or the jump button. Player text never uses " - ".
- Nothing bad in the first ten minutes: no attack, no crew trouble, no Robux offer.
- Suite command, in a fresh Play, Server datamodel: `return require(game:GetService("ServerStorage").UnitTest.RunUnitTest)("=Tycoon_Test")`. Expected `failed = 0`.

**Not in T1 (all T2):** the cash box and collecting it (T1 pays straight to Cash), offline earnings, trades (x1.5), +50% for working beside a member, changing jobs at the spot, half pay for a quick stash, Go Bigger, the other 14 buys, plastic sheets over later rooms.

## Review Focus

1. **The player leaves in the middle** (part in hand, Ryder walking in, car on the road, Legendary on loan). They come back to the same goal with everything they bought. Pinned in Tasks 3 and 9.
2. **SlowFoods is sealed or busy** when the goal reaches it. The arrow goes to Gas2Go, else a car load counts; nobody waits 20 minutes. Pinned in Task 9.
3. **The buy button is hammered, or fired by an exploiter** for something not offered, not affordable or far away. One purchase, one payment. Pinned in Task 3.
4. **A second player on the plot:** they cannot buy there or take the owner's reserved car; they can carry scrap, and both are paid. Pinned in Tasks 3, 6 and 9.
5. **The Foundry has not streamed in on a phone** when the client script starts. Ghosts, workers and the wreck appear when the plot does. Pinned in Tasks 5 and 7.

---

## File Structure

| Path | Role |
|---|---|
| `ReplicatedStorage.Tycoon.Catalog` | Data: the 12 buys in order |
| `ReplicatedStorage.Tycoon.Economy` | Pure: income, quality, heat, haul pay, what is on offer |
| `ReplicatedStorage.Tycoon.Opening` | Pure: marks reached and the goal now |
| `ReplicatedStorage.Tycoon.Remotes` | `Buy` (RemoteFunction), `Beat` (RemoteEvent to clients) |
| `ServerScriptService.Tycoon.PlotBuild` | The template onto a plate; finds markers |
| `ServerScriptService.Tycoon.TycoonService` | Owns state, save, buying, income, jobs, heat |
| `ServerScriptService.Tycoon.ScrapService` | The wreck, carrying, the press |
| `ServerScriptService.Tycoon.HaulService` | Stolen cars and robberies brought home |
| `ServerScriptService.Tycoon.OpeningService` | Goals, Ryder, the parked car, the loan, analytics |
| `ServerScriptService.Tycoon.TycoonServer` | Script: starts the five above |
| `StarterPlayerScripts.TycoonClient` | Ghosts, buy prompts, the NEXT line, build-in |
| `StarterPlayerScripts.TycoonWorkers` | Workers at their spots, Ryder's entrance |
| `StarterPlayerScripts.TycoonFX` | Falling scrap, crunch, heat glow, cash pops |
| `ReplicatedStorage.UI.OpeningHud` | Which HUD pieces a new player has yet |
| `ServerStorage.TycoonTemplate` | The model: `Shell`, `Markers`, `Purchases` (one Model per id) |
| `ServerStorage.BuildScripts.BuildFoundryGraybox` | Builds that template as graybox, re-runnable |
| `ServerStorage.UnitTest.Cases.Tycoon_Test` | All tests of this plan |

**The plot contract.** Each built plot is `Workspace.Tycoons.<PlotName>`, a Model with attributes `Owner` (UserId), `Frame` (CFrame of the plan's centre on the plate), `Owned` (ids joined with commas, in catalogue order), `Jobs` (JSON, id to crew key), `HotUntil` (server time). The player carries `IncomePerSec`, `TycoonGoal`, `TycoonMarks` (names joined with commas).

---

### Task 1: The Foundry on a plot

**Files:** create `BuildFoundryGraybox`, `TycoonTemplate`, `PlotBuild`; modify `ReplicatedStorage.CityMap.Config`, `ServerScriptService.CityMap.PlotService`; create `Tycoon_Test`.

**Interfaces:**
- Consumes: `CityMap.Config.PLOT_ORDER`, player attribute `Plot`.
- Produces: `PlotBuild.frame(plotName): CFrame`; `PlotBuild.build(plotName, owner: Player, owned: {[string]: true}): Model`; `PlotBuild.add(plot: Model, id: string)`; `PlotBuild.clear(plotName)`; `PlotBuild.marker(plot, name): BasePart?`; `PlotBuild.spot(plot, id): BasePart?`. `Config.PLOT_FACING: {[string]: number}` (degrees), `Config.RIDES: {[string]: CFrame}`.

- [ ] **Step 1: Read before building.** In Edit, record for Plot1 to Plot6: `CFrame`, `Size`, which side meets a road, what stands on it. Plates are 300 by 361 and the plan is 361 by 300, so every plot is turned by 90 or 270 degrees; pick the one that puts the plan's east lane gate (x 268 to 300, z 300) at the road. Write the results into `Config.PLOT_FACING`.
- [ ] **Step 2: Clear Plot3.** If `Workspace.TycoonPreview` (47,894 instances, a static preview) still stands there, move it to `ServerStorage.CityQuarantine.TycoonPreview` with `OriginalPath`. **Only after the developer says yes.**
- [ ] **Step 3: Write the failing tests**

```lua
t.test("the plan's corners land inside every plate", function()
	for _, name in Config.PLOT_ORDER do
		local plate = workspace.Plots[name]
		for _, c in { { 0, 0 }, { 361, 0 }, { 0, 300 }, { 361, 300 } } do
			local p = plate.CFrame:PointToObjectSpace((PlotBuild.frame(name) * CFrame.new(c[1] - 180.5, 0, c[2] - 150)).Position)
			expect.truthy(math.abs(p.X) <= plate.Size.X / 2 + 0.6 and math.abs(p.Z) <= plate.Size.Z / 2 + 0.6)
		end
	end
end)
t.test("every buy has a model with a BuyPoint, and a post has its spot", function()
	for _, buy in Catalog.BUYS do
		local model = ServerStorage.TycoonTemplate.Purchases[buy.id]
		expect.truthy(model:FindFirstChild("BuyPoint"))
		expect.equal(model:FindFirstChild("Spot_1") ~= nil, buy.post == true)
	end
end)
```

- [ ] **Step 4: Build the template** with `BuildFoundryGraybox`, colours as in `tools/graybox/gen.js`. Plan coordinates (x, z), ground level:

| Piece | Where |
|---|---|
| `Shell` | Foundry room 168..268, 36..80, 19 high, roll-up open 240..264 in the north wall |
| `Markers.StartSpot` | 252, 8, facing south: the wreck, the open door and the press are all in view |
| `Markers.CarDrop` | 240..264 by 10..36 (the wreck stands here first) |
| `Markers.LoadPoint` | 259, 38, at the hand press |
| `PowerPress` | 255..263, 40..46 |
| `Feeder1` to `Feeder4` | 176..184, 186..194, 196..204, 206..214, all z 38..46 |
| `Conveyor` | 172..240 along z 58 |
| `LoaderSpot` | 246, 48 |
| `Moulder` | 240..252, 54..66 |
| `CashBox` | 256..262, 70..76 |
| `BarCounter` | 40..104, 38..44, and the Bar's own floor and walls (4..112, 36..80) |
| `Stools` | along z 48, x 44..100 |
| `LootShelves` | 10..50 at z 94, 110 and 126, and the Warehouse's own floor and walls (4..56, 80..150) |

Each Model: `ModelStreamingMode = Atomic`, anchored, a `BuyPoint` on its free side. `Spot_1` on `PowerPress`, `LoaderSpot`, `BarCounter`, facing the machine. The Bar's `BuyPoint` stands at its east door (x 110).

- [ ] **Step 5: Implement `PlotBuild`.** `frame` = plate top centre turned by `PLOT_FACING`. `build` clones the shell, the markers and the owned purchases, and sets the plot contract's attributes.
- [ ] **Step 6: `PlotService.spawnCFrame`** uses `Markers.StartSpot` when the player's plot is built, today's plate centre otherwise.
- [ ] **Step 7: Edit shows it.** The graybox also stands on Plot3 in Edit as `Workspace.TycoonEditPreview`; `TycoonServer` destroys that copy at start.
- [ ] **Step 8: Run the suite** (expected: 2 passed) and look at each of the six plots once in Play. Then commit.

---

### Task 2: The rules

**Files:** create `Catalog`, `Economy`; extend `Tycoon_Test`.

**Interfaces:**
- Produces: `Catalog.BUYS: { { id, room, label, price, gain, post: boolean? } }`, `Catalog.byId`; `Economy.quality(rarity, stars): number`; `Economy.income(owned, qualities: {number}, hot: boolean): number`; `Economy.heat(now, hotUntil, shelves: boolean): number`; `Economy.haulTopUp(incomePerSec, paid): number`; `Economy.offers(owned): {string}`.

- [ ] **Step 1: Write the failing tests**

```lua
t.test("the twelve buys carry the approved prices", function()
	local prices = { 250, 300, 580, 900, 1300, 2100, 3000, 4000, 4700, 6700, 12000, 14000 }
	expect.equal(#Catalog.BUYS, 12)
	for i, buy in Catalog.BUYS do expect.equal(buy.price, prices[i]) end
end)
t.test("income follows the pacing model", function()
	expect.near(Economy.income(first(1), {}, false), 4)          -- nobody at the press
	expect.near(Economy.income(first(1), { 1 }, false), 10)      -- Ryder
	expect.near(Economy.income(first(2), { 1 }, false), 16)
	expect.near(Economy.income(first(12), { 1, 1, 1.25 }, false), 150.52, 0.01)
	expect.near(Economy.income(first(12), { 1, 1, 1.25 }, true), 451.56, 0.01)
	expect.equal(Economy.income({}, { 1 }, true), 0)             -- no press, no income
end)
t.test("quality: rarity, and a tenth a star", function()
	expect.near(Economy.quality("Common", 1), 1)
	expect.near(Economy.quality("Common", 3), 1.2)
	expect.near(Economy.quality("Rare", 1), 1.25)
	expect.near(Economy.quality("Legendary", 5), 2.8)
end)
t.test("heat: 240 s a load, kept up to 240, or 480 with shelves", function()
	expect.equal(Economy.heat(100, 0, false), 340)
	expect.equal(Economy.heat(100, 340, false), 340)
	expect.equal(Economy.heat(100, 340, true), 580)
end)
t.test("a haul pays at least two minutes of income", function()
	expect.equal(Economy.haulTopUp(160, 2500), 16700)
	expect.equal(Economy.haulTopUp(10, 2500), 0)
end)
t.test("one offer before the press, then the next three", function()
	expect.equal(table.concat(Economy.offers({}), ","), "PowerPress")
	expect.equal(table.concat(Economy.offers(first(1)), ","), "Feeder1,Conveyor,Feeder2")
	expect.equal(#Economy.offers(first(12)), 0)
end)
```

(`first(n)`: a set of the first n ids.)

- [ ] **Step 2: Run it**, expected: fails, modules missing.
- [ ] **Step 3: Write `Catalog.BUYS`** in this order, `gain` from the pacing model (in T1 the cash box only adds its gain):

| id | room | label | gain | post |
|---|---|---|---|---|
| PowerPress | Foundry | Power Press | 0 | yes |
| Feeder1 | Foundry | Scrap Feeder 1 | .60 | |
| Conveyor | Foundry | Conveyor | .40 | |
| Feeder2 | Foundry | Scrap Feeder 2 | .35 | |
| LoaderSpot | Foundry | Loader's Spot | .15 | yes |
| Moulder | Foundry | Moulder | .30 | |
| Feeder3 | Foundry | Scrap Feeder 3 | .22 | |
| CashBox | Foundry | Bigger Cash Box | .10 | |
| BarCounter | Bar | Bar Counter | .12 | yes |
| Stools | Bar | Stools and Regulars | .12 | |
| Feeder4 | Foundry | Scrap Feeder 4 | .16 | |
| LootShelves | Warehouse | Loot Shelves | .10 | |

- [ ] **Step 4: Write `Economy`.** Income is `10 × product(1 + gain) × staff`, staff `0.4 + 0.6 × best + 0.2 × each other`, times 3 when hot.
- [ ] **Step 5: Run the suite** (expected: 8 passed). Commit.

---

### Task 3: Buying, earning, saving

**Files:** create `TycoonService`, `TycoonServer`, `Remotes`; modify `ReplicatedStorage.Persistence.Schema`, `Schema_Test`.

**Interfaces:**
- Consumes: Tasks 1 and 2; `ProfileGateway.registerHydrator / mirror`; `CurrencyService:Add / :Take / :Get`.
- Produces: `TycoonService.buy(player, id: unknown): (boolean, string)`; `.state(player): { owned, jobs, marks }?`; `.income(player): number`; `.addHeat(player)`; `.mark(player, name): boolean` (true the first time); `.plot(player): Model?`; `.bought: RBXScriptSignal (player, id, count)`; `.reset(player)`.

- [ ] **Step 1: Schema.** Add `tycoon = { owned = {}, jobs = {}, marks = {} }`, change `cash = 500` to `cash = 0` and `crewFreeRolls = 1` to `0` (the Bar Counter gives that roll now). No version bump. Change the pin in `Schema_Test` from 500 to 0, its comment naming the approved plan.
- [ ] **Step 2: Write the failing tests.** `TycoonService._check(state, cash, distance, id): (boolean, string)` is the pure half of `buy`.

```lua
t.test("a buy must be offered, near and affordable", function()
	local s = { owned = {}, jobs = {}, marks = {} }
	expect.truthy(TycoonService._check(s, 250, 10, "PowerPress"))
	expect.falsy(TycoonService._check(s, 249, 10, "PowerPress"))
	expect.falsy(TycoonService._check(s, 250, 21, "PowerPress"))
	expect.falsy(TycoonService._check(s, 1e9, 10, "LootShelves")) -- not on offer yet
	for _, bad in { 5, {}, "", "Nope" } do expect.falsy(TycoonService._check(s, 1e9, 10, bad)) end
	s.owned.PowerPress = true
	expect.falsy(TycoonService._check(s, 1e9, 10, "PowerPress")) -- owned
end)
t.test("a saved tycoon is cleaned on load", function()
	local s = TycoonService._restore({ owned = { PowerPress = true, Ghost = true }, jobs = { PowerPress = "Sparky", Ghost = "Ace" }, marks = { scrap = true } }, { Sparky = true })
	expect.equal(s.owned.Ghost, nil)
	expect.equal(s.jobs.PowerPress, "Sparky")
	expect.equal(s.jobs.Ghost, nil)
end)
```

- [ ] **Step 3: Implement `buy`:** check, take the cash, mark owned, `PlotBuild.add`, save, fire `bought`, all without a yield in between, so a second press finds the item owned.
- [ ] **Step 4: Income once a second,** keeping the fraction for the next second. Publish `IncomePerSec`. (Ceiling: `CurrencyService` refuses more than $1,000,000 a call; run 4 reaches that, so T5 raises it.)
- [ ] **Step 5: Load and leave.** Build the plot when both the profile and attribute `Plot` are there; on leaving, `PlotBuild.clear`.
- [ ] **Step 6: Check in Play.** `buy` 20 times in one frame with $250: one Power Press, Cash 0. A second player's `buy` on this plot: refused. Leave with 3 owned and rejoin: the same 3 stand there. The suite and `=Schema_Test` pass. Commit.

---

### Task 4: Crew at work

**Files:** modify `ReplicatedStorage.Crew.Config`, `ServerScriptService.Crew.RosterService`, `StarterGui.CrateGui.CrateController`, `Schema`, `TycoonService`.

**Interfaces:**
- Produces: `RosterService.staff: ((player, roster, slots, trainKey) -> {[string]: true})?` (set by TycoonService, returns who is at work); `Config.autofill(slots, roster, open, busy)`; `Config.recruitPrice(paidRolls, count): number`; `RosterService.setGuest(player, key: string?, level: number?)`; player attributes `RecruitPrice`, `RecruitPriceTen`.

- [ ] **Step 1: Write the failing tests**

```lua
t.test("a member at work does not fill a slot", function()
	local slots = { "", "", "", "", "" }
	Config.autofill(slots, { Sparky = { stars = 1 } }, function() return true end, { Sparky = true })
	expect.equal(slots[1], "")
end)
t.test("the recruit price climbs a fifth a roll", function()
	expect.equal(Config.recruitPrice(0, 1), 300)
	expect.equal(Config.recruitPrice(1, 1), 360)
	expect.equal(Config.recruitPrice(5, 1), 750)
	expect.equal(Config.recruitPrice(0, 10), 7010) -- the next ten, a tenth off
end)
t.test("empty spots take free members, best first; a member in a slot leaves the spot", function()
	local jobs = TycoonService._staff({ PowerPress = true, LoaderSpot = true }, { PowerPress = "Sparky" }, { Sparky = { stars = 1 }, Ace = { stars = 1 }, Rookie = { stars = 1 } }, { "Sparky", "", "", "", "" }, "")
	expect.equal(jobs.PowerPress, "Ace") -- Niko, Rare
	expect.equal(jobs.LoaderSpot, "Rookie")
end)
```

- [ ] **Step 2: Implement.** `settle` calls `staff` first, then `autofill` with its result, so a new recruit goes to an empty spot before a slot. The member in training works nowhere. Existing callers of `autofill` pass nothing and behave as today.
- [ ] **Step 3: The price.** New field `crewPaidRolls = 0`, counted per paid Standard roll. Prices rounded to the nearest 10. The recruit crate's buttons read the two attributes; the weapon crate keeps $300.
- [ ] **Step 4: The guest.** While one is set, `slotMember(player, 1)` returns that character at that level, 1 star, order Follow. It is not in the roster, earns no XP, is not saved, and the player's own slot 1 returns when it ends.
- [ ] **Step 5: Run the whole suite** (`Crew_Test` and `Gacha_Test` included). Commit.

---

### Task 5: Ghosts and the NEXT line

**Files:** create `TycoonClient`; modify `CashHud`, `UI.HudLayout`.

**Interfaces:**
- Consumes: the plot contract, `Remotes.Buy`, `Economy.offers`.
- Produces: `ReplicatedStorage.TycoonGhosts.<id>` (made by `TycoonServer` at start: parts only; one box when the model has more than 60 parts); `HudLayout.nextBuy(): Slot`.

- [ ] **Step 1: Ghosts.** For each offer, its ghost at `Frame`: see-through blue, gold with a slow pulse once affordable. A tag with label and price. Redrawn on `Owned`, on Cash, and when the plot model streams in.
- [ ] **Step 2: The prompt.** A local ProximityPrompt at each `BuyPoint`, hold 0, reach 12, `PromptLabel = true`, text `BUY $580` (grey `$580` when short). Pressed: `Buy:InvokeServer(id)`. This gives E, gamepad X and a thumb tap through the existing `UI.PromptUI`.
- [ ] **Step 3: Build-in.** A purchase arriving while the player is near drops in over 0.35 s with a bounce, dust and a thump. Never on load.
- [ ] **Step 4: The NEXT line** at the robbery card's place, hidden while that card shows: `NEXT: CONVEYOR $580` and a bar filling with Cash. A tap points the guide arrow at that ghost for 5 s.
- [ ] **Step 5: The cash readout stays calm.** `CashHud` skips the pop and flash for a gain of at most twice `IncomePerSec`; the count-up stays. Bigger gains pop as today.
- [ ] **Step 6: Check on PC and on the phone emulator:** `AbsolutePosition` of prompt and line against the jump button and thumbstick; buying three items with one thumb; client script started before the plot exists. Commit.

---

### Task 6: Scrap by hand

**Files:** create `ScrapService`; extend `TycoonFX`; add the wreck to `BuildFoundryGraybox`.

**Interfaces:**
- Produces: `ScrapService.crushed: RBXScriptSignal (player, plotOwner)`; `ScrapService.stripBare(plot)`; `ScrapService.canTear(now, last, carrying): boolean`.

- [ ] **Step 1: Write the failing test**

```lua
t.test("one part at a time, two seconds apart", function()
	expect.truthy(ScrapService.canTear(10, 0, false))
	expect.falsy(ScrapService.canTear(10, 9, false))
	expect.falsy(ScrapService.canTear(10, 0, true))
end)
```

- [ ] **Step 2: The wreck** on `CarDrop`: a garage car cut into a body and 10 loose parts (2 doors, bonnet, boot, 4 wheels, 2 bumpers), and a scrap heap beside it that never runs out. Prompt `RIP`, hold 0.
- [ ] **Step 3: Carry and crush.** The part is welded to the chest on the server, `Clips.CarryBox` plays. Within 8 studs of `LoadPoint` it goes in by itself: 1.2 s by hand, 0.6 s once `PowerPress` is owned, then **$50 to the plot's owner, and $50 to the carrier if that is someone else.** Death or leaving drops the part. No heist carry code is used, so robberies never see it.
- [ ] **Step 4: Feel.** Tear sound, crunch with a short camera kick (`Combat.CameraFX`), $50 flying to the cash readout (`UI.CashBurst`).
- [ ] **Step 5: Check in Play:** spawn to $250 in 45 s or less on the phone emulator. With two players, both are paid. Commit.

---

### Task 7: Ryder and the workers

**Files:** create `TycoonWorkers`.

**Interfaces:**
- Consumes: `Jobs`, `Owned`; `ReplicatedStorage.CrewLooks.Crew_<key>`; `Remotes.Beat ("ryder", plot)`.

- [ ] **Step 1: Workers.** For each plot within 200 studs, its job's look stands at `Spot_1` with a looping work clip (`Clips.RepairLoop` until a press clip exists) and a small name badge. No clip beyond 80 studs. No physics, one Animator each. At most 12 animated at once.
- [ ] **Step 2: An empty spot** shows a dark figure with a "?". With `Stools` owned, three civilians sit at the bar (drawn the same way, part of the 12).
- [ ] **Step 3: Ryder's entrance.** On `Beat "ryder"`: a car from `ReplicatedStorage.Vehicles.Cars` drives up the lane and stops by the door, he gets out, walks to the press, nods, says "I got this one.", starts. At most 8 s; the player keeps control. A client that misses the beat simply finds him at work.
- [ ] **Step 4: Out with the player.** While the guest in slot 1 is a member who has a job, their worker is hidden.
- [ ] **Step 5: Check:** script start before the plot streams in; walk 250 studs off and back; `Stats` instance count before and after. Commit.

---

### Task 8: Bringing it home

**Files:** create `HaulService`; modify `ServerScriptService.Vehicles.Carjack`; extend `TycoonFX`.

**Interfaces:**
- Consumes: `HeistEvents.connect` ("banked"), `TycoonService.addHeat / .income`, car attribute `Stolen` (the thief's UserId).
- Produces: `HaulService.home: RBXScriptSignal (player, kind: "car" | "robbery")`. New car attributes `NoHeat` (no star for stealing it) and `ReservedFor` (UserId; `Carjack.canJack` refuses everyone else with "taken").

- [ ] **Step 1: Write the failing test**

```lua
t.test("a car counts once, and only for its thief at home", function()
	expect.truthy(HaulService.carCounts(7, 7, true, 100, 0))
	expect.falsy(HaulService.carCounts(7, 8, true, 100, 0))   -- someone else's
	expect.falsy(HaulService.carCounts(7, 7, false, 100, 0))  -- not on the drop
	expect.falsy(HaulService.carCounts(7, 7, true, 100, 60))  -- under 45 s since the last
end)
```

- [ ] **Step 2: Cars.** Any car the player stole, stopped inside `CarDrop`: riders out, it slides into the intake and is destroyed, $1,000, `addHeat`. One load per 45 s. The player's own garage cars never count.
- [ ] **Step 3: Robberies.** The heist code is not touched: the bag banks at 200 studs as today. "banked" notes a haul (several before coming home add up); reaching `LoadPoint` or `CarDrop` pays `haulTopUp(income without heat, banked)` and adds heat. Dying loses the haul, not the banked cash.
- [ ] **Step 4: Heat you can see:** the machines glow orange, belts and scrap run three times as fast, the line reads `HOT x3 3:59`. All from `HotUntil`.
- [ ] **Step 5: Check in Play** with a real carjack and a real SlowFoods run: Cash before and after, `IncomePerSec` x3, and back to x1 after 240 s. `=Carjack_Test` passes. Commit.

---

### Task 9: The guided opening

**Files:** create `Opening`, `OpeningService`, `UI.OpeningHud`; modify `Blaster.Utility.canDamageHumanoid`, `Crew.CrewServer` (the how-to-play card), `HudFeatured`, `HudTouchLayout`, `CityMapController`, `CrewFightHud`, `Admin.Actions`.

**Interfaces:**
- Consumes: every signal above, `RosterService.adminGive / setGuest / grantFreeRolls`, `ReplicatedStorage.HeistShared.LocationState`.
- Produces: `Opening.goal(marks, count): string?`; `OpeningHud.shown(name): boolean`, `OpeningHud.changed`; player attribute `NewPlayer`.

- [ ] **Step 1: Write the failing test**

```lua
t.test("the goal follows what was done, not the clock", function()
	expect.equal(Opening.goal({}, 0), "scrap")
	expect.equal(Opening.goal({ scrap = true }, 1), "buy")
	expect.equal(Opening.goal({ scrap = true }, 5), "ride")
	expect.equal(Opening.goal({ scrap = true, car = true }, 5), "buy")
	expect.equal(Opening.goal({ scrap = true, car = true }, 12), "robbery")
	expect.equal(Opening.goal({ scrap = true, robbery = true }, 12), nil) -- never went for the car: fine
end)
```

- [ ] **Step 2: What each moment does**

| When | Server does |
|---|---|
| 2nd buy | `adminGive(player, "Sparky")` if not owned, and he takes the press even if someone stands there (a tester's old crew); `Beat "ryder"` |
| 5th buy | Goal `ride`: `stripBare`, a car at `Config.RIDES[plot]` with `NoHeat` and `ReservedFor`; Ryder as guest at level 1 (his press keeps earning); he says "This one's picked clean. There's a ride down the street." |
| Car home | Guest ends. Mark `car`. |
| `BarCounter` | One free recruit roll; the CRATES button appears |
| 12th buy | Goal `robbery`: John Wick (`BabaYaga`, level 10) as guest for at most 8 minutes |
| Robbery home | Guest ends with "Call me when you can afford me." Mark `robbery`, `NewPlayer` off, the rest of the HUD appears |
| Death in that robbery, nothing banked | Home, heat as a gift, mark `robbery`: they may go again, nothing waits on it |

- [ ] **Step 3: `Config.RIDES`.** One roadside spot per plot, measured in Studio: 150 to 400 studs of road from the gate, so there and back takes 60 to 90 s. A lost or wrecked car is replaced after 5 s.
- [ ] **Step 4: The arrow** uses the player attribute `GuidePoint` while the map has no route of its own: press, ghost, car, then SlowFoods' door. When `LocationState` says SlowFoods is not Idle, Gas2Go's; when neither is, no arrow, and a car load also completes `robbery`.
- [ ] **Step 5: `OpeningHud`.** From the start: cash, NEXT, arrow, health, crew strip. With `ride`: minimap. With `BarCounter`: CRATES. With `robbery` set as the goal: the weapon card. After it: everything, then the how-to-play card.
- [ ] **Step 6: The shield.** `canDamageHumanoid`: a player cannot hurt a `NewPlayer`. A new player who hurts another player loses it.
- [ ] **Step 7: Analytics.** `LogOnboardingFunnelStepEvent` 1 scrap, 2 press, 3 ryder, 4 fifth buy, 5 car, 6 tenth buy, 7 robbery, once each, on the mark. Roblox counts skipped steps as done, so `car` and `robbery` are also logged with `LogCustomEvent` ("OpeningTrip"), or a player who never left would look like one who did.
- [ ] **Step 8: Admin action** `resetTycoon`: empties `tycoon`, Cash 0, so the opening can be watched again.
- [ ] **Step 9: Check in Play:** leave during `ride` and during `robbery`, rejoin, the goal is the same and the car and the guest are back. SlowFoods forced to Cooldown: the arrow goes to Gas2Go. The whole suite passes. Commit.

---

### Task 10: Walk it, then strangers

- [ ] **Step 1: Full run on PC and on the phone emulator** from a reset profile, noting the second of each beat beside the table in `First Ten Minutes.md`. Passes when the first $50 is by 0:20, the first buy by 1:00, Ryder by 1:45, the car home by 5:30 and 12 buys by 11:00.
- [ ] **Step 2: The walk to each ghost.** Note the seconds. The Bar is about 140 studs from the press: if that walk is over 8 s, move its first `BuyPoint` into Dispatch's doorway.
- [ ] **Step 3: Cost.** Server script time and client instances with one and with six built plots, beside a baseline from before Task 1. On the phone emulator no new script is in the Script Profiler's top five.
- [ ] **Step 4: Vault.** Batch note, Batch Log, a new `20 Systems/Tycoon.md`, Open Items; `First Ten Minutes.md` gets the measured times. Push.
- [ ] **Step 5: Five people who never saw the game** play it, no help given, the developer watching. T1 is done when all five reach the sixth buy. Where someone stopped is the first item of T2.
