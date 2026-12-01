---
type: reference
tags: [prompt, original, tycoon]
updated: 2026-12-02
sources: ["The developer's message, 2026-12-02 (night, before sleeping)"]
---

# 2026-12-02 Police AI, Cinematic Graphics, Robbery Triggers, Car Explosions, Upload Ring

Verbatim:

> Bugs:
> [Image #50] There's a bug where when you hover your mouse ove rthe card, a duplicate of the roulette comes in. The only thing I want the thig to move when we hover the mous ei sthe crate icon, and the buttons only
> You can shoot the NPCs from outside the robbery place, another way we should trigger the robbery is when you already shoot one of the NPCs inside
> If you crash against a tree, you will still knockdown the tree but your car will stop against that location and the camera shakes (implement where else teh camera shake should be)
> If you point a gun at a police or any lw enfforcement, tehy will become hostile to you
> The overhead GUI of the NPCs and all teh other polices/criminals should stay fixated, don't make them scale whether you come close or far away from them
> You can speed up dialogue by clicking anywhere in teh screen
> When teh car blows up, it also blows up the surroundings and the players around it (enemies will be flinged and damaged)
> [Image #51] Fir these hacking computers and needing to uplaod them, the moment you need to upload them, form a glowing circle around it and make it green when teh player is in it and make it red when teh player isn't in it. this is to indicate to players that tehy need to stay at that location for the computer to upload. 
> Make the objects appear in the initial spot if they despawn (the objects you carry)
> Add teh red barrier when the casino goes on cooldown mode just lik ethe other robbery buildings
> [Image #52] Align the text vertically center on the box/pills
>
> Additions:
> - Optimise the game
> - Since we have livestreaming on, teh maps looks weird when it's cut off. Let's add some realistic graphics on it. I am trying to replicate a real life look, use the skybox that we have. Implement all teh necessary shaders to make it look beautiful. Basically I want a cinematic graphics and make teh environment feel cinematic
>
> Also I think teh police AI is a bit stupid, they don't feel natural at all. It doesn't feel chaotic when I rob or whatnot. Try to do deep research about making player AIs to ensure our police can simulate these behaviour. I wnat them to move at real time, have their own critical thinking skills, make random aniamtions like calling for backup where tehy woudl use tehir earpiece (make aniamtion for this using pipeline), have them have impacts on hits just like OBT (teh current one doesn't feel that immersive), Oftem I would seee them randomly facing walls, walk randomly, not target me despite me shooting at them, ect. Take your time in sharpening them, I will be sleeping now so if you have questions, ask me now

Images (assets/2026-12-02 ...): #50 the crate cards with the card strip doubled and spilling past the card on hover (`crate hover duplicate strip`); #51 two casino upload labels, COME BACK 0:27 and UPLOAD 0:11, a fuel pump badge over the second (`upload labels`); #52 BACK and AUTORIFLE pills with their text high (`pill text high`).

Picker answers:
- Aim at cops: "Warn, then hostile (Recommended)": they shout "Drop it!" and raise their guns; keep aiming about 2 s (or fire) and they attack and you get 1 wanted star; lowering the gun in time calms them.
- Dialogue: "Only on the bubble (Recommended)": clicking or tapping the speech bubble finishes the line; clicks elsewhere do nothing.
- Look: "Golden hour (Recommended)": warm low sun, long soft shadows, light haze hiding the map's end, bloom and sun rays, a filmic grade; fixed time.
- Police (multi): "Backup brings real officers (Recommended)", "Shouted lines (Recommended)", "Hit sparks and dust, no blood", and typed: "Add more SFX on top of ot".
