---
type: reference
tags: [prompt, tycoon, phase-1, first-minute]
updated: 2026-11-30
sources: ["The developer's picker answers, 2026-11-30 (evening), after approving the genre study"]
---

# 2026-11-30 Phase 1 First Minute

The developer answered the read-back with "Approved", then picked **"Start Phase 1 now"** for the question:

> The training is approved. Should I start the first feature batch now: Phase 1, 'the first minute' (city map with robbery status and a route line, a guided first robbery, wiring the map's existing ATMs and registers)? It would begin with a survey of the map and a round of questions, nothing built before your answers.

Scope: [[CrimeLife Game Plan]] Phase 1 (items 1.1 city map and minimap, 1.2 a guided first robbery, 1.3 small always-on income from objects already in the map). Run by [[Batch Workflow]] and [[Design and Asset Workflow]].

## Survey before the questions (Edit, 2026-11-30)
Old city spawn (-10, 1, 2498). Robbery anchors from it: Casino 735, SlowFoods 784, Gas2Go 1,083, Bank 1,251, NewsStation 1,586 studs (WalkSpeed 25). Five unwired street ATMs in `Workspace.Map.Props` (388 to 1,317 studs). No map or minimap anywhere. Each robbery's Idle / Active / Cooldown state already reaches every client (`HeistClient` session state, the status badges). Six empty plots, 300 x 361 Parts with an `OpenLot` PathfindingModifier.

## Picker answers (2026-11-30)
- **Map form:** "Full map + minimap (Recommended)" (M key, a HUD button, a phone button; a minimap always on the HUD).
- **Map look:** "Drawn from the real roads" (generated from the place's road and building parts; nothing uploaded).
- **Map shows:** "Robberies + state", "Friends", "Quest givers + supplier" (street ATMs **not** on the map).
- **Route:** "Map line + world trail" (clears on arrival).
- **First cash** (typed): "They will spawn in their tycoon base which is teh blue baseplate (the tycoon will be built in teh future)".
- **First heist:** "SlowFoods (Recommended)".
- **Guide:** "Auto steps + route" (starts by itself on a new player's first join, steps in the quest tracker, skippable).
- **Reward:** "One free crate roll" (one free Standard roll through the gacha).
- **Plot pick:** "Nearest to SlowFoods first" (order 3, 1, 2, 4, 5, 6; kept until leaving; respawn there).
- **Wanted on a plot:** "Only with 0 stars (Recommended)" (no damage on plots for players without stars; police may follow a wanted player onto a plot).
- **Street ATMs:** "Wire them, off the map" (quick robs: hold to crack, small cash, short cooldown, 1 star; reuse the casino ATM wiring; not on the map).
- **Save:** "Local file, Claude saves" (after each finished part; never publish).

## Follow-up while the design boards were being made (2026-11-30)
> For the minimap, please ensure to use the logos corresponding to teh overheadGUIs. Also for friends, use their profile picture

The overhead badges (read in Edit): Bank 🏦, SlowFoods 🍔, Gas2Go ⛽, NewsStation 📰, Casino 🎰, each an `Icon` TextLabel inside `StatusBillboard.Badge` over the `StatusImage` ring sprite (`UITheme.Assets.StatusIdle` / `StatusActive` / `StatusCooldown`). Quest givers and the Illegal Supplier have name plates only (`OFC. DOYLE - LV 1`, `ILLEGAL SUPPLIER`), no logo.
