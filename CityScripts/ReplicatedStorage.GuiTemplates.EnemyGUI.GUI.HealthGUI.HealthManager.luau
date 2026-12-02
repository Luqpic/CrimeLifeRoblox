-- The enemy's health on its plate, on each change (it polled every 0.1 s per enemy). The red fill keeps the track's
-- full width inside Healthbar, which is cut to the health left (ClipsDescendants): a low bar stays a bar instead of a
-- shrunk pill standing on end (2026-12-03, developer: "Sometimes the health GUI of teh enemies woudl go sideways").
-- Figma "EnemyGUI - Billboard" shows the remaining health alone, not a fraction.
local gui = script.Parent
local humanoid = gui.Parent.Parent.Parent.Parent:FindFirstChildOfClass("Humanoid")

local function update()
	local pie = math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
	gui.HealthNum.Text = tostring(math.floor(humanoid.Health))
	gui.Healthbar.Size = UDim2.fromScale(pie, 1)
	gui.Healthbar.Fill.Size = UDim2.fromScale(1 / math.max(pie, 0.01), 1)
	if pie <= 0 then
		gui.Parent.Parent.Enabled = false
	end
end

if humanoid then
	humanoid.HealthChanged:Connect(update)
	humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(update)
	update()
end
