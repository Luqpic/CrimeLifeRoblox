---
type: batch
tags: [batch, crew]
updated: 2026-12-23
sources: ["[[2026-12-23 Crew Movie Looks 3D Clothing Experiment]]"]
---

# 2026-12-23 Crew Sharp Clothes Names And 30 Newcomers

## Asked for
The developer's review of the 45 ([[70 Batches/2026-12-23 Crew 3D Clothes All 45|batch before]]), seven points: blurry clothes; names as subtle hints; Trevor's hair and beard differ; a floating hat; the eye patch off the eye; the Joker's own skin round his mask; 30 more characters. Picks: film hitmen 9, games 8, villains and masks 7, TV and anime 6; names a mix of both kinds; lab first again.

## What changed
Nothing in the game. In `Roblox Games/Crew Look Lab.rbxlx`: 75 characters, five a row; the 45 have today's game look on the shelf above.
- **Blur:** classic shirts and trousers are gone. Trousers, shoes, socks, shirt front and gloves are part of the 3D mesh now (`K.under` in `kit.py`).
- **Names:** `who(KEY, 'Hint name', of='Counterpart')` in `specs.py`; keys unchanged. The lab's signs show both.
- **Heads:** hair and beard in one flat colour (`tint`) where they differed: Trevor, Marv, Badger, Skinny Pete, Niko, the Professor, Gus. Hats, hair, glasses and patches refitted, looked at from the front, side and back.
- **The Joker:** his whole head is white under the paint.
- **30 newcomers:** list with counterparts in `specs.py`, from `Twist` on. New garment pieces: hood on a coat, gloves as a mesh, backpack, half-face scar, two-colour suit, dalmatian fur, printed question marks.
- **Soles and boots:** closed under the foot, boots end under the knee. Heel and glove corners closed (the leg's colour showed as thin slits).

## Decisions
[[Cosmetics and Monetisation Decisions]]: all clothes in the mesh; hint names; head rules; the 30.

## Asset sources
Creator Store: heads, hair, hats, glasses, masks (ids in `specs.py`; 135, none on two members, heads repeat). Blender by code: 75 meshes with one 1024 texture each, uploaded to the group. Costumes from costume write-ups and wikis; part of the facts from memory. Unused uploads stay in the group (older versions of the meshes, the old shirts and trousers).

Costume sources of the 30, in the order of `specs.py`:
- https://bamfstyle.com/2024/10/14/pulp-fiction-vincent-black-suit/
- https://bamfstyle.com/2013/02/27/pulp-fiction-jules/
- https://interviewmagazine.com/fashion/mia-wallaces-pulp-fiction-outfit-made-dance-scene-iconic
- https://www.soleretriever.com/news/articles/kill-bill-bruce-lee-sneaker-guide
- https://www.highsnobiety.com/p/leon-the-professional-get-the-look
- https://bamfstyle.com/2016/05/12/fightclub-tyler-leather/
- https://bamfstyle.com/2026/02/09/taxi-driver-field-jacket/
- https://oscars.org/news/story-keanu-reeves-matrix-costume
- https://bamfstyle.com/2016/07/13/indiana-jones/
- https://rockstarintel.com/new-gta-6-cover-art-wallpapers-logo-released/
- https://www.gamespot.com/articles/gta-6-outfits-jason-lucia-other-characters/
- https://payday.fandom.com/wiki/Payday_Gang
- https://www.giantbomb.com/max-payne/3005-697/
- https://www.rdr2.org/wiki/dutch-van-der-linde/2/
- https://www.therpf.com/forums/threads/uncharted-nate-drake-outfits-pic-heavy.142889
- https://www.tombraider.com/news/cosplay/tomb-raider-1996-cosplay-guides
- https://www.svg.com/1041765/cyberpunk-2077-how-to-get-johnny-silverhands-clothes/
- https://www.halloweencostumes.com/blog/p-299-how-to-create-a-riddler-costume.aspx
- https://batman.fandom.com/wiki/The_Penguin
- https://www.halloweencostumes.com/mens-two-face-costume-suit.html
- https://empireonline.com/movies/features/bane-dark-knight-rises-costume
- https://www.therpf.com/forums/threads/v-v-for-vendetta.331996
- https://www.sideshow.com/geek/cruella-de-vil-style
- https://halloweencostumes.com/womens-authentic-carmen-sandiego-costume.html
- https://www.halloweencostumes.com/squid-game-adult-deluxe-front-man-costume.html
- https://www.spirithalloween.com/product/adult-guard-costume-squid-game/237624.uts
- https://thewire.fandom.com/wiki/Omar_Little
- https://shelbybrothers.com/alfie-solomons-hat.html
- https://www.cbr.com/cowboy-bebop-spike-spiegel-cosplay-best/
- https://lupin.fandom.com/wiki/Daisuke_Jigen

## Statement check
- "Find a workaround to improve the blurry clothes, maybe can use google flow ... or can use blender": done with Blender; Flow not needed.
- "subtle hints only": done for all 75; the developer may swap any.
- "check for other characters too" (hair and beard, hats): every head looked at from the front and side, every row from behind.
- "just make his face white": done.
- "find 30 more characters and build them": built and dressed.

## Verified
- Lab, Edit: 75 looks, 75 different meshes, none without a mesh, no classic clothes left; all 75 clothes textures load (`PreloadAsync`, 0 failed); every row photographed from the front (`Art/Crew/Sheets/crew_1.jpg` to `crew_15.jpg`; 1 to 9 with today's game look above).
- Lab, Play, all 75: frozen mid-run seen from behind, and sitting seen from the front. Clothes, coats, hoods and hats follow; soles, heels, knees, gloves closed. Found there and fixed: hair tips through the collar or coat on Kyoto, Mombasa and Carmen (refitted; looked at again standing, front and back, not running).
- `specs.py`: 75 characters, 135 accessories, none shared. Meshes 1,832 to 4,647 triangles, 3,352 on average, 88 to 159 texture pixels a stud.

## Not verified
- Nothing in the main game: no gun, car, bust, ragdoll or shop card with the new clothes.
- No phone, and no measurement of what 75 meshes and 1024 textures cost there.
- Of the clips only the standard run and sit; the crew's own clips not on these meshes.
- Nobody but Claude has compared the likenesses.

## Left open
- The second review, then the game: [[Crew]], last section.
- Likenesses of real films and games can still be taken down, hint names or not.

## Links
[[Crew]], [[Sound and Asset Traps]], [[Open Items]]
