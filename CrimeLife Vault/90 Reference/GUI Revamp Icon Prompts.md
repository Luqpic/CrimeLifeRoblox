---
type: reference
tags: [ui, revamp, icons, prompts, google-flow]
updated: 2026-12-22
sources: ["[[2026-11-30 Full GUI Revamp]] (developer: \"for the icons, just give me the promtp and I will use google flow for it\")", "the GUI inventory in [[Current Work]]"]
---

# GUI Revamp Icon Prompts (Google Flow)

> [!warning] Replaced 2026-12-22
> The icons in the game now come from `Art/GUIIcons2/prompts.py` (gun style, candy colours). New icons use that file's style line, not this one. [[70 Batches/2026-12-22 New GUI Icon Set Logo and Mascot|2026-12-22 New GUI Icon Set Logo and Mascot]]

The developer generates the icons in Google Flow from these prompts; Claude keys, crops and uploads them and swaps them in for the placeholders. One style line goes in front of every subject so all icons match the kit (dark navy and gold, chunky outline, glossy).

## The style line (paste before each subject)
> Game GUI icon of {SUBJECT}. Chunky cartoon mobile-game style, thick dark navy outline (#0B0E1C) around every shape, flat cel shading with one soft glossy highlight on the top left, bold readable silhouette, slight 3/4 front view, colours limited to gold (#FFBE2E), warm orange (#E08A12), navy (#2E3A6E), white and {ACCENT}. Centered, filling 85% of the frame, no text, no letters, no background scene, no drop shadow. Plain solid magenta background (#FF00FF) everywhere outside the icon. Square 1024 x 1024.

(Magenta lets Claude cut the background out cleanly; a transparent PNG, like the weapon icons came, is better still. Ready-to-paste prompts, one per icon: `Art/GUIKit/Icon Prompts.txt`.)

## Subjects
| File name | {SUBJECT} | {ACCENT} | Used in |
|---|---|---|---|
| IconCrates | a closed wooden loot crate with gold metal corners and a glowing gold lock | warm wood brown | HUD column, crate screen |
| IconGarage | a compact cartoon getaway car seen from the front three-quarter, headlights on | lime green (#B7F03A) | HUD column CAR button, garage |
| IconCrateStandard | a sturdy wooden loot crate with iron bands and a small brass padlock, lid closed | warm wood brown | crate screen, Standard card slot |
| IconCratePremium | an ornate navy and gold treasure crate with a glowing gem on its lock and gold light spilling from the seams | royal purple | crate screen, Premium card slot |
| IconWeapons | a compact pistol seen from the side | gunmetal grey | HUD column, weapon panel |
| IconPlayerCard | an ID card with a head silhouette and two text lines | light blue | HUD column |
| IconQuests | a rolled parchment scroll with a red wax seal | parchment beige | HUD column, quest log |
| IconCashShop | a thick stack of green banknotes tied with a band | money green | HUD column, cash |
| IconStore | a shopping cart | white | HUD column (gamepasses) |
| IconAdmin | a shield with a crown on it | royal purple | ADMIN button |
| IconCash | three stacked gold coins with a dollar sign stamped on the top coin | money green | cash readout, rewards |
| IconKey | an ornate gold key | gold | crate keys |
| IconSpray | a spray paint can with a splash | hot pink | spraypaint |
| IconXP | a glowing star with a small up arrow | electric cyan | level bar, XP |
| IconBurger | a cheeseburger | tomato red | SlowFoods badge and pin |
| IconFuel | a gas pump nozzle with a drop of fuel | fuel red | Gas2Go badge and pin |
| IconSlots | a slot machine showing three sevens | casino red | Casino badge and pin |
| IconBank | a classical bank building with columns | marble white | Bank badge and pin |
| IconNews | a TV news camera | broadcast red | NewsStation badge and pin |
| IconSupplier | a black duffel bag with a dollar sign | black | supplier pin |
| IconQuestGiver | a bold exclamation mark inside a speech bubble | gold | quest-giver pins and tags |
| IconTimer | a stopwatch | white | heist timer |
| IconGetaway | a running sneaker with speed lines | white | getaway distance |
| IconDuffel | a stuffed duffel bag with cash sticking out | money green | heist duffel |
| IconUpgrade | a thick up arrow with a plus | lime green (#B7F03A) | upgrade buttons |
| IconWire | two wire plugs about to connect with a spark | electric yellow | wire splice |
| IconKeypad | a 3 by 3 keypad | electric cyan | pattern memory |
| IconFingerprint | a fingerprint | electric cyan | fingerprint match |
| IconLockpick | a lockpick in a padlock | silver | lockpick |
| IconHack | a laptop with a skull on its screen | toxic green | hacks |
| IconSafe | a heavy steel safe with a dial | steel grey | safe keypad |
| IconSkull | a cartoon skull | bone white | kills, death screen |
| IconLevelUp | a big up arrow bursting from a star | lime green (#B7F03A) | level-up popup |
| IconCheck | a thick check mark | lime green (#B7F03A) | quest done, confirms |
| IconBullet | a single bullet | brass | ammo readout |
| IconReload | two curved arrows forming a circle | white | touch reload |
| IconCrouch | a crouching figure silhouette | white | touch crouch |
| IconSprint | a sprinting figure silhouette | white | touch sprint |
| IconRoll | a figure doing a forward roll | white | touch roll |
| IconAim | a crosshair | red | touch aim |
| IconEyeOpen | an open eye | white | stealth eye bar |
| IconEyeClosed | a closed eye | white | stealth eye bar |
| IconMap | a folded city map with a pin | paper beige | minimap button |
| IconFriends | two head silhouettes | light blue | map people chip |
| IconPistol | a pistol, side view | gunmetal grey | weapon category |
| IconRifle | an assault rifle, side view | gunmetal grey | weapon category |
| IconShotgun | a pump shotgun, side view | wood brown | weapon category |
| IconSMG | a compact submachine gun, side view | gunmetal grey | weapon category |
| IconSniper | a sniper rifle with a scope, side view | gunmetal grey | weapon category |
| IconMelee | a baseball bat | wood brown | weapon category |
| IconRPG | a rocket launcher, side view | army green | weapon category |
| IconPlayers | three head silhouettes | light blue | admin tab |
| IconServer | a server rack with green lights | steel grey | admin tab |
| IconSettings | a gear | steel grey | settings (future) |

Weapons keep their own side-profile PNGs from the loadout art (2026-11-28 rule); these are category icons only.

## Crew menu icons (2026-12-08 evening)
The developer: "I plan to add more icons and revamp the exisiting ones". Same style line as above. After generating, Claude adds each to `UI.Icons` and points its entry in `Crew.Config.MENU` at it. Placeholders now in use are in brackets. [[70 Batches/2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces|2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces]]

| File name | {SUBJECT} | {ACCENT} | MENU key (placeholder) |
|---|---|---|---|
| IconCrewFollow | two footprints walking forward with a small gold arrow behind them | white | Follow (Getaway) |
| IconCrewHold | a small flag planted in a patch of ground with a gold pin at its base | flag red | Hold (Map) |
| IconCrewPassive | a white flag on a short pole, waving | soft white | StayOut / PASSIVE (EyeClosed) |
| IconCrewPolice | a police badge, a gold star shield with a navy centre | police blue (#2F6BFF) | Police (PlayerCard) |
| IconCrewWeakest | a cracked heart with a tiny downward arrow | blood red | Weakest (Bullet) |
| IconCrewProtect | a shield standing in front of a simple head-and-shoulders silhouette | royal blue | Protect (Friends) |
| IconCrewFire | an open door with a figure walking out through it | exit red | Fire (Duffel) |
| IconCrewSignature | a clenched fist with gold knuckle highlights | fiery orange | Own / SIGNATURE (Melee) |
