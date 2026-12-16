--!strict
-- Gore (2026-12-17, developer: "Analyse and study those ragdoll games where they simulate real injuries with purple
-- blood ... Limbs can also be cut with the right melee weapons, and you can see gunshot wounds on the people you shoot";
-- pickers: stylised purple (clean stumps, no bone or meat), Machete / Fire Axe / Knife / blasts and point-blank shotguns
-- cut, alive or dead, per-limb injuries, spurts / drips / pools / splats, every NPC incl. the crew, a Gore setting on by
-- default). Shared names and looks: the server's Enemy.Scripts.Injuries makes wounds and cuts, GoreClient draws the
-- blood and hides it all for a player with Gore off (player attribute GoreOff, saved as the profile's goreOff).
local Gore = {}

-- Textures (tools/vfx/gore_textures.py; grey and white, tinted purple here so the shade can change without an upload)
Gore.TEXTURE = {
	Wound = "rbxassetid://108428762903319",
	Slash = "rbxassetid://82501897162705",
	Splat = "rbxassetid://124936728414848",
	Pool = "rbxassetid://97834316049640",
	Drop = "rbxassetid://137924374677683",
	Spray = "rbxassetid://81829594914281",
	Stump = "rbxassetid://91382507621086",
	Bruise = "rbxassetid://131182268416708", -- (in colour: the decal is not tinted)
}
Gore.COLOR = Color3.fromRGB(150, 40, 210) -- the purple
Gore.DARK = Color3.fromRGB(80, 14, 120)
Gore.DROP = Color3.fromRGB(105, 22, 150) -- particles: lit by the sun, COLOR read as magenta
Gore.BRUISE = Color3.fromRGB(95, 60, 120) -- a blunt hit: a dull bruise, no open wound

-- Every wound, stump and bleeding emitter carries TAG: GoreClient hides them for a player with Gore off.
Gore.TAG = "Gore"
-- A cut limb's top part (the part its cut joint held) carries SEVERED_TAG and the attributes CutFrom (the part it was
-- cut from) and CutOffset (its CFrame in that part's space at the cut): with Gore off GoreClient puts a copy back there.
Gore.SEVERED_TAG = "SeveredLimb"
Gore.STUMP_TAG = "GoreStump"
-- Bruises (2026-12-17 night): not gore (picker "kept with Gore off"), their own tag; never collide (RagdollController).
Gore.BRUISE_TAG = "Bruise"
Gore.OFF_ATTRIBUTE = "GoreOff"

-- Body part -> limb (the per-limb damage), and the joint a cut on that part takes off: the nearest joint above the part
-- hit (2026-12-17 night, picker "Cut at the nearest joint": a hand at the wrist, a forearm at the elbow, a foot at the
-- ankle; the head at the neck, on a killing blow only). The torso is never cut.
Gore.LIMB = {
	Head = "Head",
	UpperTorso = "Torso", LowerTorso = "Torso",
	LeftUpperArm = "LeftArm", LeftLowerArm = "LeftArm", LeftHand = "LeftArm",
	RightUpperArm = "RightArm", RightLowerArm = "RightArm", RightHand = "RightArm",
	LeftUpperLeg = "LeftLeg", LeftLowerLeg = "LeftLeg", LeftFoot = "LeftLeg",
	RightUpperLeg = "RightLeg", RightLowerLeg = "RightLeg", RightFoot = "RightLeg",
} :: { [string]: string }
Gore.CUT_JOINT = {
	Head = "Neck",
	LeftUpperArm = "LeftShoulder", LeftLowerArm = "LeftElbow", LeftHand = "LeftWrist",
	RightUpperArm = "RightShoulder", RightLowerArm = "RightElbow", RightHand = "RightWrist",
	LeftUpperLeg = "LeftHip", LeftLowerLeg = "LeftKnee", LeftFoot = "LeftAnkle",
	RightUpperLeg = "RightHip", RightLowerLeg = "RightKnee", RightFoot = "RightAnkle",
} :: { [string]: string }
-- The joint a broken bone lets go (blunt weapons): the limb hangs from there.
Gore.BREAK_JOINT = { LeftArm = "LeftElbow", RightArm = "RightElbow", LeftLeg = "LeftKnee", RightLeg = "RightKnee" } :: { [string]: string }

-- Weapon attributes (extend by attribute): SeversLimbs (number, the cutting power: 1 a machete, 1.25 an axe, 0.6 a
-- knife) and BreaksBones (true: bats, crowbars, batons).
Gore.SEVERS_ATTRIBUTE = "SeversLimbs"
Gore.BREAKS_ATTRIBUTE = "BreaksBones"

function Gore.isOn(player: Player?): boolean
	return player == nil or player:GetAttribute(Gore.OFF_ATTRIBUTE) ~= true
end

return Gore
