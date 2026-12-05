---
type: batch
tags: [batch, crew, ui, npc-ai]
updated: 2026-12-06
sources: ["CrimeLifeRoblox/CityScripts/ReplicatedStorage.Crew.Config.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.Crew.RosterService.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.Crew.CrewService.luau", "CrimeLifeRoblox/CityScripts/StarterGui.CrewGui.CrewController.luau", "[[2026-12-05 Evening Stomp Facing Death Cam Cuff View Worker Civilians Crew Build]]"]
---

# 2026-12-06 Crew B4 Crew Menu

## Asked for
Part B of the 2026-12-05 evening request ("work on the open item regarding the restructing and the 'your own crew' kinda stuff, all of it"), phase B4 of [[Crew Roster Plan]]: the crew menu over the base. Picker answers 2026-12-06:
- **Firing** refunds cash by rarity: Common 60, Rare 150, Epic 400, Legendary 1,000, plus a bit per star.
- **Hiring for cash** (restricted players): 1,500 / 4,000 / 12,000 / 45,000.
- **Orders:** follow me, guard the base, hold this spot, stay out of fights. "Rob with me" comes later.
- **Recruit key products:** "Yes, create both now". This is blocked: the Studio Assistant lacks the `developer-product:read` and `developer-product:write` scopes. See Left open.

Earlier answers that shape the menu:
- 3 follow, 2 stay home.
- Weapons are shared by type.
- A downed member is back after about 60 s.
- The Claude Design board comes first (B1, the CrewPhone screen).

## What changed
**Data** (`ReplicatedStorage.Crew.Config`, pure):
- **Constants:**
  - `ORDERS` / `ORDER_LABEL`, `TARGETS` / `TARGET_LABEL`;
  - `FIRE_REFUND`, `HIRE_PRICE`, `NAME_MAX` (20).
- **Helpers:**
  - `orderOf`: slots 4 and 5 always guard.
  - `refund`: the rarity's base, a quarter more for each star past the first.
  - `swap`: two members trade places.
  - `cleanName`: trims and squeezes the text.
- **Gear rule:** `GEAR_RULE`, `defaultGear` and `gearFits` (see Found in the test).
- **New member fields:** `name`, `orders`, `target` and `gear`, stored inside `crewRoster`. No schema change.

**Server** (`Crew.RosterService`; one RemoteFunction `ReplicatedStorage.Crew.Remotes.Manage`, wired in `Crew.CrewServer`):
- **The actions:**
  - `swap`: the slot must be open.
  - `fire`: refunds cash, clears the slot and refills it with the best free member.
  - `rename`: filtered by TextService as public chat; "" resets the name.
  - `order`: refused for slots 4 and 5. Hold records where you stand.
  - `target`.
  - `gear`: the owner must own the weapon, it must be a Tool, not the RPG, and of a kind the member's trade-off allows.
  - `hire`: restricted players only. A character you already have goes up a star at the same price; at 5 stars it's refused.
- **Guards:** each call has a busy guard and a pcall, and settles the crew in the world afterwards.
- **For the menu:** it publishes `CrewRoster` (JSON) and `CrewBought`.

**World** (`Crew.CrewService`, `Enemy.Scripts.EnemyAI`, `Enemy.Scripts.EnemyRig`):
- **Slots:** all five spawn. Slots 1 to 3 come out with you; 4 and 5 guard your plot, in a line of five posts.
- **Orders:**
  - Guard base and Hold spot keep a post: walk to it, stand, or teleport there past 120 studs.
  - Stay out sets `ai.peaceful`: the member never starts a fight. Gangs still go for it, and it doesn't fire back.
- **Fights first** ranks targets with `_findHostileNpc`'s new `rank`:
  - Nearest.
  - Police or Gangs (the Criminal faction) first.
  - Weakest (by health, then distance).
  - Protect me: the target closest to you.
- **Gear:** `EnemyRig.build(template, label, weapon)` gives the member a clone of the weapon's Tool. Changing gear respawns the member in place, unless it's seated.
- **Plate:** a rename updates it in place.
- **Down:** the player attribute `CrewBack<slot>` holds the time the member is back.

