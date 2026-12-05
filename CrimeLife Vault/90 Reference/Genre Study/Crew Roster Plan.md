---
type: reference
tags: [reference, plan, crew, gacha, tycoon, brainstorm]
updated: 2026-12-06
sources: ["The developer's restructure message, 2026-12-03: [[2026-12-03 Seated Talks Stuck Police Casino Lounge Crew Plan]] (original prompt in 90 Reference/Original Prompts/Tycoon)", "[[CrimeLife Game Plan]]", "[[2026-11-20 Weapon Gacha]]", "[[Economy and Progression Decisions]]", "CrimeLifeRoblox/.claude/skills/roblox-game-systems, roblox-monetization, roblox-npc-ai"]
---

# Crew Roster Plan

**Status: a plan and brainstorm only (developer, 2026-12-03: "for this module, just plan out and brainstorm and your job is to help bring more ideas into teh table before we execute it in teh future").** Nothing here is built. Each open choice becomes a picker when the batch that builds it starts ([[Ask First Then Build]]). **Building since 2026-12-05 evening (all phases, in order):** B1 screens on the Claude Design canvas, B2 one follower, B3 the roster and recruit crate, B4 the crew menu, B5 training and levels and B6 the characters without new clips are built (2026-12-06, [[70 Batches/2026-12-06 Crew B6 Characters Looks Traits Abilities|2026-12-06 Crew B6 Characters Looks Traits Abilities]], [[Crew]], [[70 Batches/2026-12-06 Crew B2 One Follower|2026-12-06 Crew B2 One Follower]], [[70 Batches/2026-12-06 Crew B3 Roster and Recruit Crate|2026-12-06 Crew B3 Roster and Recruit Crate]], [[70 Batches/2026-12-06 Crew B4 Crew Menu|2026-12-06 Crew B4 Crew Menu]], [[70 Batches/2026-12-06 Crew B5 Training and Upgrades|2026-12-06 Crew B5 Training and Upgrades]]); the 25 characters below are in `Crew.Config` as drafted. The B2 rules for fights (never players; police only while the owner is wanted; guards never) are Claude's calls awaiting the developer ([[CrimeLife Tycoon Decisions]]).

## The pitch
**Hire, train and gear your own criminal crew.** You roll crew members from a recruit crate, fill up to 5 slots, train them at your tycoon, give them the guns and melee weapons you rolled, and take them into the city to rob, fight police and fight other players' crews. Every crew member is a trade-off: strong but slow, fast at robbing but weak, unable to rob at all but a great shot. This is the selling point that sets CrimeLife apart from other cops-and-robbers games (developer, 2026-12-03).

## What it changes in the current plan
| Today ([[CrimeLife Game Plan]]) | With the crew |
|---|---|
| The base is "planned after the city loop", "crew HQ later" | The base becomes where the crew lives and trains: the crew menu's background, the training stations, the showcase. The BUILD menu gains crew buildings |
| One gacha (weapons, 4 rarities, pity) | A second gacha (recruits) on the same `Gacha.Draw` module, the same rarities, pity and PolicyService rule |
| The player alone against NPC police | The player plus up to 5 NPC crew against NPC police; robberies are planned around who you bring |
| "Playing with friends" (Phase 4) | Crew vs crew between players is a new social axis; friends can bring their crews together |
| Weapons belong to the player | Weapons are also crew gear: the first gacha keeps its value even after the player has a favourite gun |

## Pillars
1. **My roster.** Collecting and naming them is the pull (the "my team" feeling of team-building gacha games).
2. **Every pick is a trade-off.** No member is best at everything, so the best crew depends on the job.
3. **They fight and rob beside you.** Their work is visible: they hold doors, crack registers, shoot police, drive.
4. **The base is their home.** Training happens there, they hang out there, friends see them there.
5. **Show them off.** Names, levels, stars and outfits are visible in the city and on the plot.

## The loop
Recruit (crate) → slot (up to 5) → gear (weapons you own) → set orders (priority, behaviour) → rob with them → cash and crew XP → train and upgrade at the base → rob bigger places (Casino needs a hacker, the Bank vault needs a safecracker) → recruit more.

## Slots and roster
- **Roster** = every crew member owned (a soft cap, for example 30, so the profile stays small). **Crew** = the up to 5 in slots, the ones who come out.
- **Unlock slots by progression** (proposal: slot 1 free on the first quest, slots 2 and 3 by renown level, slots 4 and 5 by cash). Selling slots for Robux reads as pay to win in a PvP game, so keep slots earnable and sell convenience instead (see Monetisation).
- **How many come into the city at once is the hardest number.** Six players times five is 30 more armed NPCs on top of POLICE_CAP 24 and 40 civilians. Options for the picker: all 5 follow (the full fantasy, heaviest); 3 follow and 2 guard the base or run side jobs (proposed); 5 follow but only near their owner, despawning when far. Measure the server before deciding ([[Phones First and Keep Optimised]] style).

