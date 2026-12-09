local Default = {
	DefaultBassVolume = 0.5,
	DefaultVolume = 0.5,
	
	DefaultPitch = 0.9,
	DefaultRolloff = 10,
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
		"rbxassetid://78017993077180",
		"rbxassetid://82382139075075",
		"rbxassetid://85848578249873",
		"rbxassetid://127096049570111",
		"rbxassetid://86584608381950",
		"rbxassetid://86499629279489",
		"rbxassetid://129977186867785",
		"rbxassetid://73330804576066",
	},

	["Concrete"] = {
		"rbxassetid://80625457078026",
		"rbxassetid://130881639825589",
		"rbxassetid://95675767678433",
		"rbxassetid://81581504758476",
		"rbxassetid://93044831086550",
		"rbxassetid://139999499400850",
		"rbxassetid://86783617543658",
		"rbxassetid://84337946845663",
	},

	["Dirt"] = {
		"rbxassetid://95083498959548",
		"rbxassetid://125490648670105",
		"rbxassetid://83971332171620",
		"rbxassetid://129461862029439",
		"rbxassetid://113794370119148",
		"rbxassetid://74127751972283",
		"rbxassetid://92808961007405",
		"rbxassetid://110702621537627",
	},

	["Glass"] = {
		"rbxassetid://140343928679321",
		"rbxassetid://133297552329839",
		"rbxassetid://121497669034968",
		"rbxassetid://122391466300683",
		"rbxassetid://131130936700694",
		"rbxassetid://94964534443227",
		"rbxassetid://128937048021320",
		"rbxassetid://85711710146661",
	},

	["Grass"] = {
		"rbxassetid://121295953457087",
		"rbxassetid://110809619417241",
		"rbxassetid://128318551217181",
		"rbxassetid://128989508377330",
		"rbxassetid://124667571760080",
		"rbxassetid://101971358961265",
		"rbxassetid://126204108503205",
		"rbxassetid://126852993141345",
	},

	["Gravel"] = {
		"rbxassetid://72720158398012",
		"rbxassetid://79699178635755",
		"rbxassetid://103033131910176",
		"rbxassetid://117421605108409",
		"rbxassetid://117882374552365",
		"rbxassetid://134606438504858",
		"rbxassetid://89589209790367",
		"rbxassetid://91556192922880",
	},

	["Ladder"] = {
		"rbxassetid://105614282780633",
		"rbxassetid://124724699105224",
		"rbxassetid://106957202002148",
		"rbxassetid://91151106242560",
		"rbxassetid://99588357067655",
		"rbxassetid://94490977224906",
		"rbxassetid://130417656516467",
		"rbxassetid://97311461810123",
	},

	["Metal_Auto"] = {
		"rbxassetid://83775062219508",
		"rbxassetid://83524439589890",
		"rbxassetid://121731097891259",
		"rbxassetid://80717885486524",
		"rbxassetid://118006002182449",
		"rbxassetid://95733512256496",
		"rbxassetid://74341037779370",
	},

	["Metal_Chainlink"] = {
		"rbxassetid://83775062219508",
		"rbxassetid://83524439589890",
		"rbxassetid://121731097891259",
		"rbxassetid://80717885486524",
		"rbxassetid://118006002182449",
		"rbxassetid://95733512256496",
		"rbxassetid://74341037779370",
	},

	["Metal_Grate"] = {
		"rbxassetid://83775062219508",
		"rbxassetid://83524439589890",
		"rbxassetid://121731097891259",
		"rbxassetid://80717885486524",
		"rbxassetid://118006002182449",
		"rbxassetid://95733512256496",
		"rbxassetid://74341037779370",
	},

	["Metal_Solid"] = {
		"rbxassetid://83775062219508",
		"rbxassetid://83524439589890",
		"rbxassetid://121731097891259",
		"rbxassetid://80717885486524",
		"rbxassetid://118006002182449",
		"rbxassetid://95733512256496",
		"rbxassetid://74341037779370",
	},

	["Mud"] = {
		"rbxassetid://87898177769597",
		"rbxassetid://121514109256168",
		"rbxassetid://136092809561641",
		"rbxassetid://86451736115212",
		"rbxassetid://137615645744711",
		"rbxassetid://94180810755510",
		"rbxassetid://109408289990591",
		"rbxassetid://89750017746314",
	},

	["Rubber"] = {
		"rbxassetid://97625884359937",
		"rbxassetid://73711094094885",
		"rbxassetid://85457679258025",
		"rbxassetid://99397605764799",
		"rbxassetid://113640635535146",
		"rbxassetid://128704620718520",
		"rbxassetid://72644457619442",
		"rbxassetid://84977320885195",
	},

	["Sand"] = {
		"rbxassetid://100835072480393",
		"rbxassetid://86573777127559",
		"rbxassetid://77170358829031",
		"rbxassetid://110652569860553",
		"rbxassetid://79727866219668",
		"rbxassetid://113120688596502",
		"rbxassetid://136873682517327",
		"rbxassetid://128819650133622",
	},

	["Slosh"] = {
		"rbxassetid://133655222355140",
		"rbxassetid://123556785591864",
		"rbxassetid://120121225456812",
		"rbxassetid://100117773076063",
		"rbxassetid://75320362924445",
		"rbxassetid://113969217097434",
		"rbxassetid://79887194490337",
		"rbxassetid://97140205998648",
	},

	["Snow"] = {
		"rbxassetid://100061764853657",
		"rbxassetid://130690687139689",
		"rbxassetid://72235624785426",
		"rbxassetid://95242169896954",
		"rbxassetid://102905000731420",
		"rbxassetid://121580976612424",
		"rbxassetid://85162392751493",
		"rbxassetid://121832832960328",
	},

	["Tile"] = {
		"rbxassetid://135251748133128",
		"rbxassetid://136150289168467",
		"rbxassetid://93854151661723",
		"rbxassetid://73671402495021",
		"rbxassetid://72131626152446",
		"rbxassetid://131281193691306",
		"rbxassetid://87397829997669",
		"rbxassetid://124588713623907",
	},

	["Wood"] = {
		"rbxassetid://131506388255956",
		"rbxassetid://87531023492156",
		"rbxassetid://111419129276550",
		"rbxassetid://117412624563067",
		"rbxassetid://76204140110369",
		"rbxassetid://99898765896606",
		"rbxassetid://107148924316151",
		"rbxassetid://140735987410957",
	}
}

return Default