**Screen** (`StarterGui.CrewGui` + `CrewController`, laid out from the B1 board):
- **Opening it:**
  - A CREW button (`Icons.Players`, cloned from the garage button) in the HUD column. On touch it sits in the menu tray (`HudTouchLayout` ORDER, `HudButtonEffects`).
  - One panel at a time (`Panels`); the HUD hides while it's open.
  - The camera turns to face you with the crew behind, and goes back when you close.
- **Cards for the five slots:**
  - Letters in a ring of the rarity colour, plus a status: FOLLOWING YOU, GUARDING BASE, HOLDING A SPOT, STAYING OUT OF FIGHTS, AT HOME, or "DOWN · BACK m:ss".
  - An empty slot reads "EMPTY · TAP TO PICK".
  - A locked slot says why: BUY $X, LEVEL n, FIRST SCORE, or BUY SLOT 4 FIRST.
- **The sheet:**
  - RENAME, ★ stars, rarity · role · level, the strength and trade-off, and the ability.
  - The order and fights-first pills, GEAR: X, and SWAP.
  - HOLD TO FIRE: a 1.2 s hold with a fill bar.
- **Pickers:**
  - Swap: roster tiles with stars and where each member is. Restricted players also get HIRE $X and +1 ★ $X tiles.
  - Gear: the default plus the owned weapons that fit the member.
- **Rename** prompt.
- **RECRUIT** opens the crate's recruit tab.
- **Gamepad:** B backs out (prompt, then picker, then close), and A holds Fire.
- **Size:** an 844 × 390 design with its own Fit scale, `clamp(min(w/860, h/400), 0.5, 1.6)`.
- **Skin:** the kit pieces through the `KitMap` CrewGui rules.

**Found in the test and fixed:**
- **The problem:** the gear picker offered guns to Knuckles, whose trade-off reads "Can't use guns", and he came out with the template's pistol.
- **The rule:** `Config.GEAR_RULE` follows the trade-offs.
  - Brick, Knuckles and Tank Tina: melee only. Their default is the Crowbar, every player's starting weapon, which can't be sold.
  - Glitch: guns only.
- **Where it's checked:** the server check, the spawn and the picker all use it.

## Decisions
Claude's calls, to confirm ([[CrimeLife Tycoon Decisions]]):
- **Gear:**
  - A member's gear follows its trade-off. Melee-only members default to the Crowbar; the rest default to the template's M1911.
  - The RPG is not crew gear: its rockets run in a player's client script, which an NPC doesn't have.
- **Orders and targets:**
  - Hold spot is not saved across a rejoin; the member falls back to Follow.
  - Slots 4 and 5 always guard the base.
  - Fights first "Gangs" means the Criminal faction.
  - Stay out: the member starts nothing and doesn't fire back.
- **Firing:**
  - The refund is a quarter more per star past the first (a 4-star Rare pays 262).
  - The freed slot refills on its own.
- **Names and hiring:**
  - Names are filtered as public chat, 20 characters at most.
  - Hiring a character you already have adds a star at the same price.

## Asset sources
All from the World ladder rung; no new uploads.
- **Icons:** the existing Icons set (`Icons.Players` for CREW, `WeaponIcons` on the gear tiles).
- **Button:** the CREW button is a clone of the garage button.
- **Skin:** the kit pieces through `KitMap` / `KitSkinner`.
- **Layout:** the B1 Claude Design board (CrewPhone).

## Statement check
- **"Common sense, the whole feature" (2026-12-01).** Covered:
  - Ways to open and close: the button, X, and pad B.
  - Empty and locked slots, each with its reason.
  - Hold to fire against mistakes.
  - The name filter.
  - Hiring for restricted players.
  - The down countdown.
  - The touch tray.
  - The trade-offs bind gear.

  Missing: "Rob with me" (later, picker), and stars into stats (B5).
- **"Phones and tablets count" (2026-12-01):**
  - The menu has its own Fit scale. For a 844 × 390 phone (332 tall under the top bar) it gives 0.83, so the panel is 701 × 324.
  - The touch tray's CREW button was checked with `DebugTouchLayout`.
  - Not checked on a phone-sized viewport: the device toggle is the developer's.
