---
type: reference
tags: [prompt, original, tycoon]
updated: 2026-12-01
sources: ["The developer's message, 2026-12-01 (late night)"]
---

# 2026-12-01 Notification Layer, Card Gaps, Gun Swap, Baton Skins, Inner Frames, Heist Card, Cinematic Bars

Verbatim:

> Bugs:
> - Notifications is behind every GUI
> - [Image #27] Have some gap for teh coming soon button and teh bottom of teh card inside.
> - [Image #29] The bullet is too close to the bottom of the frame, make it centered vertically. Also teh weapon can be seen above teh borders of teh frame, make it behind teh frame
> - The 3d cards have sharp edges which doesn't correlate with teh rounded edges of teh 3d card
> - When I drag teh cars, it has a strong delay
> - When I switch mt guns, teh camera has to readjust, no need to do that when I am holding a gun and switching to a gun, Ineed the screen to be smooth
> - Why is tehre open space here, Fill in teh space.[Image #30]
> - [Image #31] Can you not make the icons touch teh bottom or teh top of the stats frame? Have some gap or margin between them
> - [Image #32] The bottom skin palette isn't cleanly cut by the inner frame
> - color doesn't apply for batons (check otehr weapons)
>
> Changes:
> - Add inner frame inside of teh store frame
> - Add like a divider for teh content inside, I don't like how tehre's open space and it looks disorganised [Image #28] Also teh plus button is not centered in teh circle. And when I click that plus button, there's liek a bug of empty GUI
> - Add textures on the model crates
> - Add money logo on every cash GUI indicator
> - Utilise inner frames inside of GUIs
> - Make the dialog question from the NPC on teh left side of the screen instead of right side. Also remove teh label "Your reply". Also hide other GUIs and add cinematic bars
> - Add cinematic bars when you are rolling

Image #27: the STORE's cash cards (250,000 / 500,000 / 1,000,000), COMING SOON buttons against the cards' bottom edge. `assets/2026-12-01d store card gap.png`
Image #28: the heist card (TIME LEFT 4:10, bag 2,000 / 4,000, bar, round lime +). `assets/2026-12-01d heist card.png`
Image #29: the ammo card (MAC-10, 32 / 32), the bullet low at the left, the gun's picture over the top border. `assets/2026-12-01d ammo card.png`
Image #30: the city map's PEOPLE row (Quest givers 6, Illegal Supplier, Friends here 0) with empty space under it. `assets/2026-12-01d map people space.png`
Image #31: the weapon page's STATS hexagon, the top and bottom badges against the frame's edges. `assets/2026-12-01d stats margin.png`
Image #32: the skins palette's bottom row cut below the inner frame's border. `assets/2026-12-01d skins palette clip.png`

Picker answers:
- NPC dialog: "Bubble left of the NPC (Recommended)": the NPC's line stays overhead (fixed size, follows the NPC) but sits on the NPC's left, on the left half of the screen; replies stay on the right; cinematic bars, no "Your reply" label, every other GUI hidden.
- Crate look: "Roblox materials (Recommended)": wood planks on the body and lid, metal on the gold bands, the Premium gem stays glowing.
- Bag upgrade: "Rebuild it, COMING SOON (Recommended)": the dialog redrawn in the kit (title, what it does, an x2 card and an x4 card) with COMING SOON buttons like the cash store, BUY once the pass ids are pasted.

Added mid-batch (verbatim):

> The icons in the map is flickering too

> After finish, settle this:
>
> [Image #35] Move the desc of the weapon below teh header o fthe weapon, then increase teh sixe of the stats frame and the height is teh same as the preview frame
>
> [Image #33] For the rarity bars, I also think the hexagon is better. Use the hexagon design similarot the gun stats. Utilise the open space tehre is. also the label of "Ten rolls saves 300 cash", put on a blue badge with it so it stands out.
>
> Also remove this random cars tab thats floating in the screen [Image #34]

> After you  are done with this:
> [Image #36] Leave no gap between the inner frame and the tabs on top of it, I pefer them being connected with each other.
> [Image #37] Can you like make teh text bigger on the small test, I  notice you make almost many text small which becomes hard to read. Thsi applies to all small text.
>
> [Image #38] Also please ensure the logo isn't overlayed with teh text, this applies to all text and the logos

> try again

Image #33: the crate's rarity bars (COMMON 0%, RARE 72%, EPIC 22%, LEGENDARY 6%). `assets/2026-12-01d rarity bars.png`
Image #34: the garage's GARAGE ribbon with a lone CARS tab under it. `assets/2026-12-01d garage cars tab.png`
Image #35: the weapon page's STATS hexagon under the description line. `assets/2026-12-01d weapon stats frame.png`
Image #36: the weapon page's category tabs with a gap above the grid's inner frame. `assets/2026-12-01d tabs gap.png`
Image #37: the crate card's diamond radar with small tags, ROLL buttons and the blue "Ten rolls save 300 cash" badge. `assets/2026-12-01d small text.png`
Image #38: the ROLL 300 button, the cash icon over the 3. `assets/2026-12-01d logo over text.png`

Picker answer (mid-batch):
- Rarity hex: "Diamond radar + badges": a 4 point radar (a diamond, drawn like the gun stats chart) with a hexagon badge and % tag at each corner, the shape stretching toward the likely rarities.
