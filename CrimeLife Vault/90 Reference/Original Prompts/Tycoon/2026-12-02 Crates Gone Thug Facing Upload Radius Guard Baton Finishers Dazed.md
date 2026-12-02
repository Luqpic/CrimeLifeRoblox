---
type: reference
tags: [prompt, original, tycoon]
updated: 2026-12-02
sources: ["The developer's messages, 2026-12-02 (from 09:43, after the police squad AI batch and the animation skill install)"]
---

# 2026-12-02 Crates Gone, Thug Facing, Upload Radius, Guard Baton, Finishers, Dazed

Verbatim:

> Bug:
> - The crate button disappeared after finishing a quest
> - When the thugs chase me, they don't change their body direction yet run to me, this becomes awkward when you
> - Make teh radius smaller for teh computer upload at teh casino
> - The security guard has such a huge hitbox
> - Player glitches and walkspeed becomes slow when you get flinched by teh baton from the security
>
> Changes:
> - When you are about to finish the enemy, I suggest put a overheadGUI on top of them that says finish them that hovers (use our design rules), create an animation where they are dazed and spinning (instead of crouching which looks awkward), put some dazed particles around them (find in creator store)
> - Add an animation that finishes them off with a melee weapon when you get close, add 3 for variation purposes. Use videos in Youtube to see clips of real finish offs of characters in video game. Use teh blender pipeline.
> - Apply teh hit reactions to teh criminals as well.
>
> Wait what did you do with teh crate? It's gone now when I test run, and suddenly we have to buy weapons?? Fix this huge bug

Found before asking: Roblox's PolicyService answered `ArePaidRandomItemsRestricted = true` for the Studio session, so the game (as built for restricted players) hid the crates and sold weapons directly; the thugs' facing stayed locked by the 2026-12-02 open-space glances; climbs and vaults gave NPC physics back to automatic ownership.

Picker answers:
- Crates: "Studio override + free rolls": in Studio crates stay on; restricted players on live servers still see crates but open free rolls only, and buy weapons directly.
- Upload ring: "12 studs" (back to the original).
- Guard hitbox: "Baton hits me from too far".
- Finisher with a gun out: "Swap to melee and finish (Recommended)": E swaps to the melee weapon, plays one of the 3 finishers, then back to the gun.
- Daze odds: "Keep 40%, 6 s (Recommended)".
- Previews: "Preview first, then upload (Recommended)".
- Reward: "Seen by all, keep +50% bonus (Recommended)".

Later in the batch, verbatim:

> Also I want that cursor white glow taht happens in the crate menu to also happen on teh weapons menu, and the cards will also react to it similar to crates menu

Picker on the weapons menu glow: "Button glow on hover".

On the first finisher previews (picker "Modify on top of it"):

> Polish up teh swing because I notice the melee weapon woudl go through the head and body whehn swinging. Also make teh enemy feel that feedback hit (head shakes, ect.) from that heavy hit

> Also the silent kill (choke), I want teh player to get closer to the enemy

On the second previews:

> For the dazed, make it where the lower hip moves while the his arm hand would sometimes rub the head
> For teh skull crack, when you swing and lift the weapon, yoiu swing over your shoulder from teh left side behind your head. Use your elbow as teh pivot, not the wrist.
> Same for backhand and forehand, use the elbow as a pivot, not the wrist. For the enemy, make him collapse realistically, no need to have a max duration of the animation. The second swing is more slow liek a charged hit
> don't spin teh whole torso, swing teh body while his legs stay in teh stance of teh ground, I need teh animation to look more cinematic and realistic

> And ensure to add teh finishing hit VFX on top of teh animation

On the third previews:

> Looks good, just change the way the weapon is welded on the hand, It currently lies flat below the hands, it's supposed to be welded where the weapon is perpendicular to teh palm, just like other gears, you get what I mean?
