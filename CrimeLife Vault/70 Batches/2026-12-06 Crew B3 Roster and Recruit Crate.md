---
type: batch
tags: [batch, crew, gacha, persistence]
updated: 2026-12-06
sources: ["CrimeLifeRoblox/CityScripts/ReplicatedStorage.Crew.Config.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.Crew.RosterService.luau", "CrimeLifeRoblox/CityScripts/StarterGui.CrateGui.CrateController.luau", "[[2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians Crew Build]]"]
---

# 2026-12-06 Crew B3 Roster and Recruit Crate

## Asked for
Part B of the 2026-12-05 evening request ("work on the open item regarding the restructing and the 'your own crew' kinda stuff, all of it"), phase B3 of [[Crew Roster Plan]]: the roster data and the recruit crate. Picker answers 2026-12-06:
- slot 2 at level 5, slot 3 at level 15;
- slot 4 $15,000, slot 5 $50,000;
- the recruit crate at the weapon crate's prices ($300 a roll, $2,700 for 10, Premium by keys at 49 / 399 Robux) with its own recruit keys, and the weapon crate's odds and pity.

Earlier picker answers that shape it: slot 1 from the first quest; 3 follow, 2 stay home; 4 rarities; a free recruit roll on top of the first quest's weapon roll.

## What changed
**Data** (`ReplicatedStorage.Crew.Config`, pure):
- the 25 characters from the plan's first draft (key, name, rarity, role, strength, trade-off, ability): 8 Common, 8 Rare, 6 Epic, 3 Legendary;
- `slotOpen`: slot 1 once the guided first robbery is over (banked, skipped, or a profile from before the guide), 2 at level 5, 3 at level 15, 4 and 5 once bought in order;
- `autofill`: empty open slots take the best members in no slot (rarity, then stars, then key);
- `recruit`: new at 1 star, a duplicate a star up, past 5 stars the weapon crate's duplicate cash;
- recruit key products `RecruitKey1` / `RecruitKey10` (49 / 399 Robux, **product id 0: not created**);
- `badge`: a recruit's letters ("Tank Tina" TT) until its portrait.

**Save** (`Persistence.Schema`, no version bump): `crewRoster`, `crewSlots` (a dense array of 5), `crewBought`, `crewKeys`, `crewSinceEpic`, `crewSinceLegendary`, `crewFreeRolls`, `crewReceipts`.

**Server** (`ServerScriptService.Crew.RosterService`, wired in `Crew.CrewServer` to `ReplicatedStorage.Crew.Remotes` Roll, BuySlot, BuyKeys):
- a roll is paid like a weapon roll (a free roll first, then cash or recruit keys), drawn by `Gacha.Draw` with its own pity counters, and lands in the roster; results carry the slot it went to;
- restricted players (`GachaAllowed` false) open free rolls only, like weapons;
- slots refill on a level up or the end of the guided robbery (attribute signals);
- player attributes for the UI: `CrewKeys`, `CrewSince*`, `CrewFreeRolls`, `CrewSlots` ("key,key,,,"), `CrewSlotsOpen`;
- recruit key receipts in `MonetizationService.ProcessReceipt`, once per PurchaseId;
- `FirstScoreService.reward`: a free recruit roll on top of the weapon roll.

**Who comes out:** `CrewService` now spawns slots 1 to 3 from the roster (`RosterService.followers`), replacing a member whose slot changed; its plate reads "<NAME> · <OWNER>'S CREW". `CrewDemo` still overrides it with Rookies for load tests.

