---
type: trap
tags: [trap, ui, layout, gui]
updated: 2026-12-24
sources: ["CLAUDE.md (Known traps)", "70 Batches/FPS System/*.md and 70 Batches/Robbery System/*.md (cited per trap)", "OBT Vault/50 Engine Traps/UI Layout Traps.md (generic traps)"]
---

# UI Layout Traps

ScreenGui layout, drawing order and text. The shared UI code is described in [[HUD and UI Shell]]; the rules in [[GUI Rules]]. "(Known trap)" marks the list in `CLAUDE.md`; "(OBT)" marks a generic engine trap found on the developer's other project.

## Padding, anchors and position

### UIPadding offsets the children, not the frame (Known trap)
- **Symptom:** a right-anchored price pill moved 88 px left, straight onto the BUY / UPGRADE label.
- **Cause:** `UIPadding` offsets a GuiObject's children as well as its text. A `PaddingRight = 88` meant to reserve room moved the pill instead.
- **Fix:** give a button a `Label` child rather than padding the button.
- **Bit us:** [[FPS-Figma-UI-Bugfix-Pass-3]] (the pass-2 fix measured the padding arithmetic and reported PASS on a broken layout); the same trap caused the original icon overlap.

### AnchorPoint and Position must agree (Known trap)
- **Symptom:** `AnchorPoint (0, 0.5)` with `Position.Y = 0` puts a bar's centre on its track's top edge. A `GuessBox` anchored at its centre but positioned as if top-left rendered about 125 px left of its own outline.
- **Bit us:** [[Slice-Transparency-And-Anchor-Fixes]] (Robbery System).

### AbsolutePosition is measured below the top-bar inset (Known trap)
- **Symptom:** an overlay that ignores the inset lands about 36 px high; a careless comparison "found" a ~58 px misalignment that was exactly one inset.
- **Cause:** measured live: `reported AbsolutePosition.Y = offsetY * scale - (insetY if IgnoreGuiInset else 0)`, and at render time the inset is added back for both settings, so `trueScreenY = reportedAbsoluteY + insetY` whatever `IgnoreGuiInset` says.
- **Fix:** add `GuiService:GetGuiInset()` back on both sides of a comparison. The real delta in that case was 0.28 px (`UDim2.fromOffset` integer truncation).
- **Bit us:** [[FPS-Skins-Card-Sticky-Fix-Responsive-Scale-Budget]], [[FPS-Death-Screen-You-Died-And-Alignment]] (a ScreenGui with `IgnoreGuiInset = true`).

## Layouts own their children

### A UIListLayout owns position and often size (Known trap)
- **Symptom:** animating a slot's Size did nothing.
- **Cause:** the hotbar and the inventory grid rewrite every slot's size on each layout pass; direct animation is silently discarded.
- **Fix:** drive the pop with a scale modifier (`UIScale`), not the slot's size. Measured on a live slot first.
- **Bit us:** [[FPS-Hotbar-Icon-Clash-And-Drag-Drop-Feel]].

### AutomaticSize around a wrapping UIListLayout explodes (OBT)
- A Frame with AutomaticSize XY around a wrapping list measured 21,495,824 px wide on a phone emulator. Size it from `UIListLayout.AbsoluteContentSize` with Offset padding.

### ScrollingFrame CanvasSize scale is a fraction of the parent (OBT)
- Compute the canvas from content in Offset, or use `AutomaticCanvasSize` and read `AbsoluteCanvasSize` back. Under aspect-ratio-sized rows the automatic canvas ran about 2 px short a row.

### A UIAspectRatioConstraint with FitWithinMaxSize can size a row to 0 x 0 (OBT)
- For an item whose height follows its width use `AspectType = ScaleWithParentSize`, `DominantAxis = Width`.

## Clipping and shapes

### ClipsDescendants cuts deliberate overhangs
- **Symptom:** banner titles clipped on WeaponaryShop and QuestLog only.
- **Cause:** the banner overhangs the panel's top-left corner (Figma places it at -19, -21), and these two panels alone had `ClipsDescendants = true`.
- **Fix:** `ClipsDescendants = false`; the ScrollingFrames inside clip themselves.
- **Bit us:** [[FPS-Figma-UI-Bugfix-Pass]].

### ClipsDescendants did not clip a rotated descendant (fixed by the engine)
- Two rotated half-discs behind half-width clips drew wherever their rotation put them, so a progress ring sat half-lit at rest. [[Prompt-Circle-Liquid-And-Glow]], [[Prompt-Size-And-Ring-Starts-Empty]].
- Since the engine change of 2026-09-24 (default; the opt-out goes in November 2026) rotated children are clipped: the crate reveal's turning rays stop at the panel's edge (2026-11-30). Code that relied on a rotated child escaping its clip now needs it as a sibling with a higher ZIndex. [[2026-11-30 Casino Redo Gacha UI Weapons Redo Guards]]

