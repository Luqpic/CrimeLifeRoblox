# Getaway Comic GUI: design (stage 1, the crate screen)

**Why.** The developer wants a GUI that is "more immersive and engaging to look at", with a "3d effect", made the way the
YorusDevs video makes one (concept picture first, layered pieces, staged motion). Picks: concept **Comic 3**, **Tilt + 3D
stage**, odds as a **list**, **Crates first, stop for approval in game**, then the other screens in stages.

**Not in stage 1.** Any other screen, the HUD, the roll's prices, odds or server code. The kit's existing pieces keep their
pictures until the developer approves; the comic pieces go in beside them under new names (`...3`).

## Approaches
1. **Real pages in front of the camera (picked by the developer: "Tilt + 3D stage").** Each page is a SurfaceGui on an
   invisible part placed from the page's own spot on a flat layout. True perspective, leans with the mouse. Cost: needs a
   flat fallback for touch and gamepad.
2. Flat ScreenGui with `Rotation`. Cheapest, but no perspective, so no 3D effect. Kept as the phone and gamepad version of 1.
3. A whole 3D room of signs. Heavy on phones, text gets small.

## How it works
- **`UI.TiltStage`** (new, shared: later screens use it too). A ScreenGui holds empty **slots** laid out per screen; each
  slot holds one **page**. On mouse and keyboard the page moves into a SurfaceGui whose part covers the slot's rectangle,
  turned by the slot's `Tilt`; on touch and gamepad it stays in the slot with a small `Rotation`. One layout, Edit shows it,
  both versions are the same instances, so the controller never knows which is showing.
- **Units.** Slots are sized in units; one unit = `min(width / 1180, height / 600)` px. Smallest text 25 units (14 px on a
  667 x 375 phone).
- **`Gacha.CrateStage`** becomes the scene of the whole visit, not only of the roll: the painted street fills the view behind
  the crate, an ink outline goes round the 3D crate, the crate hops when STANDARD or PREMIUM is picked, and ROLL starts the
  existing roll where the crate stands. The navy room, pedestal and lime ring go.
- **The street** is one painted plate (no words, no people) cut in two halves (1024 px limit), kept behind the crate so the
  painted pool of light stays under it from every camera pose and on every screen shape.
- **Flow.** Ink wipe over the city, crate drops in, title bursts, left page swings in, right page swings in, cards one by one
  with the middle one last. ROLL: pages swing out, the roll plays. DONE: pages come back. X: wipe back to the city.

## What must survive
WEAPONS and RECRUITS tabs (FREE RECRUIT), cash and keys, both crates with odds, ROLL and ROLL X10 with live prices (a recruit's
price climbs), FREE and FREE ROLLS ONLY, OPEN 1 KEY and 10 KEYS, BUY 1 and 10 KEYS with live Robux prices, both pity bars,
what the crate can give, the red X, B to close, the restricted player's free path, not-enough-cash cards, x10 reveal.

## Proof
Property read-back (no text clipped or under 14 px, nothing overlapping, touch targets 44 px) at 1083 x 679, 1920 x 1080,
1024 x 768, 844 x 390 and 667 x 375; a full walk on mouse and on the phone view (open, swap, tab, roll, x10, not enough cash,
close, open from the weapon and crew screens); the Gacha tests and the whole suite; frame cost of the open screen.
