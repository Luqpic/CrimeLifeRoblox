-- Makes every HUD hide/show and every panel open/close CROSS-FADE instead of cutting. Since 2026-11-30 (picker "Pop and
-- fade") the panels also pop: they grow from 92% with a small overshoot as they fade in and shrink as they fade out
-- (UI.Transitions opts.pop). The admin panel, the crate screen, the city map and the puzzles bind themselves the same
-- way in their own controllers; HudButtonEffects slides the HUD column out and back.
--
-- Nothing here changes what is shown or when. UI.Panels already decides which GUIs go away while a
-- panel is up (its HUD_GUIS list) and each controller already toggles its own panel. This only
-- binds those same objects through UI.Transitions, which observes the visibility flag, defers the
-- hide long enough to play an exit, and then really hides. Existing call sites are untouched.
--
-- Mirrors the "Robbery System" place's StarterPlayerScripts.UiButtonEffects, which does the same
-- binding there against the same shared Transitions module.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Transitions = require(ReplicatedStorage:WaitForChild("UI"):WaitForChild("Transitions"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Bounded: every one of these is created at run time by its own controller, and a renamed or
-- removed GUI must degrade to "that one does not fade" rather than yielding forever.
local function get(parent: Instance, name: string, timeout: number?): Instance?
	return parent:WaitForChild(name, timeout or 20)
end

-- The HUD that UI.Panels hides behind an open panel. Two speeds on purpose:
--
-- The first three are pure chrome -- they only ever disappear because a panel opened, so they get
-- the full fade. The last three are COMBAT HUD, toggled per weapon equip/unequip and per ADS, not
-- just by panels. A 0.22s fade on a reticle appearing as you raise a weapon would be felt as input
-- lag, so they are bound at a much shorter duration: still a fade rather than a cut when a panel
-- opens, still effectively instant on equip.
local HUD_CHROME = { "Custom Inventory", "StaminaGui", "LevelingGui" }
local HUD_COMBAT = { "BlasterGui", "ReticleGui", "BlasterTouchGui" }

-- The four panels that toggle a frame's Visible. PlayerCard is deliberately absent: it CREATES its
-- card on open and DESTROYS it on close, so there is no persistent node to bind -- its fade is
-- handled inside PlayerCardController itself.
local PANELS = {
	{ "WeaponaryShopGui", "WeaponaryShop" },
	{ "QuestLogGui", "QuestLog" },
	{ "StoreGui", "Store" }, -- 2026-12-01: the cash shop and gamepass shop in one (StoreController)
}

task.spawn(function()
	for _, name in ipairs(HUD_CHROME) do
		local gui = get(playerGui, name)
		if gui and gui:IsA("ScreenGui") then
			Transitions.bindScreen(gui)
		end
	end
	for _, name in ipairs(HUD_COMBAT) do
		local gui = get(playerGui, name)
		if gui and gui:IsA("ScreenGui") then
			Transitions.bindScreen(gui, { duration = 0.1 })
		end
	end
end)

task.spawn(function()
	for _, spec in ipairs(PANELS) do
		local gui = get(playerGui, spec[1])
		local frame = gui and get(gui, spec[2])
		if frame and frame:IsA("GuiObject") then
			Transitions.bindFrame(frame, { pop = frame })
		end
	end
end)
