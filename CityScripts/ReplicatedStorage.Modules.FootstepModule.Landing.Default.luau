local Default = {
	DefaultBassVolume = 0.7,
	DefaultVolume = 0.7,
	
	DefaultPitch = .85,
	DefaultRolloff = 12,
}

-- (2026-12-10: the surfaces' sounds from Openverse, Art/Audio/foot_luau.py; Bass kept)
Default.SoundIds = {
	["Bass"] = {
		"rbxassetid://9126748907",
		"rbxassetid://9126748813",
		"rbxassetid://9126748580",
		"rbxassetid://9126748691",
		"rbxassetid://9126748431",
		"rbxassetid://9126748324",
		"rbxassetid://9126748239",
		"rbxassetid://9126748185",
		"rbxassetid://9126748045",
		"rbxassetid://9126747958"
	},

	["Carpet"] = {
		"rbxassetid://6769749877",
		"rbxassetid://6769749980",
		"rbxassetid://6769749902",
	},

	["Concrete"] = {
		"rbxassetid://6769749948",
		"rbxassetid://6769750071",
		"rbxassetid://6769750030",
	},

	["Dirt"] = {
		"rbxassetid://138415364389539",
		"rbxassetid://105080527479992",
		"rbxassetid://124700719828518",
	},

	["Glass"] = {
		"rbxassetid://9126742971",
		"rbxassetid://9126742461",
		"rbxassetid://9126742875",
		"rbxassetid://9126742786",
		"rbxassetid://9126743193",
		"rbxassetid://9126742680",
		"rbxassetid://9126742582",
		"rbxassetid://9126742510"
	},

	["Grass"] = {
		"rbxassetid://138415364389539",
		"rbxassetid://105080527479992",
		"rbxassetid://124700719828518",
	},

	["Gravel"] = {
		"rbxassetid://138415364389539",
		"rbxassetid://105080527479992",
		"rbxassetid://124700719828518",
	},

	["Metal_Auto"] = {
		"rbxassetid://9126739090",
		"rbxassetid://9126738967",
		"rbxassetid://9126738896",
		"rbxassetid://9126738732",
		"rbxassetid://9126738543",
		"rbxassetid://9126738634"
	},

	["Metal_Chainlink"] = {
		"rbxassetid://9126738423",
		"rbxassetid://9126737791",
		"rbxassetid://9126738338",
		"rbxassetid://9126738197",
		"rbxassetid://9126738113",
		"rbxassetid://9126738032",
		"rbxassetid://9126737943",
		"rbxassetid://9126737853"
	},

	["Metal_Grate"] = {
		"rbxassetid://9126737728",
		"rbxassetid://9126736554",
		"rbxassetid://9126737597",
		"rbxassetid://9126737668",
		"rbxassetid://9126737506",
		"rbxassetid://9126737412",
		"rbxassetid://9126737315",
		"rbxassetid://9126737212",
		"rbxassetid://9126736947",
		"rbxassetid://9126737081",
		"rbxassetid://9126736863",
		"rbxassetid://9126736806",
		"rbxassetid://9126736642",
		"rbxassetid://9126736721"
	},

	["Metal_Solid"] = {
		"rbxassetid://6769749711",
		"rbxassetid://6769749680",
		"rbxassetid://6769749620",
	},

	["Mud"] = {
		"rbxassetid://138415364389539",
		"rbxassetid://105080527479992",
		"rbxassetid://124700719828518",
	},

	["Rubber"] = {
		"rbxassetid://6769749948",
		"rbxassetid://6769750071",
		"rbxassetid://6769750030",
	},

	["Sand"] = {
		"rbxassetid://138415364389539",
		"rbxassetid://105080527479992",
		"rbxassetid://124700719828518",
	},

	["Slosh"] = {
		"rbxassetid://100559265363941",
		"rbxassetid://93891894311654",
		"rbxassetid://95248386561810",
		"rbxassetid://76294475620716",
	},

	["Snow"] = {
		"rbxassetid://138415364389539",
		"rbxassetid://105080527479992",
		"rbxassetid://124700719828518",
	},

	["Tile"] = {
		"rbxassetid://6769749948",
		"rbxassetid://6769750071",
		"rbxassetid://6769750030",
	},

	["Wood"] = {
		"rbxassetid://103044753614402",
		"rbxassetid://138843591427349",
		"rbxassetid://81580766613080",
	}
}

return Default