### UICorner does not affect ClipsDescendants
- Clipping is always rectangular: a rounded clip around the liquid left square corners inside a rounded plate. [[Prompt-Liquid-Shape-And-Hover-Lift]].

### UICorner does not mask a CanvasGroup
- The group accepted the property but never clipped its children: a square prompt with a rounded stroke drawn over it. [[Prompt-Circle-Liquid-And-Glow]].

### A CanvasGroup renders into a texture its own size
- Anything past its bounds is cut, including a halo: size the group to fit the halo (`BOX`, not `PLATE`). [[Prompt-Circle-Liquid-And-Glow]].

### A CanvasGroup's GroupTransparency does not fade its own UIStroke (Known trap)
- Put the stroke on a child, or fade the stroke yourself.

### Two coincident soft-edged shapes bleed
- **Symptom:** a ~1 px rim of the plate showed round the liquid fill, through four different fixes.
- **Cause:** along a shared anti-aliased silhouette the upper shape's alpha falls below 1, so the lower one shows. Border, stroke alignment, inset and opacity changes only changed which colour bled.
- **Fix:** one frame, one shape, one gradient (a two-keypoint hard stop in a `UIGradient`). [[Prompt-Circle-Liquid-And-Glow]].

### A UIStroke at a ScrollingFrame's edge is cut (OBT)
- Give the list padding on every side.

## Drawing order

### ZIndexBehavior is a global on the ScreenGui (Known trap)
- **Symptom:** a notification card rendered blank.
- **Cause:** `Instance.new("ScreenGui")` defaults to `ZIndexBehavior.Global`, which sorts every descendant by absolute ZIndex. `reseat` gave cards ZIndex 4 / 3 / 2 while their text sat at 1 and 2, so a card's background drew over its own children. ScreenGuis made in Studio default to Sibling; script-made ones do not.
- **Fix:** set `ZIndexBehavior = Sibling` on script-made ScreenGuis. Survey at that time: `NotificationGui`, `CashShopGui`, `GamepassShopGui`, `WeaponaryShopGui`, `QuestLogGui`, `DeathScreenGui`, `PromptUiGui`, `AdminLevelGui`, `DamageDirectionIndicator`, `Custom Inventory` and `Freecam` were Global, each one per-element ZIndex away from the same failure. `WeaponaryShopGui` stays Global on purpose (flipping it could re-layer a large panel); the skins card got its own ScreenGui instead.
- **Bit us:** [[Notification-Blank-Card-ZIndexBehavior]], [[Per-Weapon-Spraypaint]], [[FPS-Skins-Card-Detached-And-Palette-Expansion]].
- **Lesson:** reading `Text` and `TextTransparency = 0` proved the label's state, not that it reached the screen; a screen capture settled it in seconds.

### A GuiButton inside another GuiButton takes the click (OBT)
- The parent's `Activated` never fires when you press the child. Wire both, or make the child a Frame.

## Text

### Markup needs RichText; TextScaled can sit at TextSize 8
- `QuestFeedbackController` pushed a sentence with `<font>` markup into a single-line label without `RichText`, with `TextScaled` stuck at 8. [[FPS-Figma-UI-Bugfix-Pass]].

### TextWrapped = false switches TextScaled off (OBT)
- Set `TextWrapped` first, then `TextScaled`.

### TextFits and a failed GetTextBoundsAsync mislead (OBT)
- `TextFits` read false with the full text showing. Measure with `TextService:GetTextBoundsAsync` at the label's size; a failed call is "unknown", not "too big".

### Titles baked into art cannot be centred by layout
- The panel titles are part of the Figma banner slices: re-centring one is an export change. [[FPS-Banner-Title-Centring-And-UI-Fades]].

## Names and lifetime

### Instance.Name collides with a custom Name property (Known trap)
- **Symptom:** ordinary references quietly return a property instead of the object.
- **Cause:** the enemy overhead's label is called "Name" and its script "Text", both colliding with properties on their holders (`button.Text` is the button's string, not a child).
- **Fix:** reach them with `FindFirstChild("Name")` / `FindFirstChild("Text")`, or never name children after properties. [[FPS-Enemy-Overhead-GUI-Integration]].
- **Bit again** 2026-12-06: the crew menu's cards and tiles had a label named "Name"; `card.Name.Text` read the card's name string. Renamed to "Title". [[70 Batches/2026-12-06 Crew B4 Crew Menu|2026-12-06 Crew B4 Crew Menu]]

