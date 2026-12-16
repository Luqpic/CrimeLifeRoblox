--[[
	CategoryClips (2026-12-02, sprint and weapon animations remake; prompt note "2026-12-02 Sprint and Weapon Animations
	Remake"): the third-person clips a gun category plays on a PLAYER's character, keyed by the Tool's attribute
	Category. NPCs (EnemyAI, GuardPost) keep their Tool.Animations. Built in Blender with the animate-roblox-characters
	skill on Offender clones (Blender/_skill/CrimeLife/Weapons, ar_clips.py), group 4998611. Upper-body clips (waist, neck,
	arms) over Movement's legs layer.
	AutoRifle first, on test (developer, 2026-12-02: "Show me in Studio first"); then "Good, do the rest": Pistol, Shotgun
	and Launcher ("Approved, wire them in"). Melee keeps its own clips. A new category: add a row here.
	  Hold, Aim (loops), Fire, Reload        CharacterAnimationController (Aim while the local attribute AimSlow is on)
	  SprintArmed (loop)                     over Movement's SprintLegs, at its weight, time and speed
	  EquipBack, EquipHip                    BackHolsterClient's draw: the gun is in the hand from Grab s (back: the slide
	                                         from the back ends at BackDrawn s; hip: the Tool is hidden until HipGrab s)
	  HolsterBack, HolsterHip                BackHolsterClient's put-away (2026-12-17 night): the draw run backwards; the
	                                         hand lets go at BackStow / HipStow s (the back copy lands, the hip copy goes)
	  RaiseToShoot                           Hold is lowered: Aim also plays while shooting and 1 s after (the pistol)
	  FirePump + Pump                        the guns in Pump play FirePump instead of Fire (pump-action shotguns)
]]
return {
	AutoRifle = {
		Hold = "rbxassetid://84549250867307",
		Aim = "rbxassetid://114155387702590",
		Fire = "rbxassetid://71635410050252",
		Reload = "rbxassetid://140049694180757",
		SprintArmed = "rbxassetid://74965596046230",
		EquipBack = "rbxassetid://98056828466023",
		EquipHip = "rbxassetid://135675908267275",
		HolsterBack = "rbxassetid://103368242752831",
		HolsterHip = "rbxassetid://132816652298748",
		BackGrab = 0.2, -- frame 7: the hand behind the right shoulder
		BackDrawn = 0.567, -- frame 18: the rifle arrives in front
		HipGrab = 0.167, -- frame 6: the hand at the holster
		BackStow = 0.6, -- put-away frame 19: the hand behind the right shoulder
		HipStow = 0.433, -- put-away frame 14: the hand at the holster
	},
	-- Developer, 2026-12-02: "For the pistol, I suggest when you are not shooting, hands down (while holding gun) and
	-- only when you aim (hands up)": Hold is a low one-handed carry, Aim the two-handed raise.
	Pistol = {
		Hold = "rbxassetid://92236529238673",
		Aim = "rbxassetid://79632795124510",
		Fire = "rbxassetid://125241041674907",
		Reload = "rbxassetid://100667826653179",
		SprintArmed = "rbxassetid://84118930014850",
		EquipBack = "rbxassetid://99847012278713",
		EquipHip = "rbxassetid://73882879814655",
		HolsterBack = "rbxassetid://79115763690763",
		HolsterHip = "rbxassetid://129800563192120",
		BackGrab = 0.2, -- frame 7
		BackDrawn = 0.433, -- frame 14: in front, on its way down to the low carry
		HipGrab = 0.167, -- frame 6
		BackStow = 0.433, -- put-away frame 14
		HipStow = 0.333, -- put-away frame 11
		RaiseToShoot = true,
	},
	-- The rifle's stance, the left hand just ahead of the trigger guard (the pump sleeve is out of reach at this size).
	Shotgun = {
		Hold = "rbxassetid://113642821954784",
		Aim = "rbxassetid://104256871537620",
		Fire = "rbxassetid://96451298810410",
		FirePump = "rbxassetid://132422068879776",
		Pump = {
			["Remington 870"] = true,
			["Pump Action"] = true,
			["Mossberg 590"] = true,
			["Sawed-Off 870"] = true,
			["Trench Shotgun"] = true,
			["Spas 12"] = true,
		},
		Reload = "rbxassetid://109688057905298", -- one shell: the game plays it per shell
		SprintArmed = "rbxassetid://96970025955100",
		EquipBack = "rbxassetid://106412978922497",
		EquipHip = "rbxassetid://77224973362086",
		HolsterBack = "rbxassetid://132304054433092",
		HolsterHip = "rbxassetid://98010892035343",
		BackGrab = 0.2,
		BackDrawn = 0.567,
		HipGrab = 0.167,
		BackStow = 0.6,
		HipStow = 0.433,
	},
	-- The RPG over the right shoulder, the left hand under the tube (its front grip is out of reach); the reload mimes
	-- the muzzle loading.
	Launcher = {
		Hold = "rbxassetid://94730963578996",
		Aim = "rbxassetid://117618076458100",
		Fire = "rbxassetid://109847976392477",
		Reload = "rbxassetid://114382548566576",
		SprintArmed = "rbxassetid://136495358489463",
		EquipBack = "rbxassetid://118074205118363",
		EquipHip = "rbxassetid://111013277371167",
		HolsterBack = "rbxassetid://96022314243090",
		HolsterHip = "rbxassetid://84981611616983",
		BackGrab = 0.2,
		BackDrawn = 0.567,
		HipGrab = 0.167,
		BackStow = 0.6,
		HipStow = 0.433,
	},
}
