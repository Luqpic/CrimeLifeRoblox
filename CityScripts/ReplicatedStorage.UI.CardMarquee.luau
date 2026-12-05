--!strict
-- A row of weapon cards sliding left to right in a loop (2026-12-02, developer: "since there's an open space at the
-- bottom of the frame, I want like a preview of rolling cards from left to right"): what a crate can give, each card
-- in its rarity's colour with the weapon's icon. Two copies of the set ride one strip, so the loop never shows a seam.
--   CardMarquee.build(holder, items)  items: { { icon = "rbxassetid://..", color = Color3 } }; builds or rebuilds
--   CardMarquee.step(holder, dt)      moves it (call every frame while it shows)
local Kit = require(script.Parent:WaitForChild("Kit"))

local CardMarquee = {}

local CARD_W, CARD_H, GAP = 62, 74, 10
local SPEED = 38 -- px a second

local function card(parent: Instance, item: any, order: number)
	local c = Instance.new("ImageLabel")
	c.Name = "Card" .. order
	c.LayoutOrder = order
	c.BackgroundTransparency = 1
	c.Size = UDim2.fromOffset(CARD_W, CARD_H)
	Kit.setImage(c, "SlotWhite")
	c.ImageColor3 = item.color
	c.ZIndex = 3
	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(0.86, 0.86)
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Image = item.icon or ""
	icon.ZIndex = 4
	icon.Parent = c
	if item.text then -- (crew B3, 2026-12-06: a recruit's letters until its portrait)
		local t = Instance.new("TextLabel")
		t.Name = "Letters"
		t.BackgroundTransparency = 1
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = UDim2.fromScale(0.5, 0.5)
		t.Size = UDim2.fromScale(0.7, 0.6)
		t.Text = item.text
		t.TextScaled = true
		t.TextColor3 = Color3.new(1, 1, 1)
		t.FontFace = Font.new(Kit.FONT, Enum.FontWeight.Bold)
		t.ZIndex = 5
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 2
		stroke.Color = Color3.fromRGB(11, 14, 28)
		stroke.Parent = t
		t.Parent = c
	end
	c.Parent = parent
end

function CardMarquee.build(holder: GuiObject, items: { any })
	holder.ClipsDescendants = true
	local old = holder:FindFirstChild("Strip")
	if old then
		old:Destroy()
	end
	local strip = Instance.new("Frame")
	strip.Name = "Strip"
	strip.BackgroundTransparency = 1
	strip.AnchorPoint = Vector2.new(0, 0.5)
	strip.Size = UDim2.fromOffset(0, CARD_H)
	strip.AutomaticSize = Enum.AutomaticSize.X
	strip.ZIndex = 3
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, GAP)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = strip
	for copy = 0, 1 do
		for i, item in items do
			card(strip, item, copy * #items + i)
		end
	end
	local setWidth = #items * (CARD_W + GAP)
	strip:SetAttribute("SetWidth", setWidth)
	strip.Position = UDim2.new(0, -setWidth, 0.5, 0)
	strip.Parent = holder
end

function CardMarquee.step(holder: GuiObject, dt: number)
	local strip = holder:FindFirstChild("Strip") :: Frame?
	if not strip then
		return
	end
	local setWidth = strip:GetAttribute("SetWidth") :: number? or 0
	if setWidth <= 0 then
		return
	end
	local x = strip.Position.X.Offset + SPEED * dt
	if x >= 0 then
		x -= setWidth
	end
	strip.Position = UDim2.new(0, x, 0.5, 0)
end

return CardMarquee