## The recruit crate
- **Same rarities as weapons:** Common, Rare, Epic, Legendary (optionally one or two Mythic "chase" characters later, a live-ops lever).
- **Odds proposal:** Standard 60 / 28 / 10 / 2 %, Premium 0 / 72 / 22 / 6 % (the weapon crate's, so players read one rule); pity an Epic by roll 30, a Legendary by roll 100, kept separately from the weapon pity.
- **Duplicates become stars:** a duplicate ranks that member up (1 to 5 stars, each a stat step and at 3 and 5 stars a perk), so a duplicate always feels useful. Spare duplicates past 5 stars pay "crew tokens" for a token shop.
- **Fair-play rules:** odds shown before any roll; restricted players (`PolicyService` `ArePaidRandomItemsRestricted`) get free rolls and can hire directly for cash, exactly as weapons work today ([[Economy and Progression Decisions]]). The first-score quest could pay a free recruit roll instead of, or as well as, the weapon roll.
- **Card art:** "wanted poster" cards with each character's portrait (Google Flow prompts, [[Icon Pipeline]]); the reel and ten-roll grid reuse `CrateGui`.

## The 25 characters (a first draft)
Placeholder names, kid-safe, original. Stats are HP, damage, speed, rob speed, accuracy. One strength, one trade-off and at most one ability each, so every pick reads at a glance.

| # | Name | Rarity | Role | Strength | Trade-off | Ability |
|---|---|---|---|---|---|---|
| 1 | Rookie | Common | All-rounder | Cheap to upgrade | Average at everything | none |
| 2 | Brick | Common | Bruiser | High HP, melee | Slow, can't use guns | Shoves police back |
| 3 | Twitch | Common | Runner | Fast | Low HP | none |
| 4 | Penny | Common | Register thief | Robs registers fast | Can't fight (runs) | none |
| 5 | Lookout Lou | Common | Lookout | Warns when police are near (minimap pings) | Low damage | none |
| 6 | Sparky | Common | Shooter | Good accuracy | Slow to reload | none |
| 7 | Mumbles | Common | Driver | Drives getaway cars | Weak on foot | none |
| 8 | Dozer | Common | Tank | Very high HP | Very slow, can't rob | Draws police fire |
| 9 | Glitch | Rare | Hacker | Hacks computers and terminals faster | Low HP, no melee | Blinds one camera |
| 10 | Knuckles | Rare | Brawler | Strong melee combo | Can't use guns | Stuns on the third hit |
| 11 | Echo | Rare | Distraction | Pulls police aggro | Low damage | Decoy noise |
| 12 | Patch | Rare | Medic | Heals the crew slowly | Low damage | Revives a downed member once |
| 13 | Slick | Rare | Safecracker | Opens safes and deposit boxes faster | Slow | none |
| 14 | Vinnie | Rare | Heavy shooter | High damage | Slow, loud (more heat) | none |
| 15 | Whisper | Rare | Stealth | Not seen while crouched, quiet | Low HP | Stays hidden from cameras |
| 16 | Ace | Rare | Marksman | Long-range accuracy | Weak up close | none |
| 17 | Blaze | Epic | Demolition | Breaks doors and barriers faster | Damages own crew when close | Throws a smoke grenade |
| 18 | Viper | Epic | Assassin | Bonus damage from behind | Low HP | Dash strike |
| 19 | Professor | Epic | Mastermind | Shortens every robbery puzzle | Can't fight | Shows the vault code |
| 20 | Tank Tina | Epic | Shield | Carries a riot shield, blocks shots | Slow, melee only | Covers the player |
| 21 | Rocket | Epic | Getaway ace | Cars go faster when they drive | Weak on foot | Shakes off one pursuer |
| 22 | Ghost | Epic | Infiltrator | Opens the Bank vault faster | Fragile | Turns invisible briefly |
| 23 | The Boss | Legendary | Leader | Buffs the whole crew's damage | Expensive to upgrade | Rally: heals and speeds the crew |
| 24 | Goldie | Legendary | Money maker | More cash from every robbery | Takes a cut, weak | Doubles one ATM |
| 25 | Titan | Legendary | Juggernaut | Huge HP and damage | Slowest in the game, can't rob | Ground slam |

**Ideas to keep the 25 interesting:** synergies (two members from the same "family" share a bonus); traits that roll on recruit (Loud, Brave, Clumsy, Lucky) so two copies can differ; personality lines in chat bubbles (the civilian `say` system); members who refuse jobs that don't fit them (the tank won't crawl through vents).