### PlayerGui contents reset on respawn
- A GUI parented into PlayerGui is thrown away and rebuilt on death unless `ResetOnSpawn = false`; code keeping a reference then talks to a discarded copy. The dialogue reply panel needed it set explicitly, or the "stuck zoomed in after dying" trap would come back. [[FPS-Dialogue-Responses-Clickable-Fix]].

### A cloned GUI keeps its scripts (OBT)
- Strip `LuaSourceContainer`s from a GUI copied only for its look.

### UI.Transitions restores join-time transparency (CrimeLife, 2026-11-20)
- `ReplicatedStorage.UI.Transitions` records each element's resting transparency once, when it joins a bound ScreenGui, and fades back to it after the GUI is switched off and on (the death screen does that to the HUD). A self-fading element that joins visible (the level-up popup, from its template) comes back visible and stays. Give such elements `UITransitionIgnore = true` before parenting.

Related: [[Engine Traps MOC]] · [[Billboard and World GUI Traps]] · [[Tween and Render Traps]]

- **A CanvasGroup's children did not draw in the Studio capture** (2026-11-20): the stealth vignette's four edge frames under a CanvasGroup at GroupTransparency 0.15 showed nothing; the same frames as plain Frames did. Fade plain frames' BackgroundTransparency for a full-screen overlay. [[2026-11-20 Crouch Stealth]]
- **`UIScaleController` measures a ScreenGui's widest offset-sized descendant** (2026-11-20): a 5,456-wide reel strip shrank the crate page to the 0.4 floor. Give long strips `AutomaticSize` X with offset 0, and do not add a second UIScale (the controller skips a GUI that already has one). [[2026-11-20 Weapon Gacha]]

## A UIScale on a frame does not opt a ScreenGui out of UIScaleController (2026-11-30)
`UIScaleController` skips only a ScreenGui that has a `UIScale` as a direct child; with the scale moved onto an inner frame it added `ResponsiveScale` (0.46) to the ScreenGui and the minimap came out 76 px at the wrong place. Keep a `UIScale` of 1 on the ScreenGui (`MinimapGui.OptOut`) and put the real scale on the frame, where it scales about the frame's anchor point. [[2026-11-30 Phase 1 First Minute]]

## A Folder does not hide GUI children (2026-11-30)
A `Folder` inside a ScreenGui is invisible to layout but not to drawing: the GuiObjects in it still render. The city map's pin `Templates` folder drew its pins cut off at the top-left corner, in Edit and in Play. Keep templates in a hidden `Frame` (`Visible = false`, size 0), or under a script. [[2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles]]

## Two faders on one tree, and the resting look (2026-11-30)
`UI.Transitions` fades by tweening every descendant's transparency toward a stored "rest". Reading the rest while another fader holds the tree faded (the puzzles' focus mode, a hide in flight) records "rest = invisible" and the HUD comes back transparent. Read it only at rest (`alphaOf` 0 and no fade running), put a hidden tree back at rest when its close finishes, and let children added while hidden keep their own look. Measure: after a panel and a puzzle in a row, `Custom Inventory.weaponaryButton.BackgroundTransparency` must read 0. [[2026-11-30 Arrow Crates Crouch Guards Transitions Puzzles]]


## A UICorner rounds every slice of a 9-sliced image (2026-11-30)
An ImageButton with `ScaleType.Slice` and a `UICorner` drew a 3 x 3 grid of rounded blobs: the corner radius is applied to each of the nine patches. Set the radius to 0 on any element whose own image is 9-sliced (UI.Kit `flattenCorners`). [[2026-11-30 GUI Kit Revamp Part 1]]

## In a Global ZIndex GUI a child is not drawn above its parent (2026-11-30)
`Custom Inventory` uses `ZIndexBehavior.Global` with everything at ZIndex 1: three of six column icons drew under their button's image. In Global GUIs lift the contents one above the element (UI.Kit `liftContents`). [[2026-11-30 GUI Kit Revamp Part 1]]

## A clear UIGradient hides an element's own look, not its children (2026-11-30)
A `UIGradient` with `Transparency = NumberSequence.new(1)` hides the element's own background, text and image while its children still draw, and its `BackgroundTransparency` keeps moving under fades. UI.Kit uses it (`KitHide`) to put a kit skin under any element. Not on a `CanvasGroup`: there it hides the whole group. [[2026-11-30 GUI Kit Revamp Part 1]]

## ClipsDescendants clips to the box, not to the UICorner (2026-11-30)
A rounded Frame with `ClipsDescendants` still lets its children draw into the corners it rounded off: the square city map and minimap art poked past their rounded frames ("The map corners are poking out its pointy corners over the map"). A `CanvasGroup` with the same `UICorner` clips to the rounded shape. It renders to a texture, so keep it small or still. [[2026-11-30 GUI Kit Revamp Part 2 Map Corners Weapon Sideshots]]

