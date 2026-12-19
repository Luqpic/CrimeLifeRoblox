---
type: reference
tags: [prompt, ui, ux, revamp, design-system, claude-design, mascot]
updated: 2026-12-19
sources: ["The developer's request, 2026-12-19 (afternoon), and three picker rounds before they went out"]
---

# 2026-12-19 Complete UI/UX Overhaul

Sent with four reference sheets (copied to `assets/2026-12-19 UI overhaul ref 1.jpg` to `ref 4.jpg`; originals in `~/Downloads/Crimelife UI References`):

1. "UI-kit" on midnight navy: a sunglasses-and-cap robber mascot logo, chunky trapezoid buttons (yellow, sky blue) with dark bottom lips, long pill buttons (lime, blue), toggles, a colour row (blue, yellow, red, purple, green, grey), square tab buttons, numbered page dots, round +/x badges; framed ribbons (blue, red with gold rims), folded ribbon banners (yellow, cherry, grape, blue); progress bars with an icon cap (flame, trophy, glove).
2. On royal blue: chevron title banners (magenta, orange, lime, blue, purple, "Title text / Sub title text"), rarity tags (NORMAL, RARE, EPIC, LEGENDARY), an info tooltip, a "2x Value" tag, toggles, a slider, arrows, info / home / back glyphs, notification dots, round medallions (vortex, ball with a count, crown with a lock, a "DAILY CLEAR REWARD" stamp), padlocks, checkboxes, coin and gem currency chips (5,000 / 20), stars, item slots (selected, empty, locked Lv99), gift / crown / thumbs-up badges, folded star ribbons, FREE PASS and GOLDEN PASS tickets.
3. "UI/UX" on dark teal with circuit lines: chunky square buttons (pause, NEXT, coin 2000, back, video), item icons (chest, cards, gear, skull, map pin, shield badge), a level chip with a bar (10, 350/450), coin, shield star, gem bar with +, star, lock; a player card (avatar frame, bar, USER NAME), hexagon badges; four level cards rimmed grey, green, gold, purple (LEV 3 to 6); a long segmented XP bar with a hex paw badge.
4. On dark slate: sticker buttons with thick white rims (pill, square, round) in orange, blue, yellow, lime, orange, grey ("PLAY"); folded ribbons (yellow "LOREM IPSUM", orange, brown, green, blue, purple, pink, slate); a level badge (68) with bar, stars, coin, heart, trophy, bolts, padlocks; resource chips (heart 1M99S, bolt 20/20, coin 8668) with a lime + button; a white glyph set (play, cart, retry, fast-forward, rewind, arrows, menu, gear, heart, bolt, trophy, pause, plus, x, check, star, chart, lock, hexagon, video, sound on / off, music, mute, vibrate, gamepad, wifi); a striped yellow loading bar.

## The prompt (verbatim)

