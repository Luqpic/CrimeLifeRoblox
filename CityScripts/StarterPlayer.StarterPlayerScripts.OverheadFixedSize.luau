--!strict
-- Every overhead keeps one size on screen (2026-12-02, developer: "every overhead gui, the text label will scale but the
-- background would stay fixated, I want the label to stay fixated too"). A BillboardGui sized in studs (Size's Scale)
-- grows and shrinks with distance, and its text with it, while the kit's drawn frame keeps its pixel rims: here each one
-- is turned into pixels once (PX_PER_STUD, about how it looked at 15 studs), so the text and its frame stay put. Layouts
-- inside use Scale, so they follow. One with no view distance gets DEFAULT_MAX, or far plates would crowd the screen.
-- Local only (each client sizes its own copy); re-done if a script sets a stud size again.
local Players = game:GetService("Players")

local PX_PER_STUD = 34
local DEFAULT_MAX = 120 -- studs

local function fix(bb: BillboardGui)
	local s = bb.Size
	if s.X.Scale == 0 and s.Y.Scale == 0 then
		return
	end
	bb.Size = UDim2.fromOffset(s.X.Scale * PX_PER_STUD + s.X.Offset, s.Y.Scale * PX_PER_STUD + s.Y.Offset)
	if bb.MaxDistance <= 0 or bb.MaxDistance == math.huge then
		bb.MaxDistance = DEFAULT_MAX
	end
end

local watched: { [BillboardGui]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function watch(o: Instance)
	if not o:IsA("BillboardGui") or watched[o] then
		return
	end
	local bb = o :: BillboardGui
	watched[bb] = true
	fix(bb)
	bb:GetPropertyChangedSignal("Size"):Connect(function()
		fix(bb)
	end)
end

for _, root in { workspace :: Instance, Players.LocalPlayer:WaitForChild("PlayerGui") } do
	for _, d in root:GetDescendants() do
		watch(d)
	end
	root.DescendantAdded:Connect(watch)
end
