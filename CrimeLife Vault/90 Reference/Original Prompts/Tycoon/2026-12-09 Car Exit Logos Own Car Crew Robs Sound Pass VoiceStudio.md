---
type: prompt
tags: [prompt, tycoon, crew, vehicles, hud, robbery, audio]
updated: 2026-12-09
---

# 2026-12-09 evening: car exit, HUD logos, own car, crew robs, the sound pass with VoiceStudio

Verbatim, after [[70 Batches/2026-12-09 AI Combat Speed Movement Spectacle|2026-12-09 AI Combat Speed Movement Spectacle]]:

> Bugs found:
> - When I leav ethe car, my crew can't leave
> - My HUD logos diN't load properly
> - You can hurt your own car
>
> - When you rob places, I wnat the crew to spread out and help you rob, tehy can also carry duffel bag sizes for you too actually. (for crew that can rob)
>
> Also I want you to connect to voicestudio to create sounds for teh game, I need you to design a SFX for each sound in teh game stretching from GUI buttons, to fights to objects to crew to NPCs, ect. Aks me questions if you would like a more detailed output

## Found before asking
- **VoiceStudio:** version 0.5.7 is installed (`/Applications/VoiceStudio.app`, local API on port 3900, OmniVoice downloaded). It makes voices only (speech, designed voices, cloning), no sound effects.
- **Sounds now:** the place holds 983 Sound instances (72 distinct ids), and 91 scripts name sounds.
- **Audio upload cap:** 2,000 a month when ID verified, 100 when not.

## Picker answers
- **HUD logos:** "Left menu buttons".
- **Own car:** "I mean it initially cannot get hurt, I wan ti ti to get hurt". The bug is the other way round: your own car must take your own damage.
- **Crew robs:** "Rob + own duffel (Recommended)":
  - members who can rob spread out to the registers, safes and ATMs near you;
  - each fills its own duffel, banked when you get away;
  - a member who dies drops its bag;
  - fighters guard the entrances.
- **Bag size:** "By rarity (Recommended)": Common half of yours, Rare 3/4, Epic the same, Legendary 1.5x.
- **SFX source:** "Mix (Recommended)": Claude synthesizes the GUI, reward, stinger and alert sounds in code; realistic sounds come from Roblox's licensed Creator Store library, picked and tuned per use.
- **Voices** (VoiceStudio, original voices, never a copy of a real actor): "Police", "Gangs".
- **Upload cap:** "Yes, verified" (2,000 a month).
- **Style:** "Real world, punchy UI (Recommended)".

## Mid-task, after the house UI set (verbatim)
> The idea is that we will revamp the whole sound design in teh game. Change every single existing sound too. Use this repo too to enhance the sfx experience
> https://github.com/Leonxlnx/earshot.git
>
> Also for the crew members, use real voice lines from their fictional counterparts

**Not done: real voice lines.** Clips from the games and films are copyrighted audio, and the voices belong to real actors. Roblox removes such uploads and can strike the account; cloning an actor's voice is the same problem. Claude said so and offered original lines instead.

**earshot** (Leon Lin, MIT): an agent's sound maker, 922 designs rendered from code, learned from CC0 / public-domain recordings. What it renders is free for any use; no audio ships in the repo. It has two gun designs, no glass, no car engine and no reload mechanics.

**Picker answers:**
- **Crew voices:** "Original lines, own voices (Recommended)": short original lines in each character's spirit (no quotes from the source), voiced in VoiceStudio with a designed voice each, never cloned.
- **Guns:** "earshot, shaped per gun (Recommended)": every weapon a new shot built from earshot's designs, shaped per gun; reloads and equips from earshot foley.
- **UI:** "Foley clicks, keep stingers (Recommended)": buttons, tabs, menus, toggles and notifications become earshot foley; rewards, level up, crate reveals, cash-out and BUSTED keep the musical stingers.
- **Extras:** "Listening models" (earshot's two open models, about 1.1 GB download) and "City ambience" (quiet beds by area). Footsteps remade: not picked.
