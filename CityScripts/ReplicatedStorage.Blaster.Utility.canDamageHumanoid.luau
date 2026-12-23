local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EnemyConstants = require(ReplicatedStorage.Enemy.Constants)
local Rivals = require(ReplicatedStorage:WaitForChild("Crew"):WaitForChild("Rivals"))

-- Whether `shooter` is allowed to damage `taggedHumanoid`.
--
-- `shooter` is either a Player (a player-held blaster) or a character Model (an AI enemy firing
-- through the same shared resolver). Both go through this one check, so who-may-damage-whom cannot
-- drift between the player and AI paths. Previously named canPlayerDamageHumanoid.
local function canDamageHumanoid(shooter: Player | Model, taggedHumanoid: Humanoid): boolean
	-- If the humanoid is already dead, no need to apply more damage
	if taggedHumanoid.Health <= 0 then
		return false
	end

	local taggedCharacter = taggedHumanoid.Parent

	-- Quest-giver NPCs (and anything else tagged Invulnerable) cannot be damaged by anyone. Checked
	-- above the shooter branches below so it applies identically to player fire and AI fire, which
	-- both funnel through this one function.
	if taggedCharacter and CollectionService:HasTag(taggedCharacter, "Invulnerable") then
		return false
	end

	local taggedPlayer = Players:GetPlayerFromCharacter(taggedCharacter)

	-- The tycoon's opening (2026-12-23): players and their crews cannot hurt a new player, who cannot hurt players either.
	-- Police, gangs and guards still can. NewPlayer ends with the first robbery brought home.
	if taggedPlayer and (shooter:IsA("Player") or shooter:GetAttribute("Faction") == "Crew")
		and (taggedPlayer:GetAttribute("NewPlayer") or (shooter:IsA("Player") and shooter:GetAttribute("NewPlayer"))) then
		return false
	end

	if not shooter:IsA("Player") then
		-- An AI enemy. Enemies are hostile to every player regardless of the team system -- they are
		-- deliberately not on a team at all -- but they do not damage each other. An enemy standing
		-- in the line of fire still blocks the shot, it just doesn't take damage from it.
		if taggedCharacter == shooter then
			return false
		end
		-- A player's crew (2026-12-06, crew phase B2) hurts a player only on a rival side in a turf or a challenge
		-- (B7, 2026-12-07, Crew.Rivals): elsewhere its fights are with police and gangs.
		if taggedPlayer and shooter:GetAttribute("Faction") == "Crew" then
			return Rivals.rivals(shooter, taggedPlayer)
		end
		-- crew against crew: the same rule (two crews share the faction, so the faction fight below would refuse it)
		if shooter:GetAttribute("Faction") == "Crew" and taggedCharacter and taggedCharacter:GetAttribute("Faction") == "Crew" then
			return Rivals.rivals(shooter, taggedCharacter)
		end
		-- Faction fights (2026-11-20, developer: police and criminals "can get into a gun fight"): an AI's shot hurts
		-- an NPC of another faction (Police against Criminal). Heist guards stay out of it (GuardsCleared needs players).
		local shooterFaction = shooter:GetAttribute("Faction")
		local taggedFaction = taggedCharacter and taggedCharacter:GetAttribute("Faction")
		if shooterFaction and taggedFaction and shooterFaction ~= taggedFaction and taggedCharacter:GetAttribute("WitnessRole") ~= "Guard" then
			return true
		end
		-- a player's crew fights a guard in that player's heist (2026-12-10, developer: "when I fought the police at the
		-- underground right after the lasers, the crew didn't even help me") and one that fights the player (2026-12-16:
		-- "my crew won't attack ready made polices"): Crew.Rivals.crewMayFightGuard, the rule EnemyAI targets by
		if shooterFaction == "Crew" and taggedFaction == "Police" and taggedCharacter:GetAttribute("WitnessRole") == "Guard" then
			return Rivals.crewMayFightGuard(shooter, taggedCharacter)
		end
		if taggedCharacter and CollectionService:HasTag(taggedCharacter, EnemyConstants.ENEMY_TAG) then
			return false
		end
		-- Nor anything tagged Witness (police and wanted, final review 2026-11-17): heist guards and civilians.
		-- A police volley through a Bank guard must not kill it and open the GuardRoom (GuardsCleared); players
		-- still damage guards, and police (Witness and Enemy) as before.
		-- Street civilians too (2026-12-03): a gang's or an officer's stray shot does not kill them.
		if taggedCharacter and (CollectionService:HasTag(taggedCharacter, "Witness") or CollectionService:HasTag(taggedCharacter, "Civilian")) then
			return false
		end
		return true
	end

	-- If the shooter tagged a non-player humanoid then allow damage, except a player's crew (2026-12-06, crew phase B2):
	-- never your own, and none standing on a plot (bases stay safe). Since 2026-12-17 night (picker "Feud on any hit")
	-- another player's crew may be shot anywhere else: the hit starts a feud (Crew.FeudService), and that crew fights back.
	if not taggedPlayer then
		if taggedCharacter ~= nil and taggedCharacter:GetAttribute("Faction") == "Crew" then
			return Rivals.ownerOf(taggedCharacter :: Model) ~= shooter.UserId and taggedCharacter:GetAttribute("PlotSafe") ~= true
		end
		return true
	end

	if shooter.Neutral or taggedPlayer.Neutral then
		-- If either player is neutral (i.e. not on a team) then allow damage
		return true
	else
		-- Only allow damage if the players are not on the same team
		return shooter.Team ~= taggedPlayer.Team
	end
end

return canDamageHumanoid
