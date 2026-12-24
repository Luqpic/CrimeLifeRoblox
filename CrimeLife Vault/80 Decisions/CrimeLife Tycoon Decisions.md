---
type: decision
tags: [decision, tycoon, merge, crimelife-tycoon]
updated: 2026-12-24
sources: ["[[2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]", ".superpowers/sdd/2026-11-17-known-issues-pass/progress.md", ".superpowers/sdd/2026-11-17-police-and-wanted/progress.md", "CrimeLifeRoblox/docs/superpowers/specs/2026-11-17-police-and-wanted-design.md", ".superpowers/sdd/2026-11-16-robbery-systems-into-city/progress.md", "CrimeLifeRoblox/CityMerge/phase3/classification.md", ".superpowers/sdd/2026-11-15-fps-systems-into-city/progress.md", "The developer's request and answers in the 2026-11-14 planning session", "CrimeLife Vault/90 Reference/Tycoon Market Research 2026-11.md", "CrimeLife Vault/90 Reference/Four Places Survey 2026-11-14.md"]
---

# CrimeLife Tycoon Decisions

The product calls for **CrimeLife Tycoon**: the game made by merging FPS System, Robbery System and the tycoon building into Crimelife City. Evidence: [[Tycoon Market Research 2026-11]] and [[Four Places Survey 2026-11-14]]. The design is `docs/superpowers/specs/2026-11-14-crimelife-tycoon-design.md`, approved by the developer on 2026-11-14 ("Approve design"). Build plans are written one phase at a time in `docs/superpowers/plans/`.

## 2026-12-24, midday: crew stays at work, the first member is rolled
[[70 Batches/2026-12-24 Crew Stays At Work And First Roll|2026-12-24 Crew Stays At Work And First Roll]]. Systems: [[Tycoon]], [[Crew]].
- **Picked by the developer:** the first roll comes **right at the start**, at **the crate's real odds** (replaces "any Common" of 2026-12-23).
- **Claude's calls, to confirm:**
  - *The car trip takes no worker:* whoever walks along comes, otherwise the player drives alone.
  - *One free first roll:* fire them, and the next one costs like any other.
  - *Go Bigger keeps the jobs:* a post bought again goes to whoever had it.
  - *A reviver who cannot reach you in 5 s is put beside you.*
  - *A new weapon keeps the bag* on the member's back.

