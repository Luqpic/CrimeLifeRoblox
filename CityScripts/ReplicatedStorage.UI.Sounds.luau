-- Shared UI audio: the house sounds (2026-12-09 evening, the sound pass; developer: "design a SFX for each sound in teh
-- game stretching from GUI buttons, to fights to objects to crew to NPCs"; pickers "Mix", "Real world, punchy UI").
-- The ids are UI.SoundIds (generated from Art/Audio: synthesized in code, uploaded to the group). One Sound per name in
-- SoundService, played on this client (2D), at VOLUME[name] unless a volume is given.
--   Sounds.play(name, volume?)   play one ("Open", "Buy", "RevealEpic", ...)
--   Sounds.get(name) -> Sound     the shared Sound (for a caller that sets its pitch or waits for it)
--   Sounds.hover(), click(), denied(), bind(button)   as before (every dialog's buttons, UiButtonEffects)
--
-- History: the three original HUD buttons got their sound from per-button ClickSound/BounceOnClick LocalScripts in the
-- Custom Inventory package; that ScreenGui carries a restricted Capabilities property, so the controllers drive them.
local SoundService = game:GetService("SoundService")
local SoundIds = require(script.Parent:WaitForChild("SoundIds"))

local Sounds = {}

-- (the menu sounds are earshot foley since the overhaul, 2026-12-09 evening: levelled 4 dB under the synthesized set,
-- so their volumes sit higher)
Sounds.VOLUME = {
	Hover = 0.35, Click = 0.7, Back = 0.65, Tab = 0.6, Open = 0.65, Close = 0.6, Confirm = 0.75, Denied = 0.8,
	Toggle = 0.65, Notify = 0.7, Alert = 0.8, Type = 0.45,
	Buy = 0.7, Upgrade = 0.7, Equip = 0.8, CashGain = 0.6, CashPickup = 0.6, Reward = 0.7, LevelUp = 0.8, XpTick = 0.3,
	BagFull = 0.6, BagStart = 0.5, CashOut = 0.8,
	CrateTick = 0.4, CrateOpen = 0.7, RevealCommon = 0.75, RevealRare = 0.8, RevealEpic = 0.85, RevealLegendary = 0.9,
	TimerTick = 0.4, TimerUrgent = 0.5, PuzzleSuccess = 0.7, PuzzleFail = 0.6, LockpickClick = 0.5, KeypadBeep = 0.45,
	KeypadOk = 0.55, KeypadWrong = 0.55, WireCut = 0.6, HackChirp = 0.4, C4Tick = 0.5,
	Hitmarker = 0.6, Headshot = 0.7, FinisherStamp = 0.8, WantedUp = 0.55, WantedClear = 0.5, Busted = 0.8, Wasted = 0.8, -- (Hitmarker 0.45, Headshot 0.55 until 2026-12-12: "a stronger feedback")
	CrewRecruit = 0.8, CrewLevelUp = 0.7, Pickup = 0.7, Drop = 0.7,
} :: { [string]: number }

Sounds.ids = SoundIds

function Sounds.get(name: string): Sound?
	local id = SoundIds[name]
	if not id then
		return nil
	end
	local key = "UI_" .. name
	local sound = SoundService:FindFirstChild(key) :: Sound?
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = key
		sound.SoundId = id
		sound.Volume = Sounds.VOLUME[name] or 0.5
		-- (2026-12-17 later) in the Interface group: the Interface slider on the player card
		local main = SoundService:FindFirstChild("Main")
		local interface = main and main:FindFirstChild("Interface")
		sound.SoundGroup = if interface and interface:IsA("SoundGroup") then interface else nil
		sound.Parent = SoundService
	end
	return sound
end

function Sounds.play(name: string, volume: number?)
	local sound = Sounds.get(name)
	if sound then
		if volume then
			sound.Volume = volume
		end
		sound.TimePosition = 0
		sound:Play()
	end
end

-- (the names every dialog's buttons already used)
function Sounds.hover(): Sound
	return Sounds.get("Hover") :: Sound
end

function Sounds.click(): Sound
	return Sounds.get("Click") :: Sound
end

-- Played instead of the click when an action is refused for lack of funds.
function Sounds.denied(): Sound
	return Sounds.get("Denied") :: Sound
end

-- Wires hover + click feedback onto any GuiButton, and returns it so calls can chain.
function Sounds.bind(button: GuiButton): GuiButton
	local hover, click = Sounds.hover(), Sounds.click()
	button.MouseEnter:Connect(function()
		hover:Play()
	end)
	button.MouseButton1Click:Connect(function()
		click:Play()
	end)
	return button
end

return Sounds
