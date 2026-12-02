---
type: tool
tags: [tool, skills, animation, blender, mcp]
updated: 2026-12-02
sources: [".claude/skills/animate-roblox-characters/SKILL.md and references/*.md (github.com/dillydog580/animate-roblox-characters, commit 9f73625)", ".mcp.json", "OBT Vault/40 Tools/Animation Skill and Blender MCP.md (same setup)", "70 Batches/2026-12-02 Animation Skill and Blender MCP.md"]
---

# Animation Skill and Blender MCP

The `animate-roblox-characters` skill hand-keys **one** Roblox R6 or R15 clip at a time in an open Blender window that Claude drives through the Blender MCP: inspect the rig, plan the key poses, block, polish curves in the Graph Editor, audit loops and foot contacts, export `.rbxanim` (Motor6D rigs) or FBX (skinned rigs), and render a GIF preview. It is Route C in [[Animation Pipeline]], next to the code-authored viewmodel motion (Route A) and the scripted, headless Blender `_pipeline` (Route B); it replaces neither.

## Pick the route first (developer, 2026-12-02)

Every animation task opens with a picker: which route makes this clip? The developer: "Next time, can ask the user to choose which route/pipeline when making animation." No route is the default. Decision: [[Admin, Animation and Camera Decisions]].

| | Route C: skill (`animate-roblox-characters`) | Route B: script (`Blender/_pipeline`) | Route A: code |
|---|---|---|---|
| Blender | One GUI window kept open, driven by the Blender MCP; never `-b` | Headless `$B -b ... --python` | None |
| Suits | A single hand-keyed character clip: an emote, a finisher, an interaction, a takedown | Clip sets on the shared player rig (`Crime*` in `animate_player.py`), many rigs at once | First-person viewmodel motion in `WeaponViewmodelMotion` |
| Out | `.blend`, `.rbxanim` or FBX, GIF, audit summary | `.rbxmx` KeyframeSequences, preview page, `upload_anims.py` ids | Code, plus KeyframeSequence export for editing |

## What is installed (2026-12-02)

Shared with OBT: one install in `Documents/Roblox`, reached from this repo through the `CrimeLifeRoblox/.claude/skills` symlink.

- **Skill:** `Documents/Roblox/.claude/skills/animate-roblox-characters/` (MIT; the bundled Cautioned add-on zip is GPL-3.0). Upstream commit `9f73625`. `python3 -I <skill>/scripts/toolchain.py --repository-only` passes; the add-on zip's SHA-256 matches its pin.
- **Blender MCP:** the `blender` server in `Documents/Roblox/.mcp.json`: `uvx --with "mcp[cli]<2" blender-mcp==1.6.4`, `localhost:9876`, `DISABLE_TELEMETRY=true`. 1.6.4 does not cap its `mcp` dependency and mcp 2.x removed `FastMCP`, so the `mcp<2` pin is required. Start Claude Code in `Documents/Roblox`, where that `.mcp.json` lives, for this route.
- **Blender add-on:** `addon.py` (blender-mcp repo commit `3ab8925`, byte-identical `server.py` to the 1.6.4 release), enabled in Blender 5.2.2 LTS. Its socket server binds `localhost` only and starts by itself when Blender opens with a window; under `-b` it refuses to start, so headless runs are unaffected. Keep telemetry consent and the Poly Haven, Hyper3D, Sketchfab and Hunyuan boxes off.
- **Pillow** (GIF encoder) is not installed: run the skill's Python as `uv run --no-project --with "Pillow>=10,<13" python -I <skill>/scripts/build_animation_preview.py ...`.
- **Not fetched:** the R6 IK + FK V2.22 rig. CrimeLife's characters are R15.

## Each session on Route C

1. Claude Code started in `Documents/Roblox`, with the `blender` server approved (first time only).
2. The developer opens Blender (GUI); the BlenderMCP tab in the N sidebar shows the server running.
3. Load the skill and follow its phases with the CrimeLife rules below. Working files go to `Blender/_skill/CrimeLife/<Clip>/`, apart from OBT's folders ([[Blender Pipeline]]).
4. Studio side: the **RBXMonkey - Blender Animations** plugin by CAUTlONED (lowercase L; renamed from "Blender Animations (ultimate edition)", so searching the old name finds nothing). Open it by id: `create.roblox.com/store/asset/16708835782`. It transfers the rig and imports the `.rbxanim` back as a KeyframeSequence. Installing it is the developer's click.
5. From the KeyframeSequence to an id is **not walked yet**, and the owning group for CrimeLife clips is not settled (the 2026-11-20 group upload got a 403). Ask before the first upload; group clips play only in the group-owned cloud place ([[Which Project This Is]]).

## Where CrimeLife differs from the skill

CrimeLife's rules win ([[Roblox Skills]]).

| Topic | The skill says | CrimeLife does |
|---|---|---|
| Motion style | Exaggerated, stylized Roblox motion | Route B clip rules: faithful to the rig; one-shots start and end on the idle's first pose; attacks move the upper body only ([[Animation Pipeline]]) |
| Planted feet | Drift up to 0.02 studs | Feet flat, 0.00 above the floor in planted moves, measured |
| Rig | Studio rig builder R15, or the user's character | The city's own character rig, never a stock dummy |
| Questions | One confirmation after the plan and key poses | Route picker up front ([[Ask First Then Build]]); the plan confirmation is the developer's OK before keys |
| Saving and publishing | Asks for publish permission when needed | Never publish; the developer saves ([[Save and Publish Rules]]) |
| Phones | Not covered | Clips that drive touch-visible actions are checked on the emulator like any batch ([[Phone Testing]]) |

Related: [[Animation Pipeline]] · [[Roblox Skills]] · [[Tools MOC]]