## 2026-12-24: gun prices follow the runs
[[70 Batches/2026-12-24 Gun Prices By Run|2026-12-24 Gun Prices By Run]]. Systems: [[Weapon Shop and Upgrades]], [[Economy and Cash]].
- **Picked by the developer:** the weapon crate climbs ("Crate climbs too": $300, 20 % more a paid roll, for good; replaces the plan's "stays $300"); upgrades have **ten levels, by run**, +5 damage each as before, saves above ten count as ten.
- **Claude's calls, to confirm:**
  - *Price tags* (only players who may not open paid crates pay them): the old price times 5 (Common), 60 (Rare), 600 (Epic), 4,000 (Legendary).
  - *Rolls paid before today* do not count: everybody starts at $300.
  - *Doubles* still pay 60 / 150 / 400 / 1,000 cash, always less than a roll.
  - *Go Bigger does not reset* the crate's price, as with recruits.

## 2026-12-23, evening: car prices approved, loopholes closed
[[70 Batches/2026-12-23 Tycoon Stress Test Car Prices Gold Bar|2026-12-23 Tycoon Stress Test Car Prices Gold Bar]]
- **Approved by the developer** ("yes use your car prices, and replace the gold bar from the bank vault"): the first two cars keep their price, every other one costs one to two minutes of the income at the end of its run.
- **Claude's calls, to confirm:**
  - *Which car in which run:* Pickup, Cruiser, Ridge Runner, Box Truck, Tow Truck, Cab in run 1; Ambulance, Crew Van, Coupe, Mobster in run 2; Executive Sedan, Limo, Armoured Truck, Night Runner in run 3. Cars already owned stay owned.
  - *A haul's minutes follow the loot:* two for $2,000, 20 s more per $1,000 past it, less below. Without it a single register paid as much as the Bank at high income, and every small trip paid two minutes again.
  - *One robbery is one job:* XP for the player and the crew once a robbery, not once a trip.
  - *Arrest loses the haul,* as death does.
  - *The shield ends* with the first robbery home or the 16th buy, whichever is first, and covers crews both ways. A new player can neither challenge nor be challenged and cannot hold a turf.
  - *Two players' challenges* pay cash and XP once in ten minutes.
  - *Supplies sold to the Illegal Supplier* pay by income too: 80 s for a $10,000 crate, never less than the $10,000.
  - *Hiring by name* (where paid crates are not allowed) climbs 20 % a time like the crate.
  - *Somebody else's empty car* on a drop is cleared after 15 s.

## 2026-12-23: run 1 built, picks and Claude's calls
[[70 Batches/2026-12-23 Tycoon Run 1|2026-12-23 Tycoon Run 1]]. System note: [[Tycoon]].
- **Picked by the developer:** **graybox rooms with old HQ props** now, the builder's rooms later (lifts "No building in Studio yet" of 2026-12-22); **T1, then all of run 1**; Claude saves the local file after each verified part; the first recruit is **any random Common**, not Ryder; new clips through the animation skill.
- **Claude's calls, to confirm:**
  - *Money:* income goes straight to Cash while you are on the plot, into the cash box while you are away, paid as you step back on. A crushed stolen car pays 20 s of income, at least $1,000. A robbery pays half on the spot; the rest at the press, topped up to 120 s of income. Dying on the way loses the rest.
  - *Buying:* from anywhere on your own plot, at the ghost or in BUILD. BUILD opens with the NEXT card or N. GO BIGGER asks twice.
  - *The opening:* the first recruit comes by cab; a hand-crushed part gives +50 % for 6 s; every loose part on the wreck has its own prompt; the NEXT card sits at the top while the level bar is hidden. A first recruit of another trade than Scrap makes $16 a second instead of $20.8 at two buys.
  - *Crew:* one tap on a post, the best free member suggested, COME WITH ME takes them along. The runner brings 20 s of heat every 240 s, 180 s with the van.
  - *Goods:* from the Radio Desk on, one per haul onto the emptiest shelf; two a shelf, four with the second shelves; one of each comes along by itself.
  - *Safety:* a new player neither takes nor deals damage from players, both ways.
  - *Go Bigger:* the rooms of run 1 come back whole for 35 s of income each, then SOON until run 2 is built.
  - *Phones:* the goods show one after another, not in a row.
- **Left for T3 or later:** buyer orders, crew trouble, gang attacks, friends as workers, healing at the Bar.

## 2026-12-22: the tycoon mechanism, picks and approved calls
Research and plan: [[Tycoon Mechanism]]. Full answers: [[2026-12-22 Tycoon Mechanism Research]].
- **Picked by the developer:**
  - The engine is **crew run stations**: work it by hand, put crew on it, loot from the city makes it pay more.
  - **Buying in the room** (a see-through ghost, one tap) **plus the BUILD menu.** Replaces "BUILD menu only" of 2026-11-17; the no floor pads rule stands.
  - **Half base, half city.** Replaces "The base earns a trickle; heists are the main income" of 2026-11-14.
  - The first action is **crushing scrap by hand**.
  - Crew have **one job at a time**: work, guard, or come with you.
  - At home: **rival gang attacks, buyer orders, crew trouble**. Police inspections not picked.
  - **First reset at 30 to 45 minutes**: money and rooms reset; crew, cars, guns and skins stay; income doubles; the next floor opens.
  - **Player raids after the first reset, opt in**, uncollected cash only. Narrows the 2026-11-14 raid call.
  - **About 10 hours** for the whole compound without Robux.
- **No building in Studio yet** (developer, 2026-12-22): "Don't build in the studio yet, remember that I still don't have the buildings yet." No graybox stand-in either; phase T1 starts on the developer's word.
- **Claude's calls, approved with the plan the same day ("Approve plan"):** the first trip is a parked car and SlowFoods comes at minute 8; the Bar moves into the first run; starting cash $0; a recruit crate that costs 20 % more each roll; a haul brought home pays at least two minutes of income; no damage from players before the first reset; the reset is called Go Bigger; a soft launch with runs 1 and 2 before the rest is built.

### The same evening: connections and the endgame
Details: [[How It All Connects]], [[Endgame Plan]].
- **Picked by the developer:** each room makes **one thing used in the city**; the endgame is a **Crime Spree** (chained jobs, one more rule each, a growing pot, stop or push on); a failed spree loses **the pot, never the base**; it opens **small after the first Go Bigger**; resets after run 5 **pick a boss style** (replaces the Kingpin rank); friends **help first, families later**; veterans show **trophies, boss look and title, a city records board** (crew looks at full stars not picked); update pace after launch **not known yet**.
- **Claude's calls, approved the same evening ("Yes, approve"):** the goods per room and that they work without buttons; the pot (1, 3, 6, 10, 15 minutes of income and so on); eight jobs and ten rules; the six style runs; twelve weeks chosen by the date; city cash in seconds of your income; nothing takes more than two minutes of income (police fine and crew challenge change); robberies reopen 4 to 10 minutes after the last robber leaves; no Robux for second chances, no streaks.

## 2026-12-07 night: real names, idles, Legendary abilities, crate hero, crew polish
[[70 Batches/2026-12-07 Night Real Names Idles Props Police Crew Polish|2026-12-07 Night Real Names Idles Props Police Crew Polish]]:
- **Picked by the developer:** real names for all 35 now, homage names later (this replaces the icons' "homage names, never the real names; no game characters"); the developer's 35 list; Marketplace clips plus Route C; all four polish areas; save after each verified part.
- **Keys kept, names changed:** saved rosters keep working and the homage rename is a data edit.
- **Agent 47 took Goldie's Legendary slot, Thomas Shelby Goldie's money** (double ATM, the 20 % share). The Boss's rally is gone; Arthur Morgan keeps the 15 % damage lift and gets Dead Eye.
- **Idles from Roblox's own packs** (they play in any experience); prop idles are Route C arm layers over them.
- **A calm member puts its gun away** after 1.5 s still and draws it the moment it moves or fights.
- **The hero step runs for a single roll or a ten with an Epic or better best;** a ten of Commons does not stop on the pedestal.
- **Tier stings from APM Music on the Creator Store** (free): Common `9039712090`, Rare `9039712094`, Epic `9045298695`, Legendary `9045751375`.
- **The stage card faces keep letters:** a ViewportFrame draws nothing in that SurfaceGui; the 3D character shows on the pedestal and in the reveal panel.
- **CrewFightGui steps aside for every menu**, not only the crew menu.
- **CrewFade:** only your own crew, only while it covers you on screen (a twelfth of your box), for you only; its plate hides with it.
- **The line-up lamps are key 1.4, top 2.2** (were 2.2 and 4: a white suit burnt out).

## 2026-12-07: the admin CREW tab, picks and Claude's calls to confirm
[[70 Batches/2026-12-07 Admin Character Preview|2026-12-07 Admin Character Preview]]:
- **Picked by the developer:** all 35 crew; a grid with a big viewer; the idle clip with drag; an owner-only GIVE to the player picked on PLAYERS.
- **The tab is CREW**, not CHARACTERS: the game's own word for them.
- **GIVE never mints cash:** at 5 stars it stays at 5, with no extra cash, unlike a crate roll.
- **One animated copy:** tiles stand still; the big copy goes when the panel closes.
- **PROFESSOR's tile name is 13 px**, under the 14 px floor, so the word doesn't break.

## 2026-12-07: the 10 icons, picks and Claude's calls to confirm
[[70 Batches/2026-12-07 Crew Icons|2026-12-07 Crew Icons]]:
- **Picked by the developer:** crew recruits; homage names, never the real character names; film and TV only (no game characters); Epic and Legendary reusing the built abilities; crate odds unchanged.
- **No actor likeness:** generic Avatar Shop faces; the look carries the icon.
- **Odds per character fall:** with the tier odds unchanged, each Legendary is 3/8 and each Epic 6/11 as likely as before.
- **Shared abilities stack, except the boss lift:** an icon and its original both act; the damage lift is one lift while any The Boss-type member is out.
- **Mayhem is melee only with the Crowbar** (the Baseball Bat is sold, so not a free default).
- **"Captain Jackdaw" is "Jackdaw"** (role "Pirate captain") so the slot card stays readable.

## 2026-12-07: crew B7 and the quests gone, Claude's calls to confirm
[[70 Batches/2026-12-07 Crew B7 Turfs Challenges Scrap Quests|2026-12-07 Crew B7 Turfs Challenges Scrap Quests]]:
- **Turfs:**
  - Only crews take turfs (not a player alone); a turf stays yours while you are away, until another player's crew takes it or you leave the server.
  - A crew inside a turf pauses its gang's respawns (the gang refills 5 at once; it could not be cleared otherwise).
- **Rewards:** renown is the rank (XP), not a new number.
- **New players:**
  - The first-score free weapon crate roll went with the quests; new players start with a free recruit only.
  - Everyone sees the how-to-play card once, existing players too.
- **Challenges:** a fight adds no heat, but police still chase a wanted player who walks into the ring.
- **Kept from the quest module:** `DialogModule` and `QuestResponsesGui` (the Illegal Supplier) and `GuideArrow` (map routes).

## 2026-12-06: the crew line-up, Claude's calls to confirm
[[70 Batches/2026-12-06 Crew Preview Line-Up|2026-12-06 Crew Preview Line-Up]]:
- **Empty and locked slots are empty marks** in the line; the sheet says how to fill or open them.
- **No number placard** (one suspect at a time); the sheet and < > carry the place.
- **Drag to turn dropped** in the line-up: a swipe moves along it.
- **The room is a Workspace model built in Edit** (Persistent), not built in code like the garage, so it shows in Edit and the tycoon swap is moving its `Center`.

## 2026-12-06: the 13 clip and robbery abilities, Claude's calls to confirm
The developer picked "Skill for all that move" and "With you at a robbery". Claude's calls ([[70 Batches/2026-12-06 Crew Ability Clips|2026-12-06 Crew Ability Clips]]):
- **Knockback by pivot steps** (a standing humanoid cancels a root velocity at once), stopping short of walls.
- **Goldie's "first ATM each time"** is once every 5 min while she is out.
- **Glitch only at the Casino and NewsStation** (the Bank has no tagged cameras and fires no `HeistEvents`); Professor finds the Bank by distance to its vault.
- **Rocket's news waits** until a chasing car really gives up.
- **All tuning numbers are first guesses**, in `CrewAbilities.TUNING`.

## 2026-12-06 night: the 25 characters (B6, no new clips), Claude's calls to confirm
The developer picked "B5 and B6" and "No new clips tonight". Claude's calls:
- **Looks recombine the civilians' catalog items** (already screened and loading), no crew look a civilian's shirt and pants pair, body scale for big and slim roles; portraits stay letters until the Google Flow images.
- **Traits are numbers:** Sparky's slow reload and Viper's from-behind bonus folded into damage, Tank Tina's shield into health; "Can't fight" is forced peaceful; "Pulls police aggro" draws police fire.
- **Live without clips:** Patch heal and one revive (15 s), The Boss 15 % damage lift and rally, Dozer and Echo drawing fire, Lou's police warning, Goldie 20 % of a banked job.
- **SOON:** the 13 abilities that need clips or robbery work (Brick, Glitch, Knuckles, Echo's decoy, Blaze, Viper, Professor, Tank Tina, Rocket, Ghost, Goldie's ATM, Titan, Whisper); the robbery strengths wait for "rob with me".
[[70 Batches/2026-12-06 Crew B6 Characters Looks Traits Abilities|2026-12-06 Crew B6 Characters Looks Traits Abilities]]

## 2026-12-06 night: training and levels (B5), Claude's calls to confirm
The developer picked away while training (one at a time), 2 min a level, $150 / $300 / $600 / $1,200 × the level, $60 a minute to finish and caps 20 / 25 / 30 / 40. Claude's calls:
- **Training lives in the crew menu**: the city has no base building to train in.
- **XP:** a kill 10 (any victim a crew model takes down), a banked robbery 40 to each member in an open city slot.
- **Stats:** +3 % health and damage a level past the first, +10 % a star past the first (a Legendary at 40 with 5 stars is × 2.57); B6's traits multiply on top.
- **Cost trade-offs are real:** Rookie trains at half price, The Boss at 1.5 ×.
- **No cancel;** firing a trainee ends it without a refund.
- **The Robux finish waits:** the product can't be created (scopes), and a purchase landing after the timer ends needs its own rule.
[[70 Batches/2026-12-06 Crew B5 Training and Upgrades|2026-12-06 Crew B5 Training and Upgrades]]

## 2026-12-06: the crew menu (B4), Claude's calls to confirm
The developer picked the fire refund (cash by rarity: 60 / 150 / 400 / 1,000, plus a bit per star), the hire prices (1,500 / 4,000 / 12,000 / 45,000), the four orders ("rob with me" later) and "create both" recruit key products (blocked on Assistant scopes). Claude's calls, to confirm:
- **Gear follows the trade-off.** Brick, Knuckles and Tank Tina carry melee only and default to the Crowbar (every player's starting weapon); Glitch carries guns only; the rest default to the template's M1911. The RPG is never crew gear (its rockets are a player's client script).
- **"A bit per star"** is a quarter of the base per star past the first (a 4-star Rare pays 262); a fired member's slot refills with the best free member.
- **Hold spot** is not saved across a rejoin (it falls back to Follow); slots 4 and 5 always guard the base.
- **Fights first "Gangs"** means the Criminal faction; **Stay out** starts nothing and does not fire back.
- **Names** are filtered as public chat, 20 characters at most; **hiring** a character you already have adds a star at the same price.
[[70 Batches/2026-12-06 Crew B4 Crew Menu|2026-12-06 Crew B4 Crew Menu]]

## 2026-12-06: the roster and recruit crate (B3), Claude's calls to confirm
The developer picked the slot levels (5, 15), the slot prices ($15,000, $50,000) and the crate (the weapon crate's prices, odds and pity; its own keys). Claude's calls, to confirm:
- **One of each character.** A duplicate is a star (1 to 5). Past 5 stars it pays the weapon crate's duplicate cash, not crew tokens: tokens have no shop yet.
- **New recruits fill empty open slots** (best rarity, then stars); a better recruit never bumps a slotted one; swapping is B4's menu.
- **Skipped and pre-guide players** get slot 1 but no free recruit roll, as with the weapon roll.
- **Hire for cash** (players who may not buy random items) moves to B4 with the roster menu.
- **Stars have no combat effect** until B5's levels.
- **Admins:** give rolls, give keys and reset pity reach the recruit crate (a toggle); force the next roll stays weapons only.
[[70 Batches/2026-12-06 Crew B3 Roster and Recruit Crate|2026-12-06 Crew B3 Roster and Recruit Crate]]

## 2026-12-06: the first crew member (B2), Claude's calls to confirm
- A crew never fights or hurts a player until crew against crew is built (B7, turf zones and challenges).
- Police and a crew fight only while the crew's owner is wanted (the plan's "police treat crew as criminals" read as "when you are a criminal": a starless player's escort is left alone).
- Gangs fight a crew on sight (they attack players on sight anyway). Heist guards and crews ignore each other (a crew's shot cannot hurt a guard: `GuardsCleared` needs players).
- No fights from a car seat for now; a downed member is back at the owner's plot after 60 s (picker "about 60 s"); the Offender rig stands in until B6.
[[70 Batches/2026-12-06 Crew B2 One Follower|2026-12-06 Crew B2 One Follower]]

## 2026-12-03: the crew restructure (plan only)

Developer: "the main key selling point of our game that differentiates from other criminal vs police game is that you hire and upgrade your own criminal crew": 5 slots, a second gacha for 25 characters by rarity, training and upgrades in the tycoon, the crew using the rolled weapons, a loadout menu over the base (rename, level, target priority, swap, fire), fighting police and other players' crews, each character with trade-offs and strengths. "For this module, just plan out and brainstorm": [[Crew Roster Plan]] (its open questions become pickers when building starts). [[70 Batches/2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan|2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan]]

## 2026-11-30 (late): Phase 1, the first minute

[[2026-11-30 Phase 1 First Minute]]. The developer's picker answers: "Full map + minimap (Recommended)"; "Drawn from the real roads"; the map shows "Robberies + state", "Friends", "Quest givers + supplier" (street ATMs not); "Map line + world trail"; spawn: "They will spawn in their tycoon base which is teh blue baseplate (the tycoon will be built in teh future)"; "SlowFoods (Recommended)"; "Auto steps + route"; "One free crate roll"; "Nearest to SlowFoods first"; "Only with 0 stars (Recommended)"; "Wire them, off the map"; "Local file, Claude saves". Mid-batch: "For the minimap, please ensure to use the logos corresponding to teh overheadGUIs. Also for friends, use their profile picture." Claude's rulings (minimap is the map button, bottom left on desktop, armed players not protected on plots, name-plate tags, routes to the door markers, street ATM numbers, restricted accounts get 300 cash) are in the batch note with their costs.

## 2026-11-30: the genre study and the training workflow

The developer: "I feel like we need to train you more into working my game before you make more revisions over the same request. I need you to study Criminal Tycoon, Jailbreak and other CriminalxCop games ... Let's train you first before we add more features." Picker answers, quoted ([[2026-11-30 Genre Study and Training Workflow]]):
- Criminal Tycoon is **27 Interactive's** (the developer pasted roblox.com/games/14218711698). Also studied: "Mad City", "Emergency Hamburg", "Street PvP games" (Prison Life not picked). Sources: "Also YouTube gameplay". Depth: all four.
- **"Keep NPC-only police (Recommended)"**: the 2026-11-14 call stands after the study.
- **"Study it, plan it later"**: the base is studied; the plan puts it after the city loop. The 2026-11-17 parking stands.
- Objectives, all four: "Clear first minute", "A complete core loop", "Reasons to come back", "Playing with friends".
- "Vault + comparison page"; "Read-back you approve" (no Studio changes until the developer approves).
- The resulting study, gaps and proposed plan: [[Genre Study 2026-11]], [[CrimeLife Gap List]], [[CrimeLife Game Plan]]. **The plan is a proposal**: every item waits for its own pickers.
- **The read-back was approved**: "Approved" (developer, 2026-11-30). The study, [[Developer Statements]], [[Design and Asset Workflow]] and the plan's direction and order stand; each feature still gets its own pickers.

## 2026-11-18: the open items pass and the heist-layers final review

The developer asked to complete every open item and finish the heist-layers branch review; their picker answers are in the topic notes ([[Weapon and Combat Decisions]], [[Enemy and World Decisions]], [[Robbery Decisions]], [[Cosmetics and Monetisation Decisions]], [[UI and HUD Decisions]], [[Economy and Progression Decisions]], [[Vault and Documentation Decisions]]). Claude's rulings while building ([[2026-11-18 Open Items Pass]]):

- **Ruling: the seal eject never moves loot.** A heavy carry (gold bar, ripped ATM) held by a player the timer ejects is consumed, lobby carriers included: the spec's anti-goal "no payout that skips the getaway", and the vault climb is part of the Bank's getaway (final review I2). Cost if wrong: one condition to remove.
- **Ruling: the lockpick reach check sits in the shared `LockedDoor`,** so it also covers the SlowFoods, Gas2Go and NewsStation doors. Cost if wrong: a player who walks away from a door mid-lockpick restarts it.
- **Ruling: "real damage" for the wanted level is a server `HealthChanged` drop the player survives, or a Blaster `Tagged` hit without a ForceField.** A drop to 0 from full health reads as a self-reset (stars kept): no client can fake damage or clear its own stars. The Bank death pit marks the robber hurt first. Cost if wrong: a rare one-shot death keeps the stars.
- **Ruling: a squad that never saw the robber gets no target position** in the search window; it patrols around where it spawned. Cost if wrong: such squads find a robber who moved only by sight.
- **Ruling: third-person shots are cast from the head toward the crosshair hit point;** the tracer and flash start at the muzzle, and the server's 5-stud origin check is not loosened. Cost if wrong: near a wall corner a third-person shot hits what the head sees, not what the barrel touches.
- **Ruling: the server's arrival slack is 0.25 s** (was 0.1 in the first fix): phones first, a 250 ms hitch costs no honest shot; the idle burst stays at 3 shots at 600 rpm (12 before the batch). Cost if wrong: one number in `Blaster.Constants`.
- **Ruling: the chip confirm timeout ends only the "Buy for N?" question, never the 3D preview,** which the 2026-09-24 design kept on purpose. Cost if wrong: one condition.
- **Ruling: tasks ran in risk order with one Studio writer at a time:** police, the heist fix wave (the deposit-box lockpick was a money exploit), weapons, UI and saves, heist tests, then the gamepass and notification unification. Cost if wrong: none.

## 2026-11-17: heist signature layers

The developer's calls: approach A (one signature layer per location, built mostly from existing pieces) and the four layers as proposed; SlowFoods uses its storage room, the Bank layer goes in open space already in the Bank; "proceed until you finish" while away, so everything below is the controller's call unless marked. On 2026-11-18, mid-batch, the developer gave a standing instruction: **reuse assets already in the game (gold, money, props) instead of building from parts.** It is applied from Task 6 on; the earlier tasks were already clone-first. Evidence and numbers: [[2026-11-17 Heist Layers]].

Rulings the spec asked the developer to check (the developer has not confirmed them):
1. **The key opens the storage-room door at once and the safe;** others can still lockpick the door. Cost if wrong: one prompt.
2. **Layer cash rides in the bag over the cap** (`AddBonus`), since the 4000 SlowFoods cap would refuse any lump. Cost if wrong: the bag can read over its cap; the HUD handles it.
3. **Heavy loot outlives the timer and the supplier refuses it** (otherwise the supplier is a getaway-free cash-out). Cost if wrong: a carrier ejected by the timer still banks outside.
4. **Numbers:** safe 3000, ATM rip 9000, broadcast 6000 each, box cash 1500, gold bar 8000, carry speed 12, broadcast 45 s. Cost if wrong: Config lines.
5. **The broadcast pays every participant at the desk and pauses rather than resets** when the desk is left. Cost if wrong: one rule in `BroadcastDesk:Update`.
6. **Heavy-loot carriers count as robbing for the police** (`addActiveRobbery`). Cost if wrong: one registration.

Rulings made during the run (from `.superpowers/sdd/2026-11-17-heist-layers/progress.md`):
- **Execute on `main`,** as every CrimeLife batch: the developer's established practice, no worktree for a Studio place. Cost if wrong: none (nothing pushed).
- **Models:** Opus for Tasks 1 to 6 (shared contracts and Studio building), Sonnet for Task 7 and the task reviews, Opus for the final review (Fable was out of credits that day). Cost if wrong: spend.
- **The Manager flees out the front door** (escape point (150, 1.5, 1785)): the restaurant has no back or side exit (measured; Play pathfinding to every point behind it returned NoPath), and the spec assumed one. Cost if wrong: one marker to move if a back door is built.
- **The Manager's overhead is `Humanoid.DisplayName`** (`DisplayDistanceType` Subject), not a BillboardGui: engine-drawn, nothing to maintain. Cost if wrong: one BillboardGui to author if it clashes with the nameplate look.
- **Keep the `EquipService` carry guard:** the spec requires "cannot shoot" and Play showed a hotbar swap firing a gun during a carry. One server equip path; no cost found.
- **Keep the ATM rip refusing while the bag holds Gas2Go loot:** the same one-loot-kind rule as the barrels; it makes register bag against ATM carry a real choice. Cost if wrong: one `isBlocked` line.
- **The broadcast desk stands in the lobby corner (-674, 4.1, 1002.5),** about 16 studs from `MasterComputer` across the counter: behind the counter is furniture and `GuardPost2`'s spot. Cost if wrong: one model to move.
- **The carrier fix must leave the base obby exactly as before** (review of Task 6 rejected the pad nudge that changed it for everyone): carrier-only ledges via collision groups, shown only on carriers' clients, added until capped trials land 9 of 10 or better at every jump. The spec's anti-goal "base flow exactly as today" is binding. Cost if wrong: a small client script and two collision groups to maintain.
- **Implementer rulings kept:** Use Key and Rip Out ATM on key F (two E prompts on one part show only one under `OnePerButton`); Manager WalkSpeed 8 (from the catch arithmetic against player WalkSpeed 25); layer modules (`FleeingManager`, `ATMRipOut`, `BroadcastDesk`, `DepositBoxes`) are their own components for testability; hands-full gold drops at the box with the normal re-pickup prompt, usable by anyone; the deposit-box wall is built from parts because no suitable asset exists, while the gold bar reuses the HQ `GoldB` mesh.

## 2026-11-17: the compound floor plan

Recorded in [[2026-11-17 Compound Floor Plan]]; the layout is [[Compound Floor Plan]]. The developer is hiring a builder for the tycoon place and said to "ignore the old one". The reference screenshot is for inspiration: "don't replicate it exactly".

The developer's answers, quoted:
- Levels: "Option 1 but I want a terrace too" (ground + one upper floor + bunker, plus a terrace).
- 361 × 300: "Whole plot (blue base)".
- Rooms: "All of them (Recommended)" (every room from `docs/crimelife-hq-blueprint.html`).
- Yard: "Open hangout / spawn", "Training / fight pit".
- "And I need a 3d view of it."

Later the same day, quoted: "we won't be using buttons since we are reusing OBT's build mechanics" and "no need to do temporary caps as in buy this to remove that, just go with the flow, ensure to structure the build like that". So purchases come from the BUILD menu (no plot buttons or pads), and no purchase deletes or swaps another: each floor's ceiling slab is the next floor's floor, and there is no early fence. Then: "remember that the builder is a new builder and doesn't know what's outbreak tycoon so you need to explain". Builder-facing pages explain the BUILD menu from scratch and never assume knowledge of Outbreak Tycoon. On 2026-11-18: "I want the building to look more 'Modern' and industrial, not scrappy", so the base is modern industrial (the front company is "Southside Logistics").

Claude's rulings (not yet confirmed by the developer), each with its cost if wrong:
- **Ruling: Weapon Shop, Display Armory and Tailor move to the ground floor;** the old F3 rooms move to F2. Two floors cannot hold the old four. Cost if wrong: the builder swaps rooms between levels.
- **Ruling: F2 west (x 4–56, z 80–150) is a spare slot** with walls and floor only. Cost if wrong: one room to assign.
- **Ruling: three 16 × 16 corner towers plus one 60-tall Watchtower on a skybridge** replace the four corner towers. Cost if wrong: one more corner tower at the SE.
- **Ruling: the bunker sits under the west wing and the yard,** reached only by the core. Cost if wrong: the bunker moves; nothing above it changes.
- **Ruling: unlock order 0 to 8, prices unset.** Cost if wrong: reordering stages.


Recorded in [[2026-11-17 Known Issues Pass]]; the plan is `docs/superpowers/plans/2026-11-17-known-issues-pass.md`.

The developer's answers, quoted from the plan:
- `Workspace.HQ`: "Quarantine it".
- Weapon descriptions: "Yes, write them".
- Old city prompts: "CrimeLife face everywhere".
- On the tycoon: "Nevermind, skip the tycoon. I want to spend more time sharpening what's outside of the tycoon right now."

No word to save: Claude did not save the place this run; the file was written once mid-run (15:04, after Task 2), so Tasks 3, 4 and the fix wave are unsaved.

Claude's rulings (the controller's, each with its cost if wrong):
- **Ruling: baselines are city 258 / 258 / 0 plus the new cases, heist 620 / 1 (Zone only)**, because the plan's numbers predate police. Cost if wrong: none, a stricter bar.
- **Ruling: tag NewsWorker `Invulnerable`** as the plan says (consistent with clerks and cashiers, closes city XP farming); it keeps its `Witness` tag, so witnessed-hurt heat comes from guards only ([[Police and Wanted]]). Cost if wrong: one tag to remove.
- **Ruling: the stuck Thug gets no change.** It did not reproduce in a 185 s Play and every other spot breaks a placement rule; the Open Item stays with that measurement. Cost if wrong: one Thug may still snag on the east road end.
- **Ruling: the level-up popup overlap fix is Option A plus B1.** Desktop: the popup's top sits at the toast's bottom. Where the smaller viewport side is under 500: scaled about 0.71 into the gap left of the duffel. The plan required every pair clear at both sizes and B1 is the only phone option that keeps the level-up visible. Cost if wrong: an off-centre, smaller popup on phones.
- **Ruling: Task 4 includes the `WantedHud` star meter in the overlap pairs** (a HUD element on screen since police). Cost if wrong: a little more measuring.
- **Ruling: every NPC overhead stays**, the six crooked-cop quest givers' names included. Cost if wrong: none.
- **Ruling: no save by Claude this run;** the work lives in the open session until the developer saves (they saved once mid-run: see [[2026-11-17 Known Issues Pass]]). Cost if wrong: work lost if Studio closes.
- **Ruling: task reviews on Sonnet; the final whole-branch review was planned on Fable and ran on Opus** because Fable was out of usage credits. Cost if wrong: review depth.

## 2026-11-17: police and the wanted level

Recorded in [[2026-11-17 Police and Wanted]]; the system is [[Police and Wanted]]; the design is `docs/superpowers/specs/2026-11-17-police-and-wanted-design.md`.

The developer's answers, quoted exactly:
- Player role: "A criminal; givers go rogue".
- Heat from: "Heist alarms", "Shooting police", "Crimes in public" (not from attacking players).
- What police do: "Escalate in stars".
- Caught: "Die, lose the haul".
- Escape: "Break sight, then cool down".
- Banking while wanted: "No, you still have to escape".
- The shape: "when you rob the bigger robbery systems like Bank, and NewsStation, there's like security guards, and when you trigger the alarm, there's polices as well. Polices initially aren't there in the robbery buildings but appear once you start robbing. Security guards only exist in bank and newsstation. Armed Police appear when you have high wanted level".
- On the design: "Looks right, write the design. And apply it until the end as I will sleep now". No word on saving: Claude did not save the place that run (the developer's later save at 15:04 put the police work on disk).

Accepted with the playback: SlowFoods and Gas2Go alarms bring fewer police; police and gangs ignore each other; a server cap of about 24 officers.

Claude's calls in the design (section 5, open to correction): alarm levels Gas2Go 1, SlowFoods 1, NewsStation 2, Bank 3; +0.25 per police hit, +1 per kill; +0.5 for a witnessed NPC kill, +0.25 for hurting a heist civilian; witnesses are police, guards and heist civilians within 120 studs; seen within 150; 8 s per star unseen; squads 2 / 4 / 4+2 / 4+4 / 4+6 by stars, armed from 3; police leave when heat is 0; 3 NewsStation guards; police kills pay as any enemy; the givers become crooked cops (they keep their uniforms, no new art).

Claude's rulings during the build (from `.superpowers/sdd/2026-11-17-police-and-wanted/progress.md`; the developer has not confirmed them), each with its cost if wrong:
- **Ruling: hits on one officer within `HIT_MERGE_WINDOW` 0.1 s count once** (one blast or swing is one hit; a killing hit is hit plus kill, +1.25). Cost if wrong: heat per shotgun blast lower than per pellet.
- **Ruling: Bank alarm heat goes to participants at trigger time only;** latecomers through the gauntlet get none. Cost if wrong: a second robber unhunted.
- **Ruling: hurting a guard in a witness's sight is a public crime (+0.25):** guards are security. Cost if wrong: small extra heat.
- **Ruling: no `Damaged` from bleed ticks; events from a dead or departed attacker are ignored; the drain step is guarded by `pcall`.** Cost if wrong: bleed damage on police adds no extra heat.
- **Ruling (design section 9): a player in an active robbery counts as seen; a 20 s search window follows any heat rise before the drain; officers head to the believed position; each prefers its own squad's player.** The first run showed police spawn out of sight, so the 1-star robber drained at 8 s before the first officers arrived (34 s). Cost if wrong: escapes take about 20 s longer than the 8 s per star rule implied.
- **Ruling: the active-robbery bypass applies only inside the location's zones or within its `EscapeDistance` (horizontal) of the anchor;** beyond that the search window and drain apply (`Getaway:IsNear`). Cost if wrong: a robber lingering just outside 200 studs drains normally.
- **Ruling: `GuardDamage` at Bank and NewsStation = the police pistol's 12 per shot** (the 0 came over from the Robbery place). Superseded below. Cost if wrong: one number per Config.
- **Ruling: guards target only that robbery's participants and players with 1+ star,** not any visible player. Cost if wrong: a guard ignores a non-robber who attacks it while not wanted.
- **Ruling: witness rays ignore models tagged `Witness`; posted guards killed outside a session respawn at their post after 60 s.** Cost if wrong: none.
- **Ruling: `GuardDamage` 6 per shot at both locations** (Bank in the open about 24 hp/s, cover matters; one NewsStation guard about 6 hp/s). The 12 ruling made the Bank unplayable in the open (dead in 2.3 s). Cost if wrong: one number, tune in playtests.
- **Ruling: the Security givers' nameplates read `OFC. DOYLE` / `OFC. PIKE`, and the under-level line is "Not yet, kid. Earn a rep first."** ("GUARD" read honest). Cost if wrong: wording.
- **Ruling: the controller's read of the one-line diff and the six live nameplates stands as Task 5's re-review.** Cost if wrong: a wording slip.
- **Ruling: one fix wave after the final review.** The top-up stops a player's round at the first failed spawn search; a hurt victim is not its own witness; NPC shots cannot damage `Witness`-tagged NPCs (police crossfire could kill Bank guards and fire `GuardsCleared`); a squad above its target sheds officers (Armed first) when stars fall; `WantedService.set` ignores departed players; the stub-witness test is replaced by one that can fail. Cost if wrong: squads shrink faster than before when stars drop.
- **Ruling: a reset after banking clears the wanted level** (death clears heat, by the design); it stays and goes to [[Open Items]] for the developer. Cost if wrong: a cheap escape until decided.

## 2026-11-17: the tycoon is parked

- **The developer's call:** "Nevermind, skip the tycoon. I want to spend more time sharpening what's outside of the tycoon right now." Phases 4 to 6 wait; the phase 4 plan `docs/superpowers/plans/2026-11-17-plots-and-hq-template.md` is kept, not run.
- **Found before parking (2026-11-17, measured):** the city's `ServerStorage.HQ` is a complete copy of Test30.4's `Workspace.HQ`. 80 meshes used by 3,441 of its `MeshPart`s fail in the city with "Requester does not have permission for Asset": they are private uploads by another account, and access is granted to the Test30.4 experience, which the unpublished city file is not part of. The droppers, signs and buy buttons were never in `HQ`: they are the tycoon kit (Test30.4 `Workspace.Ace`; a larger copy in the city's `CityQuarantine.LooseTycoon`). Fix routes for the meshes are in the phase 4 plan's Task 2.
- The developer wants the exterior (fence, towers, porch with trees, roads) kept and fitted to the plate when the tycoon resumes: "modify them to the plot size but don't remove".

## 2026-11-15: the FPS port and the tycoon building

Made during the overnight run recorded in [[2026-11-15 FPS Systems Into City]]. Quoted text is the developer's own.

### The developer's calls
- **Saving at checkpoints.** "Yes, save at checkpoints": Claude may save `Crimelife city.rbxl` after each finished task that night; never publish. A one-night permission ([[Save and Publish Rules]]). The on-disk file was copied first to `Crimelife city BACKUP pre-cleanup 2026-08-20.rbxl`.
- **When the city differs from the FPS place:** "Fix it in the city and continue". The FPS place stays untouched.
- **Scope for the night:** "HQ in the city + FPS playable there". Later phases get plans only.
- **The HQ goes in by copy-paste.** "I'll copy-paste it now": Test30.4's window refused the local transfer, and the developer pasted `Workspace.HQ` into the city's `ServerStorage`.
- **How far to go:** "run until the very end ... everything is made according to plan and polished".
- They asked "where's the tycoon building?" and expected it in the city; it is phase 4 in the approved order, so a static preview was built on `Plot3` (below).

### Claude's calls
- **Crimelife City is the primary place; FPS System is frozen** as the reference the port was taken from. This follows the approved design (the developer chose the city as the merge target on 2026-11-14). [[Which Project This Is]].
- **Enemy placement rules:** each of the six points at least 180 studs from the spawn, 120 from every plot and from the tycoon preview, 130 from every quest giver, 60 from every other point and robbery building, on a road or footpath, not on the arm toward Plot3; weakest enemy nearest. Positions are provisional.
- **The preview stands on `Plot3`**, the plot nearest the city spawn (any plot would do; `PivotTo` moves it). `ServerStorage.HQ` stays as the untouched source for phases 4 and 5.
- **Fix the class, not the instance** for the client load-order race, and leave `PromptUiController` unchanged.

## Newest first (2026-11-14)

Under this heading, all made by the developer on 2026-11-14, by picking from offered options. Quoted text is the developer's own.

### The game
- **Why a new game:** OBT "isn't pulling a lot of players nowadays"; "this game was prominent back in 2021. Now it's 2026." CrimeLife Tycoon is "also a tycoon" but "more innovative and fun", "more into cartoonish and low poly unlike OBT".
- **What was fun in OBT, to carry over:** building up the base, fighting (PvE or PvP), playing with friends, unlocking gear and vehicles. All four were picked.
- **Feels closest to an open-city crime game**: a shared city with robberies and chases, the tycoon base as home and income.
- **Selling point: base plus open-city heists.** The base grows from what is stolen in the city.
- **One base per player at launch; a shared crew HQ comes later.**
- **Players can raid each other's bases**, only while the owner is online, with a cooldown.
- **Police are NPCs only.**
- **Combat is first-person with a third-person toggle.**
- **The tycoon earns income.** "There's some income made in this tycoon": the four money lines in `docs/crimelife-hq-blueprint.html`.

### The build
- **Base plots stand inside the shared city**, on the blue baseplates.
- **Six players per server**, "because there's 6 placeholder blue baseplates".
- **The tycoon building is `Workspace.HQ.Building` from Test30.4.** `HQ.V1` and `Ace` are left behind.
- **The city art is kept and lightened**, not restyled: duplicates out, streaming on, the heaviest models simplified.
- **Claude may remove the city's free-model scripts and duplicate buildings on its own judgement** and report afterwards.
- **The merge happens directly in `Crimelife city.rbxl`**, not in a copy.
- **The casino is a heist target with no betting.**

### How it is built (picked after the questions)
- **Heists feed the base by hauling loot home**: carry it to your HQ past police and rival players; it pays more there and supplies the money lines.
- **The tycoon is one data-driven service** with server-computed income that saves and earns while away, not the marketplace kit.
- **Buying can remove parts**: "the tycoon has parts that needs removal and what not (buy this and it will remove certai parts)". The catalog must carry each purchase's remove-list, read from the kit's buttons in `HQ.Building` before they are stripped (phase 4).
- **Reuse OBT's systems**: "you can just reuse some of the existing systems from OBT such as the build menu, ect." OBT is read, never edited; which systems and what changes in the port are in `docs/superpowers/specs/2026-11-14-crimelife-tycoon-design.md`.

- **Six players, two spare plots**: the city has eight blue plates; two stay empty.
- **The base yard shrinks to fit the 300 by 361 plate**; the blueprint's 360 by 360 plot gives way.
- **PvP in the city, bases safe**: plots are safe zones with owner-only doors until raids ship.
- **The base earns a trickle; heists are the main income.**

### Scope
- **First milestone: a playable merged build**, with no date. Spawn, shoot, rob and own a basic base in one place; new systems come after.
- **Monetization covers** gamepasses and skins as today, a season pass, and private servers. Paid base cosmetics were not picked.

## Open, raised by these calls

- With six players a server, raids and the later crew HQ have few targets. Accepted for now; revisit after playtests.
- Merging without a copy leaves no clean fallback inside Studio. A file copy made in Finder before the first cleanup costs nothing.
- Two calls in the design are Claude's and unconfirmed: one drivable car from OBT in the first milestone, and Moderate as the maturity target.

## 2026-11-15, phase 2b (hardening in the city)

The developer's call, quoted: "Run, save checkpoints". Claude saved `Crimelife city.rbxl` after each task whose review was clean, never published ([[Save and Publish Rules]]).

Claude's calls (the controller's rulings, from `.superpowers/sdd/2026-11-15-fps-hardening-in-city/progress.md`; the developer has not confirmed them):

- **A missing rate limit alone is OK plus a note, but `Shoot` rate of fire is a FIX.** 100 swings a second kill everything in reach and pay out (rule c). It is enforced on claimed timestamps (already bounded to the last second of server time) with a 10% margin under the interval. Cost if wrong: legit shots dropped under lag, unverifiable without a person shooting.
- **Rate state is keyed by player and weapon name, not by Tool.** The wording "per tool" was the defect: a fresh clone reset the limit. Cost if wrong: two copies of one weapon share a cooldown, which is the intent.
- **`SetLevelRequest` NaN is a FIX** (one line): NaN reached the save. Admin-only, so low stakes either way.
- **Accept and turn-in need the character within 30 studs of the giver** (`MAX_INTERACT_DISTANCE`, from the prompt distance of 10).
- **OK plus a note, no change:** re-slotting a held weapon leaves a second copy; a skin can be stored for an unowned weapon type; one burst after idle; out-of-range ray keys pass the canonical check and `ShotResolver` skips them.
- **A completion toast must not replay on restore.** Fix on the client with a server signal (player attribute `QuestsRestored`, set last by the hydrator); the smallest change that does not reorder the load. Cost if wrong: one more attribute.
- **Non-table quest data in a profile is repaired to `{}` in `hydrate`**, and `restore` gets tests for a lowered target, huge progress and a Completed entry: cheap data-loss prevention.
- **ScreenGuis flip to `Sibling` only where the paint order is measured equal.** Four flipped, six left `Global` ([[Open Items]]).
- **Created test modules count in the expected-difference list** of the closing checksum run; edits to a script that already carries `CityMergeDeviation` append to the attribute, never overwrite it.
- **26 empty files with leading-space names in `CityScripts/` are left alone.** A failed shell loop in Task 1 made them; the implementer's delete was blocked by a safety check, so the controller did not delete them on its behalf. They are hidden from git through `.git/info/exclude` and were reported to the developer. Cost if wrong: clutter only.
- **`Workspace.HQ` is left untouched.** It (58,277 descendants, 24 enabled scripts) appeared in the place during the run, was not added by any task and was the selected object in Studio. The controller saved with it present, because removing it is the developer's call. Cost if wrong: a heavier saved place until it is removed (`ServerStorage.HQ` still holds the source).
- **Work stays on `main`** (vault convention, the developer's standing consent for commits; not pushed).

## 2026-11-16, phase 3 (the four heists in the city)

The developer's words, quoted: "Plan phase 3" (the plan for this phase), "Run, save checkpoints" (run it; save `Crimelife city.rbxl` after each task whose review is clean; never publish; the Robbery and FPS places stay frozen) and "Both are open, go" (the city and the Robbery window were opened for the run). Claude saved at each clean checkpoint and never published ([[Save and Publish Rules]]).

Claude's calls (the Task 1 gate G1 to G12 in `CityMerge/phase3/classification.md`, then the controller's rulings, from `.superpowers/sdd/2026-11-16-robbery-systems-into-city/progress.md`; the developer has not confirmed them, and the batch note asks for review: [[2026-11-16 Robbery Systems Into City]]):

- **Ruling G1: the Bank vault goes underground** below its transformed spot, split from the lobby by containment (the top 40 studs below the lowest city geometry, reached only by the teleporter; the code calls it underground). Cost if wrong: the look differs; one `PivotTo` moves it.
- **Ruling G2 and G3: registration yaws and translations for all four locations.** Cost if wrong: under 0.25 stud.
- **Ruling G4: `CurrencySpec` retired** to `ServerStorage.CityQuarantine.RetiredSpecs`; the Robbery currency adapter and backends are left behind and a bridge writes `leaderstats.Cash` (one cash system). Cost if wrong: 11 cases out of the suite, and the Robbery save layer is not in the city.
- **Ruling G5: one cash display**, the city's `Custom Inventory.cashDisplay`; `CashClaimVFX` stops building `CashDisplay` and flies coins there. Cost if wrong: visual only.
- **Ruling G6: the Robbery `NotificationGui` is renamed `HeistNotificationGui`** and its stack moved clear of the city's. Cost if wrong: two notification styles remain on screen (they do: [[Open Items]]).
- **Ruling G7: add `MenuFovBlur.acquire`** to the city's copy. Cost if wrong: none.
- **Ruling G8: carry `UiButtonEffects`** (puzzle focus mode and button effects). Cost if wrong: none (no city copy exists; it is Heist-specific).
- **Ruling G9: tag every `ServerStorage.Weapons` Tool `Weapon`, with a city test guarding it.** Cost if wrong: melee can start a robbery.
- **Ruling G10: `HeistClient` stops re-enabling the Backpack core GUI** (two `SetCoreGuiEnabled` arguments become `false`). Cost if wrong: none in the city.
- **Ruling G11: `Illegal Supplier` moves with SlowFoods.** Cost if wrong: none.
- **Ruling G12: transform the three `openCFrame` literals in-script** (`SlowFoodsServer`, `Gas2GoServer`, `NewsStationServer`). Cost if wrong: they break if a location moves again; a later move must redo them.
- **Ruling: the unrequested `RunAll` edit is accepted** (`CurrencySpec` dropped from its list): the direct consequence of G4. Cost if wrong: none.
- **Ruling: the Bank keeps `EscapeDistance` 200** although only 5 of its 32 ring points are clear ground (the rule's threshold is 8): the ring only needs one reachable road exit, and Task 4 walked the Bank escape along a road to prove it. Cost if wrong: the Bank is harder to bank; tuned in playtests.
- **Ruling: the marker Folders became Models of the same name with `ModelStreamingMode = Persistent`:** no script path changed and both getaway readers read the same part. Cost if wrong: four small models always streamed.
- **Ruling: the character-removed case is a FIX carried into Task 5** (void the bag on `CharacterRemoving`, with a spec), not fixed in Task 4: no client can reach `LoadCharacter` without dying today, but a removed character should bank nothing. Cost if wrong: one extra hook.
- **FIX approved: `SubmitSupplierChoice` gets a reach check** (refuse unless the root is within 15 studs of `Illegal Supplier.Interaction`; the sale body moves into `Heist.Services.SupplierSale` with a spec): a client could sell 10,000 to 20,000 of supplies from 1,000 studs away. Cost if wrong: an honest seller just outside 15 studs is refused.
- **Ruling: also clear `SuppliesServer`'s carry state on `CharacterRemoving`:** the same principle, a removed character keeps nothing. Cost if wrong: a carried barrel lost on a server-side respawn.
- **Ruling: `GamepassManager` re-checks ownership with `pcall(UserOwnsGamePassAsync)` before caching** a purchase: a client-reported flag is not proof, and with the placeholder id `0` one accepted event grants the x4 duffel. Cost if wrong: one web call per purchase.
- **Ruling: the NewsStation safe enforces a minimum interval between a player's attempts** equal to the prompt's `HoldDuration` (8 s), because a prompt's hold is enforced on the client; with a spec. Cost if wrong: none for honest players.
- **Ruling: `LockpickStopRequested` is OK plus a note:** the client already holds every timing input.
- **Ruling, fix round 1: the purchase confirm clears the cached entry and retries** (up to 3 pcall'd `UserOwnsGamePassAsync` attempts 2 s apart; caches true on success, leaves nil otherwise so the next read re-queries; spec "cached false, then purchase confirmed -> owned"). The first ruling's premise was incomplete: a stale false right after a real purchase gave the buyer nothing for the session. Cost if wrong: one short retry loop per purchase.
- **Ruling: the vault update belongs to Task 6,** as the plan orders: the batch note and its commit satisfy the review's "batch rule" finding. Cost if wrong: none.
- **Ruling (plan): cooldowns follow the specs** (1200 and 600; "spec values win"); the developer reviewed the plan and said "Run, save checkpoints". Cost if wrong: SlowFoods and Gas2Go reopen after 20 and 10 minutes instead of 1.
- **Ruling, final review (Claude's call): one fix wave tags the Illegal Supplier and the clerk and cashier templates `Invulnerable`:** robbing them is the design, killing them for XP is a farm; the Bank guards stay damageable. Cost if wrong: clerks cannot be shot, which no heist step needs.
- **Ruling, final review (Claude's call): the four scripts use the city's `safePlayerAdded`** (`HeistServer`, `LocationServer`, `SuppliesServer`, `GamepassManager`). Cost if wrong: none.
- **Ruling, final review (Claude's call): `GamepassManager:PlayerOwnsGamepass` skips writing false over a cached true** (the deferred race). Cost if wrong: none.
## 2026-12-08: ten more characters, faces, VFX
- **The ten** (pickers: Claude picks, real names, 2 / 3 / 3 / 2, three healers): Nairobi, Sweet, Polly Gray, Mike Ehrmantraut, Catwoman, Poison Ivy, Goro Majima, Hans Gruber, Kiryu Kazuma, Lupin III. Healers are Nairobi (Common), Polly Gray (Rare, fast revive), Poison Ivy (Epic, Bloom). [[70 Batches/2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew|2026-12-08 Turf Look UGC Moves Grips Faces Blender VFX Ten Crew]]
- **Ruling (Claude's call): four of the ten reuse built abilities** (Mike the camera, Catwoman the stealth, Majima the dash, Gruber the vault code), as the Epic icons did. Cost if wrong: four new abilities later.
- ~~**Faces from one creator's series**~~ (superseded 2026-12-08 night: a variety from the Heads catalog, below) (unhoIygraiI's classic heads; Claude's call) so all 45 match the block bodies. Reactions per the picker: blink, frown, grin, wince, crate smile.
- **Ability VFX from Blender sheets through client-played markers** (pickers: all four groups). Ruling: the old engine visuals were removed when the markers went in, so nothing shows until the upload. Cost if wrong: a few blank effects while the upload waits.

## 2026-12-08 night: marketplace heads, Sweet's moves
- **Heads: a variety from the Marketplace Heads catalog** (the developer's screenshot: "Get a variety of them from the head catalogs"). Civilians and robbery workers get everyday faces, the crew expressive ones picked per character (women's faces for the six women); no head is in both (Claude's call, tested). [[70 Batches/2026-12-08 Night Marketplace Heads Civilians Workers Crew Sweet Moves|2026-12-08 Night Marketplace Heads Civilians Workers Crew Sweet Moves]]
- **Ruling (Claude's call): civilian heads by outfit style.** Lists `n` (anyone), `m`, `f`; style f draws a woman's face 70 %, m a man's 30 %, else `n`. Cost if wrong: a face that doesn't fit an outfit now and then.
- **Ruling (Claude's call): Sweet gets the NGC Gangster pack** over Confident Chill Guy (its run is its walk clip); the old Realistic Male walk floated him 0.5 to 1.3 studs. Cost if wrong: one line in `Config.MOTION`.
- **Ruling (Claude's call): the head placement is fixed in `CrewService.dress`** (the one source), not in `Portrait.copy`. Cost if wrong: none.

## 2026-12-08 evening: turf blocks, menu icons, own weapons, civilian faces
- **Turf: six blocks, gangs move in** (picker). Claude chose one block of one ground per gang (the boxes in `Workspace.PatrolKeepOut`), moved its pads and rigs inside and leashed it 4 studs in from the edge. The shine went to about half (Claude's call). [[70 Batches/2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces|2026-12-08 Evening Turf Blocks Crew Menu Icons Own Weapons Civilian Faces]]
- **Crew menu: an icon over one small word** (picker), all from `Crew.Config.MENU`, so a new or revamped icon is one line.
- **Firing: walks off sulking** (picker). Ruling: Roblox's wave emote 507770239 plus a scripted head droop and a slow walk, so no new clip was made. Cost if wrong: one new clip later.
- **Legendary weapons: game guns, locked** (picker); Kiryu fights bare-handed. `Config.OWN_WEAPON`: TheBoss Magnum Revolver, Goldie Silenced Pistol, Titan Sawed-Off 870, Jester Glock 17, Chemist M249, TheDon Snub Revolver, BabaYaga Competition Pistol, BigTony M16A1, Dragon Fists, Phantom Compact Pistol.
- **Unarmed members: the free pistol or crowbar** (picker). **A lent weapon: you keep it, one member each** (picker).
- **Civilian faces, plus personalities** (picker). Claude's call on the moods: friendly and chatty rest cheerful, grumpy grumpy, shy tired. Cost if wrong: a table in `Crew.Faces.REST`.
- **Melee reach** (Claude's call): melee engages at 0.9 of its reach whatever the template says (`MELEE_ENGAGE_FRACTION`).

Related: [[Economy and Progression Decisions]], [[Robbery Decisions]], [[Decisions MOC]].
