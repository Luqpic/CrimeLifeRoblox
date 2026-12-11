---
type: reference
tags: [prompt, audio, weapons]
updated: 2026-12-12
sources: ["The developer's request, 2026-12-12 (after the gunshot recheck)"]
---

# 2026-12-12 Sharper Punchier Gunshots and Hits

## The prompt (verbatim)

> Sound choices are good, though I need you to add sharpness to teh sound since it sounds muffled, and I need that impact sound to simulate a stronger feedback

## Found before asking
- Guns have no bullet-landing sound of their own; a landed shot plays the hitmarker tick (`UI/Hitmarker`, `UI/Headshot`) and, on a body, the thud (`SFX/World/BodyHit`, `NpcHitReact`).

## The pickers

| Question | Answer |
|---|---|
| Which impact sound | "Both": the shot's own punch and the hit feedback |
| How strong | "Clear but natural (Recommended)" |

Batch: [[70 Batches/2026-12-12 Sharper Punchier Gunshots and Hits|2026-12-12 Sharper Punchier Gunshots and Hits]]
