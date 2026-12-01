---
type: reference
tags: [prompt, original]
updated: 2026-12-01
sources: ["developer message, 2026-12-01, after the GUI icons batch"]
---

# 2026-12-01 Gacha Crate Death Banner Weapon HUD OBT Motions GUI Sync

Verbatim:

> Bugs:
> - Fix the Rolling gacha screen, when I roll, I got stuck in the reward screen with a complet eblank frame but icon, it looks plain
> - Find a crate box from creator store or design yourself in Blender as the initial one looks too plain and ugly
> - The death screen, there's no text in the yellow banner
> - From now on, after finishing a edit, put teh camera back on the original spot of the map
> - Put the weapon HUD (the one on the right) to teh bottom left and make it slide instead of sudden cut when you equip and dequuip
> - Reuse the aiming animation, putting weapon at the back (use first slot) and equip/dequip animation from OBT with sounds
> - I told you to fix this UI layout already, rework it and make it look proper where it's pleasing to look at. Look for reference images online[Image #12]
> - [Image #13] Fix this UI, I don't want any traces of teh old UI in our new GUI. They don't even have an x button PLEASE CHECK FOR ALL OTHER GUIs, this a important rule. I notice some of the GUIs are not synchronised. Sync them all now, edit on the claude design FOR ALL GUIs, check from a-z

Image #12: the weapon info page (Baton: empty band above the name, stats then a gap, CRATES button off to one side). `assets/2026-12-01 weapon page.png`
Image #13: the player card (lime PROFILE ribbon from the old UI, plain bars, no X button). `assets/2026-12-01 profile card.png`

Mid-picker, the developer added:

> Continue, but I need you to note down that we are considering mobile players too. Ensure to scale for mobileplayers. I don't want to crowd teh screen with too much GUIs on viewport which makes it hard for mobile and tablet players too

Picker answers:
- Weapon HUD: "PC bottom left, phone by fire (Recommended)": PC a card bottom left above the minimap; phones and tablets a small ammo count next to the fire button (thumbstick clear). Slides in on equip, out on dequip.
- Mobile HUD: "Smaller minimap (Recommended)" (a small round minimap on phones, tap for the full map) and "Fold the button column (Recommended)" (phones and tablets: the HUD buttons fold into one MENU button; PC keeps the column).
- Camera spot: "The spawn plots": every batch ends with the Edit camera on one fixed view of the spawn area.
- GUI sync: all four: same new look (kit, an X on every panel, no old pieces), Edit matches Play, same motion and blur, fits phones and tablets. Audit A to Z, each designed in Claude Design first.
- OBT motions: "Slot 1 on the back", "Other slots from the hip", "OBT's aim glide" (not OBT's gun poses).
- Clip owner: "Use the group clips (Recommended)": OBT's SolarArc clip ids; they play once the work is in the group cloud place; in the local file verify logic, sounds and the sliding.
- Crate look: "Match the crate icons (Recommended)": Standard a wooden crate with gold corners and a padlock, Premium an ornate navy and gold chest with a glowing lock. Creator Store first, Blender if nothing fits.

Mid-batch, the developer added:

> Also after you are done with this, I suggest combine the gamepass and cash shop GUI HUD, rework the frame on top of it. Ensure they transition seamlessly between each other.

Picker answers:
- Store button: "One STORE button (Recommended)": the cash shop and gamepass column buttons become one, opening the combined store on the last tab used.
- Top frame: "Tabs in the header (Recommended)": one STORE ribbon, two big tabs under it (CASH, GAMEPASSES) and the balance; the pages slide and fade into each other.

Later in the batch:

> Btw, fo rthe missing icons, just send me the prompt in this chat

After the batch, the developer sent the three missing icons:

> For friends and players, can use these: [Image #14] [Image #15]
> For car: [Image #16]

Image #14: three heads (Players), `assets/2026-12-01 players icon.png`. Image #15: two heads (Friends), `assets/2026-12-01 friends icon.png`. Image #16: the getaway car on magenta (the CAR button), `assets/2026-12-01 garage icon.png`.