**Screen:** the crate screen got WEAPONS / RECRUITS tabs (the Store's tab skin, `KitMap` `Panel.Select.Tabs.*`). On RECRUITS:
- the banner reads RECRUITS, the cards STANDARD / PREMIUM RECRUIT, the wallet and pity bars show the recruit keys and counters, and the pity note reads "Duplicates add a star";
- the preview strip and the cards show letters in the rarity colour (`CardMarquee` `text`, `CrateStage` `badge`);
- the reveal shows NEW RECRUIT or STAR UP, the role, strength in green and trade-off in orange, stars, and where it went: "Crew slot 1: follows you now", "stays home", or "In your roster. Crew slot 1 opens after your first score".

The tab reads FREE RECRUIT while a free recruit roll waits. `Gacha.OpenCrates:Fire("Recruits")` opens that tab (for the B4 menu).

**Admin:** the CRATES page has a CRATE: WEAPONS / RECRUITS toggle. It aims give rolls, give keys and reset pity at either crate (`recruits = true`; `RosterService.adminAdjust` / `resetPity`). Force the next roll stays on the weapon crate.

## Decisions
Claude's calls, to confirm ([[CrimeLife Tycoon Decisions]]):
- A duplicate is a star, never a second copy. The roster holds one of each character (at most 25).
- New recruits fill empty open slots on their own. A better recruit never bumps one already slotted; swapping is B4's menu.
- Past 5 stars a duplicate pays the weapon crate's duplicate cash (60 / 150 / 400 / 1,000). It does not pay crew tokens, because tokens have no shop yet.
- Skipped and pre-guide players get slot 1 but no free recruit roll (as with the weapon roll).
- Hire for cash (restricted players) is moved to B4 with the roster menu.
- Stars do nothing in combat yet. Their stat steps come with B5's levels.

## Asset sources
No new assets. The tabs are clones of the Store's tab; the card art is text until B6's portraits.

## Statement check
- "Common sense, the whole feature" (2026-12-01): roll, reveal, where the recruit went, the member following, refills on level up, admin controls, the free roll's tab label. Missing until B4: the roster screen (swap, buy slots 4 and 5, hire).
- "Crates one tap away" (2026-11-30): the recruit crate is a tab of the same screen behind the same HUD button.
- "Admins control rolls" (2026-12-01): give rolls, give keys and reset pity reach the recruit crate. Forcing a recruit roll is not built.
- "Phones and tablets count" (2026-12-01): the tabs sit inside the scaled crate panel at 160 × 44 design px, the same scale as its other buttons. Not checked on a phone screen (the device toggle is the developer's).

## Verified
- **Server, by remotes:** 1 roll ($500 to $200); bad count, ten rolls without the cash and Premium without keys all refused. Three ten-rolls: stars 2 to 5, then cash. Pity counters advance. Buying slot 5 before 4 is refused; buying 4 works and is refused a second time; junk is refused.
- **Cash and slots:** 70,200 − 3 × 2,700 − 15,000 = 47,100, as read. Slot 1 filled when `FirstScoreStep` reached 5; level 5 opened slot 2; 2 members followed with their names.
- **End to end:** firing `HeistEvents` "banked" at SlowFoods from a temporary Script: step 1 to 5, free rolls 0/0 to 1/1, slots open 0 to 1. The weapon tab's free roll gave a PB (NEW WEAPON, unchanged). The RECRUITS tab read FREE RECRUIT and ROLL FREE; rolling gave Lookout Lou, "Crew slot 1: follows you now", and "LOOKOUT LOU · SOLAR'S CREW" followed (screenshot).
- **Screens:** the select page (tabs clear of the banner after a move to x 336), the 3D card ring, the single reveal and the ten-reveal with ★ stars, all by screenshot.
- **Admin:** 3 free recruit rolls, 10 recruit keys, recruit pity reset, a weapon give still separate. A Premium ten-roll spent the 10 keys.
- **Tests:**
  - City suite 463 / 463 twice (from a temporary Script in Play; `Crew_Test` 10, 4 new).
  - Heist `RunAll` 788 passed, 0 failed (Server command bar in Play).
  - Each new case fails once its rule is broken in a server copy: `slotOpen` always true, `autofill` no-op, `recruit` without stars, 24 characters (1 failure each; 0 restored).
- **Pushes:** 8 pushed sources equal on both sides (length and Adler-32). The rest were edited in Studio and taken back from the saved file (mirrors refreshed).

## Not verified
- A real Robux key purchase (no products exist).
- A phone or tablet screen.
- Gamepad on the tabs.
- Two players.
- A real DataStore round trip of `crewSlots` (Studio's mock).
- The admin CRATES toggle on screen (its fit read back: More 70 px tall, bottom 442 of 528).

## Left open
- Create the two recruit key developer products (outward-facing: the developer's go) and put their ids in `Crew.Config.KEY_PRODUCTS`.
- B4: the crew menu (roster, swap, buy slots 4 and 5, hire for cash, rename, fire, orders); stars into stats with B5.
- The ten-reveal's "TEN ROLLS" title sits under the banner (both crates; it was so before).
- Card portraits for the 25 characters with B6's avatars (Google Flow prompts then).

## Links
[[Crew]] · [[Crew Roster Plan]] · [[Weapon Shop and Upgrades]] · [[Persistence and Saves]] · [[Admin Panel]] · [[2026-12-06 Crew B2 One Follower]]
