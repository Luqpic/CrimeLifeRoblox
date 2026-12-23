---
type: batch
tags: [batch, tycoon, exploits, vehicles, robbery]
updated: 2026-12-23
sources: ["90 Reference/Original Prompts/Tycoon/2026-12-23 Car Prices Gold Bar Sharpen The Flow Stress Test.md", "tools/tycoon/abuse.luau"]
---

# 2026-12-23 Tycoon Stress Test, Car Prices, Gold Bar

## Asked for
"yes use your car prices, and replace the gold bar from the bank vault. Then I need you to sharpen the flow, stress test it and find any possible bugs or loopholes player can do." [[90 Reference/Original Prompts/Tycoon/2026-12-23 Car Prices Gold Bar Sharpen The Flow Stress Test|The prompt]]

## What changed
System notes: [[Tycoon]], [[Vehicles and Garage]], [[Crew]], [[Robbery Heists and Getaway]].

### Gold bar
- One low-poly bar (18 faces, painted gold with a FINE GOLD 999.9 stamp), asset 108155435684219, source `Art/Props/GoldBar`.
- 90 bars on the five vault racks, 54 on the three casino piles and 72 loose ones around them: 216 meshes instead of 3,456 parts.
- The loose bar in the vault (`BankVault.GoldBar.Bar`) and the carried one (`GoldBarTool.Handle`) used a mesh Roblox refuses: same new mesh, same size, names and children.
- **Broken and mended in the same batch:** each casino pile kept its `CashBurstEmitter` and `GoldGrabSound` inside one of the old bars, so swapping the bars removed them and the piles could not be robbed (`CasinoServer` only warns). Both are back with the settings read out of the morning's backup, on the bar nearest the pivot. `CasinoSpec` now checks every slot, ATM and pile. The vault racks lost nothing but bars (counted against the same backup).
- The gold cash registers on the racks were Metal, which goes brown in the vault's light: now SmoothPlastic.

### Car prices
Hatch $2,500 and Wagon $6,000 stay. Pickup 55K, Cruiser 65K, Ridge Runner 75K, Box Truck 80K, Tow Truck 90K, Cab 100K. Ambulance 750K, Crew Van 900K, Coupe 1.2M, Mobster 1.5M. Executive Sedan 7M, Limo 9M, Armoured Truck 11M, Night Runner 14M. Shown short (1.2M) in the garage.

### Loopholes and bugs, worst first
| | What a player could do | Now |
|---|---|---|
| High | Bring a robbery home bag by bag: every trip paid two minutes of income again. Eight $250 trips paid eight times | The minutes follow the loot (`Economy.haulSeconds`); trips from one robbery add up to one bag |
| High | Get arrested with the loot: the police set you down at your own press with the haul still counting | The haul is lost with the body, however it goes (`HaulService`, CharacterRemoving) |
| High | Bank one slot machine at a time: full robbery XP for the player and the crew every time | XP once a robbery (`before` in `HeistEvents`) |
| High | Never rob: untouchable for ever, while your crew shoots others and holds turfs | The shield ends at the 16th buy, covers both sides' crews both ways; no challenges, no turf while new |
| High | (bug) The place allows 60 players on 6 plots: number 7 got the opening, a shield and a cash box that never paid | No opening without a plot; the next free plot is handed over at once. The server size itself is a setting only the developer can change |
| High | (bug, phones) The opening hid Profile, Crew and Garage and never gave them back: on touch they move into the MENU tray, where `UI.OpeningHud` did not look. No garage and no crew window until a rejoin | Found wherever they stand in the gui |
| High | (bug, phones) Profile, Crew and Garage could stay dead for the whole visit: their scripts waited for the button in its old place while `HudTouchLayout` had already moved it into the tray (a race a slow phone loses) | All three use `HudLayout.button`, which looks in the tray too |
| Medium | A tip paid 25 % on everything that waited, not on its robbery | On that robbery's bag only |
| Medium | Leave and rejoin: John Wick on loan for eight more minutes, every time | His seconds are saved |
| Medium | Leave and rejoin with a plate that took a hit or a used round: whole again | Used things are not saved |
| Medium | (bug) A room bought in the 2.2 s after Go Bigger was paid for and never stood | It stands with the new base |
| Medium | Carry scrap with a gun in hand, or in a car | Dropped |
| Medium | Two friends take turns losing crew challenges: 150 XP and cash every 15 s | Pays once in ten minutes for the same two |
| Low | Park a car on somebody's drop for good | Cleared after 15 s |
| Low | A bag of $100 paid as much as a register | Six seconds of income |
| Low | (bug) A leaving player could clear the base of whoever got the plot next | Only their own |
| Low | Hiring by name stayed flat while the crate climbs | Climbs the same |

