---
type: batch
tags: [batch, tooling, animation, blender, skills]
updated: 2026-12-02
sources: ["github.com/dillydog580/animate-roblox-characters (commit 9f73625)", "github.com/ahujasid/blender-mcp (commit 3ab8925) and PyPI blender-mcp 1.6.4", "Documents/Roblox/.mcp.json", "OBT Vault/70 Batches/2026-12-02 Animation Skill and Blender MCP.md (same install)"]
---

# 2026-12-02 Animation Skill and Blender MCP

## Asked for
"Install this skill https://github.com/dillydog580/animate-roblox-characters.git into my roblox folder, also integrate it with my OBT vault and Crimelife Vault for animations wise."

Pickers: Blender MCP "Set it up now"; the skill's role: "Next time, can ask the user to choose which route/pipeline when making animation."

## What changed
- **Skill** copied unchanged to `Documents/Roblox/.claude/skills/animate-roblox-characters/`, reached here through `CrimeLifeRoblox/.claude/skills`. Every script was read before install: downloads only to allowlisted HTTPS hosts with pinned SHA-256; `exec` runs only the R6 rig's embedded scripts after their hashes match; no process launching.
- **Blender MCP:** `blender` server in `Documents/Roblox/.mcp.json` (`uvx --with "mcp[cli]<2" blender-mcp==1.6.4`, localhost:9876, `DISABLE_TELEMETRY=true`); add-on `addon.py` (repo commit `3ab8925`) installed and enabled in Blender 5.2.2 LTS.
- **Vault:** new [[Animation Skill and Blender MCP]]; [[Roblox Skills]] (intro, pick-by-task, CrimeLife-differs row, catalogue); [[Vault Skills Only and Model Routing]] lists the skill; [[Animation Pipeline]] gains Route C and the route picker; [[Blender Pipeline]]; [[Admin, Animation and Camera Decisions]]; [[Tools MOC]]; [[Open Items]].
- No Studio place was opened or changed.

## Decisions
- The developer picks the route for every new clip: Route A (code), Route B (`_pipeline` scripts) or Route C (the skill). None is the default.
- The R6 V2.22 rig was not fetched: CrimeLife's characters are R15.
- Pillow stays uninstalled; the GIF script runs through `uv run --with "Pillow>=10,<13"`.
- Where the skill and CrimeLife's clip rules differ, CrimeLife's win (table in [[Animation Skill and Blender MCP]]).

## Asset sources
None: no game asset was made.

## Statement check
- "into my roblox folder": installed in `Documents/Roblox/.claude/skills/`, shared by both projects. Met.
- "integrate it with my OBT vault and Crimelife Vault for animations wise": tool note, skills list, rule, pipeline notes, decision and open items in both vaults. Met.
- "ask the user to choose which route/pipeline when making animation": written into the pipeline notes, the skills table and the decision. Met.

## Verified
- `toolchain.py --repository-only`: `ok: true`; the bundled Cautioned zip's SHA-256 matches its pin.
- `toolchain.py --audit-pillow` through uv: `ok: true`, Pillow 12.3.0.
- The blender-mcp 1.6.4 wheel's SHA-256 on PyPI matches the skill's pin.
- The exact `.mcp.json` command starts the server and lists 22 tools (`execute_blender_code`, `get_viewport_screenshot` among them); without `mcp<2` it crashed.
- Headless Blender loads the add-on enabled and keeps its server off under `-b`.

## Not verified
- A live call from Claude Code to a GUI Blender (needs a restart and approval).
- The Cautioned Studio plugin, the `.rbxanim` import, the KeyframeSequence-to-id step, and a full clip through the skill.

## Left open
- First use: [[Open Items]] (restart and approve, open Blender, install the Studio plugin, the owning group for uploads).

## Links
[[Animation Skill and Blender MCP]] · [[Animation Pipeline]] · [[Roblox Skills]]
