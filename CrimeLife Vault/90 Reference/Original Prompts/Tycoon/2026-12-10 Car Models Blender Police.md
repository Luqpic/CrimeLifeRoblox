---
type: prompt
tags: [prompt, cars, blender, police]
updated: 2026-12-10
sources: ["developer message during the Openverse sound batch, 2026-12-10"]
---

# 2026-12-10 Car Models Blender Police

## Asked for (verbatim)
> After you are done with this audio task, I have another heavy task that I would like you to do after you comeplete that. Which is creating car models. Search through the internet about Car models for references, use this skill to connect to blender and build teh cars https://github.com/VynoxGames/claude-roblox-blender-skill-uiverse.git
>
> Build a variety of cars including the police cars as well. Ensure the wheels and body is separated form each otehr so teh wheels can roll on its own. The windows have low opacity so we can see players and crew members inside of the car. If you have questiosn, ask me now. Take your time with teh sounds task and the car modelling.

## The skill
VynoxGames/claude-roblox-blender-skill-uiverse @ fd84dc2 (MIT, UIverse), skill `blender-creature`. It makes the base shape with a **local Hunyuan3D-2** image-to-3D model (Windows build, NVIDIA GPU with 8 GB+). It then cleans the mesh in Blender through the Blender MCP (orientation, studs scale, floor, normals, decimation) and exports an FBX. The developer named it, so it may be used. Its local AI step cannot run on this Mac: the picker below settles the route. Its clean-up and export scripts (`blender_cleanup.py`, `export_roblox_fbx.py`) and rules still apply (one model per collection, front = -Y, origin at the floor, at most 20k tris).

## Picker answers
- **Route:** "Hand-built in Blender (Recommended)": each car modelled in the developer's Blender from real-car reference photos (side and top profiles, bevels), with wheels, see-through glass and a simple interior as separate parts. The skill's clean-up and export steps plus the roblox-blender-modelling rules.
- **Sets:** "Everyday" (sedan, hatchback, SUV, pickup), "Fast" (sports coupe, muscle car, supercar), "Work" (van, taxi, box truck).
- **Police:** "Police cruiser", "Police SUV", "SWAT truck".
- **Look:** "Replace the pack, clean stylized (Recommended)": smooth, chunky, readable at a distance, more detail than now. They replace the GlazzVex low-poly pack in the garage (same prices and paints), in traffic and as police cars. Real cars are references only: no brand names or logos.

## Notes
- The current cars: the GlazzVex "Low Poly Cars Pack" (Creator Store 78100533916748), split into body and wheels and rigged in `ReplicatedStorage.Vehicles.Cars` to OBT's Chassis contract (`Vehicles.Catalog`). The new ones must meet the same contract.
- Blender was not connected when asked (the Blender MCP answered "Could not connect"): open Blender with the MCP add-on before the build.
