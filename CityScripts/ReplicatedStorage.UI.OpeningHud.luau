--!strict
-- The HUD of the first minutes (2026-12-23, vault First Ten Minutes): cash, NEXT, the arrow, health and the crew strip.
-- The rest of it arrives with the thing it belongs to: the minimap with the first ride, CRATES with the Bar Counter, the
-- weapon card with the first robbery, everything once that robbery is home. One owner: it holds the pieces below out of
-- sight while the player is new (attribute NewPlayer) and gives each back as its script last left it.
local Players = game:GetService("Players")

local OpeningHud = {}

-- piece name -> where it is: ScreenGui, then the object in it (nil: every GuiObject of that gui)
local PIECES = {
	store = { { "TopBarGui", "gamepassButton" }, { "Custom Inventory", "gamepassButton" }, { "TopBarGui", "weaponaryButton" }, { "Custom Inventory", "weaponaryButton" } },
	crates = { { "TopBarGui", "cratesButton" }, { "Custom Inventory", "cratesButton" } },
	tiles = { { "Custom Inventory", "playerCardButton" }, { "Custom Inventory", "crewButton" }, { "Custom Inventory", "garageButton" }, { "Custom Inventory", "MenuButton" } },
	level = { { "LevelingGui", "LevelingBar" } },
	ticket = { { "HudFeaturedGui" } },
	map = { { "MinimapGui" } },
	hotbar = { { "Custom Inventory", "hotBar" } },
} :: { [string]: { { string } } }

function OpeningHud.shown(name: string): boolean
	local player = Players.LocalPlayer
	if player:GetAttribute("NewPlayer") ~= true then
		return true
	end
	local count = tonumber(player:GetAttribute("TycoonCount")) or 0
	local marks = tostring(player:GetAttribute("TycoonMarks") or "")
	if name == "map" then
		return count >= 5
	elseif name == "crates" then
		return count >= 9 -- (the Bar Counter)
	elseif name == "tiles" then
		return count >= 9 or string.find(marks, "car") ~= nil
	elseif name == "hotbar" then
		return player:GetAttribute("TycoonGoal") == "robbery" or count >= 5
	end
	return false
end

local changedEvent = Instance.new("BindableEvent")
OpeningHud.changed = changedEvent.Event

type Held = { wanted: boolean, conn: RBXScriptConnection }
local held: { [GuiObject]: Held } = {}

local function hold(o: GuiObject)
	if held[o] then
		return
	end
	local h: Held
	h = { wanted = o.Visible, conn = o:GetPropertyChangedSignal("Visible"):Connect(function()
		if held[o] == h and o.Visible then
			h.wanted = true
			o.Visible = false
		end
	end) }
	held[o] = h
	o.Visible = false
end
local function release(o: GuiObject)
	local h = held[o]
	if h then
		h.conn:Disconnect()
		held[o] = nil
		o.Visible = h.wanted
	end
end

local function apply()
	local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not gui then
		return
	end
	for name, places in PIECES do
		local show = OpeningHud.shown(name)
		for _, place in places do
			local screen = gui:FindFirstChild(place[1])
			local list = {}
			if screen and place[2] then
				-- (anywhere in it: on touch HudTouchLayout moves the tiles into the MENU tray, also while they are held)
				table.insert(list, screen:FindFirstChild(place[2], true))
			elseif screen then
				list = screen:GetChildren()
			end
			for _, o in list do
				if o:IsA("GuiObject") then
					if show then
						release(o)
					else
						hold(o)
					end
				end
			end
		end
	end
	changedEvent:Fire()
end

function OpeningHud.start()
	local player = Players.LocalPlayer
	for _, name in { "NewPlayer", "TycoonCount", "TycoonMarks", "TycoonGoal" } do
		player:GetAttributeChangedSignal(name):Connect(apply)
	end
	-- (pieces are made and moved for a few seconds after joining: HudTouchLayout, the leveling bar, the minimap)
	task.spawn(function()
		while player:GetAttribute("NewPlayer") == true or player:GetAttribute("TycoonCount") == nil do
			apply()
			task.wait(0.5)
		end
		apply()
	end)
end

return OpeningHud