> I want you to execute a complete UI/UX redesign and overhaul of Crimelife. Treat this as a full creative direction project, not simply a visual reskin of the existing interfaces.
>
> The design direction is a vibrant, colourful, playful AAA-quality game UI designed for a younger audience. It should feel polished, expressive, modern, intuitive, and professionally art-directed without looking cheap, generic, childish, or overly simplistic.
>
> I want you to use Claude Design to conceptualise and design the new UI first, then implement those designs into our existing Roblox game.
>
> Reference materials are located at:
>
> `/Users/luqpic/Downloads/Crimelife UI References`
>
> These references should be studied carefully and used as visual inspiration. Do not blindly copy them. Develop a cohesive design language that works across the entire game.
>
> # 1. Complete Existing UI Audit — BEFORE DESIGNING
>
> Before opening Claude Design or creating any new UI, conduct a comprehensive audit of EVERY existing GUI and interface throughout the game.
>
> Do not limit yourself to the main HUD or menus.
>
> Inspect all relevant instances, scripts, modules, assets, configurations, and UI hierarchies, including but not limited to:
>
> - Main HUD and gameplay interface.
> - Health, stamina, armour, currency, and player statistics.
> - Weapon and ammunition displays.
> - Inventory and equipment.
> - Shop and purchasing interfaces.
> - Map and minimap.
> - Player lists and leaderboards.
> - Main menu and settings.
> - Notifications and announcements.
> - Quest and mission interfaces.
> - Progression and reward interfaces.
> - Overhead GUIs and BillboardGuis.
> - SurfaceGuis.
> - Proximity prompts and interaction prompts.
> - Puzzles and minigames.
> - Timers and countdown interfaces.
> - Objective markers.
> - Death screens and respawn interfaces.
> - Loading screens.
> - Tutorial interfaces.
> - Mobile-specific controls and interfaces.
> - Gamepad navigation.
> - Any temporary, contextual, or event-driven interface.
> - Any GUI that is dynamically generated through scripts rather than stored as a conventional ScreenGui.
>
> Also inspect:
> - UIListLayouts and UIGridLayouts.
> - Constraints, anchors, offsets, scaling, and responsive behaviour.
> - ZIndex and display order.
> - Font families, typography, colours, gradients, strokes, and transparency.
> - Image assets, icons, textures, and existing visual components.
> - Animations, transitions, hover effects, and interaction feedback.
>
> **Important:** Explore the entire game, not just StarterGui. UI may exist inside Workspace, ReplicatedStorage, PlayerGui, SurfaceGui containers, character models, tools, or dynamically generated instances.
>
> Build a complete inventory of existing interfaces and their functionality before making design decisions.
>
> Do not accidentally remove existing gameplay features simply because their current interfaces are unattractive.
>
> # 2. Creative Direction and Visual Identity
>
> Establish a consistent visual identity for Crimelife.
>
> The intended direction:
>
> - Vibrant and colourful.
> - Playful but sophisticated.
> - Premium AAA game presentation.
> - Strong visual hierarchy.
> - Friendly and accessible for younger players.
> - Expressive illustrations and graphic elements.
> - Clean typography.
> - Strong use of colour without visual clutter.
> - Consistent spacing, alignment, proportions, and composition.
> - Distinctive personality rather than generic Roblox UI.
>
> I want the game to feel like a professionally designed commercial game, not a collection of independently created Roblox interfaces.
>
> Develop a proper design system covering:
>
> **Colour system**
> - Primary and secondary colours.
> - Accent colours.
> - Functional colours for warnings, success, damage, and notifications.
> - Background and surface colours.
> - Text contrast and accessibility.
>
> **Typography**
> - Display typography.
> - Section headings.
> - Body text.
> - Numerical displays.
> - Small labels and contextual information.
>
> **Visual components**
> - Buttons.
> - Cards.
> - Panels.
> - Navigation elements.
> - Icons.
> - Status indicators.
> - Progress bars.
> - Tabs.
> - Tooltips.
> - Notifications.
> - Interactive states.
>
> Establish consistent rules for all of these.
>
> # 3. Layout Redesign — Exercise Creative Freedom
>
> Do not feel obligated to preserve the existing UI layouts.
>
> I am giving you creative-director authority to rethink how the information is organised and presented.
>
> Evaluate:
> - What should remain permanently visible during gameplay?
> - What should only appear contextually?
> - What should be grouped together?
> - What deserves visual priority?
> - What can be removed, consolidated, or relocated?
> - How can we reduce unnecessary screen occupation?
> - How can we make navigation more intuitive?
>
> Do not simply move existing elements around.
>
> Redesign the composition and information architecture where necessary.
>
> Every interface should have a clear purpose and visual hierarchy.
>
> # 4. Asset and Vector Design Requirements
>
> This is extremely important.
>
> I do NOT want interfaces constructed by stacking random Roblox UI shapes together to imitate professionally designed graphics.
>
> Avoid relying on combinations of Frames, UICorners, UIStrokes, gradients, and random geometric shapes to construct complex visual elements.
>
> Instead:
>
> - Create proper vector-style graphic assets.
> - Use designed SVG-inspired illustrations and icons, converted into Roblox-compatible image assets where necessary.
> - Use cohesive iconography rather than Unicode symbols or random emojis.
> - Design proper graphic panels, badges, buttons, decorative elements, and visual accents as intentional assets.
> - Use transparent backgrounds where appropriate.
> - Ensure graphics are clean, crisp, and appropriately scaled.
> - Maintain consistent illustration styles and visual proportions.
>
> Simple Roblox UI primitives are acceptable for layout, containers, dynamic text, progress indicators, and basic interactions. However, complex visual elements should be designed as actual graphical assets.
>
> Do not use multiple disconnected shapes to approximate one intended graphic.
>
> All visual elements must feel deliberately designed and connected.
>
> # 5. Layout Precision and UI Polish
>
> I want exceptional attention to detail.
>
> There must be:
> - No unintended gaps.
> - No overlapping elements.
> - No awkward empty spaces.
> - No inconsistent padding.
> - No misaligned icons or text.
> - No stretched or distorted images.
> - No inconsistent component proportions.
> - No clipping or truncated text.
> - No elements that look disconnected from their parent components.
> - No inconsistent corner treatments.
> - No random changes in visual style between interfaces.
>
> Pay particular attention to:
> - Pixel-level alignment.
> - Consistent spacing scales.
> - Proper anchoring.
> - Text baseline alignment.
> - Image aspect ratios.
> - Component sizing.
> - Visual balance.
> - Screen-edge margins.
> - Responsive scaling.
>
> The final interface should look intentional at every screen size.
>
> # 6. Responsive Design and Platform Support
>
> The UI must work properly across:
> - Desktop.
> - Mobile phones.
> - Tablets.
> - Console and gamepad environments.
> - Different screen resolutions and aspect ratios.
>
> Do not simply scale the desktop UI down for mobile.
>
> Redesign layouts where necessary to accommodate different screen sizes and input methods.
>
> Ensure:
> - Touch targets are sufficiently large.
> - Important information remains readable.
> - Mobile controls do not obstruct gameplay.
> - Gamepad navigation is intuitive.
> - Dynamic content does not break layouts.
> - Different aspect ratios do not create awkward spacing.
>
> Use Roblox UI constraints and scaling mechanisms appropriately.
>
> # 7. Animation and Interaction Design
>
> A premium UI is not just about static graphics.
>
> Every interaction should feel responsive and satisfying.
>
> Implement appropriate:
> - Button hover and press animations.
> - Smooth panel transitions.
> - Menu opening and closing animations.
> - Tab transitions.
> - Notification entrance and exit animations.
> - Reward reveal animations.
> - Currency updates.
> - Progress bar animations.
> - Loading transitions.
> - Contextual UI appearances.
> - Subtle idle animations where appropriate.
>
> Use motion intentionally.
>
> Avoid excessive bouncing, unnecessary animations, or transitions that slow down gameplay.
>
> Animations should have consistent timing, easing, and behaviour.
>
> # 8. Claude Design Workflow
>
> Use Claude Design as the primary visual design environment BEFORE implementing the new interfaces in Roblox.
>
> The workflow should be:
>
> 1. Complete the existing GUI audit.
> 2. Study every reference image in the provided folder.
> 3. Identify common visual patterns and establish the creative direction.
> 4. Develop a cohesive design system.
> 5. Design the new interfaces in Claude Design.
> 6. Review the designs for consistency, layout quality, and responsiveness.
> 7. Prepare the required graphic and vector assets.
> 8. Transfer the approved designs into Roblox.
> 9. Integrate the new interfaces with existing gameplay systems.
> 10. Test and refine everything in the actual game.
>
> Do not jump straight from the reference images into Roblox scripting.
>
> Claude Design should be used to establish the visual direction and actual interface designs, not merely generate a moodboard.
>
> Design the full set of interfaces and their relevant states, not just a few showcase screens.
>
> # 9. Roblox Implementation Requirements
>
> Once the designs are ready:
>
> - Map every redesigned interface to its existing gameplay functionality.
> - Preserve existing remote events, bindings, callbacks, and data flows.
> - Maintain compatibility with existing game systems.
> - Refactor UI code where necessary to improve maintainability.
> - Create reusable components and shared design tokens.
> - Avoid duplicating UI logic across different interfaces.
> - Ensure dynamically generated interfaces follow the same design system.
> - Preserve existing functionality, even when the underlying layout changes.
> - Avoid introducing unnecessary performance overhead.
> - Clean up obsolete UI scripts and assets only after confirming they are no longer referenced.
>
> Do not leave behind old interfaces that conflict with the new design.
>
> # 10. Quality Assurance
>
> After implementation, inspect the actual Roblox game rather than assuming the design has transferred correctly.
>
> Test:
> - Every individual interface.
> - Every button and interaction.
> - Every menu transition.
> - Dynamic text and numerical values.
> - Currency and progression updates.
> - Timers and countdowns.
> - BillboardGuis and SurfaceGuis.
> - Proximity prompts.
> - Puzzles and minigames.
> - Different device resolutions.
> - Mobile and gamepad interactions.
> - Respawning and character resets.
> - Multiplayer scenarios.
>
> Look for clipping, incorrect positioning, missing assets, inconsistent styling, broken functionality, and rendering issues.
>
> Compare the implemented Roblox UI against the approved Claude Design references.
>
> Refine any discrepancies.
>
> # 11. Final Creative Standard
>
> I want Crimelife to have a recognisable UI identity.
>
> Think about the presentation quality of polished games such as Fortnite, Fall Guys, and other colourful, commercially successful multiplayer games.
>
> Study their use of:
> - Colour.
> - Typography.
> - Graphic illustration.
> - Information hierarchy.
> - Navigation.
> - Motion design.
> - Visual feedback.
> - Interface composition.
>
> Do not copy their interfaces. Extract the design principles and apply them to Crimelife's identity.
>
> The final product should feel cohesive, vibrant, premium, intuitive, and fun.
>
> **My non-negotiable requirements:**
>
> 1. Audit ALL existing GUIs before designing.
> 2. Study ALL provided reference images.
> 3. Use Claude Design to create the actual designs first.
> 4. Exercise creative freedom with layouts and information architecture.
> 5. Prioritise proper vector/image assets over assembling complex graphics from primitive shapes.
> 6. Maintain consistent spacing, alignment, and proportions.
> 7. Preserve existing game functionality.
> 8. Implement and test the complete overhaul in Roblox.
>
> Do not settle for a partial redesign of the HUD while leaving the rest of the game with outdated interfaces.
>
> I want a complete, cohesive UI transformation across Crimelife.