## A new upload can fetch before it draws (2026-12-01)
Fresh kit images reported `ContentProvider:GetAssetFetchStatus` = Success while the Edit viewport still drew nothing; a second capture a minute later showed them. Capture twice before calling a fresh image broken. [[2026-12-01 Heist Card Prompts Notifications Crate Slot Puzzle Gadgets]]

## Transitions.pop only scales (2026-12-01)
`UI.Transitions.pop(frame, false)` shrinks the pop scale but leaves `Visible` true: hide the element yourself after the pop-out (HeistClient `setRow`). [[2026-12-01 Heist Card Prompts Notifications Crate Slot Puzzle Gadgets]]

## A card flipped by squashing its Size (2026-12-01)
A picture with `ScaleType.Fit` keeps its aspect while the card's width tweens to 0, so it shrinks whole and the card's other children show round it mid-flip: give a flipping face `ScaleType.Stretch` (KitMap `CARD_BACK` hook). And a drawn back over a skinned card lets the card's own 9-slice skin peek round the back's rounded corners: hide the face's `KitSkin` while the back shows (CrateController `faceDown`). [[2026-12-01 Weapon Icons and Gacha Card Ring]]

## A transparent kit button loses its skin (2026-12-01)
A TextButton built with BackgroundTransparency 1 reads as a popup to `UI.Kit` (clear background and clear rim), so its skin is hidden: the garage BUY, SPAWN, close and unselected tabs were blank. Give a kit button BackgroundTransparency 0, or its rule ALWAYS. [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]]

## A Templates folder inside a ScreenGui still draws (2026-12-01)
A template frame parented under a Folder in a ScreenGui renders like any other child: set the template `Visible = false` and make clones visible. [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]]

## The shop's runtime GUI is a template, not the StarterGui copy (2026-12-01)
`WeaponaryShopGui` in StarterGui is an Edit preview; the game builds the panel from `ReplicatedStorage.GuiTemplates.WeaponaryShop` (`ServerStorage.EditPreviews` holds the preview set). Layout edits go to the template, then the preview. [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]]

## An attribute set after the GUI is on screen misses a DescendantAdded binder (2026-12-01)
`IconFxBinder` reads `IconName` / `HoverLabel` when a GUI object is added. A script that sets the attribute on something already in PlayerGui (the weapon shop's tabs) is not seen: that script calls `IconFx.bind` / `IconFx.label` itself (guarded, so a second bind is a no-op). Set attributes before parenting where you can. [[2026-12-01 GUI Icons Placed and Interactive]]

## A panel shown while its page swaps reads the half-faded page as its rest (2026-12-01)
`Transitions.bind` re-reads a tree's resting look when it opens; a `Transitions.swap` inside it in the same frame had already set the new page to transparency 1, so the panel faded that page to invisible (the blank crate reward screen). Switch pages while the panel is hidden, then show it; `makeTracker` now keeps a sub-tree's own reading while it is mid-swap. [[2026-12-01 Gacha Fix Store Weapon HUD Holster GUI Audit]]

## UI.Effects put a button back where it was bound (2026-12-01)
`Effects.bind` captured Position at bind time and `resetToRest` (on every hide) wrote it back, so a button its controller moves later (ADMIN) jumped to its Edit spot, on top of CAR. Reset Position only after a bounce, and read the rest at the click. [[2026-12-01 Gacha Fix Store Weapon HUD Holster GUI Audit]]

## A model placed with PivotTo keeps its PrimaryPart's facing (2026-12-01)
Turning a template model does nothing when a script places it with `PivotTo(target)`: the pivot is the PrimaryPart's own frame. Turn it with `PrimaryPart.PivotOffset` (the stage chest's lock). [[2026-12-01 Gacha Fix Store Weapon HUD Holster GUI Audit]]

## A 9-slice fitted from AbsoluteSize keeps a pop's size (2026-12-01)
`Kit.fitSlice` thinned a piece's rim when its `AbsoluteSize` was small. Skinned during a panel's pop-in (UIScale 0.3 to 1) it measured the shrunk box and kept that rim (BACK pill 1.7 px, a jackpot button 0.4 px). Fit on the resting size: `AbsoluteSize / all UIScales above` for the box, and only the non-animating UIScales for the weight; refit on AbsoluteSize change. [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]

## A sibling back skin ignores the UIScales above it (2026-12-01)
`Kit.backSkin` copied the element's screen box into offsets under a parent with a UIScale (the skins card's ResponsiveScale), so the well came out a size smaller than the tiles. Divide by the product of the UIScales above (`scaleAbove`). [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]