## Progression and training at the base
- **Levels:** crew XP from robberies and fights; each level a small stat step; a level cap per rarity (Common 20, Legendary 40) so rare members stay worth it.
- **Training stations** (BUILD menu items at the base): a shooting range (accuracy), a gym (HP), a lockpick bench (rob speed), a hacking desk (puzzle speed). A member trains while you are out (a timer, a reason to come back) or instantly for cash.
- **Upgrade cost:** cash, rising per level, so the crew is a cash sink that keeps the economy healthy.
- **Stars:** from duplicates (see the crate).
- **Gear:** each member equips one weapon you own from the weapon gacha. Open question: is a weapon shared (everyone can use your one Shotgun) or one per member (duplicates and more rolls matter)? Proposed: shared by type, so nobody feels punished.

## The crew menu
- **Background: your tycoon**, the camera on the plot with the five members standing in a line, as the developer asked.
- **Per member:** rename (filtered with `TextService`, required for any name other players see), level up, priority target, swap character from the roster, fire (a hold to confirm; refunds crew tokens), equip weapon, orders.
- **Priority target choices:** nearest, police first, rival crews first, weakest first, protect me.
- **Orders:** follow me, hold this spot, guard the base, rob with me, stay out of fights.
- **Phone first:** a bottom carousel of five cards with a details sheet above, big touch targets, the base visible behind; gamepad: D-pad between cards, B closes ([[CrimeLife Mobile First]] rule).

## In the city
- **AI:** built on `EnemyAI` and `PoliceBrain` with a new "Crew" faction: follow in formation, fight by the priority setting, use cover the way guards do, join a robbery's work if they can rob (crack registers, hold a computer's upload).
- **Police treat crew as criminals:** crew kills add heat to their owner; police target crew too.
- **Down, not dead:** a downed member is knocked out and walks back to the base after a timer (or a medic revives them). No permanent loss.
- **Getaways:** members ride in the owner's car seats (cars already have seats).

## Crew vs crew
- The game is NPC police only and six players a server, so crew fights need rules that keep new players safe:
  - **Turf zones** where crews fight freely (the pathfinding cost `GangTurf` already exists in the civilian agent), safe elsewhere unless attacked;
  - **opt-in challenges** (one player challenges, the other accepts);
  - **base raids** later, when the base is built.
- A win pays renown and a share of the loser's carried cash, never roster members.

## Monetisation and fairness
- Premium recruit keys (like weapon keys), a crew outfit shop, a "train instantly" developer product, a starter pack (one Rare plus keys).
- Not for Robux: slots, raw stats, or anything that wins crew fights directly. PvP balance and parents' trust matter more than the extra sale.
- Every purchase through `ProcessReceipt` once per PurchaseId (the weapon keys already do).

## Data
The profile gains `crew = { slots = {id, id, ...}, roster = { [id] = { char = "Brick", name = "Brick", level, xp, stars, weapon, priority, orders, trait } }, recruitKeys, recruitSinceEpic, recruitSinceLegendary }`. A schema migration on load, as `Schema` does for weapons. Small: 30 members at about 100 bytes is 3 KB.

## Build phases (proposal)
1. **Screens first:** the crew menu, recruit crate and member card in Claude Design ([[Design and Asset Workflow]]).
2. **One follower:** a single hard-coded crew member who follows, fights police and dies to respawn. This proves the AI and measures the server cost per member.
3. **Roster data and the recruit crate** (reusing `Gacha.Draw`, `CrateGui`, PolicyService).
4. **The crew menu over the base:** rename, swap, fire, priority, orders, gear.
5. **Training and upgrades** with the base's stations.
6. **All 25 characters**, their traits and abilities, in three content drops.
7. **Crew vs crew.**

## Questions for the developer (pickers when building starts)
1. How many crew come into the city at once (5, 3 plus 2 at home, or 5 near you only)?
2. Slots: earned only, or is the 5th slot a gamepass?
3. Weapons: shared by type, or one copy per member?
4. Crew vs crew: turf zones, opt-in challenges, base raids, or a mix?
5. A downed member: back at the base after a timer, revivable, or out until the next robbery?
6. Rarity count: the weapon gacha's four, or add Mythic?
7. Do members level only by playing, or also train while you are offline?
8. Should the recruit crate replace the first quest's free weapon roll or come on top of it?

## Risks
- **Server load** (more armed NPCs): decide the count from a measurement in phase 2.
- **Balance:** 25 trade-off characters need numbers tuned in play; keep every number in one config.
- **Scope:** this is several months of work; the phases deliver something playable after each.
