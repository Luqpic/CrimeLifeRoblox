---
type: batch
tags: [batch, gui, icons]
updated: 2026-12-01
sources: ["[[2026-12-01 Gacha Crate Death Banner Weapon HUD OBT Motions GUI Sync]] (the three images, end of the note)"]
---

# Friends, Players and Garage Icons

## Asked for
"For friends and players, can use these ... For car": three Flow renders for the icons that were missing (prompts sent at the end of [[2026-12-01 Gacha Fix Store Weapon HUD Holster GUI Audit]]).

## What changed
- `Art/GUIIcons`: IconPlayers (three heads) and IconFriends (two heads) trimmed to a square 512 (already transparent); IconGarage keyed off its magenta (soft edge, spill removed), trimmed, 512. Uploaded: Friends 138794684965392, Players 89024892866225, Garage 80863542478679 (`roblox_ids.json`).
- `UI.Icons`: Friends and Players point at the new uploads; Garage added. `UI.IconFx`: Garage rolls (as the cart and the sneaker do).
- Edit: the two placed copies swapped (city map Friends chip, admin rail PLAYERS tab); the CAR button shows the car (`garageButton.icon`, 0.8, IconName Garage), its word hidden, the hover label still GARAGE.
- `HudTouchLayout`: the phone MENU button is a copy of the CAR button; the copy now drops the car picture and shows MENU.

## Decisions
None new.

## Asset sources
The developer's own renders (in chat).

## Statement check
- "For friends and players, can use these ... For car": in place; the car shows; the two head pictures load blank (see Not verified).
- [[Developer Statements]]: no dash punctuation; no overlap (the car sits inside the button).

## Verified
Play: the CAR button shows the car; the phone MENU (Studio switch) reads MENU with no car; the Friends chip draws an icon when given a known picture (so the chip is fine). Mirrors match Studio (Icons, IconFx, HudTouchLayout).

## Not verified
The Friends and Players pictures render blank in Play although they report loaded, as the first uploads did; the car uploaded at the same moment shows. Most likely Roblox's image moderation is holding or rejecting the two head pictures; the Open Cloud check needs the `asset:read` scope, which is not granted. The developer can see their state in the Creator Dashboard (Development Items, Images).

## Left open
- Friends and Players pictures: if moderation rejects them, a version with simple shapes (no faces) or different colours to upload again.

## Links
[[2026-12-01 Gacha Fix Store Weapon HUD Holster GUI Audit]] · [[HUD and UI Shell]] · [[City Map and Navigation]]