## Studio Edit leaves runtime UIScales at 1 (2026-12-01)
Scripts that size the HUD (HudClusterScale, UIScaleController, FitScale) run only in Play, so the Edit copies draw everything at full size while Play shrinks them to the viewport: "big in my viewport, small in the test play". Write Play's values into the Edit UIScales (and let Kit read the Edit viewport) after any scale change. [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]

## A CanvasGroup can draw nothing (2026-12-01)
Inside the weapon shop's Global GUI a new CanvasGroup (the first hexagon polygon) drew none of its children, a plain test frame included, while one outside it drew. Other CanvasGroups (quest card, XP bar, minimap) still drew. Do not build new pieces on CanvasGroups; plain frames and images instead. [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]

## The kit lifts a skinned frame's contents to its ZIndex + 1 (2026-12-01)
In a Global GUI, `Kit.liftContents` raises everything inside a skinned frame. The weapon stage's glow (Z2) became Z3 and tied with the 3D viewport (Z3) beside it, and the glow won by tree order. Give a sibling that must stay on top a clear margin (viewport Z5). [[2026-12-01 Outline Weight Hex Stats Avatar Frame Car Prompts]]

## A page drift can outlive its own reset (2026-12-01)
`Transitions.swap` tweened the old page 36 px aside and reset it in the fade's callback. Closing the panel mid-swap cancels the fade (Completed fires early), the reset runs, and the still-running drift then moves the page back off. Cancel the drift tween before resetting. [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]

## Looking up a ScreenGui by name finds one of several (2026-12-01)
Each weapon in the backpack clones its own ReticleGui and BlasterGui into PlayerGui. `PlayerGui:FindFirstChild(name)` returned only the first, so `UI.Panels` sent a newly added weapon's GUI away and never brought it back (no crosshair). Walk every child with the name, and bring back everything you sent away. [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]

## A kit rule with a wildcard matches more than you meant (2026-12-01)
`WireSplice.Body.L*` (the plugs L1 to L5) matched `Live` too, and rules are first match, so the dragged wire drew as a squeezed plug. Put the specific rule first, or name wildcard targets so they cannot collide. [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]

## The kit hides a clear element's skin (2026-12-01)
An element with BackgroundTransparency 1 is treated as clear (popup rule) and its skin stays hidden unless ALWAYS. The runtime-built DROP SUPPLIES ImageButton was clear, so its gold never showed: give it a background (the kit hides it anyway). [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]

## A UIPadding on a skinned button moves its skin (2026-12-01)
UIPadding offsets every child, the KitSkin included. To inset a button's text, put the text in a child label instead of padding the button. [[2026-12-01 Drag Previews NPC Chat Thread Puzzle Fixes Red Errors]]

## A Global GUI's tie goes to the later element (2026-12-01)
In ZIndexBehavior.Global two elements on the same ZIndex draw in tree order, the later on top. A list's inner frame (a sibling back skin) added after the list covered its cards at the same level; lifting the list's contents did not help because run time items keep their template's level. `UI.Kit` now moves the list after its back once. A sibling created before the back (the quest log's empty state) still needs a higher ZIndex. [[2026-12-01 Inner Frames Cash Icons Rarity Radar NPC Bars Gun Swap]]

