---
type: reference
tags: [prompt, lighting, night, day-night, neon, admin]
updated: 2026-12-18
sources: ["The developer's request, 2026-12-18 night, with three reference images (assets/2026-12-18 night ref *.png)"]
---

# 2026-12-18 Neon Night Ambience Revamp

## The prompt (verbatim)

> For crimelife[Image #5],
> Research how neon vibrant nights look like. Here are some references: [Image #3] [Image #4]
>
> # NIGHTLIFE AMBIENCE REVAMP — NEON CITY ATMOSPHERE
>
> For this session, focus exclusively on revamping the nighttime visual experience of the existing CrimeLife map.
>
> ## 1. Overall Objective
>
> The current daytime environment looks fine, but nighttime feels excessively dark, lifeless, flat, and visually uninteresting.
>
> I want you to transform nighttime into a visually rich, vibrant, atmospheric neon city while preserving the existing map, architecture, buildings, streets, and overall identity of CrimeLife.
>
> Study the provided visual references carefully before making changes.
>
> **Visual direction:**
> - Reference Image 1: Dense cyberpunk city atmosphere, colorful illuminated buildings, contrasting neon signage, atmospheric depth, colorful reflections, and a lively urban nighttime environment.
> - Reference Image 2: Vibrant purple night sky, glowing building windows, colorful architectural illumination, soft bloom, and a dreamy neon atmosphere.
>
> The goal is to combine these visual characteristics into a cohesive nighttime environment that feels like a living city rather than simply a dark map with a few illuminated objects.
>
> ## 2. Rework the Entire Nighttime Atmosphere
>
> ### Skybox and Sky Atmosphere
> Completely reassess the existing nighttime sky.
>
> - Introduce a beautiful deep-purple / indigo nighttime atmosphere.
> - Use subtle gradients between dark navy, violet, and purple.
> - Make the sky feel atmospheric rather than completely black.
> - Preserve a sense of nighttime while allowing the city to feel illuminated.
> - Create a subtle atmospheric glow around the city's skyline.
> - Ensure the sky complements the neon lighting instead of competing with it.
> - Avoid an excessively bright or cartoonish sky.
>
> ### Citywide Lighting and Color Grading
>
> Rework the existing nighttime lighting configuration to establish a consistent visual identity across the entire map.
>
> Use a carefully balanced palette:
> - Deep purple and indigo for the ambient nighttime environment.
> - Cyan and electric blue for cooler architectural illumination.
> - Magenta and pink for vibrant neon accents.
> - Warm orange, amber, and yellow for windows and warmer urban lighting.
> - Subtle red accents for additional contrast.
>
> The environment should have a strong visual contrast between cool nighttime shadows and colorful illuminated areas.
>
> Important:
> - Do not let the entire map become purple.
> - Avoid excessive darkness in unlit areas.
> - Preserve environmental details, silhouettes, road visibility, and building geometry.
> - Ensure the player can navigate comfortably without making nighttime look like daytime.
>
> ### Existing Buildings and Architecture
>
> Make the existing buildings feel illuminated, occupied, and alive.
>
> Rework their existing lighting, materials, and visual properties where appropriate.
>
> - Make existing windows appear warmly illuminated.
> - Improve the visual presence of existing neon signs and emissive surfaces.
> - Introduce more variation between building illumination rather than making every building glow identically.
> - Give important buildings a distinctive nighttime appearance.
> - Create a subtle glow around existing emissive surfaces.
> - Improve the separation between buildings through lighting and color contrast.
> - Preserve existing architectural designs and geometry.
>
> The city should feel like people are living and operating inside these buildings.
>
> ### Streets and Environmental Ambience
>
> Improve how nighttime lighting interacts with the streets and surrounding environment.
>
> - Prevent roads and sidewalks from disappearing into darkness.
> - Introduce subtle colored illumination across existing street surfaces.
> - Improve the visibility of environmental details.
> - Use existing illuminated objects and emissive materials to create a more visually connected environment.
> - Make the streets feel integrated into the nighttime atmosphere.
> - Preserve a natural balance between illuminated and shadowed areas.
>
> ### Neon Glow and Bloom
>
> Reassess the existing post-processing effects.
>
> Pay particular attention to Bloom and ColorCorrection.
>
> I want neon elements to have a soft, attractive glow, similar to the references.
>
> - Neon signs should have a visible but controlled glow.
> - Bright windows should create a subtle luminous effect.
> - Cyan, pink, purple, and orange emissive elements should stand out against the darker environment.
> - Avoid excessive bloom that washes out colors or destroys details.
> - Avoid making every object look blurry.
> - Maintain clear geometry and readable silhouettes.
>
> ## 3. Important Technical Constraints
>
> **DO NOT BUILD NEW LIGHTS.**
>
> This is an existing map with an existing lighting setup. I want you to improve the visual results by reworking what is already available.
>
> Specifically:
>
> - Do not populate the map with additional PointLights, SpotLights, or SurfaceLights.
> - Do not scatter new light sources around buildings.
> - Do not create artificial lighting objects to compensate for poor lighting configuration.
> - Prioritize optimizing the existing Lighting service, Atmosphere, Sky, ColorCorrection, Bloom, SunRays, existing emissive materials, and existing light sources.
> - Adjust existing light properties where necessary.
> - Reuse existing lighting infrastructure.
> - Preserve existing day/night cycle functionality.
>
> You may modify existing materials, emissive properties, and post-processing configurations where appropriate, but do not redesign or rebuild the map.
>
> ## 4. Preserve the Day/Night Cycle
>
> This is extremely important.
>
> The game already has a functioning day/night cycle, and daytime currently looks good.
>
> Do not break or compromise daytime visuals.
>
> - Inspect how the existing day/night cycle controls Lighting and environmental effects.
> - Identify which properties are shared between daytime and nighttime.
> - Make the new visual configuration work correctly with the existing cycle.
> - Ensure nighttime transitions smoothly into daytime.
> - Ensure daytime restores its original visual appearance.
> - Avoid permanent global lighting changes that negatively affect daytime.
> - Avoid conflicting scripts or duplicated lighting controllers.
>
> The nighttime configuration should activate only when appropriate within the existing cycle.
>
> ## 5. Performance and Optimization
>
> This is a Roblox game, so performance must remain a priority.
>
> - Avoid unnecessary instances and additional lighting objects.
> - Avoid expensive scripts that continuously update lighting properties every frame.
> - Avoid introducing excessive post-processing effects.
> - Reuse existing instances whenever possible.
> - Ensure the changes work efficiently across different graphics quality settings.
> - Do not introduce client/server synchronization overhead for purely visual changes.
>
> ## 6. Implementation Workflow
>
> Before modifying anything:
>
> 1. Inspect the existing Lighting service and all related effects.
> 2. Identify the existing day/night cycle implementation.
> 3. Locate scripts responsible for controlling lighting, skyboxes, atmosphere, and environmental effects.
> 4. Inspect existing building illumination, emissive materials, and light sources.
> 5. Understand which properties are responsible for the current dark and lifeless nighttime appearance.
> 6. Identify potential conflicts between existing lighting controllers.
>
> Then implement the revamp using the existing infrastructure.
>
> Do not create an entirely new lighting system if the existing one can be improved.
>
> Do not make unrelated gameplay, UI, map, or mechanical changes.
>
> ## 7. Final Visual Quality Requirements
>
> After implementation, evaluate the nighttime environment from multiple locations across the map.
>
> The final result should achieve:
>
> - A rich, vibrant purple and indigo nighttime sky.
> - A city that feels alive through illuminated buildings and windows.
> - Beautiful cyan, magenta, blue, and warm-colored lighting accents.
> - Attractive neon glow without excessive bloom.
> - Better environmental visibility and depth.
> - More visually interesting streets and architecture.
> - A cohesive nighttime color palette across the entire map.
> - A clear distinction between daytime and nighttime.
> - No unnecessary additional light instances.
> - No degradation of daytime visuals.
> - No noticeable performance regression.
>
> **Most importantly: Do not just make the map brighter. Give the city an entirely new nighttime identity through intelligent lighting, atmosphere, color grading, and the existing emissive elements.**
>
> The result should feel like a vibrant neon urban nightlife environment, combining the atmospheric depth of the first reference with the colorful purple nighttime aesthetic of the second reference.
>
> Ensure tehre's a night toggle in admin for testing purposes

References: ![[assets/2026-12-18 night ref stylised purple.png]] ![[assets/2026-12-18 night ref cyberpunk city.png]] ![[assets/2026-12-18 night ref painted neon street.png]]

## Found before asking
- `StarterPlayerScripts.DayNight` is the only runtime writer of the light (NIGHT keyframe: brightness 1.4, outdoor 100,108,140, atmosphere colour 51,61,87, grade saturation -0.12, bloom 0.85 at size 30, threshold 1.15). The sky is `Lighting.LivingSky` (default sky, 3,000 stars): pure black at night.
- The map's own night lights: 23 `Map.City.Roads.NIghtLights.SurfaceLightRoad` planes (SurfaceLight, disabled), 336 `StreetLamp` lights (white), 359 `StreetLampGlow` heads.
- Buildings: about 3,300 pattern Textures (window grids, bands, stripes, chevrons, bricks) on 326 Neon facades and plain walls. A Texture's `Color3` above 1 makes it glow (checked in Edit).
- Admin SERVER tab already has SKIP TIME (next sunrise, noon, sunset or midnight) and RAIN.

## Picks (2026-12-18)
- Facades: **"Mix: neon landmarks + lit windows"**.
- Sky: **"Purple glow on the living sky"**.
- Admin: **"Jump to midnight only"**.
- Save: **"Yes, save after each part"** (local file `Crimelife city .rbxl`).
- Later the same night, when far buildings kept their day neon (SLIM composites): **"Mix everywhere, kept loaded"** (SLIM off and Persistent on the buildings that change at night; landmarks keep SLIM).

## Mid-batch message (verbatim)
> I notice the buildings have some z-fighting
