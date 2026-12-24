---
type: reference
tags: [start, developer, rules, statements]
updated: 2026-12-24
sources: ["90 Reference/Original Prompts/Tycoon/ (all 12 prompts, 2026-11-14 to 2026-11-30)", "80 Decisions/ (all nine decision notes)", "10 Rules/ (the quotes each rule cites)", "~/.claude/projects/-Users-luqpic-Documents-Roblox/memory/ (CrimeLife-relevant entries)"]
---

# Developer Statements

**Everything the developer has already said about CrimeLife, in one place, so they never have to say it twice** (developer, 2026-11-30: "Ensure to acknowledge the statements I made previously as I do not want to repeat myself for it"). Read this before every batch, after [[Current Work]]. Quotes are verbatim, typos included. When a new statement arrives, add it here in the same batch.

The full wording of each request is in [[Original Prompts]]; every picker answer is in its `80 Decisions` note. This page is the short form.

## How to work with me
- **Push every major change:** "Yes push, from now on. You push every major change" (2026-12-09). Each batch commit goes to GitHub (`origin main`); the game is still never published. [[Save and Publish Rules]]
- **Common sense, the whole feature:** "when I ask you to make changes and improve, don't just be schematic, have common sense as well. For example, adding a car but you didn't add a way to get in, please do something logical or common senseful when you are assigned with a task, I don't want to nit pick everything. Ensure to engrave this in the instruction for future task" (2026-12-01). [[Common Sense Completeness]]
- **Ask everything first, in pickers, then build to the end.** "Ask me all the questions now before proceeding for a more accurate output" (2026-11-14); "As always, ask me a question for everything" (2026-11-30). Pickers, not text lists (OBT, 2026-09-30). [[Ask First Then Build]]
- **When I'm asleep, no questions:** "No need questions for this one, I want to sleep for now" (2026-11-29); "apply it until the end as I will sleep now" (2026-11-17). Decide, and write each call down as a ruling.
- **Record everything in the vault:** "Ensure to record everything on the vault so taht when teh session gets compacted, just read from teh vault" (2026-11-20).
- **Learn the game before changing it:** "I feel like we need to train you more into working my game before you make more revisions over the same request" (2026-11-30). [[Genre Study 2026-11]]
- **Edit is the truth:** "everything happening in edit mode is the last source of truth ... if you added enemies during the gameplay, I also need to see teh enemies in edit mode ... Likewise for GUIs too" (2026-11-20). [[Verify in Edit and by Screenshot]]
- **Only the vault's skills:** "only use the skills that's within the Crimelife vault. Don't ever use anthropic skills whatsoever unless I said so" (2026-11-18). Named since: Claude Design and Blender (2026-11-30, "use Claude desaign and blender"), `watch-youtube` for the genre study only (2026-11-30 picker). [[Vault Skills Only and Model Routing]]
- **No subagents:** "I think we should go native since the usage was too much" (2026-11-20).
- **Keep it optimised:** "Find creative ideas, keep it optimised and take your time" (2026-11-28); "please be mindful to keep the world and gameplay optimised" (OBT, 2026-10-09). [[Phones First and Keep Optimised]]

- **Car prices follow the runs; stress test every flow (2026-12-23, evening):** "yes use your car prices, and replace the gold bar from the bank vault. Then I need you to sharpen the flow, stress test it and find any possible bugs or loopholes player can do." Play the cheater against new features (`tools/tycoon/abuse.luau`), not only the happy path. [[70 Batches/2026-12-23 Tycoon Stress Test Car Prices Gold Bar|2026-12-23 Tycoon Stress Test Car Prices Gold Bar]]
- **New clips through the animation skill; the first recruit is any Common:** "Also you can use teh blender animate skill to animate any new animations, also it doesn't have ot ncessarly be ryder, it can be any ccommon crew that they roll for the first time" (2026-12-23). [[CrimeLife Tycoon Decisions]]

## Places, saving, publishing
- **Never publish.** The developer publishes. [[Save and Publish Rules]]
- **Working copy:** "Either the local file or cloud is fine, as long as it's up to date" (2026-11-30). Work in whichever copy is newest and say which.
- **Saving:** Claude saved only when allowed for that batch (2026-11-15, 2026-11-20, 2026-11-28 to 2026-11-30: "Local file, I save it" picker).
- FPS System and Robbery System are frozen references; never edit them unless named.

## Building and assets (the 2026-11-30 rules)
- **Reuse the world:** "reuse teh assets from the word, don't create new assets unless it doesn't exist. Such as buttons, computers, ect." ... "You're just meant to wire and script the robbery and make use of what we have in the game, not build something in teh game unless I said so" ... "STOP CREATING NEW OBJECST" ... "RESUE THE ASSETS" (2026-11-30). Earlier: reuse gold, money and props instead of building from parts (2026-11-18).
- **No overlaps:** "please don't overlay objects with objecys" (2026-11-30).
- **No glow markers:** "remove those glowing objects in the obby" (2026-11-30).
- **When the world has nothing:** "use creator store or use blender with reference images online to create them" (2026-11-30); picker: World > Creator Store > Blender.
- **Design first:** "rebuild what you have build, except use Claude desaign and blender for the modellings" (2026-11-30); picker: screens and prop concept boards in Claude Design before Studio or Blender.
- **Guns are low-poly Creator Store models:** "find low poly guns from the creator store, not create your own or find realistic mesh" (2026-11-30).
- **The look:** "cartoonish and low poly unlike OBT" (2026-11-14); the base "Modern and industrial, not scrappy" (2026-11-18).
- **Map and minimap pins use the overhead GUI logos; friends show their profile picture:** "For the minimap, please ensure to use the logos corresponding to teh overheadGUIs. Also for friends, use their profile picture" (2026-11-30).
- **No GUI cut:** "Ensure no GUIs is cut" (2026-11-20). Frames never overlap, and every menu blurs the world: "ensure each frame doesn't overlap with each other. They have a blur background, this applies to all frames" (2026-11-30). [[GUI Rules]]
- **Transitions, never cuts:** "I need teh transition between each GUI to be have like a interactive transition, not just a sudden cut here and there" (2026-11-30); picker: pop and fade, the HUD slides.
- **The Studio viewport matters:** "Can you properly adjust teh GUI layout in the studio viewport, the admin GUI also has some problem" (2026-11-30); picker: Edit matches Play.
- **The guide arrow is OBT's:** "Fix the guide beam arrow, just make it like OBT's arrow" (2026-11-30); picker: OBT's shape in CrimeLife lime.
- **Crates one tap away:** "Add a new button for crates where I can access immediately" (2026-11-30).
- **Puzzles researched, then made, in our GUI rules:** "Add new puzzle GUIs (You research, then create them), ensure it follows our design GUI rules" (2026-11-30).
- **The GUI revamp (queued 2026-11-30):** "completely revamp ALL the GUIs on the game, including the overhead GUI and the HUD GUI" in the reference sheet's style; "don't use shapes, print images and put them in"; "Use claude design to desogn teh GUI, for the icons, just give me the promtp and I will use google flow for it"; "Make no design misytakes and any sudden cuts or overlaps". Pickers: original art in that style (the sheet is a paid pack), dark navy and gold, Fredoka One, uploads to the developer's account with icon placeholders. [[2026-11-30 Full GUI Revamp]]
- [[Design and Asset Workflow]] holds the full procedure.

## GUI
- **Camera home:** "From now on, after finishing a edit, put teh camera back on the original spot of the map" (2026-12-01); picker: the spawn plots. [[Verify in Edit and by Screenshot]]
- **No old UI anywhere, an X on every panel, every GUI synced and designed in Claude Design, A to Z:** "I don't want any traces of teh old UI in our new GUI. They don't even have an x button PLEASE CHECK FOR ALL OTHER GUIs, this a important rule ... Sync them all now, edit on the claude design FOR ALL GUIs, check from a-z" (2026-12-01).
- **Weapon HUD bottom left, sliding:** "Put the weapon HUD ... to teh bottom left and make it slide instead of sudden cut when you equip and dequuip" (2026-12-01); phones: the count by the fire button.
- **OBT motions:** "Reuse the aiming animation, putting weapon at the back (use first slot) and equip/dequip animation from OBT with sounds" (2026-12-01).
- **One store:** "combine the gamepass and cash shop GUI HUD, rework the frame on top of it. Ensure they transition seamlessly between each other" (2026-12-01); picks: one STORE button, tabs in the header.
- **Missing icons:** "for the missing icons, just send me the prompt in this chat" (2026-12-01).
- **Icon prompts in the chat, easy to navigate:** "For the icons, just give me in this chat, easy fo rme to navigate" (2026-12-01): a section in the report, not a file.
- **Previews turn by hand:** "Let me drag and rotate the cars and weapons in tehir preview" (2026-12-01).
- **Errors are red, bottom right:** "When tehre's a error like lwo money to purchase, make it red, turn it into a notification taht comes form the bottom right side" (2026-12-01).
- **Overheads seen from far, small:** "Make the overheadGUI of the robbery places can be seen from far away 'but becomes small as fixated'" (2026-12-01).
- **Phones and tablets count:** "we are considering mobile players too. Ensure to scale for mobileplayers. I don't want to crowd teh screen with too much GUIs on viewport which makes it hard for mobile and tablet players too" (2026-12-01). Every GUI is checked at phone and tablet size; show less rather than more; keep the thumbstick and touch buttons clear. [[Phones First and Keep Optimised]]
- Every text is centred horizontally and vertically inside its frame: "Can you center the text vertically and horizontally on each GUI" (2026-11-30). In Studio: `TextXAlignment.Center` + `TextYAlignment.Center` on every label.
- Every text has padding inside its frame and HUD element: "Ensure there's a padding for each text in the frame and HUD GUI" (2026-11-30). In Studio: a `UIPadding` on every label (never text touching a rim).
- No trace of the old UI anywhere: "ensure no more traces of the old UI" (2026-12-01). Puzzles are drawn, interactive devices, not shapes: "rework them make them look more interactive and not made from shapes but rather drawn" (2026-12-01).
- Map frames must not show square map corners past their rounded rim: "The map corners are poking out its pointy corners over the map" (2026-11-30).
- Weapon icons are to be redone "in a more cartoonihs low poly way" from side shots, one universal Google Flow prompt for all weapons (2026-11-30). [[Weapon Icon Prompt]]
- The gacha rolls as cards going round in a circle, clockwise, then the card flips; particles and VFX made first, then put in: "I want it like rolling cards that goes in circles, rolling clockwise, then flip the card kinda style. Use particles and VFX by first creating them and implementing them" (2026-12-01). Weapon icons show everywhere a weapon shows (picker, 2026-12-01). [[2026-12-01 Weapon Icons and Gacha Card Ring]]
- The crate roll must feel climactic and cinematic like OBT's (2026-12-01); cards are 3D. Admins control rolls. [[2026-12-01 Big Batch Cinematic Crates Cars Puzzles Optimisation]]
- Cars: OBT's system reused; your own customised car in a garage; buy different cars; spawn where you point, green can spawn, red blocked (2026-12-01). [[Vehicles and Garage]]
- Puzzle GUIs must never look cropped or trimmed: individual drawn elements stacked on each other (2026-12-01).
- Every GUI fades and slides in sync; page changes get interactive transitions; weapon images are diagonal, never squeezed (2026-12-01).
- GUI icons well placed and interactive: "Here's the icons for all teh GUI, ensure they are well placed and make the icons interactive" (2026-12-01). Picks: every icon lifts and pops with its own small move, status icons react to changes, a label on hover; the garage icon comes from the prompt Claude sends. [[2026-12-01 GUI Icons Placed and Interactive]]
- The revamp: original art in the reference sheet's style, dark navy and gold, Fredoka One, images not shapes, no design mistakes, no sudden cuts, no overlaps (2026-11-30). [[2026-11-30 Full GUI Revamp]]