### Flow
- Losing a haul says so and how much (LOOT LOST, a red card of one line).
- On a phone the NEXT card lay over the DROP button of a carried bar or crate and hid its word: it steps aside, as it does for the robbery strip.
- Short prices (100K, 1.2M) keep their coin: `UI.CashIcon` only knew plain digits.
- The opening ends by itself at the 16th buy, so nobody is stuck on ROB SLOWFOODS with a short HUD.
- The Bank tells the other systems when it starts, as the other four do, so a tip on it is held while it runs.
- Supplies sold to the Illegal Supplier pay by income like the rest of the city, never less than before.
- A player without a base is told why, and told again when one is theirs.

## Decisions
[[CrimeLife Tycoon Decisions]], 2026-12-23 evening.

## Asset sources
- Blender: the gold bar (no bar in the world or the kit draws: the only mesh is the refused one). One upload.

## Statement check
[[Developer Statements]]: prices as approved; the bar from the picture replaced; nothing published; Edit shows what Play shows; only vault skills; no subagents.

## Verified
- **Unit suite:** 628 cases, all pass (4 missed their time limit while the Mac was overloaded and pass alone). After the last fixes the tycoon module again: 27 of 27.
- **Heist suite:** 793 of 794, the last one ("the countdown ticks down over real time") passes 3 of 3 alone. `CasinoSpec` with its new case: 11 of 11.
- **On the final code, in Play:** the eight heist specs around the changed scripts 172 of 172; the cheater's split, XP, arrest, tip and parked car again; SlowFoods and the Bank keep a player's count after they shut and start it from nothing when robbed anew.
- **The cheater in Play** (`tools/tycoon/abuse.luau`, `ServerStorage.DevTools.TycoonAbuse`): broken numbers, shield both ways, tip, XP, split trips ($2,000 in 8 trips paid $11,813, in one $10,653, the rest is ordinary income; it was $93,225), arrest and death with a haul, goods, Go Bigger twice, a room bought while the old base burns, no plot, a late plot, a car on the drop: all hold.
- **Junk from the client:** 106 calls with broken numbers, tables, instances and long text to the tycoon's, crew's and garage's remotes: no error, nothing given. Forty BUYs in one frame: one bought.
- **John Wick's loan:** 476 s left, away and back, 472 s left; used up, he does not come back.
- **iPhone 7 view:** LOOT LOST, MENU tray (the tiles are away while new and back from the 9th buy), Garage, Crew and Profile opened by tap, prices on the cards.
- **NEXT and DROP** (touch layout switched on in Play): bar in hand, NEXT away and DROP free; bar away, NEXT back; PC shows both.
- **PC:** the opening's first screen, the carried bar with its stamp, the Garage by click with a coin on every price up to 14M.

## Not verified
- Two real players (shield, paid-once challenges, a freed plot handed over): unit-tested or with one player only.
- A real phone. A real leave and rejoin (Studio has no saves here).

## Left open
[[Open Items]], "After the stress test". For the GUI revamp: on an iPhone 7 the CREW title is cut at the top, the roll button covers the Profile's POLICE tile and the Garage's close button is only 21 px.

## Links
[[Tycoon]] · [[Tycoon Economy]] · [[Vehicles and Garage]] · [[Robbery Heists and Getaway]] · [[Crew]] · [[Luau and Scripting Traps]] · [[Tween and Render Traps]]
