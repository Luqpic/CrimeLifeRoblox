---
type: batch
tags: [batch, crew, turf, ui]
updated: 2026-12-08
sources: ["[[90 Reference/Original Prompts/Tycoon/2026-12-08 Night Turf Overhead Smaller and Higher|prompt]]", "Studio Play read-back, Crimelife city.rbxl (local file)"]
---

# 2026-12-08 night: turf overhead smaller and higher

## Asked for
"decrease teh overhead circular size and teh tlabel of teh turfs, their landmark markers aren't as prominent as teh robbery markers. And make their markers higher at the top". Also: how to allow `upload_image` (answered in chat: a permission rule).

## What changed
`Crew.TurfLook`:
- **Badge:** `BADGE` 36 px, was 62. The ring is 2 px, was 3.
- **Label:** `LABEL` 14 px, was 18; 14 px is the GUI floor.
- **Board:** 130 x 58, was 150 x 96.
- **Height:** `OVERHEAD_UP` is 110 studs over the floor, was 70.

## Decisions
- **Size (Claude's call):** the robbery markers (`StatusBillboard`) scale from 44 px far away to 100 px close up. A 36 px turf badge stays under the smallest of them, so a turf never reads as loud as a robbery.
- **Height (Claude's call):** 110 studs is above every robbery marker except the bank's (138).

## Statement check
- "decrease the overhead circular size and the label": met (62 to 36 px, 18 to 14 px).
- "not as prominent as the robbery markers": met; 36 px is under the robbery markers' 44 to 100 px.
- "higher at the top": met (70 to 110 studs).

## Verified
Read back in Play:
- all six turf boards are 130 x 58 with a 36 px badge;
- the labels are 14 px and fit (DISRUPTERS, OFFENDERS, SMUGGLERS, SABOTEURS; on screen);
- the boards sit at y 112 to 116;
- the robbery badges read 44 px (about 960 to 1210 studs away) and 74 px (384 studs).

## Not verified
- Not by eye: always-on-top billboards never show in Studio screen captures ([[Billboard and World GUI Traps]]).
- Not on a phone. The billboards are fixed pixel sizes, so they keep the same size there.

## Links
[[Crew]] · [[Developer Statements]]