## The game
- **Why a new game:** OBT "isn't pulling a lot of players nowadays ... this game was prominent back in 2021. Now it's 2026"; CrimeLife should be "more innovative and fun"; "This game is about Criminals basically" (2026-11-14).
- **Shape (2026-11-14 pickers):** an open-city crime game; base plus open-city heists; the player is a criminal; **police are NPCs only** (confirmed again 2026-11-30); first-person with a third-person toggle; six players a server; PvP in the city, bases safe; heists are the main income.
- **The tycoon mechanism (2026-12-22):** "OBT was a failure as players didn't stick through the minutes ... We want to avoid that"; "Don't fear of revamping the game, we didn't even published it yet"; "ensure our tycoon has a strong progression loop and an addictive start"; players must "have the chance to explore the map and do the activities too". Hooks that kept them in other tycoons: one more buy, watching them work, rare pulls. Picks and plan: [[Tycoon Mechanism]] (it replaces "BUILD menu only" and "heists are the main income").
- **The tycoon was parked (until 2026-12-22):** "Nevermind, skip the tycoon. I want to spend more time sharpening what's outside of the tycoon right now" (2026-11-17). Study it, plan it later (2026-11-30). When it returns: OBT's BUILD menu ("we won't be using buttons since we are reusing OBT's build mechanics"), "no need to do temporary caps", keep the exterior and "modify them to the plot size but don't remove", explain everything to the new builder.
- **The casino has no betting** (2026-11-14).
- **Iconic criminals draw players:** "I want some iconic criminals from the movies and tv shows or games, that would definitely boost some attraction ... Characters has to be iconic ... Use the marketplace to find the appropiate accessories and clothing" (2026-12-07). Picks: crew recruits, homage names, no game characters. [[70 Batches/2026-12-07 Crew Icons|2026-12-07 Crew Icons]]
- **See the characters in game:** "For admin GUI, create a frame that shows a 3d preview of all the characters. So I can see it in game" (2026-12-07). Picks: all 35 crew, grid and big viewer, idle and drag, owner-only GIVE. [[70 Batches/2026-12-07 Admin Character Preview|2026-12-07 Admin Character Preview]]

## Robberies and police
- **Puzzles are fair:** pattern memory starts "atleast 1 second" after opening and is "forgiving"; word puzzles have hints; titles and logos never "awkward" (2026-12-01).
- Police: "Escalate in stars"; caught: "Die, lose the haul"; escape: "Break sight, then cool down"; banking while wanted: "No, you still have to escape" (2026-11-17).
- "Polices initially aren't there in the robbery buildings but appear once you start robbing. Security guards only exist in bank and newsstation. Armed Police appear when you have high wanted level" (2026-11-17).
- **Realistic heat:** "the max stars you could get from robbing small storees liek gas2go, newstation and slow foods is 2-3 stars depending on how much polices you kill, while bank should be 4-5 ... I don't find it realistic how robbing all places leaves 5 stars. be realistic in the environment" (2026-11-21).
- Police come into small stores too: "you can have a gun fight inside of the store" (2026-11-20). Big robberies: "the police will come after a few minutes" (2026-11-20). "There sjhould be more of the police spawning here" (the Bank vault, 2026-11-21).
- Guards must move: "stuck in teh air and isn't moving. I need them to move around" (2026-11-20); "do ensure their movements replicate smooth walking and animation" (2026-11-30).
- A dead player's duffel drops for anyone to carry (2026-11-20).
- The casino: "heavily guarded by security guards"; "a door with a button so to unlock teh door is by hacking a computer"; "It will be a lot of pvp fights but teh rewrding will be immense ... (more than bank)"; "I fyou feel to teh pit, you die" (2026-11-28).
- Civilians can be killed, "ragdoll liek everyone else adn disappear once the robbery ends", back at the next opening (2026-11-21).

## NPCs and enemies
- **Talking is realistic:** "slide the camera behind teh player and teh npc's head looks at the player (only if teh player is infront of the npc), the player cannot interact with the npc from behind, tryna put some realism"; the speech "on teh side like a side chat GUI but overhead for them, then your cursor becomes free ... and select teh choices", and it "doesn't scale as I go further or nearer" (2026-12-01); picked a chat thread.
- Smooth movement, always: "I need them smoothen" (2026-11-20); "I want them to move fluidly" (2026-11-20).
- Priorities: "police prioritise players but criminals still prioritise police" (2026-11-21, replacing the mutual priority of 2026-11-20, which "backfires").
- Gangs stay home: "Ensure the criminals never leave their designated area (but can still attack from a distance)"; keep patrols away from gang areas (2026-11-21). Patrols walk by the colourful buildings all over the map (2026-11-21).
- Faces: serious, angry, fearful for police and criminals; civilians neutral or happy, scared while robbed (2026-11-21).
- Enemies can climb ledges and roll (2026-11-20).
- **Guns keep their distance, melee closes in:** "The security guard keep s backing away from me despite them havig a melee weapon. It should be teh cops that back away as tehy have a firearm"; "For melee criminals, tehy can go off their port for a bit if they want to attack you. Because, making them limit from not walking away from their own spot will allow players to abuse and shoot them from afar" (2026-11-30). This loosens the 2026-11-21 "never leave their designated area" for melee members only.

## Combat, weapons, camera
- Kill knockback from the part that was hit, "Like OBT where it's noticeable" (2026-11-20).
- Hits must register while moving (2026-11-20).
- Crouch is stealth near cover, not in the open; sneak takedowns on police too; a visibility eye bar (2026-11-20, 2026-11-21).
- Standing up must always work: "I cannot uncrouch when I crouch especially when I silent kill a cop" (2026-11-30).
- Interaction animations others can see; the player is locked in place during them: "I don't want the player just sliding" (2026-11-20).
- "Ensure all camera movements are fluid, no sudden cuts" (2026-11-21).
- **No free gun; weapons by gacha:** "NO free gun, actually I want to revamp the weaponary. Instead of buying, we are doing gacha" (2026-11-20). The gacha must be visible and immersive: "I don't see the gatcha" (2026-11-20), "I need it to feel more interactive and immersive" (2026-11-30).
- Gun side-profile PNGs for the developer's loadout art; no in-game icons from Claude (2026-11-28).

## World
- Clean the outside of the map; never let players see the underworld from underground (2026-11-21).
- Trees in the second park like the first (2026-11-20).

## GUI (2026-12-01, late night)
- Inner frames: "Add inner frame inside of the store frame", "Utilise inner frames inside of GUIs"; tabs "Leave no gap between the inner frame and the tabs on top of it, I prefer them being connected".
- Cash: "Add money logo on every cash GUI indicator".
- Text: "make the text bigger on the small text, I notice you make almost many text small which becomes hard to read. This applies to all small text."
- Icons: "please ensure the logo isn't overlayed with the text, this applies to all text and the logos".
- NPC talk: "Make the dialog question from the NPC on the left side ... remove the label 'Your reply'. Also hide other GUIs and add cinematic bars"; crates: "Add cinematic bars when you are rolling", rarity "the hexagon is better ... Utilise the open space".
- Swaps: "When I switch my guns, the camera has to readjust, no need to do that when I am holding a gun and switching to a gun, I need the screen to be smooth".

## Cars and the GUI (2026-12-02)
- Cars: "Your car can crash into players, enemies and road objects and trees and bushes (can refer to OBT's car crash system)"; "the enemies can shoot your car which if it reaches 0 health, it can explode killing the player inside. (create a health bar in side of the car HUD)".
- Menus: "If a player is on a menu, he dequips a weapon automatically and can't move".
- Buying: "Make the purchasing car or upgrade feel more rewarding, right now it just feels like clicking a button. There needs to be a feedback".
- Tabs: "when you hover your mouse, it switches color (fades) and when you click, it switches color without bouncing but the icon will bounce as usual".
- Overlaps: "GOLDEN RULE IN OUR GAME, NO WEIRD OVERLAPS".
- Cards and charts: "sync their looks and the way you scroll and their frame"; "make the letters of rarity logos much bigger"; "Make the stats logo much bigger as well, they all look so small"; "The hexagon didn't seem like it was on the center between all the stats".

