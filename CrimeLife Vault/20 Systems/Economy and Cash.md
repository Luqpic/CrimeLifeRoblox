---
type: system
tags: [system, economy, cash, fps, robbery]
updated: 2026-12-23
sources: ["CrimeLifeRoblox/FPSSystem/Weapons/CashService.luau", "CrimeLifeRoblox/FPSSystem/UI/CashBurst.luau", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Billboard-Scale-And-Cash-Drop-System.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/Cash-Spend-Burst-Replaces-Price-Label.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Persistence-Phase-3.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/FPS System/FPS-Figma-UI-Bugfix-Pass-4.md", "CrimeLifeRoblox/CrimeLife Vault/70 Batches/Robbery System/Cash-Burst-Emitter-Icon.md", "CrimeLifeRoblox/docs/superpowers/specs/2026-09-22-cosmetics-monetisation-design.md", "CLAUDE.md (Systems: Economy)", ".superpowers/sdd/2026-11-18-open-items-pass/task-5-report.md"]
---

# Economy and Cash

**Skills:** `roblox-game-systems`, `roblox-data-stores`, `roblox-security` (load these for work here)

## What it does
Cash is the combat currency in the FPS place: earned from enemy cash drops, level-ups, quest rewards and Robux products, spent on weapons and damage upgrades ([[Weapon Shop and Upgrades]]). It shows on the leaderboard. Earning and spending have matching coin animations. Robberies bank into the same cash since 2026-11-16 ([[Robbery Heists and Getaway]]): one cash system in the city, `leaderstats.Cash`, shown on one display (the city's `Custom Inventory.cashDisplay`). The Robbery place had its own cash save layer; that stayed behind. Cosmetics use a separate currency, [[Spraypaint]].

## Where it lives
- `ServerScriptService.Weapons.Scripts.CashService` (leaderstats, starting cash, drops, pickup, persistence mirror). Repo: `CrimeLifeRoblox/FPSSystem/Weapons/CashService.luau`.
- `leaderstats.Cash` (IntValue) — the one cash figure.
- `ServerStorage.Cash` — drop clone source (PrimaryPart + WeldConstraint); live drops parent to `Workspace.CashDrops`.
- `ReplicatedStorage.UI.CashBurst` — `burstFrom(origin, amount, style?)`. Repo: `CrimeLifeRoblox/FPSSystem/UI/CashBurst.luau`.
- Cash readouts: HUD, Cash Shop balance pill (`CashShopController.bindBalance`), Weaponary `TitleBar.CashChip`, Player Card `CashRow` ([[Player Card]]).
- Cash Shop: `CashShop` panel, `CashShopController`, products in `ReplicatedStorage.Monetization` ([[Gamepasses]]).
- **Heists in the city:** `ServerScriptService.PlayerData.CurrencyService` is a bridge exposing the Robbery `CurrencyAdapter` API (`Load`, `Get`, `Add`, `PendingCount`, `Save`, `FlushAll`, `Release`) and writing only `player.leaderstats.Cash`; `Add` floors, refuses non-numbers, NaN and infinity. The city's `CashService` listener mirrors every change into the profile, so a bank-in persists with no heist-side save (`CityMerge/phase3/currency-api.md`, `CurrencyBridge_Test`). The Robbery `CurrencyAdapter`, its backends and `CurrencySpec` (now in `ServerStorage.CityQuarantine.RetiredSpecs`) were not carried.
- Robbery: `SharedSystems.CashClaimVFX` (screen-space inbound coins), `SharedSystems.RobbableObject:_playCashBurst` (world-space `CashBurstEmitter` per robbable object), coin art `UITheme.Assets.Coin`.

## How it works
- **Start.** New players get `STARTING_CASH`, read from `Schema.template.cash` (500), so the two cannot drift. A returning player is restored from the profile instead (persisted since 2026-09-23, [[Persistence and Saves]]).
- **Drops.** On an NPC kill, 30% chance (`DROP_CHANCE = 0.3`) to drop a physical cash pickup. Value by the dead enemy's weapon class: Melee 20, Pistol 35, AutoRifle 50. Collected through a prompt (8 studs), plays a collect sound, despawns after 10 s with a shrink/fade. PvP kills pay no cash. Drop chance and values were set as placeholders "to be tuned by playtesting".
- **Other grants.** Level-up bonus (`LevelingConstants.CASH_PER_LEVEL_UP`; the value lives in `ReplicatedStorage.Leveling.Constants`, not mirrored to the repo), quest hand-in rewards ([[Quests and Dialogue]]), Cash Shop products (six tiers, 5,000 to 1,000,000 Cash for Robux; `Cash100K` is outlined as best value).
- **Spending.** Weapon prices and `UpgradeConfig.nextCost(level)`, validated on the server; the client pre-checks and flashes "denied" ([[Weapon Shop and Upgrades]]).
- **Persistence.** One `GetPropertyChangedSignal("Value")` listener on `leaderstats.Cash` mirrors every writer (pickup, level-up, shop, upgrades, quests, monetisation) into the profile.
- **Spend feedback.** `CashBurst` throws 8-20 coins (scaled by amount; 11 for a 1500 spend) from the clicked button's centre, scattering and fading. Each call owns and destroys its own overlay. Optional style (image, colour, size) is used for the spray-can burst.
- **Earn feedback.** Robbery's `CashClaimVFX` flies coins into the cash HUD as the counter ticks — the deliberate mirror of the FPS spend burst, same coin slice.
- No lifetime-earnings figure exists; every "cash" display is the current balance.

### Heist guards pay only during a robbery (2026-11-20)
GuardPost sets `NoKillReward` on its guard while no robbery runs at its location; CashService (drop), LevelingService (XP; the kill toast still shows), QuestService (kill credit) and SpraypaintService skip a body with it. Developer: "Pay should start after robbery" (picker: only during a robbery). [[2026-11-20 Walking Bank Guards and Edit Rigs]]


### Crates (2026-11-20)
The first Standard roll costs 300 cash and each paid roll makes the next a fifth dearer, for good, ten at once a tenth off (`Gacha.Config.rollPrice`, since 2026-12-24 the weapon crate's like the recruit crate's, counted apart: `gachaPaidRolls`, player attributes `GachaPrice` / `GachaPriceTen`). A free roll neither costs nor climbs. A duplicate pays 60 / 150 / 400 / 1,000 by rarity. Premium keys are a Robux product. [[2026-11-20 Weapon Gacha]]

## Extend it
- New cash source: write to `leaderstats.Cash` on the server; persistence picks it up automatically through the Value listener.
- Retune drops: `DROP_CHANCE` / `CASH_VALUES` / `DESPAWN_TIME` at the top of `CashService`.
- A lifetime total would need a second stat incremented at every grant site and persisted (offered on 2026-09-18, not built).

## Watch out
- Robux buys Cash (and Cash buys damage): the original non-pay-to-win guarantee was dropped on 2026-09-22 by the developer's call. There is no Cash <-> Spraypaint exchange.
- `AbsolutePosition` sits below the top-bar inset while the burst overlay ignores it; `CashBurst` adds the inset back (otherwise ~36 px high).
- TweenService is render-driven; with the Studio viewport collapsed the burst does not animate (environmental, not a bug).
- Robbery had two independent cash bursts; updating the module did not update the 19 pre-placed `CashBurstEmitter` textures. Anything authored per object needs its own sweep.
- Robbery's `CashClaimVFX` unit tests failed (a lazy `require` after the test runner destroys its clone). Fixed in the city on 2026-11-16: `UITheme` is required at module scope, and the module no longer builds its own `CashDisplay` (G5); its spec was rewritten for that.
- `CurrencyService.Add` refuses amounts above `HeistShared.Config.MaxCashCredit` (1,000,000; the largest real credit is a full x4 Bank bag with box cash, about 72,000). Before 2026-11-18, `Add(1e300)` set Cash to 9,223,372,036,854,776,000.
- `CashService.onPlayerAdded` marks the Cash it creates with attribute `PreBindBase` (the starting cash); `hydrate` sets Cash to saved + (Cash - `PreBindBase`), floored at 0, and clears the marker, so a credit made before the profile binds is kept (before: the saved balance overwrote it). It assumes no other hydrator writes Cash first.
- `CashClaimVFX`'s passive listener waits up to 10 s (`CASH_WAIT_TIMEOUT`) for `leaderstats.Cash`, and looks its target up again when the stored cash frame is no longer under the PlayerGui (spec only, not seen live).
- Leaderstats setup once depended on service init order; `CashService` is now robust to either order.

## History
- 2026-12-23: `CurrencyService:City` pays in seconds of the tycoon's income, never less than the old number: street ATM 20 s, gang drops by `Economy.CASH_SECOND`; nothing takes more than 120 s of it (`Economy.take`). [[70 Batches/2026-12-23 Tycoon Run 1|2026-12-23 Tycoon Run 1]]
- 2026-11-20: `Admin.Hooks.cashBonus` (set by `CashService`): finishers and takedowns credit +50 % of the kill's cash drop value straight to Cash. [[2026-11-20 Combat Feel]]
- 2026-11-18: `CurrencyService.Add` bound (`MaxCashCredit` 1,000,000), `CashService.hydrate` `PreBindBase` merge, `CashClaimVFX` waits for `leaderstats.Cash`. [[2026-11-18 Open Items Pass]]
- 2026-11-16 (city): Robbery cash bridged onto `leaderstats.Cash`; one cash display. [[2026-11-16 Robbery Systems Into City]]
- 2026-09-24: `CashBurst` takes an optional style (spray-can burst for skins). [[FPS-Skins-Card-Preview-Hover-Feedback-Vip-On-Hold]]
- 2026-09-23: cash persists through `ProfileGateway`; starting cash read from the schema (500). [[FPS-Persistence-Phase-3]]
- 2026-09-22: existing Cash-for-Robux products found and kept. [[FPS-Monetization-Cosmetics-Spec]]
- 2026-09-20 (Robbery): cash banks by getaway distance; `CashClaimVFX` test failures recorded. [[Getaway-Distance-Replaces-Claim-Zone]]
- 2026-09-19: spending throws a coin burst (`UI.CashBurst`), replacing the red "-1500" label. [[Cash-Spend-Burst-Replaces-Price-Label]]
- 2026-09-19 (Robbery): robbable objects' world bursts use the real coin icon. [[Cash-Burst-Emitter-Icon]]
- 2026-09-18: Cash chip in the Weaponary title bar; Player Card cash pill shows current balance. [[FPS-Figma-UI-Bugfix-Pass-4]]
- 2026-09-18: Cash Shop balance pill and tier icons fixed. [[FPS-Figma-UI-Bugfix-Pass-2]]
- 2026-09-18: best-value Cash tier outlined. [[FPS-Shop-Polish-And-Denied-Feedback]]
- 2026-09-16: shop money symbol becomes a banknote. [[FPS-Upgrade-Realtime-Refresh-And-Cash-Emoji]]
- 2026-09-13 (Robbery): persistent cash card restyle drafted. [[Post-Move-Fixes-And-GUI-Polish]]
- 2026-09-12: cash pickup sound volume raised. [[FPS-Upgrade-Button-Sounds-Recoil-Respawn-Hotbar-PFP-Landing]]
- 2026-09-11: cash pickups play a sound. [[FPS-Gui-Template-Conversion-Cash-Sound-Static-Leveling-Bar]]
- 2026-09-11: flat +50 per kill replaced by tiered 30% cash drops. [[FPS-Billboard-Scale-And-Cash-Drop-System]]
- 2026-09-11: Cash introduced (`CashService`, leaderstats); level-up cash bonus; init-order fix. [[FPS-Weapon-Stat-Billboard-And-Cash-Upgrade-System]] [[FPS-Kill-Leveling-System]]

See [[Batch Log]].

## Crates and restricted players (2026-12-02 afternoon)
PolicyService says `ArePaidRandomItemsRestricted = true` in Studio. Studio now always allows crates; on a live server a restricted player keeps the free path (free rolls, the first-score quest's free roll for everyone) and buys weapons directly. `GachaService.roll` refuses paid rolls and `GachaServer` refuses key purchases without `GachaAllowed`. [[2026-12-02 Crates Thug Facing Guard Baton Finishers]]