- **"Reuse world assets" (2026-11-30):** done; see Asset sources.
- **No dash in player text:** the new strings use "·" and ":".
- **Camera home:** set before saving.

## Verified
**In Play, by clicks and server read-back:**
- **Menu and camera:** it opens from CREW, and the screenshot matches the CrewPhone board. The camera faces you with the crew behind; on close it's back to Custom, the HUD returns and the panel hides.
- **Guard base:** Professor stood at the plot post (plot + (−8, 6)).
- **Slot 4:** bought ($200,000 to $185,000). Titan filled it and stood at plot + (4, 6), AT HOME. Slot 5 read BUY $50,000.
- **Rename:** "Big Tony" saved; the plate reads "BIG TONY · SOLAR'S CREW".
- **Gear:**
  - Crowbar picked: the roster has `gear=Crowbar` and the member respawned holding it (`meleeHitEffect` on).
  - After the fix, Knuckles came out with the Crowbar by default.
  - His picker shows CROWBAR CARRIED and KNIFE OWNED, with no Deagle.
  - Viper's picker shows M1911, CROWBAR, DEAGLE and KNIFE.
  - The server refuses a gun for Knuckles ("Knuckles can't use guns.") and the Knife for Glitch, and accepts the Deagle for Glitch and the Knife for Titan.
- **Swap:** Titan from slot 4 into slot 1 traded places with Professor, who went home to the post.
- **Fire:** holding fired Whisper (4 stars): +$262, the roster went from 15 to 14, and slot 3 refilled with Rocket. A held button fires once.
- **Stay out and Hold spot:** the cards read STAYING OUT OF FIGHTS and HOLDING A SPOT. After moving 40 studs, Titan held 44 studs back while the followers kept 7 to 9 behind.
- **Down:** killing Rocket set `CrewBack3` (58 s). The card counted down ("DOWN · BACK 0:47" to "0:45"), and Rocket came back after 60 s still staying out.
- **Hire:** with `GachaAllowed` true it's refused ("Recruit from the crate."). With it false: Brick $1,500 at 1 star; Titan 2 to 3 stars for $45,000; a junk key refused. The swap picker shows HIRE $X and +1 ★ $X tiles (screenshot).
- **Touch layout:** CREW sits in the menu tray, next to Admin, and opens the menu.
- **Console:** no errors from the crew, kit or HUD scripts, client or server.

**Tests:**
- City suite 466 / 466, from a temporary Script in Play. `Crew_Test` has 13 cases; 3 are new: the menu rules, the gear rule, and Stay out.
- Heist `RunAll`: 788 passed, 0 failed.
- Each new case fails once its rule is broken in a server copy (`gearFits` always true, `defaultGear` nil, `peaceful` ignored: 1 failure each), and passes 13 / 13 when restored.

**Pushes:** 4 sources pushed this round, equal on both sides (length and Adler-32). The mirrors were refreshed from the saved file, including `KitMap`, `HudTouchLayout` and `HudButtonEffects`, which were edited in Studio.

## Not verified
- A phone-sized viewport.
- Gamepad: B, the A hold, and card selection. These need the developer's emulator.
- Two players.
- A name the filter rejects (Studio's filter passed "Big Tony").
- A Crowbar member actually swinging at a gang.
- Gear and names surviving a rejoin (in Studio the profile store is offline: "data will not be saved").

## Left open
- **The two recruit key products** (1 key 49 R$, 10 keys 399 R$; developer: "create both now"). The developer needs to grant `developer-product:read` and `developer-product:write` in Assistant MCP Permissions. Then they get created and their ids go in `Crew.Config.KEY_PRODUCTS`.
- **The weapon crate's Premium key products** stay id 0 (not approved).
- **"Rob with me"** comes with the robbery work.
- **B5, training and upgrades:** stars and levels into stats, and rushing training (cash by time left, or a Robux product).

## Links
[[Crew]] · [[Crew Roster Plan]] · [[2026-12-06 Crew B3 Roster and Recruit Crate]] · [[Weapon Shop and Upgrades]] · [[2026-11-30 GUI Kit Revamp Part 1]]