## Police, the look, robberies and cars (2026-12-02 night)
- **Police must feel alive:** "I think teh police AI is a bit stupid, they don't feel natural at all. It doesn't feel chaotic when I rob or whatnot ... I wnat them to move at real time, have their own critical thinking skills, make random aniamtions like calling for backup where tehy woudl use tehir earpiece (make aniamtion for this using pipeline), have them have impacts on hits just like OBT ... Oftem I would seee them randomly facing walls, walk randomly, not target me despite me shooting at them". Picks: backup brings real officers, shouted lines, hit sparks and dust (no blood), "Add more SFX on top of ot".
- **Aiming is a threat:** "If you point a gun at a police or any lw enfforcement, tehy will become hostile to you" (picked: warn, then hostile).
- **Overheads never scale:** "The overhead GUI of the NPCs and all teh other polices/criminals should stay fixated, don't make them scale whether you come close or far away from them".
- **The look:** "Since we have livestreaming on, teh maps looks weird when it's cut off. Let's add some realistic graphics on it. I am trying to replicate a real life look, use the skybox that we have ... I want a cinematic graphics and make teh environment feel cinematic" (picked golden hour).
- **Robberies:** "another way we should trigger the robbery is when you already shoot one of the NPCs inside"; "Make the objects appear in the initial spot if they despawn (the objects you carry)"; the casino's red barrier on cooldown "just lik ethe other robbery buildings"; the upload spot: "form a glowing circle around it and make it green when teh player is in it and make it red when teh player isn't in it".
- **Cars:** "If you crash against a tree, you will still knockdown the tree but your car will stop against that location and the camera shakes (implement where else teh camera shake should be)"; "When teh car blows up, it also blows up the surroundings and the players around it (enemies will be flinged and damaged)".
- **GUI:** crate hover: "The only thing I want the thig to move when we hover the mous ei sthe crate icon, and the buttons only"; "Align the text vertically center on the box/pills"; dialogue: "You can speed up dialogue by clicking anywhere in teh screen" (picked: only on the bubble).
- **"Optimise the game"** (2026-12-02).

## Crates, enemies and finishers (2026-12-02 afternoon)
- **Crates are always there:** "Wait what did you do with teh crate? It's gone now when I test run, and suddenly we have to buy weapons?? Fix this huge bug." Studio always shows them; restricted players keep a free path. [[2026-12-02 Crates Thug Facing Guard Baton Finishers]]
- **Enemies turn toward where they run:** "When the thugs chase me, they don't change their body direction yet run to me".
- **Melee hitboxes match the weapon:** "The security guard has such a huge hitbox" (the baton hit from too far).
- **A flinch never leaves the player broken:** "Player glitches and walkspeed becomes slow when you get flinched by teh baton".
- **Finishers:** "put a overheadGUI on top of them that says finish them that hovers (use our design rules)"; "dazed and spinning (instead of crouching which looks awkward)"; "finishes them off with a melee weapon when you get close, add 3 for variation purposes"; "Use videos in Youtube to see clips of real finish offs of characters in video game. Use teh blender pipeline."
- **Animation quality:** "the melee weapon woudl go through the head and body" (never); "make teh enemy feel that feedback hit (head shakes, ect.)"; "Use your elbow as teh pivot, not the wrist"; "make him collapse realistically, no need to have a max duration of the animation"; "The second swing is more slow liek a charged hit"; "don't spin teh whole torso, swing teh body while his legs stay in teh stance of teh ground, I need teh animation to look more cinematic and realistic"; "ensure to add teh finishing hit VFX on top of teh animation".
- **A held weapon sits like a gear:** "it's supposed to be welded where the weapon is perpendicular to teh palm, just like other gears".
- **Menus share their feel:** "I want that cursor white glow taht happens in the crate menu to also happen on teh weapons menu, and the cards will also react to it similar to crates menu".
- **The chokehold is close:** "the silent kill (choke), I want teh player to get closer to the enemy".

## Puzzles, reels, overheads, combat (2026-12-02 evening)
- **Puzzles never outlive a death:** "When you die with teh puzzle frames, they are still attached even after dyring".
- **Slot reels:** "improve the slot machine UI, instead of words, use icons and numbers, make them all tween like an actual rolling then just sudden changes"; picker: Google Flow pictures from Claude's prompts, stand-ins meanwhile.
- **Overheads glued to the character (third time asked):** "The overheadGUI of the NPCs and the healthbar of the enemies, please ensure that they don't scale based on distance, They stay a fixated size"; after the measurement showed fixed-pixel plates, the picker answer "Glued to the NPC": the plate shrinks and grows with the character, text, bar and frame together. Talk bubbles keep the 2026-12-01 rule (one size).
- **Combat feedback from a Gemini brief:** "I want you to improve the combat feedback, I got this prompt from Gemini based on our gameplay so use it as reference" (the brief is a reference, not orders; keys and existing systems kept). Picks: all four missing pieces; "Just dont remove the player accessories" (see-through, not hidden); strafe clips with the animate-roblox-characters skill, then, once shown that OBT's directional clips already play when strafing, "Keep the existing ones".
- **Blender can be busy:** "currently blender is being used": ask before using Blender while another session works in it.
[[2026-12-02 Puzzle Death Slot Reels Glued Overheads Combat Feel]]

## Gun animations (2026-12-02 night)
- **Every gun category's clips by the quality audit:** "remake the sprint animation, alongside with all teh weaponary animations (equip, hold, draw out (aim) fire, reload) for each gun category. Please do consider the rules that was mentioned to make the "finish off" animations". Guns keep their sizes ("Keep sizes, shoulder anyway"); two-handed long guns may brush 0.15 ("Allow 0.15 brush"); Hold is high ready. [[2026-12-02 Weapon Clips Per Category and Sprint Remake]]
- **The pistol: hands down at rest, up to aim:** "For the pistol, I suggest when you are not shooting, hands down (while holding gun) and only when you aim (hands up)" (raised while shooting too). [[2026-12-02 Weapon Clips Per Category and Sprint Remake]]

