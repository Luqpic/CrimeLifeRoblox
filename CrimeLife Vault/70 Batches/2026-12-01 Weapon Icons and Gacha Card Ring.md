---
type: batch
tags: [batch, gui, gacha, vfx, weapons]
updated: 2026-12-01
sources: ["[[2026-12-01 Gun Icons and Gacha Card Ring]]", "Studio session 2026-12-01"]
---

# Weapon Icons and Gacha Card Ring

## Asked for
"Here's the icons: '/Users/luqpic/Downloads/Crimelife Guns Icons/Transparent'. For the gacha, I want it like rolling cards that goes in circles, rolling clockwise, then flip the card kinda style. Use particles and VFX by first creating them and implementing them." Picker answers: card ring "3D ring, front card biggest", x10 "One spin, then 10 flips", VFX "Rarity-scaled", icons "Everywhere a weapon shows". Prompt: [[2026-12-01 Gun Icons and Gacha Card Ring]].

## What changed
- **Weapon icons.** The developer's 61 Google Flow icons matched to the 61 weapons (auto match on the side shots, then by eye: DMR and Fire Axe swapped by hand, one spare icon unused), saved as `Art/WeaponIcons/<Weapon>.png` (`source_files.json` maps each to its Flow file), uploaded, `ReplicatedStorage.UI.WeaponIcons` (name to asset id). Every `ServerStorage.Weapons` Tool's `TextureId` is its icon, so the hotbar, inventory and weapon shop (which read `TextureId` / the catalog `iconId`) show it; the crate reveal and the x10 cards read `UI.WeaponIcons` first.
- **VFX made first** (`tools/guikit/fx.py`, `Art/GUIKit/FX`, uploaded): CardBack (the face-down card), GlowSoft, Shockwave, Twinkle, Confetti1..3, Coin; added to `UI.Kit` PIECES. White pieces are tinted per rarity.
- **`ReplicatedStorage.UI.UiParticles`** (new): a 2D particle system for the GUI on its own top layer (`UiFxLayer`, DisplayOrder 90), one RenderStepped loop (velocity, gravity, drag, spin, shrink, fade). `burst`, `flash`, `rain`, `shake`, `trail`, and `rarityBurst(at, rank, colour, scale, shakeTarget)`: glow bloom, a shockwave per rank above Common, twinkles and confetti in the rarity colour growing with rank, Epic and up shake the panel, Legendary rains coins.
- **Crate roll** (`StarterGui.CrateGui.CrateController`): the horizontal strip is gone (code, `Reel` and the three markers). `spinRing`: 12 drawn face-down cards orbit clockwise in a tilted ring centred on the reveal card's line, front cards bigger and brighter, Quint out over 3.6 s and 3 turns, a tick per card passing the front, gold sparkles shed by the front card, TAP TO SKIP snaps to the end. The winner glows, the rest fade, the winner rises to where the reveal card appears and that card flips with `rarityBurst`. x10: the same spin, then the ten cards face down in the grid flipping one by one (tap or REVEAL ALL), each flip a half-size burst; a Legendary also shakes and rains coins.
- **Card backs** are the drawn CardBack (KitMap rule `CARD_BACK`: picture, stretched so it squashes with the card mid-flip). Face down, the face's own card skin is hidden (`faceDown`), or it peeked round the back's rounded corners. Card sizes now follow the CardBack's shape (156:199): reveal card 340 x 434 (art well 264 tall, rows moved down 30), x10 grid cells 178 x 228 centred. The "?" marks on the backs are gone (the back has its own emblem); TAP TO FLIP sits under the emblem.
- **Text on coloured buttons is white** (`UI.Kit` `onColour`): the old accent text read lime on gold (crate ROLL x10 and REVEAL ALL, shop EQUIP, ADMIN, admin role chip, combat hint, the dialogue number badge). Mirrored button text and child labels on a gold, lime or red piece both follow it; a state swap re-syncs.

## Decisions
- The ring is drawn cards (kit picture), not weapon cards: the prize stays a surprise until the flip, and 12 cards cost 12 ImageLabels instead of 32 cards with view ports.
- `fillArt` keeps the holder's kit skin (children named `Kit*`) and uses the developer's icon before the catalog icon or a 3D view port.

## Asset sources
Weapon icons: the developer's Google Flow renders (from [[Weapon Icon Prompt]]), uploaded to the developer's account. Card back and particles: drawn fresh in the kit style (`fx.py`), uploaded to the developer's account. Nothing from the Creator Store.

## Statement check
- "rolling cards that goes in circles, rolling clockwise, then flip the card": met, the ring turns clockwise (front runs right to left), the winner flips on the reveal (measured in Play: ring mid-spin screenshot, reveal flip, x10 flips).
- "Use particles and VFX by first creating them and implementing them": met, 8 drawn VFX pieces made first, then `UiParticles` and the rarity bursts (screenshot of Legendary and Epic bursts on the x10 grid).
- Icons "Everywhere a weapon shows": hotbar (4 tools in Play, new icons), crate reveal and x10 cards (new icons). No notification names a weapon today, so none needed one. HUD column icons are not weapons (they wait for the Flow HUD set).
- No overlaps, no cut: the ring's back cards clear the ROLLING title, the front card clears TAP TO SKIP (measured: ring centre y 300, back card top 192 vs title bottom 178, front card bottom 458 vs SKIP top 500). Particles fly over everything on purpose (a burst), then fade.
- Centred, padded, white text on the coloured buttons; no dash punctuation in new player text.

## Verified
Play: a single roll (ring mid-spin, reveal with the new icon), read-back of the face-down state (`back=true skin=false`, then `back=false skin=true`), a x10 roll (face-down grid, all ten flipped with icons and summary), VFX bursts (Legendary and Epic on the grid), the crate select page with white text on gold, the hotbar with four new icons. Edit: card backs and sizes, KitMap re-applied. Mirrors: `UI.Kit`, `UI.KitMap`, `UI.UiParticles`, `CrateController`, `UI.WeaponIcons` match Studio by length and checksum (dumped through the Studio log, see [[Studio MCP Gotchas]]).

## Not verified
The flip burst caught on camera at the exact moment of a real roll (captures lag about 3 s; the bursts were fired by hand to see them), sounds of the ring tick (the hover sound), phones and gamepad on the ring, the weapon shop grid in Play this batch.

## Left open
- Crate icons and the HUD icon set still wait for the developer's Flow art.
- A real roll of a Legendary to watch the coin rain and shake at full size.

## Links
[[2026-12-01 Heist Card Prompts Notifications Crate Slot Puzzle Gadgets]] · [[Weapon Shop and Upgrades]] · [[Inventory and Hotbar]] · [[HUD and UI Shell]] · [[UI Layout Traps]] · [[Studio MCP Gotchas]]