Followed by `/superpowers:using-superpowers` and "Ask me questions now as I am going out soon".

## Picker answers (2026-12-19, three rounds)

Round 1:
- **Palette:** "Midnight navy + candy (Recommended)": deep navy panels (refs 1 and 3); colours by job: yellow = cash and the main action, lime = confirm, cherry red = danger and police, sky blue = info and navigation, grape purple = premium and rare; white titles with a navy outline. Replaces the 2026-11-30 navy and gold look.
- **Font:** "Luckiest Guy + Fredoka One (Recommended)": Luckiest Guy for titles and buttons, Fredoka One for numbers and body text (readable small on phones).
- **Icons:** "Flow prompts, as before": Claude writes a Google Flow prompt per icon in the report; current icons stay as placeholders until the developer generates the new ones.
- **Identity:** "Wordmark + mascot (Recommended)": a CrimeLife logo and an original cartoon mascot on the loading screen, menus, empty states and tutorial tips.

Round 2:
- **Gate:** "Build straight through (Recommended)": design every board, self-review, build and test in Studio without stopping; board links in the report.
- **Save:** "Yes, save after each part (Recommended)": Claude saves the local file after each verified part; never publish.
- **Old UI:** "Park it, delete on sign-off (Recommended)": replaced GUIs and scripts with no references left move to a ServerStorage folder; deleted once the developer approves.
- **Mascot art:** "Flow prompts, like the icons (Recommended)": mascot and logo designed on a Claude Design board, Flow prompts per pose and the logo; placeholders until the developer sends the images.

Round 3:
- **Emulator:** "I'll set it to a phone (Recommended)": the developer sets the Crimelife city window's emulator to a phone before leaving; Claude tests phone in Play, desktop and tablet by read-back; the developer runs the real desktop pass on return.
- **Mac:** "Leave it unlocked (Recommended)": screenshots allowed; Claude keeps the display awake with caffeinate and stops it when done.
- **Mascot:** "Raccoon bandit (Recommended)": a cartoon raccoon with a bandit mask, beanie and loot bag.
- **Logo name:** "CRIMELIFE (Recommended)".