## Bugs and civilians (2026-12-03)
- Prompts: "there's an overlapping of F and E in teh door at the back" (SlowFoods, with the manager's key).
- Bodies: "I would suddenly jump high (or fling idk) when I run top of their dead corpse".
- Melee: "Each melee weapon gets their own weapon sound". Deaths: "I suggest just use a normal death sound" (picker "Short grunt").
- Finishers: "Enemies can't hurt you when you are performing a finish off mode".
- Holster: "the bat would be in teh air. Fix this and other weapons if there is".
- Overheads: "I can't see the text o fthe health left number"; "Sometimes the health GUI of teh enemies woudl go sideways".
- Civilians: "these civilians will walk around the city, usually by the roadside, or just at random locations. They would also go to the robbery landmarks to interact with teh NPCs in the building there"; "each landmarks have its own sets of animation"; "reuse the normal walk and jump animation"; "add an additional scared and get down animation for them whenever they're in a place of being robbed or when you point a weapon at them"; "their own sets of random lines just like teh polices too"; "reuse random players across the roblox IDs as long as they have a blocky avatar"; "come up with more ideas that we can add and polish". New clips: GIFs first, upload after approval (picker). [[2026-12-03 Eight Bug Fixes and Street Civilians]]

## Civilians round 2, weapons, cars (2026-12-03 night)
- Clips: "isntead of reusing from OBT, how about find from creator store, tehre's usually dummies with alot of saved animations ... other animation like sitting or waiting/queuing, calling on phone and others, can use our skill to create the aniamtion" (picker "Upload all, review after").
- Seats: "The NPCs aren't even sitting on teh chair, they're sitting on the ground."
- Inside vs outside: "When NPCs are outside, they can walk randomly anywhere, but when they are inside of the robbery buildings, tehy must follow the structure moevment inside of the buildings such as queuing, looking around, sitting a seat, conversing with each other".
- Props: "when the civilian orders and holds a tray of food, give him the tray of food. Same goes for people who do shopping in the gas2go or carrying suitcases in bank or casino".
- Scared clip: "that reused scared aniamtion is only for NPCs taht's infront of desk because teh animtion makes them against teh desk".
- Weapons: "check if all weapons are welded properly, some of them are not facing front and in teh viewmodel, tehy disappear such as the classic rifle. Do check with other weapons too".
- Avatars: "teh NPCs doesn't necessarily have ot be blocky, it can be anyone but they must have atleast one robux item in their avatars".
- Crowd: "tehy're all clustered in one area rather than across teh map, thsi makes teh city feel shallow and small-minded" (picker "Whole city, ~40 spread").
- Grudge: "You can't talk to a npc that was scared or hit by you for atleast some time" (picker "Remembers you until gone").
- Cars: "it won't let me spawn a car past teh grass terain"; "when you spawn a car while havinga spawned car adn decline, you can't get ot your old car"; "Car's crash sensitivity hitbox is too high" (picker "Hitbox reaches too far").
- "Do more rounds to polish up and fix bugs of the NPC". [[2026-12-03 Civilians Round 2 Weapons Cars]]

## Arrests, death causes, unique civilians (2026-12-03)
- Hands: "In the viewmodels, sometimes my hands are grey".
- Walking: "Viewmodels have this same problem like police and criminals where they would run and stop and run and stop. I want them to move continously, they only stop to emote" (picker: civilians, police and criminals).
- Civilians: "I don't like that I keep seeing repetitive civilians and they looks similar (sahre teh same hair) and some o fthem have no clothes. I want the players with atleast full classic shirts and pants, different accessories, each civilian being a unique individual. Each civilian also has a name (only appear when you talk to them), and I want the dialogue to be a variety"; "Civilians also share teh same getting hit and flinch animation" (picker "Own set, several, random").
- Arrests: "When Polices are near you, they'll try to arrest you (holding a handcuffs, find in creator store and add an animation for this). If they do arrest you,  you'll be in handcuffs pose, and then after 2 seconds, they'll be a GUI prompt with an E at your character hands. Clicking it would trigger another puzzle (you research find and create), if you fail teh puzzle, you'll get busted (same thing as dying but you lose  money), the screen s the same as the death screen but it says you got busted! and teh screen fades to black. And you respawn." (pickers "Low stars cuff, high shoot", "5% of cash per star", "Free, officers dazed 3s").
- Deaths: "When you die, instead of saying die, you get described deaths like You were shot by the Police, Player, car crash, gave up in life (restarted character), you fell into a pit (if you died from those obbies in robbery places). Also, when you ragdoll, your screen camera would slowly pan up like cinematic and your death screen GUI fades in then fades out in black".
- Clips: picker "Skill, upload, GIFs after" (Route C, uploaded and wired, GIFs for review afterwards).
- Slot icons: "In case if I haven't, here are the icons: '/Users/luqpic/Downloads/Dec 02 - 19_54/Transparent' for teh slot machine". [[70 Batches/2026-12-03 Arrests Death Causes Unique Civilians|2026-12-03 Arrests Death Causes Unique Civilians]]

## Busted, cuffs, civilian talks, melee sounds (2026-12-03, later)
- Overheads: "Hide the landmarks overheadGUIs when in dialog mode".
- Talks: "Civilians tried to crash on us and walk to us while I am having a conversation with another civilian".
- Cuffed: "The surrounding police still try to shoot at me while I am handcuffed".
- Busted: "I died while being busted, don't make me die, just give the busted GUI and teleport me. Also don't immediately remove the police when I am dead or busted menu, make them walk away so it looks realistic" (picker "City spawn").
- No stars: "Police still target me even when I have no stars".
- Surrender: "Make the civilians use the surrender aniamtion we created from earlier," (picker "Everywhere they lie down").
- Melee: "There's no melee hit impact sound when you hit police or civilian"; "There's liek this loud shotgun like sound when I hit civilians" (picker "One clean weapon hit").
- Puzzle: "I feel like the cuff minigame was undoable, I tried hitting teh bars when it reaches teh line but I still fail. Idk if its because I don't udnerstand teh game or it's bugged" (picker "Fix the pins"; round 2 "A miss costs 1 s").
- Crowd: "I am not a big fan of all them surrounding me in such a small clustered space, it looks unrealistic" (pickers "Police at an arrest", "Loose ring 12-20 studs"). [[70 Batches/2026-12-03 Busted Cuffs Civilian Talks Melee Sounds|2026-12-03 Busted Cuffs Civilian Talks Melee Sounds]]

## Cinematic lights, casino staff, cuff puzzle (2026-12-03, round 3)
- Melee: "holding a melee weapon around civilians also make them scared" (picker "Hands up, then back off").
- Stars: "The stars tween like a loading bar inside of teh stars" (picker "Smooth fill").
- Interiors: "I think the interiors look dark, add lights in every interior of a building. Keep it optimised, I was thinking more of a nice ambient cinematic lighting" (picker "A mood per place").
- Casino: "Add staff members to the casino just like how other robbery places have their staff at teh counter" (picker "here", the front desk).
- Surrender: "Let's just stick with one surrender animation, use the one you created via teh skill".
- Look: "Make the game look more cinematic" (pickers "Stronger film grade", "Soft depth of field", "Camera feel"; not the vignette).
- Busted: "When I got busted, I got a GUi that says my character got logged out".
- Puzzle: "I actually don't know how to play that minigame fo rthe cuff, when I try to click when teh moving box lands on my glowing line, it becomes red. please provide instruction in the puzzle so players know how to play it" (picker "Pins stop on the line"). [[70 Batches/2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle|2026-12-03 Cinematic Lights Casino Staff Cuff Puzzle]]

## Vault door, death lines, lively civilians, glitch hunt (2026-12-03, round 4)
- Vault: "Thsi bank vault door doesn't work when I crack the code".
- Death screen: "For teh death screen, I meant write teh cause of death in teh yellow banner and the ragebait lines below it" (picker "Playful roasts"); "When you run while dying, the death screen doesn't show teh blur"; "During the death screen, hide all teh overhead GUIs as well".
- Duffel button: "change this to + icon".
- Civilians: "I don't want civilians to collide with each other like this"; "Make the civilians come to the shelf area in the gas2go more often"; "I prefer so that when you visit a landmark, there's already civilians inside of that place, this makes teh environment more lively" (picker "2 to 4 per place"); "Make the civilians react to surrounding gunshots and also where the bullet hits" (picker "Flinch, duck, flee"); "The civilians have this hard time switching between running and walking back and forth especially when they are near you when you have stars, They need to only run from you"; "Utilise civilians interactions in small areas like these to0"; "You can use the chairs here for teh civlians to sit".
- Glitches: "Glitch where when I talk to teh illegal suplier during the dialog mode, I died while carrying the item, this caused a broken GUI glitch, please run more glitch tests". [[70 Batches/2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt|2026-12-03 Vault Door Death Lines Lively Civilians Glitch Hunt]]

## Seated talks, stuck police, casino lounge, crew plan (2026-12-03, round 5)
- Talks: "If you talk to a customer that's sitting, they break off animation. Also if you are in first person and you talk, your character becomes invisible".
- Police: "If you have a gun fight inside of the robbery places and the building automatically finishes, you will be teleported out but teh police you fought with is stuck inside" (picker "Come out after you"); "when I rob teh casino, more polices show up as I hack the computers" (picker "Escalate 2, 3, then 4").
- Civilians: Gas2Go "have more NPCs go the shelves on the other side (near the storage room), they're all so clumped in one spot, scatter them around teh station" (picker "All racks + pumps"); casino "The civilians always goes to the casino machines, I also want them chilling and sitting at these couches too while chatting" (picker "About half lounge").
- The game: "the main key selling point ... is that you hire and upgrade your own criminal crew" (5 slots, a crew gacha, 25 characters by rarity, trade-offs, training, loadout menu over the tycoon); "for this module, just plan out and brainstorm". [[Crew Roster Plan]] [[70 Batches/2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan|2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan]]
- **The loop, quests scrapped (2026-12-07):** "I want to scrap teh quest module because I want this game to be easily straight forward, hire crew, fight other gangs, and polices, rob places, ect. That's how you level up"; "the location of where each of the criminals are (smuggler, thug, ect.) Those are the turfs". [[70 Batches/2026-12-07 Crew B7 Turfs Challenges Scrap Quests|2026-12-07 Crew B7 Turfs Challenges Scrap Quests]]

## Cars and civilians like Criminal Life (2026-12-04)
- "could you replicate the car system and the ragdoll civilians from this Roblox game https://www.roblox.com/games/116897693409327/Criminal-Life Using this skill https://github.com/morluto/rea (install under this folder)"; "What I want from this game is the driving/car system and teh civilians system". Then "Actually use this one: https://github.com/erkamyaman/rea-games.git" (installed in `Documents/Roblox/rea-games`). Built our own, never copied ([[Vehicle and Traffic Decisions]]).
- Pickers: "You play, I build"; cars: NPC traffic, handling feel, police car chases (not stealing cars); ragdoll: thrown by cars, knocked down by hits, stumble and fall, fall from heights; "Space drift, Shift boost, F out"; "Nitro bar that refills"; get-up clip "Animation skill, GIF first"; police cars "Only at 3+ stars". [[70 Batches/2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians|2026-12-04 Driving Feel Traffic Police Cars Ragdoll Civilians]]

## Car reactions, death screen, civilian hits, police chaos (2026-12-05)
- "Add more reactions to cars (cars can also ram you over and ragdoll you)"; from a Criminal Life recording: their driving "is way better (the crimelife car is very unstable and bugs alot especially when hitting civilians and cars), the death screen is nicer, the weapon ary system to hitting the civilians is more responsive, and their police chase is more chaotic.. Study, analyse the recording and improve on top of our game" ([[90 Reference/Original Prompts/Tycoon/2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos|the prompt]]).
- Pickers: drivers react, spin-outs and pile-ups, skid marks that stay, bump feedback; "Slanted ribbon, cause as title"; damage numbers, every hit reacts, downed and begging, kill rewards pop, "Make them more ragdoll-like"; more police cars earlier, roadblocks, shooting from cars. [[70 Batches/2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos|2026-12-05 Car Reactions Driving Death Screen Civilian Hits Police Chaos]]

## Night bugs, crawl and stomp, armed police, props (2026-12-05 night)
- Cuffed: "break out of any GUI or menu", "hide all of your GUIs, zoom in the camera slightly to focus that you got handcuffed" (picker: only the break-free puzzle stays). "You can hurt other cars but not your car" (picker: half). Collisions "very sensitive ... in narrow areas like behind the SlowFoods". The aim must glide. A crashed-into car must not bug. "the player must stay in the car" when a car next to it explodes. Vault police spawn outside the vault; vault prompt 5 s. No floating police cars. Running people over costs the car little.
- "Add crawl animation for enemies/police/civilians when they are crawling" (picker: crawl away, then get up); "Add a stomp finisher (only happens when they are in the ground or crawling)" (picker: the finisher prompt). "Armed police comes once you are in 4 stars or above" (a mix); "Police can't do roll, only the armed one can". "Add more props to civilians, than just suitcases" (all four groups). "ensure to ask yourself whether the decisions and the output is fun and as intended as our vision and not buggy too". Saving allowed this batch ([[90 Reference/Original Prompts/Tycoon/2026-12-05 Night Bugs Crawl Stomp Armed Police Civilian Props|the prompt]]).

## Real-name crew, idles, props, police sets, crew polish (2026-12-07 night)
- "Actually switch all the crew into real tv show, movies and game criminals, I think this could be our key selling point of our game, makes teh gacha more exciting". Picker: "For now we use real names, later we will change to Homage names (applies to previous characters too)". The developer's 35 list; game characters are in now.
- "Add an animation for all idles of the crew"; "Each legendary have their own special abilities with VFX (find creator store or create it)"; "Add props to aniamtion such as cash to robbing registers, id cards to atms, ect."; "Polish up the crew module"; "Remake teh sprinting animation of the player, I like the civilian's runs."; "Police force all have their own respective animations (idle, shoot, run, ect.)". Pickers: Marketplace clips plus Route C ("don't worry about usage and I will open blender"), Police + Armed Police, all four prop groups, all four polish areas, "Save after each part".
- Looks: "ensure they look as 1:1 to their fictional self ... No awkward designs"; "pick the most accurate or appropiate shirt and pants, ensure their style is leaning more to cartoon like than realism (no outline, ect.)"; "ensure teh skin tone matches woth their heads, and hands". [[90 Reference/Original Prompts/Tycoon/2026-12-07 Night Real Icons Animations Props Police Crew Polish|prompt]] [[70 Batches/2026-12-07 Night Real Names Idles Props Police Crew Polish|2026-12-07 Night Real Names Idles Props Police Crew Polish]]

## Turf look, UGC moves, grips, phones, VFX, ten more, faces (2026-12-08)
- Turf: "add particles (find from creator store) that rises from the ground of the turf or the gradient with light and with an icon on the map and the overworld overheadGUI that shows the logo of a player's head when claimed. Shows another logo when it isn't".
- Animations: "I'm not a big fan of the roblox animations, I want you to use the UGC animations from the marketplace (roblox animations made by other people). Redo for all of them"; civilians: "just a random mixture (no fictional and weird UGC animations since they're just ordinary people)".
- Props: "For the items carried in hands, it's not placed properly at teh right orientation of the hand".
- Phones: "the legs are so weird and the hands orientation isn't correct. Make a different pose".
- VFX: "I don't like the roblox particles. Connect to Blender, find references in pinterest of explosion, particles, anime VFX and whatnot, then use and adjust to your judgement in blender then export it to roblox".
- Roster: "Add 10 more characters, we can have healers too". Faces: "can you use teh animated faces from teh marketplace". [[90 Reference/Original Prompts/Tycoon/2026-12-08 Turf Look UGC Animations Prop Grips Phone Pose Blender VFX 10 Characters|prompt]] [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]

## Turf blocks, crew menu, own weapons, civilian faces (2026-12-08 evening)
- Turf: "lower the gradient's shine opacity"; "Ignore my last comment about making the previous lcoations as teh turf. This time, I want you to choose the turf but with the requirement that teh gradient needs to stick within one box of area. For example, it cannot cross the road, be in 2 different grounds".
- Crew menu: "It looks very cluttered. I'd prefer we have icons (note that down, I plan to add more icons and revamp the exisiting ones)". The one list is `Crew.Config.MENU`.
- Firing: "when you fire them, make an animation for it, not just disappear".
- Weapons: "legendary characters have their own weapons, no need to reuse a weapon from your loadout"; "a weapon can only be used by a single crew, not all crew at once".
- Civilians: "Give civilians animated faces too". [[90 Reference/Original Prompts/Tycoon/2026-12-08 Evening Turf Blocks Crew Menu Icons Fire Animation Own Weapons Kazuma Civilian Faces|prompt]] [[70 Batches/2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces|2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces]]

## Turf overhead (2026-12-08 night)
- "decrease teh overhead circular size and teh tlabel of teh turfs, their landmark markers aren't as prominent as teh robbery markers. And make their markers higher at the top". Turf markers stay quieter than robbery markers. [[70 Batches/2026-12-08 Night Turf Overhead Smaller and Higher|2026-12-08 Night Turf Overhead Smaller and Higher]]

## Marketplace heads, Sweet (2026-12-08 night)
- Faces: "For the civilians, I want the roblox animated faces (the one with meshes) from teh creator store. Apply this to the NPC clerks and cashiers and managers too"; "Get a vareity of them from teh head catalogs" (the Marketplace Heads category); "Also apply to the crew recruitments". Heads come from the catalog, varied, not one creator's series.
- Sweet: "sweet's animation is weird, find something else for him". [[70 Batches/2026-12-08 Night Marketplace Heads Civilians Workers Crew Sweet Moves|2026-12-08 Night Marketplace Heads Civilians Workers Crew Sweet Moves]]

## Grey arms, Roblox heads, ten finishers, optimisation (2026-12-08 late)
- "The clerks are bugged when robbed, tehir arms gets greyed, Fix this and find any related issues to it".
- Faces: "for teh animated faces of heads, I prefer they use the ones under roblox, they're mor eexpressive. Apply it to civilians, cops, criminals and whatnot". Roblox's own heads, everyone.
- "Create 10 more finishers, I want a vareity of finishers and esnure all finishers have their sound sync to teh aniamtion. Get creative with it, maybe someone willpost on tiktokt about it and make our game viral".
- "do heavy optimisation, my game was quite laggy when I playtested it". [[70 Batches/2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation|2026-12-08 Late Grey Arms Roblox Heads Ten Finishers Optimisation]]

## Overnight: finishers, first person, cuffs, turfs, cars, crew (2026-12-09)
- Finishers: "The stomp animation felt slow, atleasts make teh stomp strike fast. Not slowmo when it lands"; "I want more crawling finishers, add more"; "remove teh slow mo last hit, just return back to teh normal speed". Finishers run at clip speed.
- **First person:** "When I am in first person and do finisher, I don't see my character. Please consider first person actions in the future". Every scripted shot shows your own body ([[Camera Authority]]); check first person for any new action.
- Cuffs: "Make the transition from being handcuffed ot the busted screen smooth"; "Fix the handcuffed GUI puzzle look".
- Turfs: "spread out the turfs more, move some under the bridge, I think that's a good spot. Move the saboteurs". Cars: "Prevent cars from being in the air".
- Crew looks: "Each crew member needs to be unique and must not have the same accessories from other crew. Make it as accurate as possible while maintainig the roblox look. (seriously, stop using teh same glass and find a more appropiate glass)"; Big Smoke "more like videogame character counterpart".
- Crew combat: "Each crew member has their own sets of animation for holding rifles, pistols, melee and whatnot. for legendary characters, they also have their own custom animations. (ensure similar to their idle animaiton)"; "for legendary characters, they have their own special damages for teh weapons they use"; Kiryu "since he is a melee. make him fasteer".
- **Animation route:** "remake the last 10 finishers wiht our blender skill /animate-roblox-characters This will be our official route for aniamtion from now on". No route picker any more.
- Repo: "Yes push, from now on. You push every major change". [[90 Reference/Original Prompts/Tycoon/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Anims Legend Damage Kiryu|prompt]] [[70 Batches/2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage|2026-12-09 Overnight Stomp Crawl Finishers First Person Cuffs Turfs Cars Crew Looks Legend Damage]]

## AI combat (2026-12-09 afternoon)
- **AI fights must be lively:** "You need study and improve teh AI combat system, it feels sluggish, unresponsive and not chaotic enough"; "improve teh responsiveness of the combat between AI, find more ideas on how we can make teh ai combat feel more entertaining to watch". Between NPCs: no wind-up, everyone shoots, hit reactions, about 4 s a kill, strafing, lunges, no stacking, crew finishers, callouts, throwables. [[90 Reference/Original Prompts/Tycoon/2026-12-09 AI Combat Responsive Chaotic Entertaining|prompt]] [[70 Batches/2026-12-09 AI Combat Speed Movement Spectacle|2026-12-09 AI Combat Speed Movement Spectacle]]

## Sound (2026-12-09 evening)
- **Every sound designed:** "design a SFX for each sound in teh game stretching from GUI buttons, to fights to objects to crew to NPCs". Then "we will revamp the whole sound design in teh game. Change every single existing sound too. Use this repo too to enhance the sfx experience" (earshot). Pickers: "Mix", "Real world, punchy UI", voices "Police" and "Gangs", "earshot, shaped per gun", "Foley clicks, keep stingers", "Listening models", "City ambience" (footsteps kept).
- **Crew voices:** "for the crew members, use real voice lines from their fictional counterparts": refused (copyrighted clips, real actors' voices); picker "Original lines, own voices". [[90 Reference/Original Prompts/Tycoon/2026-12-09 Car Exit Logos Own Car Crew Robs Sound Pass VoiceStudio|prompt]] [[70 Batches/2026-12-09 Sound Overhaul earshot Voices|2026-12-09 Sound Overhaul earshot Voices]]

## Crew AI, outlines, voices out (2026-12-10)
- Voices: "Remove the voice line, they are hideous."
- Crew: "The crew member AI is kinda stupid"; "one of them totally disappeared despite me telling them to follow me"; "they need to be professional in Obbies and puzzles"; "the crew didn't even help me" (guards after the lasers); "if a crew can't fight, don't give them weapons"; "I just don't feel teh crew being useful especially when I am robbing places or having PVP with the police ... Overcome this."
- UI: "the health bar and overhead gUI isn't vertically centered on top"; "The manager at slowfoods had a humanoid viewer, hide teh label"; "add highlights to ... every Humanoid in teh game".
- Car: "teh car had no sound".
- Sound: "for sound, find from this https://github.com/WordPress/openverse.git Apply to all SFX, you are in charge of revamping teh whole sound effects and design of teh game" (picker "Also CC BY (credits list)"). [[70 Batches/2026-12-10 Openverse Sound Revamp|2026-12-10 Openverse Sound Revamp]] [[90 Reference/Original Prompts/Tycoon/2026-12-10 Remove Voices Openverse SFX Car Sound Crew AI Overheads Highlights|prompt]] [[70 Batches/2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines|2026-12-10 Crew AI Bodyguard Revive Commands Strip Outlines]]

## Crew bugs and the alarm (2026-12-10, later)
- "When i roll a crew, tehy already show at teh top left side"; "When I rob a register, I am stuck in a loop"; "When I aim at someone and click t, the crew just walks up and doesn't attack"; "Hide teh Crew HUD when you are in otehr menus"; "Please fix all these bugs and any possible bugs"; "Change the siren song when you rob". [[70 Batches/2026-12-10 Crew Strip Menus Register Loop Attack Order Alarm|2026-12-10 Crew Strip Menus Register Loop Attack Order Alarm]]

## Map atmosphere (2026-12-11)
- "For crimelife, I want to improve the map atmosphere. Watch this video and implement teh advice on to our map, I want teh map to feel realism and lively" (the YorusDevs realism video). Pickers: "Real walls, keep the colours"; lively extras "Dust and leaves in wind", "More street props", "Birds and steam", "Rain as a switch"; "Dry, a few puddles". Studio: "wait until it stops by itself (since another claude session is using it), then you do your task. I won't be around as I want to sleep". [[90 Reference/Original Prompts/Tycoon/2026-12-11 Map Atmosphere Realism Lively|prompt]] [[70 Batches/2026-12-11 Map Atmosphere Realism Lively|2026-12-11 Map Atmosphere Realism Lively]]

## Driving polish (2026-12-11)
- "Improve the driving system of the vehicle in the game. add new features that could help polish the vehicle system such as respawning the car, balancing the car when it's not upright, more stable in the ground, doesn't get jumpy, etc. Also add animations for driving and such. No questions for this prompt, you do all the judgement, research across online to see what makes a good chassis for roblox and implement it." No pickers; saving not given. [[70 Batches/2026-12-11 Driving Polish Reset Self-Righting Drive Animations|2026-12-11 Driving Polish Reset Self-Righting Drive Animations]]

## Creator Store props, z-fighting, day and night (2026-12-11)
- "The objects you put around the town, ensure to find from creator store, not create it yourself. Also remove the flower pots decoration, I don't like that"; "I notice z-fighting in the map, fix that and ensure it never happens again in the future"; "add a day and night cycle with a GUI of it at the same row as the roblox menu". Pickers: "Pigeons, Puddles, Kerb props too"; "Living sky"; "24 min, short night"; "Stop Play now"; the other session: "Message it to coordinate". [[90 Reference/Original Prompts/Tycoon/2026-12-11 Creator Store Props Z-Fighting Day Night|prompt]] [[70 Batches/2026-12-11 Creator Store Props Z-Fighting Day Night|2026-12-11 Creator Store Props Z-Fighting Day Night]]

## Ryder, street doubles, alarm, under a car, crew teleport, driving, carry (2026-12-11, later)
- "Rework Ryder's idle animation and idk if it's me or not but I didn't see Ryder's running and jumping animation"; "duplicate variants of the same street objects such as the fire hydrant, stick with the original low poly designs. Apply this to all the street objects that has a second variant"; "I don't like the robbery alarm background noise"; "Sometimes when I get run over by a car and I am underneath it, I get stuck"; "when my crew is robbing something, they still teleport to me while playing their robbing animation which is awkward"; "Driving animation looks awkward, take inspo from OBT's driving animation"; "Add a carry objects animation (for carrying illegal supplies)". Pickers: "Crimelife Map"; "A different, softer loop"; "The OBT way"; Ryder all four (jump + fall for all crew, new idle, new run, new walk). [[90 Reference/Original Prompts/Tycoon/2026-12-11 Ryder Street Variants Alarm Car Stuck Crew Teleport Driving Carry|prompt]] [[70 Batches/2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry|2026-12-11 Ryder Crew Jumps Street Originals Soft Alarm Car Unstick OBT Driving Carry]]

## Robbery playtest, free cursor, new skills (2026-12-16)
- "I want you polish up the robbery places, I notice that my crew won't attack ready made polices that are in the new station place"; "I need you to assign an agent that will play test and try to break the robbery systems, you will review and overcome them and then play test it again to ensure it's been fixed. I believe the robbery places have alot of bugs right now. Do one by one for each ofthem" (pickers: crew fights guards "When they fight you"; agent "Sonnet 5.5"; "Yes, save after each place").
- New skills to try: roblox-trailer, roblox-vfx, roblox-game-pipeline, roblox-ui-maker, studify, roblox-game-score installed; picked roblox-game-pipeline, roblox-vfx, roblox-ui-maker: "I don't want stud style".
- **Free cursor, every module:** "ensure the cursor is always a free cursor when there's a frame GUI on the screen while you are equiping a weapon so your screen is not stuck on your camera. Apply this to future modukes (save to memory)". [[GUI Rules]]
- The News Station roof: "There's a ladder that you can go to teh end of teh news station that leads you up". [[70 Batches/2026-12-16 Robbery Places Playtest and Polish|2026-12-16 Robbery Places Playtest and Polish]] [[90 Reference/Original Prompts/Tycoon/2026-12-16 Robbery Places Polish Playtest Agent New Skills|prompt]]

## Realistic injuries, injury clips, throwables (2026-12-17)
- "For crimelife, I want to add more realism. Analyse and study those ragdoll games wehre they simulate real injuries with pruple blood. Apply those realistic ragdoll engine to our NPCs (enemies, polices and civilians). Limbs can also be cut with teh right melee weapons, and you see can see gunshot wounds on the people you shoot, tehir aniamted faces also react to it too." Pickers in [[Weapon and Combat Decisions]]; "Apply for finishers too." [[Injuries and Gore]]
- "Add any injured animation to ensure the injury transition becomes seamless and consider situations where you cut their hands that holds weapons or both legs where they can' twalk and all that. Get creatove and explore possibilities, then create aniamtions for that"
- "Also along the way, improve teh VFX for the projectile warning, the player should be flinged from teh explosion while ragdolled, use a low poly grenade or molotov from creator store but if you can't find, scult using sculta". Props the store lacks: Sculta ([[Design and Asset Workflow]]). [[70 Batches/2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables|2026-12-17 Realistic Injuries Purple Gore Injury Clips Throwables]] [[90 Reference/Original Prompts/Tycoon/2026-12-17 Realistic Injuries Purple Blood Limb Loss Wound Faces|prompt]]

## Limbs, decapitation, bruises, equip clips, optimisation (2026-12-17 night)
- "The limb system need to be more realistic, you can also decapitate teh head by slicing off the head or shotgun on the head. Add bruises to teh game as well (from strong hits like melee or finishers or crashed by a car). Also when teh body gets too much bullet at once, you can have a chance to shoot of the limb (like real life)." [[Injuries and Gore]]
- "Also tehre needs to be an equiping and dequiping animation, the weapons just slide in and out as of now" [[Weapons and Blaster]]
- "After you are done with this, do heavy optimisation as I notice the game became laggier. Also ask me questions now if you have as I want to sleep now" Picks in [[Enemy and World Decisions]]: code and effects first, lower effects on phones, fewer NPCs far away; lag felt in big fights; Claude saves after each part. [[70 Batches/2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation|2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation]] [[90 Reference/Original Prompts/Tycoon/2026-12-17 Realistic Limbs Decapitation Bruises Equip Clips Optimisation|prompt]]

## Gore sensitivity, gore sounds, combat audio (2026-12-17, later)
- "The gore system is not sensitive enough, I meant by the limbs doesn't come off easily, teh decapitation is quite rare and you have to aim it precisely to get it. Also I need gore sounds to each type of hit and their injury sounds. Also do this:" (a combat sound overhaul brief, in the prompt). Picks: "Generous", "Real recorded voices", "Punchy, not gross", "Sliders on the player card". [[Injuries and Gore]] [[Audio]]
- "You can also use sounds from creator store too if there's better sounds" (only Roblox's licensed libraries are taken: [[Weapon and Combat Decisions]]). [[70 Batches/2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul|2026-12-17 Gore Sensitivity Gore Sounds Combat Audio Overhaul]]

## Fight lag (2026-12-17, evening)
- "The game was very laggy when we had fights and gun fights". Picks: "Studio Play on the Mac"; "Choppy the whole fight", "Freezes at moments"; "After today's batches"; "Code first, keep the look (Recommended)", "Lighter effects in big fights". OBT Studio: "Leave OBT alone"; CrimeLife Studio: "I'll restart CrimeLife Studio now". [[70 Batches/2026-12-17 Fight Lag Camera Gaps Impact Cap|2026-12-17 Fight Lag Camera Gaps Impact Cap]]

## Combat camera (2026-12-17, latest)
- "I want you to overhaul the combat camera feedback system so that the camera dynamically reacts to combat alongside the sound design." Key lines: "Avoid using one generic camera shake for everything"; "A successful hit should feel substantially more impactful"; "Avoid excessive FOV pulsing"; "Do not trigger camera shake independently from the actual gameplay event if the corresponding event can be shared"; "Do not sacrifice aiming precision, player control, visibility, or responsiveness for cinematic effects." Picks: "Punchy, aim stays easy", "Kick, then mostly recover", extras "Shake slider, Melee hit-stop, FOV punches, Damage screen effects". [[Camera Authority]] [[Weapons and Blaster]] [[Melee]]

## Robbery AI, crew bag limit, crew feuds, physics (2026-12-17, night)
- "There were alot of inconsistencies to teh robbery, you still need to continuously imrpove the AI system of the enemeis and the crew, there. Also set a limit to duffelbag size for crew, however you can upgrade their duffelsize by gaempass. Also I need you to add more ideas and sharpen the crew system. Especially what happens when a crew engages with another crew". Picks: "By rarity, x2 pass", "Feud on any hit", all four extras ("Standoff and callouts", "Smarter crew fights", "Bag stakes", "Retreat and rewards"), "Playtest agent, you save". [[Crew]]
- "Also please do ensure the physics in teh game line up, have an agent study all teh physics in the game, report what's wrong and seems unlogical such as objects floating liike duffelbags, ect. Then fix it."
- "I am going out now so now questions for this pormpt" (no pickers; carry on to the end). [[70 Batches/2026-12-17 Robbery AI Crew Bag Limit Crew Feuds|2026-12-17 Robbery AI Crew Bag Limit Crew Feuds]]

## Bug round, casino lift, crew roles, optimisation (2026-12-18)
- "Duffel bag is small"; "Bullet shot decals float on face and body, I want it ON teh surface of the body"; "When I die, teh player just hangs rather than ragdoll to teh ground"; "my bullets would land on my crew which tends to block the fight, make my bullets noclip to the crew".
- "The elevator on the casino is filled with gaps and holes, i need it in a clean build. Use sculta to model teh elevator using ethe xisiting elevator" (picker "Both cabs, one design").
- "When npc dies in an exploding car, make their limbs all detached using our gore system" (picker "In the car + its blast"); "Hide my crew whenever I am in a dialogue menu" (picker "Every crew + strip"); "We don't need crew drivers, change their traits to something else" (picker "Fit each one"); "for casino's hack, reduce 30 seconds to 15 seconds".
- "Reserahc how open worlds and GTA like games ted to optimsie theeir games, and how roblox otpimised their heavy open words and apply to thsi game. it gets laggy when you have fights" (pickers: all four measures). [[70 Batches/2026-12-18 Bug Round Lift Crew Roles Optimisation|2026-12-18 Bug Round Lift Crew Roles Optimisation]]

## Neon night, admin night, far z-fighting (2026-12-18, night)
- "Research how neon vibrant nights look like" (three references); the brief "NIGHTLIFE AMBIENCE REVAMP — NEON CITY ATMOSPHERE": a deep purple / indigo sky, "Do not let the entire map become purple", roads readable, warm windows that vary, landmarks, controlled bloom, "**DO NOT BUILD NEW LIGHTS.**", "Do not break or compromise daytime visuals", no duplicated lighting controllers, no heavy per-frame work, "Do not make unrelated gameplay, UI, map, or mechanical changes" (pickers "Mix: neon landmarks + lit windows", "Purple glow on the living sky", later "Mix everywhere, kept loaded").
- "Ensure tehre's a night toggle in admin for testing purposes" (picker "Jump to midnight only").
- "I notice the buildings have some z-fighting" (mid-batch). [[70 Batches/2026-12-18 Neon Night Ambience Revamp|2026-12-18 Neon Night Ambience Revamp]]

## Bug round, tackle, cuffs, carry, crew passive, viewmodels, car doors (2026-12-19)
- "Fix the part wehre when I hold an item, tehre's liek a new slot on my loadout. Also I can't equip guns or weapons when I am holding an item" (picker "Set it down, gun out"); "I don't see tyres when I buy new rims"; "Gore system still apply to corpse"; "they would no clip and drop to bewlo teh world"; "in first person and do a finisher, my player is facing teh camera"; "prioritise highlighst for criminals, police, crew and player" (picker "Civilians first, then the farthest").
- "police tackling a player down and arrest, they have a chance" (picker "Fleeing at 1-2 stars, 30%"); "a cutscene ... grab ypur hands and put on a handcuffs, with a close up of your face and teh polce hbehind you" (picker "Every arrest, about 3 s").
- "animation for when a player tries to carry each supplying objects" (picker "Own pick-up + own hold each"); "a police set ... walk without a gun (when in passive mode) and only draw out their guns when they need to (same for security)" (picker "Own full set via the skill").
- "each crew member for a passive mode where tehy don't use guns" (pickers "Own calm walk for every member", "Mirror you + any threat"); "Fix all teh viewmodel animation for all weapons" (picker "Audit every weapon, you judge"); "open doors and get in and get out from teh vehicles" (picker "Cut real front doors that swing"). [[70 Batches/2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors|2026-12-19 Bug Round Tackle Cuffs Carry Crew Passive Car Doors]]

## Anime VFX for every interaction (2026-12-21)
- "I want you to study this video, https://www.youtube.com/watch?v=DKJsMwCeQRM /watch-youtube Study on how to create VFX for our game"; "study and analyse our game in a deep manner. Take note for each particles, and vfx needed in our game, get 3d vfx from creator store and combine with our handmade vfx that we create. I was thinking more of like anime VFX for our game so every interaction feels chaotic and immersive. Create each individually vfx for each interaction. and then import to our game."
- Pickers: "Wait for Unreal"; all four areas; "Max chaos, phones scaled"; "Store base, ours on top". [[70 Batches/2026-12-21 Anime VFX Study and Plan|2026-12-21 Anime VFX Study and Plan]] [[90 Reference/Original Prompts/Tycoon/2026-12-21 Anime VFX Study Unreal Niagara|prompt]]

## Anime VFX build (2026-12-21)
- "Done, I installed Unreal"; "If Unreal has a problem, jsut solve it for me and run it as I want to sleep". Pickers: "All 110, to the end"; "Leave it open" (the OBT Studio); "Yes, save after each section"; "Yes, run it" (Unreal windows). [[70 Batches/2026-12-21 Anime VFX Built Unreal|2026-12-21 Anime VFX Built Unreal]] [[90 Reference/Original Prompts/Tycoon/2026-12-21 Anime VFX Build Unreal Installed|prompt]]

## Anime VFX round 3 (2026-12-21, later)
- "continue the hook, also I want a combination with the creator store packs. Also give a VFX for unboxing crates and gore system too. Also I need fire and explosion vfx much bigger. Also VFx for robbery too"; mid-batch: "Also, ensure all VFX and particles fade in and out. Keep it optimised." Pickers: "About 2.5x"; "Store layers under ours"; "Charge, burst, beam"; "Yes, save each section". [[70 Batches/2026-12-21 Anime VFX Store Mix Bigger Fire Gore Crates Robbery Fades|2026-12-21 Anime VFX Store Mix Bigger Fire Gore Crates Robbery Fades]] [[90 Reference/Original Prompts/Tycoon/2026-12-21 Anime VFX Hooks Store Mix Crates Gore Bigger Fire Robbery|prompt]]

## Sprint and roll VFX (2026-12-21)
- "Give a sprinting VFX, replace the trail. Same as rolling as well. No questions for this prompt, go". [[70 Batches/2026-12-21 Sprint Wake and Roll Swirl VFX|2026-12-21 Sprint Wake and Roll Swirl VFX]] [[90 Reference/Original Prompts/Tycoon/2026-12-21 Sprint and Roll VFX Replace Trail|prompt]]
- "No, add that puff back." (the sprint and roll dust puffs; the new wake and swirl stay) [[70 Batches/2026-12-21 Sprint Wake and Roll Swirl VFX|2026-12-21 Sprint Wake and Roll Swirl VFX]] [[90 Reference/Original Prompts/Tycoon/2026-12-21 Sprint and Roll Puff Back|prompt]]



## Torso lines, world hazards, crate, finishers (2026-12-21, evening)
- "attach it from his whole torso, no this legs, leav ethe dust from his legs and mak eteh dust small"; "Add VFX for rolling as well"; "Add VFX during the transition to crawl"; "the land marks on it would float midair, I want it to stick on the ground"; "water coming out of the ground when you knock or shoot over a fire hydraulant, or an explosion when you shoot a petrol station"; "Add Sounds to fire raging"; the crate: "it sucks so much air particles with anime lines in the background and a huge festive eplosion depending on rarity"; "Add VFX for finishers". Pickers: "Hurts + pump wrecked 60 s"; "Geyser 8 s, launches people"; "Each move its own effect". [[70 Batches/2026-12-21 Torso Wind Roll Crawl Hydrant Petrol Fire Sound Crate Finisher VFX|2026-12-21 Torso Wind Roll Crawl Hydrant Petrol Fire Sound Crate Finisher VFX]] [[90 Reference/Original Prompts/Tycoon/2026-12-21 Torso Wind Roll Crawl Ground Marks Hydrant Petrol Fire Sound Crate Suck Finishers|prompt]]

## Straight lines, crouch, roll, water, 3D, HD (2026-12-21, late)
- "When i sprint, the lines need to be stright and not side ways unless the player is moving side ways"; "I don't see the vfx lines when the player swiftly crouches"; "I don'T see any swirl roll, I want it liek this" (a clip); "I was expecting water vfx to be more like this" (a toon-water Blender tutorial); "Not every VFX has to be in image forms, you can use blender or sculta to make 3d vfx as well (you decide where to add on top of them)"; "VFX are not HD which I susoect taht you enlarge it causing low resolution, fix this for all vfx taht you creaed especially the large VFX"; mid-batch: "I am also expecting more variety of 3d explosion FX likee this" (three images). Picks: "Crouch out of a sprint", "Own look per source", "White wind lines", "Big ones HD + 3D, small crisp". [[70 Batches/2026-12-21 Straight Lines Skid Roll Fix 3D Water Explosions HD|2026-12-21 Straight Lines Skid Roll Fix 3D Water Explosions HD]] [[90 Reference/Original Prompts/Tycoon/2026-12-21 Straight Sprint Lines Crouch Roll Reference Water Splash 3D VFX HD Explosions|prompt]]

## Carjack, realistic car entry, NPC car damage, deep thuds (2026-12-21, night)
- "The rolling feels not hd, I want 3 effects for this" (a clip, the dash swapped for a roll); "The sprinting aniamtion doesn't have the lines start from the back of the torso" (a photo); "Add animation where we can steal cars by pulling out the driver and get into teh car. Also make crew members have the animation to enter the vehcile and exit."; "The animation to enter vehicle is not like OBT, I want a more realistic approach to this. Apply the same for crew (shared animation)"; "Grneades or shots from criminals doens7 Taffect vehicles which should"; "The sound design just doesn't feel impactful enough ... I need something more bassy and deep with thud sounds for gun system and hurting player". Picks: "Out of the torso's back", "Traffic + police, +1 star", "Cut rear doors too", "Deep punch". [[70 Batches/2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage|2026-12-22 Carjack Realistic Car Entry Rear Doors Roll HD Deep Thuds NPC Car Damage]] [[90 Reference/Original Prompts/Tycoon/2026-12-21 Roll Three HD Effects Torso Lines Carjack Realistic Car Entry Crew NPC Car Damage Deep Sounds|prompt]]

## The tycoon while building is on hold (2026-12-22, evening)
- "Don't build in the studio yet, remember that I still don't have the buildings yet." Nothing in Studio, no graybox either, until the developer says go. [[Tycoon Plan]]
- "breakdown the plan, and brainstorm a more detailed conncetion and flow. I also want you tp consider end game players and how can they retain their fun" (2026-12-22). [[How It All Connects]] [[Endgame Plan]]
- Picks: each room makes one thing for the city; Crime Spree as the endgame, small after the first Go Bigger; only the pot is lost; a boss style at each late reset; help friends first, families later. [[CrimeLife Tycoon Decisions]]

## The comic GUI (2026-12-23)
- **The look can change:** "I am expecting you to revamp the GUI and 3d effect GUI look. You don't necessarily have to keep the initial looks, you can change the style if it's more immersive and engaging to look at". Method: the YorusDevs video (concept picture first, then layered pieces and staged motion), Nano Banana 2.1 in Google Flow. [[90 Reference/Original Prompts/Tycoon/2026-12-23 GUI Revamp From The YorusDevs Video|prompt]]
- Picks: **Comic 3**; tilted pages that lean with the mouse + a real 3D object on a painted stage, phones flat; crate odds as a list; every screen in stages, **Crates first and stop for approval in game**; new art may be uploaded (slowly) and the local place saved, backup first, never published.

## Player text and content
- No dash as punctuation in player text (OBT rule, 2026-10-25, carried over). [[Player-Facing Text]]
- Keep blood non-realistic; ask before anything that could raise the maturity label. [[Content Maturity Rules]] (2026-12-17: stylised purple gore on NPCs chosen, with a Gore setting.)

## Corrections the developer had to make (never repeat these)
- **2026-12-02: crates vanished in every Studio test** (PolicyService restricts paid random items in Studio; the crate gate hid them): test the game as a player sees it after any monetisation or policy change. [[2026-12-02 Crates Thug Facing Guard Baton Finishers]]
| Date | What went wrong | The developer's words |
|---|---|---|
| 2026-12-21 | Removed the sprint and roll dust puffs when asked to "replace the trail" (no trail exists on the player) | "No, add that puff back." |
| 2026-12-18 night | The 2026-12-11 z-fight fix stepped faces only 0.06 apart; building slabs and trims still flickered from afar | "I notice the buildings have some z-fighting" |
| 2026-12-11 | Kerb props, puddles and pigeons were built from parts, and flower pots placed | "The objects you put around the town, ensure to find from creator store, not create it yourself. Also remove the flower pots decoration, I don't like that" |
| 2026-12-11 | The imported map z-fought in many places | "I notice z-fighting in the map, fix that and ensure it never happens again in the future" |
| 2026-12-08 night | Civilian faces were the crew's heads, not a variety from the catalog | "When I say 3dfaces, I meant by heads under the marketplace from here. Get a vareity of them from teh head catalogs" |
| 2026-12-08 night | Sweet floated on his toes when he walked | "sweet's animation is weird, find something else for him" |
| 2026-12-08 | Held props sat at the wrong angle in the hand | "it's not placed properly at teh right orientation of the hand" |
| 2026-12-08 | The phone clips bent the legs and twisted the hands | "the legs are so weird and the hands orientation isn't correct" |
| 2026-12-08 evening | Kazuma had no effects and never threw a punch | "when I got Kazuma, I didn't see any VFX and he wasn't doing any fighting animation. Please fix this and check if other characters face this problem" |
| 2026-12-08 evening | The crew menu was a wall of text buttons | "It looks very cluttered" |
| 2026-12-03 | The death cause went in the sentence under the banner, the banner stayed a word, no roast lines | "I meant write teh cause of death in teh yellow banner and the ragebait lines below it" |
| 2026-12-03 | The arrests batch shipped officers firing at a cuffed suspect, police on a starless player and a puzzle with 0.05 to 0.09 s windows | "The surrounding police still try to shoot at me while I am handcuffed" / "I feel like the cuff minigame was undoable" |
| 2026-11-30 | New ATMs, registers, chip stacks, obby pads and glow markers added to the casino instead of wiring what was there | "WHY DO YOU HAVE TO ADD NEW ATMS WHEN THERES ALREADY AN ATM, STOP CREATING NEW OBJECST OMG I AM GETTING FRUSTRATED" |
| 2026-11-30 | Self-made or realistic gun meshes instead of low-poly Creator Store ones | "I said find low poly guns from the creator store, not create your own or find realistic mesh" |
| 2026-11-30 | Objects laid over objects | "please don't overlay objects with objecys" |
| 2026-11-30 | The same request revised several times | "train you more into working my game before you make more revisions over the same request" |
| 2026-11-21 | Every robbery reached 5 stars | "I don't find it realistic" |
| 2026-11-21 | Armed police walked through a lobby wall | "Another bug where I saw some armed polices walk through this wall" |
| 2026-11-20 | NPCs jittered, froze, lagged while chasing | "tehy jitter and lag a lot" / "as if they have high ping" |
| 2026-11-20 | The gacha was not visible in game | "I don't see the gatcha" |
| 2026-11-20 | Bank guards and police stood still in the air | "stuck in teh air and isn't moving" |
| 2026-11-20 | Mutual NPC priorities backfired | "allowing them to prioritise each other backfires" |
| 2026-11-17 | The builder pages assumed OBT knowledge | "the builder is a new builder and doesn't know what's outbreak tycoon so you need to explain" |

Related: [[Start Here]] · [[Rules MOC]] · [[Decisions MOC]] · [[Design and Asset Workflow]] · [[Batch Workflow]]

## Leaning lines, nitro, 3D cartoon VFX, hurt voices (2026-12-22)
- "when he sprints, he slants his body forward so there is that diagonal space": effects sit on the body as it is posed, not as it stands.
- "When an explosion happens, when it disappears, fade it out. and make it last longer". Fades everywhere: nothing switches off at once.
- "I really like the 3d cartoon-like vfx, find more situations around teh map that we can add more of it". The 3D cartoon look is wanted.
- "Remove the white lines from when you open the crate (The one on the screen)". No screen lines on crates.
- "Different hits have different sounds". Pickers: "Cartoon jets + burst"; all four VFX areas; "A voice per hit type"; "2x longer". [[70 Batches/2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices|2026-12-22 Leaning Lines Nitro 3D Cartoon VFX Hurt Voices]]

- "do their heads petrude out? It's very offputting". Nobody's head, hat or arm goes through a car. Every new body gets `Art/Cars/bake_headroom.luau` and `bake_windows.luau`.
- "use firearm (no melee) by breaking the window and lean you rcharacter from teh side and shoot, (same for your crew too)". Pickers: "Cabin fit"; "Driver one-handed, riders all"; "Pull gun smashes, aim leans"; "On their own in a fight".
- "I want the effects such as explosion, fire and all that to effect people and objects around them and in contact too". Every new blast or fire goes through `Vehicles.WorldBlast`.
- "The guns were moving like it's glitching. Also you have to consider first person view since players can weld in first person". Test every weapon feature in both views. [[70 Batches/2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings|2026-12-22 Cabin Fit Drive By Shooting Effects Hurt Surroundings]]

## Icons (2026-12-22 night)
- "I need icons that serve well with the new GUI look. I was thinking of icons similar to the style of our guns". Every new icon follows the gun style in candy colours.
- "try again but individually (one icon per photo) and use nano banana 3". Never a sheet of icons in one image.
- "Use a different account, not fallencreaper". Check which Google account Flow shows before making anything. [[70 Batches/2026-12-22 New GUI Icon Set Logo and Mascot|2026-12-22 New GUI Icon Set Logo and Mascot]]

## GUI overflow and clutter (2026-12-22 late night)
- "Fix the GUI in some areaswhere I notice that the text/icons would overflow the buttons or the text not being aligned vertically and horzintally. Also help declutter the menu as well." Check every label and icon against its button's face, and drop what repeats. [[70 Batches/2026-12-22 GUI Overflow Alignment and Menu Declutter|2026-12-22 GUI Overflow Alignment and Menu Declutter]]

## Police by car, smoke, strips (2026-12-22 evening)
- "When i say teh explosion vfx, I also meant the 2d particles and smoke that you made, fade that out as well". "Explosion VFX" means every layer, 2D and 3D.
- "That white strip lines when you shift on a vehicle, ensure it's on the vehicle and not floating above the vehcile". Every new body gets `Art/Cars/bake_strips.luau`.
- "Owned Vehciles are x3 more durable".
- "When Polices appear, make them drive up to you with a police car, not spawned out of nowhere". Nobody appears out of nowhere: bring them in through a door or a car.
- "Also a bug where when you rob, that robbery place notification overlaps with the the robbery HUD". Check HUD pieces together, with everything showing and a gun out, on PC and phone. [[70 Batches/2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up|2026-12-23 Smoke Fade Boost Strips Tougher Cars Police Drive Up]]

## Gun prices (2026-12-24)
- "Yep" (gun prices follow the runs like the cars). Pickers: "Crate climbs too"; "10 levels, by run". Whatever cash buys keeps its weight in every run of the tycoon, and nothing bought with cash grows without end. [[70 Batches/2026-12-24 Gun Prices By Run|2026-12-24 Gun Prices By Run]]

## Crew at work, the first roll (2026-12-24)
- "the crew member doesn't stay in place when I ask him to work". An order holds until the player gives another one: through a rejoin, training, a loan and Go Bigger.
- "better give the player to roll his crew character in the begining instead of automatically giving him a character without that roll". What a player gets first, they open themselves. Pickers: "Right at the start"; "The crate's real odds". [[70 Batches/2026-12-24 Crew Stays At Work And First Roll|2026-12-24 Crew Stays At Work And First Roll]]
