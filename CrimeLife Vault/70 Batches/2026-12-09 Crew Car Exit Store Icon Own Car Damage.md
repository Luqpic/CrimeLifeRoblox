---
type: batch
tags: [batch, crew, vehicles, hud]
updated: 2026-12-09
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-09 Car Exit Logos Own Car Crew Robs Sound Pass VoiceStudio]] (prompt and picker answers)", "Studio session 2026-12-09 evening (local file Crimelife city.rbxl): _TempCarProbe, the HUD image checks"]
---

# 2026-12-09 Crew Car Exit Store Icon Own Car Damage

## Asked for
The first three lines of the [[90 Reference/Original Prompts/Tycoon/2026-12-09 Car Exit Logos Own Car Crew Robs Sound Pass VoiceStudio|prompt]]:

> "When I leav ethe car, my crew can't leave"
>
> "My HUD logos diN't load properly"
>
> "You can hurt your own car"

**Picker answers:**
- The logos: "Left menu buttons".
- The car: "I mean it initially cannot get hurt, I wan ti ti to get hurt". Your own car must take your own damage.

## What changed
- **Crew get out with you** (`Crew.CrewService` `getOut`, new `besideCar`):
  - **Cause:** while you drive, your device simulates the whole car with the crew member welded into its seat, so the server's `Humanoid.Sit = false` and jump never let go.
  - **Fix:** the server removes the member's `SeatWeld`, then stands it on the ground 2.5 studs outside the car on its seat's side (a ray past the car's own parts). It falls back to the jump when there is no ground.
- **The Store button's icon:**
  - **Cause:** the cart picture (`96716975603193`) never renders. Every other icon in `UI.Icons` loads (54 checked on screen), and re-uploading the cart through Studio returns the same id. That points at the asset's review status; the picture was not changed to get past it.
  - **Fix:** `UI.Icons.Store` and the four GUI objects that had the cart baked in now use the approved cash stack (`98702581211323`):
    - the left menu's `gamepassButton`;
    - the Store's GAMEPASSES tab;
    - the pass card fallback, in StarterGui and in `GuiTemplates.GamepassShop`.
  - The cash stack is also the hidden cash-shop button's icon, so it never shows twice.
- **Your own car takes your damage** (`Vehicles.CarHealth.mayHurt`): your own shots and blasts now hurt it, except while you sit in it (the driver or a rider shooting out). NPCs and other players as before.

## Decisions
- **No re-upload trick:** the cart icon was not altered to get it re-reviewed (a moderation decision is not worked round). The cash stack stands in until a new Store icon comes.

## Asset sources
- Nothing new. The cash stack is the developer's own Google Flow icon (`Art/GUIIcons/IconCashShop.png`).

## Statement check

| Statement | Result |
|---|---|
| Crew can't leave the car | Fixed and measured. |
| HUD logos (left menu) | Fixed: the one broken icon replaced; the 5 others already loaded. |
| Hurt your own car (want it to) | Done. |
| Edit is the truth ([[Verify in Edit and by Screenshot]]) | The four GUI objects changed in Edit and saved. |

## Verified
- **Play** (`_TempCarProbe`: a Hatch beside the player, Vinnie and Goldie in the crew):
  - **Getting in:** the crew sat in Passenger2 and Passenger1 once the player was in the DriveSeat.
  - **Getting out:** within 2.5 s of the player leaving, both had no seat and stood on the ground beside the car (y 4). 3 s later they were walking after the player.
- **`CarHealth.mayHurt`:** false while driving, true on foot.
- **Icons:**
  - the left menu's six icons all `IsLoaded` in Play, the Store's at the cash stack;
  - all 54 `UI.Icons` drawn on screen for 8 s: only the cart failed.
- **Suite:** 481 / 481. One run before that gave 480: `Civilians_Test` "a walk that climbs the furniture is not on foot", a pathfinding check that depends on the nav mesh. It passed on the next run and in every run before.
- **Mirror:** `diff.py`: 0 changed.

## Not verified
- **The stuck crew was not reproduced before the fix:** the cause is from the code. The after state is measured.
- **The left-menu logos on a phone layout.**

## Left open
- **A new Store icon:** the Google Flow prompt is in the chat reply. Or appeal the cart image (`96716975603193`) in the Creator Dashboard.
- **The flaky test:** `Civilians_Test` "climbs the furniture" can fail on a fresh nav mesh.

## Links
- [[Crew]]
- [[Vehicles and Garage]]
- [[HUD and UI Shell]]
