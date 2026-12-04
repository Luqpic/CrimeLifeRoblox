---
type: reference
tags: [prompt, original, tycoon, combat, animation, civilians, police]
updated: 2026-12-05
sources: ["The developer's message, 2026-12-05 (after the night batch), and one picker round"]
---

# 2026-12-05 Late Stomp Crawl Pose Finisher Sounds Pistol Walk

Verbatim:

> Bugs:
> - Yoiu can only stomp them only when they are in crawl mode
> - When I stomp the enemies/police/civilians, they are not in their ground/crawl pose
> - It's awkward when I hit them, they become hlwo health and ragdoll, get back up  then get back down to crawl. Supposedly if they need to crawl already, they immediately enter crawl mode, when you get back up is only used whe you can walk
> - sounds doesn't sync with finishers
> - Fix the holding down pistol animation when you walk, it looks weird when the left hand stays stagnant while you walk with a pistol
> - Do more rounds of bug-checking and fixing

Picker answers:
- Stomp: "Only while crawling (Recommended)" (the STOMP prompt only over bodies in crawl mode; knocked-down ragdolls cannot be stomped).
- Pistol walk: "Free the left arm (Recommended)" (re-export the pistol hold clip without the left arm so the walk and run swing it; re-uploaded, no new animation).