## TextBounds are screen pixels; positions are not (2026-12-01)
Under a UIScale (the crate panel's 0.92) TextBounds come back scaled while Position offsets are not: an icon placed from TextBounds landed on the price's first digit. Divide by the icon's own AbsoluteSize over its set size. A child of a padded label is placed inside the padded box. [[2026-12-01 Inner Frames Cash Icons Rarity Radar NPC Bars Gun Swap]]

## A scrolling list cuts at its own box (2026-12-01)
The kit's back skin for a ScrollingFrame matched its box, so items scrolled over the frame's drawn rim before the cut. The rim now sits 5 px outside the clip (`KitBackOutset` sets any margin). [[2026-12-01 Inner Frames Cash Icons Rarity Radar NPC Bars Gun Swap]]

## A label built before it is parented reads TextBounds 0 (2026-12-02)
Anything placed from TextBounds right after cloning (the garage's price icons) used width 0, and the change once the label drew was not always signalled: the cash icon sat on the "1,". Place again once TextBounds is above 0 (`CashIcon.whenDrawn`). [[2026-12-02 Car Crashes Car Health Menu Lock Buy Celebrations]]

## A ScrollingFrame's bar eats its width (2026-12-02)
A 6 px bar left 686 of 692 px, so a grid of three 222 px cards fell to two a row. Put the bar in the padding: `VerticalScrollBarInset` Always plus a right padding 6 px smaller than the left keeps the cards centred on the whole frame. [[2026-12-02 Car Crashes Car Health Menu Lock Buy Celebrations]]

## A clipping panel cuts its overhanging ribbon (2026-12-02)
`ClipsDescendants` on the crate panel cut the WEAPON CRATES ribbon at its top edge. Clip the inner page that needs it (the reveal's rays) and leave the panel open. [[2026-12-02 Car Crashes Car Health Menu Lock Buy Celebrations]]

## A kit padding can leave a small label no room for text (2026-12-03)
The kit's 4 + 4 px padding on a 10 px health number left 2 px of text: give small labels their own UIPadding and check `TextBounds`, not just `AbsoluteSize`. [[2026-12-03 Eight Bug Fixes and Street Civilians]]

## A pill fill shrunk by width turns into an upright capsule (2026-12-03)
Scaling a rounded fill's width below its height squeezes the pill art into a vertical capsule ("the health GUI goes sideways"). Keep the fill at the track's width inside a `ClipsDescendants` holder and move or clip it instead. [[2026-12-03 Eight Bug Fixes and Street Civilians]]
- **A GUI position is not a camera pixel**: `AbsolutePosition` is measured below the top bar even with `IgnoreGuiInset` on a `DeviceSafeInsets` ScreenGui; framing the camera into a GUI rectangle sat 58 px too high until `GuiService:GetGuiInset()` was added. Input positions and `ScreenPointToRay` use the GUI's space; `ViewportPointToRay` the camera's. [[70 Batches/2026-12-06 Crew Preview Line-Up|2026-12-06 Crew Preview Line-Up]]

## TextScaled capped at the old size drew smaller text under a UIScale (2026-12-07)
Crew slot titles at TextSize 15 inside the CrewGui UIScale (1.28): switched to `TextScaled` with a `UITextSizeConstraint` of max 15, "SLOT 2" drew 45 px wide instead of 56, so every title shrank. Keep the fixed size and step it down only while `TextFits` is false (`fitText` in CrewController); `TextFits` updates in the same frame. [[70 Batches/2026-12-07 Crew Icons|2026-12-07 Crew Icons]]

## A wrapped one-word name breaks mid-word, and TextFits still reads true (2026-12-07)
With `TextWrapped`, a word wider than the box is split across lines: the admin CREW tile read "KNUCKLE / S" while `TextFits` was true (it fitted the box in two lines). Measure the widest word with `TextService:GetTextSize` against the box less its padding and step `TextSize` down until it fits (`fitWords` in AdminPanelController). [[70 Batches/2026-12-07 Admin Character Preview|2026-12-07 Admin Character Preview]]

## A notification sent while a panel is open waits for it to close (2026-12-08 evening)
`NotificationController.show` queues the message while `Panels.current()` is set, so a hint from inside the crew menu showed only after it closed. Inside a panel, use `NotificationController.error` (the crew menu's `report(false, …)`), which shows at once. [[70 Batches/2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces|2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces]]

## Kit labels lose 8 px a side (2026-12-08 evening)
`Kit.apply` pads a label 8 px on X: a 48-wide caption wrapped "ORDE / RS". Give captions their width plus 16 and `TextWrapped = false`; icon tile words get 1 px.

## A removed prompt never ends its hold (2026-12-10)
- **Symptom:** robbing a register, the player stays locked in the rob clip ("stuck in a loop").
- **Cause:** a ProximityPrompt destroyed mid-hold (a crew member robbed it) never fires `PromptButtonHoldEnded`, and `InteractionAnimations` waited for it.
- **Fix:** also end on the prompt's `Destroying`, its removal from the tree, or `PromptHidden`. [[70 Batches/2026-12-10 Crew Strip Menus Register Loop Attack Order Alarm|2026-12-10 Crew Strip Menus Register Loop Attack Order Alarm]]

## A rotated child spills out of a clipping frame (2026-12-16)
- **Cause:** `ClipsDescendants` does not clip a rotated descendant (known since 2026-09-19); the fingerprint puzzle draws every print tilted and larger than its box, so the target spilled over the panel border and each piece window over its neighbours.
- **Fix:** put the rotated content inside a `CanvasGroup` sized to the window (`HeistPuzzleController.clipper`): a CanvasGroup draws into its own rectangle. [[70 Batches/2026-12-16 Robbery Places Playtest and Polish|2026-12-16 Robbery Places Playtest and Polish]]

## A new UIListLayout sorts by Name (2026-12-17, later)
- **Symptom:** sliders given LayoutOrder -9 to -7 sat at the very bottom of the SOUND panel's list.
- **Cause:** `Instance.new("UIListLayout")` here came with `SortOrder` Name; LayoutOrder was ignored ("VolCombat" sorts after "TextLabel").
- **Fix:** set `SortOrder = Enum.SortOrder.LayoutOrder` on every layout made in code. [[70 Batches/2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul|2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul]]

## The Kit pads labels 8 px a side (2026-12-17)
- **Symptom:** the slider label "CAMERA SHAKE" ran over its track, then clipped to "CAMERA" once wrapped.
- **Cause:** the Kit styling adds `KitPad` (8 px left and right, 4 px top and bottom), so an 85 px column holds 69 px of text and two 13 px lines need more than the 26 px left.
- **Fix:** a long label gets `TextScaled` with a `UITextSizeConstraint` (MaxTextSize 13), so short labels stay at 13. Check with `TextFits`. [[70 Batches/2026-12-17 Combat Camera Feedback Overhaul|2026-12-17 Combat Camera Feedback Overhaul]]

## UI 2.0 overhaul finds (2026-12-19)
- **An Edit copy can carry a runtime UIScale into Play.** `UIScaleController` skipped any ScreenGui that already had a UIScale; CrateGui's Edit copy carried its `ResponsiveScale` at the developer's 0.923, so on a 749 px phone the crate window ran 1033 px wide. The controller now adopts a `ResponsiveScale` it finds. [[70 Batches/2026-12-19 UI Overhaul Midnight Candy|2026-12-19 UI Overhaul Midnight Candy]]
- **A ScreenGui's AbsoluteSize is its own safe area.** A `CoreUISafeInsets` gui reports 749 x 323 on the phone emulator where the viewport is 749 x 381; fit windows to the gui's box, not the camera viewport, or the top sits under the top bar.
- **Studio's HttpService refuses `127.0.0.1` but accepts `localhost`** (2026-12-19, this window): push mirrors with `http://localhost:8774/...`.
- **A display font runs wider.** Swapping Fredoka One for Luckiest Guy clipped 7 tiny map pins and several crate buttons; display labels now carry `Kit.fitText` (TextScaled under a 14 px floor) and small pin words stay in Fredoka (`KitBodyText`).
- **An `execute_luau` require is its own module copy.** Overriding `HudLayout.isTouch` from it changed nothing in the live scripts; use the player attribute `DebugTouchLayout` to switch layouts in Play.

## UI 2.2 finds (2026-12-20)
[[70 Batches/2026-12-20 UI 2.2 Polish Top Bar Level Bar Edit Sync|2026-12-20 UI 2.2 Polish Top Bar Level Bar Edit Sync]]
- **Luckiest Guy sits high in its box:** its ink is about 0.14 x TextSize above centre. `TextYAlignment` and `LineHeight` do not fix it. Shift the label down through its UIPadding, as `Kit.ink` does.
- **Kit.skin draws the word on a `KitText` child:** padding the button itself moves nothing, so pad `KitText`.
- **Moving a HUD button to another ScreenGui breaks every `WaitForChild` on its old parent:** the window it opens never wires up. Find it through `HudLayout.button`.
- **Edit has no top bar:** in Edit, `GuiService:GetGuiInset()` and `TopbarInset` are 0, so a gui inside the inset draws 58 px higher than in Play. An Edit-only UIPadding fixes the preview: 58 / the gui's UIScale, because UIScale scales padding too.
- **Copying a Play snapshot onto Edit GUIs:**
  - A snapshot brings run-time children: hotbar slots, the MAP / SETTINGS tiles, robbery pins. Copy properties by path; add children only where the script finds or makes them (Word, IconScale, CountPop, HoverPop).
  - A `Visible = false` set in Edit on a button that Play moves elsewhere stays hidden in Play.
- **A capture's TextScaled word keeps its `MaxTextSize` cap in Edit:** the cap already counts in on-screen pixels under the UIScale. Dividing it by the scale doubled the word.

## UI 2.1 finds (2026-12-20)
- **Images over 1,024 px are downscaled on upload, so a 9-slice drawn at 4x for a 300-unit piece (1,200 px) shifts.** SliceCenter is in the original pixels; after Roblox shrinks the texture the centre rect lands short and the bar draws narrow with a dark gap. Keep every piece's 4x render at or under 1,024 px (header art redrawn 240 x 72, tickets 250 x 100).
- **A stale `KitHide` UIGradient hides a button that later gets its own image.** Re-skinning a close as an own-image piece must remove the old skin's KitSkin, KitText and KitHide.
- **`Instance.Name` beats a child called Name.** `frame.Info.Name` is the string "Info"; use `FindFirstChild("Name")`.
- **Tweening a HUD button's Size or Position fights the layout,** which re-places it on every resize: hover and press on a UIScale instead.
- **Custom Inventory uses Global ZIndex:** a tray opened over the cash chip ties with it at z 1; raise the tray and its tiles together.

## Centring on a lipped button (2026-12-22)
- **Centre on the face, not the picture.** Buttons, pills, tags and tabs have a lip at the bottom, so a label sized to the whole piece reads low. `Kit.liftChild` handles a full-size child label; a label with its own size needs about -3 to -4 px on Y.
- **A child of a Luckiest Guy label inherits its ink padding.** The kit pads the text down by 0.14 of its size, and an icon parented there moves down too. Take it off with the label's `KitInk` attribute (`UI.CashIcon.inkLift`).
- **`AbsoluteSize` is after UIScale, `Size` offsets are before it.** Tab widths worked out from `AbsoluteSize` under a 0.92 scale left the row 50 px short. Share a row by Scale instead.
- **The kit pads every TextButton, also one with no text.** Its Scale-sized children shrink unevenly (round map pins became ovals). Set `KitSkip` on a picture-only button.
- **A clone keeps its source's `ImageColor3`.** The Armor icon cloned from the health row came out red. [[70 Batches/2026-12-22 GUI Overflow Alignment and Menu Declutter|2026-12-22 GUI Overflow Alignment and Menu Declutter]]

- **A script that moves a StarterGui GUI at start races `EditPreviewSweep`**, which removes the Edit-only insets. ADMIN landed one row low in some sessions. Whoever moves a GUI removes its `TopbarEditInset` too. [[70 Batches/2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up|2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up]]

## Tycoon GUI finds (2026-12-23)
- **`GuiService.TopbarInset` can be 0 for a whole session.** Everything placed "in Roblox's top bar" then lands on the first row under it. `HudLayout.levelBar` and `HudTouchLayout` fall back to the button row.
- **Setting `CanvasPosition` while the window still scales in is clamped to the canvas of that moment.** Counting time does not help: the first frame of a new window can take half a second. Count capped frame time (`math.min(dt, 1/30)`) and set it on each frame until then.
- **A row that fits on PC hides things on a phone.** Three chips were inside the "free" span and still covered the cash chip. Look at it on `StudioDeviceSimulatorService` `iphone_7`, with the words' real height (`TextSize` x scale). [[70 Batches/2026-12-23 Tycoon Run 1|2026-12-23 Tycoon Run 1]]

## Comic GUI finds (2026-12-24)
- **A `UIScale` already scales a `UIStroke`'s `Thickness` and a 9-slice's `SliceScale`** (both measured: the same picture under a `UIScale` of 0.5 draws like one with half the `SliceScale`), but not the `MaxTextSize` of a text cap. A script that multiplies them by the scale as well draws tilted pages 1.4 times too heavy and phone rims a third too thin.
- **A tween is not finished when its time is over.** After a frame that takes seconds (a slow phone, an overloaded Mac) `os.clock()` is past the fade's end while its tweens have not moved yet. `UI.Transitions` judged "at rest" by the clock, read the HUD at transparency 1 as its resting look, and the minimap, the MENU tray and the crew strip stayed blank for good; `UI.Panels` read a piece's position mid-slide the same way. Ask the tween (`PlaybackState`), never the clock.
- **`WaitForChild(name, 30)` at join gives up for good on a slow join.** The day clock then stood still all session. Wait without a limit in a thread of its own.
- **`Camera.ViewportSize` leaves a phone's notch out**, but the 3D view is drawn there too: a painted plate fitted to `ViewportSize` ends short of the screen's edges (`StreetSet` `NOTCH`). Injected test clicks land 47 px too far left there: add the notch to x.
- **When Roblox's own top bar fails to load** (a script timeout on an overloaded Mac), the GUI inset is 0 for that session: injected clicks land 58 px lower than usual and look like dead buttons. Check `GuiService:GetGuiInset()` before calling a button broken. [[Studio MCP Gotchas]]
- **Luckiest Guy has no small letters:** they draw as small capitals of odd heights. Run display words through `string.upper`.
- **A hero lit by the city's clock** is burnt out at noon and black at dusk. Menus hold `DayNight`'s `STUDIO` look. [[World Look and Lighting]]

## A scaled page with a smallest text size overlaps itself on phones (2026-12-24)
- **Symptom:** the crate's reveal card had five lines on top of each other, and a 22 px button.
- **Cause:** the page scales to about 0.4 on a 338 px high screen while words keep their smallest readable size.
- **Fix:** a layout of its own under 500 px height (`CrateController.PHONE_REVEAL`). [[70 Batches/2026-12-24 Crew Stays At Work And First Roll|2026-12-24 Crew Stays At Work And First Roll]]

## A full-screen cover needs `Active` (2026-12-24)
- **Symptom:** a tap on the loading screen pressed a button loaded behind it.
- **Cause:** a Frame lets input through unless `Active = true`, whatever its `DisplayOrder`.
- **Fix:** `Active = true` on the backdrop. [[70 Batches/2026-12-24 Crew Stays At Work And First Roll|2026-12-24 Crew Stays At Work And First Roll]]
