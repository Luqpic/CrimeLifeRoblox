---
type: batch
tags: [batch, admin, crew, ui, tycoon]
updated: 2026-12-07
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-07 Admin Character Preview|2026-12-07 Admin Character Preview (prompt)]]", "CrimeLifeRoblox/CityScripts/StarterGui.AdminPanelGui.AdminPanelController.luau", "CrimeLifeRoblox/CityScripts/ServerScriptService.Admin.Actions.luau"]
---

# 2026-12-07 Admin Character Preview

Place: the local file `Roblox Games/Crimelife city.rbxl`. NOT saved / NOT published.

## Asked for
"For admin GUI, create a frame that shows a 3d preview of all the characters. So I can see it in game". Picks: all 35 crew, a grid with a big viewer, the idle clip with drag to turn, and an owner-only GIVE to the player picked on PLAYERS. Verbatim and picks: [[90 Reference/Original Prompts/Tycoon/2026-12-07 Admin Character Preview|2026-12-07 Admin Character Preview (prompt)]].

## What changed
**A CREW tab in the admin panel** (F2, sixth on the rail, with the crew HUD button's icon). Built in Edit inside `StarterGui.AdminPanelGui`, so Edit shows it ([[Admin Panel]]):
- **Grid** (left, 372 x 436, scrolls). One tile for each of the 35 characters (`Tile_<key>`, template `Templates.CrewTile`, 84 x 112):
  - a still 3D head-and-chest portrait, turned a little;
  - the name in its tier's colour, on two lines if needed;
  - tap or click to pick it; the picked tile shows the kit's selected frame.
- **Viewer** (right, 228 wide). The picked character, whole body, plays the idle clip in a `WorldModel`. Drag with mouse or touch turns it (0.015 rad a pixel). Under it:
  - the name;
  - "TIER · ROLE", the tier in its colour;
  - plus and minus;
  - the ability (Commons have none, so the line is empty);
  - "FOR: <player picked on PLAYERS>";
  - **GIVE**.
- **GIVE** (`Action = "giveCrew"`, `OwnerOnly`) adds the character to the picked player's roster the way a crate roll does: new at 1 star, owned already +1 star.
  - Status lines: "Solar: Jester joined their crew." and "Solar: Jester at 2 stars."
  - Helpers see the tab without GIVE (`applyRole`).
- **Controller** (`AdminPanelController`, section "CREW"):
  - The tiles fill the first time the tab shows, from `ReplicatedStorage.CrewLooks`, and late looks fill in by `ChildAdded`.
  - `fitWords` steps a tile name's TextSize down only while its widest word is wider than the box. PROFESSOR is at 13; every other name is at 14.
  - The animated copy is destroyed when the panel closes and comes back on the next open.
- **Server:**
  - `Admin.Actions.giveCrew`: owner, target, validated against `Crew.Config.byKey`, logged like every action.
  - `Crew.RosterService.adminGive(player, key)`: calls `Config.recruit`, then `settle(force)` (autofill, save mirror, publish). It returns nil while the roster loads ("Their crew data is still loading."). It never pays the past-5-stars cash.
  - Owner-only actions: 23.
- **Kit** (`UI.KitMap`, AdminPanelGui):
  - the tiles are Cards, SlotSelected when picked (by BackgroundTransparency);
  - the template is a Card;
  - the viewer's stage is a Well.
- **`Admin_Test`:** a new case (an unknown, empty, number, NaN or Instance key is refused and the roster is not touched; "Jester" goes through `adminGive` once). The owner-only count is now 23. It failed (16 / 18) before the action existed.

## Decisions
Claude's calls to confirm, also in [[CrimeLife Tycoon Decisions]]:
- **The tab is CREW** (the picker said CHARACTERS): CREW is the game's own word for them (the HUD button, the menu).
- **GIVE never mints cash**: a character already at 5 stars stays at 5, with no extra cash, unlike a crate roll.
- **One animated copy only**: the tiles stand still. The big copy goes when the panel closes.
- **PROFESSOR's tile name is 13 px**, under the 14 px floor, so the word doesn't break; the rest are 14.
- **In Edit the tiles show names without models**: the looks are built at server start (`CrewService.buildLooks`), so the 3D portraits appear in Play.

## Asset sources
- **World:**
  - the 35 looks in `ReplicatedStorage.CrewLooks`, built by `CrewService` at server start;
  - the idle clip from `Movement.Scripts.locomotionAnimations`;
  - the crew HUD icon (`rbxassetid://89024892866225`);
  - the kit's Card, SlotSelected and Well pieces.
- **Creator Store, Avatar Shop, Blender:** none.

## Statement check
- "a frame that shows a 3d preview of all the characters": all 35 in 3D, the picked one big and animated.
- "So I can see it in game": in Play on F2 (admins only), seen in Play.
- [[Common Sense Completeness]]:
  - pick by tap;
  - drag to turn;
  - the selected tile marked;
  - names in tier colours;
  - an empty-state line when no player is picked;
  - status for both GIVE outcomes;
  - "LOADING" while a look is missing;
  - cleanup on close;
  - names fit (two lines or one size smaller, never broken).
- [[Phones First and Keep Optimised]]:
  - The tab sits inside the panel's FitScale UIScale.
  - Touch drag is coded (`Touch` input on the viewer, `Active` so it never turns the play camera).
  - Only one animated rig; 35 still viewports.
  - NOT seen in a phone emulator.

## Verified
- **Play walk** (F2, then CREW):
  - 35 tiles, 35 filled; the big Rookie plays the idle clip (weight 1).
  - Clicking Jester's tile: the big copy is Jester, its ability line shows, its tile is selected and Rookie's is not.
  - A 120 px mouse drag turned it 1.80 rad (120 × 0.015). Moving after the release didn't turn it.
- **GIVE on myself:** the status read "Solar: Jester joined their crew."; `CrewRoster` held Jester at 1 star, and autofill set `CrewSlots` to "Jester,,,,". A second GIVE read "Solar: Jester at 2 stars." with stars 2.
- **Close and reopen:** closing left the WorldModel empty, F2 brought Jester back.
- **Fit**, measured on the kit-padded Edit boxes: every character's title, tier, traits and ability fits.
  - All 35 tile names fit with no word wider than 68 px (PROFESSOR at 13).
  - The empty FOR line takes two lines.
  - A real 20-letter display name fits on one line; an all-W one wraps onto two.
- **Suites:** city 456 / 456 (a temporary Script in Play), heist `RunAll` 788 / 0, `Admin_Test` 18 / 18.
- **Mirrors:** the five changed mirrors match Studio byte for byte (length and hash).

## Not verified
- Phone, tablet and pad: Claude can't switch the device emulator. Gamepad selection of the tiles was not driven.
- A helper's view (Studio is always the owner).
- GIVE on another player: only on myself, in a solo Play.

## Left open
- The developer's look at the tab.

## Links
[[Admin Panel]] · [[Crew]] · [[CrimeLife Tycoon Decisions]] · [[UI Layout Traps]] · [[Unit Test Runner]]
