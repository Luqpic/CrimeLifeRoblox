-- Damage numbers. Since 2026-12-05 (developer: their hits on civilians feel "more responsive"; picker "Damage numbers":
-- a big "-60" at every hit) every hit pops its own number by the head: the server sends a target's running total over
-- a window (ShotResolver.DAMAGE_INDICATOR_WINDOW, restarted by each hit), and the hit is what it grew by. Each number
-- pops in big, drifts up and a little aside and fades; the hit that made it a headshot (or a bonus hit) is gold with
-- its label. Offset-sized billboards: one size on every screen and at every distance, phones included.
-- Downed civilians (CivilianService: attribute Downed) carry a small health bar over them while they lie there.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local damageIndicatorEvent = ReplicatedStorage.Blaster.Remotes:WaitForChild("DamageIndicator")
local WINDOW = 2.9 -- s (the server's is 3)

-- Visual reference: Workspace.UI.OverheadGui (GothamSSm Heavy font, text stroke)
local FONT = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy, Enum.FontStyle.Normal)
local STROKE_COLOR = Color3.new(0, 0, 0)

local NORMAL_COLOR = Color3.fromRGB(255, 45, 45)
local HEADSHOT_COLOR = Color3.fromRGB(255, 216, 0)
local NORMAL_GRADIENT = ColorSequence.new(Color3.fromRGB(255, 140, 140), NORMAL_COLOR)
local HEADSHOT_GRADIENT = ColorSequence.new(Color3.fromRGB(255, 240, 150), HEADSHOT_COLOR)

-- BillboardGui.Size in Offset (pixel) units renders at a constant on-screen size regardless of
-- distance to camera (unlike Scale units, which shrink/grow like a real world object) -- verified
-- directly: AbsoluteSize stayed exactly 130x55 across a 58-to-83 stud distance change. Kept compact/
-- restrained since this is a brief popup, not a persistent name tag.
local INDICATOR_SIZE = UDim2.new(0, 200, 0, 60)
local MAX_TEXT_SIZE = 40
local BASE_STUDS_OFFSET = Vector3.new(0, 2.6, 0)
local RISE_DISTANCE = 2.6
local ANIMATION_TIME = 0.95

-- the last total per target, to tell this hit from the running total
local seen: { [Humanoid]: { total: number, at: number, headshot: boolean } } = setmetatable({}, { __mode = "k" }) :: any

local function popNumber(head: BasePart, text: string, color: Color3, gradient: ColorSequence)
	local side = (math.random() - 0.5) * 3
	local start = BASE_STUDS_OFFSET + Vector3.new(side, 0, 0)
	local indicator = Instance.new("BillboardGui")
	indicator.Name = "DamageNumber"
	indicator.Adornee = head
	indicator.Size = INDICATOR_SIZE
	indicator.StudsOffset = start
	indicator.AlwaysOnTop = true
	indicator.ClipsDescendants = false
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = FONT
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeColor3 = STROKE_COLOR
	label.TextStrokeTransparency = 0
	label.Parent = indicator
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = MAX_TEXT_SIZE
	limit.Parent = label
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = gradient
	shade.Parent = label
	local pop = Instance.new("UIScale")
	pop.Scale = 1.9
	pop.Parent = label
	indicator.Parent = head
	TweenService:Create(pop, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(indicator, TweenInfo.new(ANIMATION_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ StudsOffset = start + Vector3.new(side * 0.4, RISE_DISTANCE, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(ANIMATION_TIME * 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, ANIMATION_TIME * 0.45),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(ANIMATION_TIME, function()
		indicator:Destroy()
	end)
end

-- critLabel names the bonus ("Backstab!" for the Knife); absent, a bonus hit is a headshot. colour: one hit by a
-- Legendary of your crew (2026-12-09, Crew.CrewAbilities.signatureHit), in its colour, its label on a signature hit;
-- not a running total.
damageIndicatorEvent.OnClientEvent:Connect(function(humanoid: Humanoid, totalDamage: number, isHeadshot: boolean, critLabel: string?, colour: Color3?)
	local character = humanoid.Parent
	if not character then
		return
	end

	local head = character:FindFirstChild("Head")
	if not (head and head:IsA("BasePart")) or typeof(totalDamage) ~= "number" then
		return
	end
	if typeof(colour) == "Color3" then
		if totalDamage > 0 then
			popNumber(head, (if critLabel then critLabel .. " " else "") .. "-" .. totalDamage, colour,
				ColorSequence.new(colour:Lerp(Color3.new(1, 1, 1), 0.55), colour))
		end
		return
	end
	local now = os.clock()
	local last = seen[humanoid]
	local running = last ~= nil and now - last.at < WINDOW and totalDamage >= last.total
	local hit = if running then totalDamage - (last :: any).total else totalDamage
	local gold = isHeadshot and not (running and (last :: any).headshot)
	seen[humanoid] = { total = totalDamage, at = now, headshot = isHeadshot == true }
	if hit <= 0 then
		return
	end
	local text = "-" .. hit
	if gold then
		text = (critLabel or "Headshot!") .. " " .. text
	end
	popNumber(head, text, if gold then HEADSHOT_COLOR else NORMAL_COLOR, if gold then HEADSHOT_GRADIENT else NORMAL_GRADIENT)
end)

------------------------------------------------------------------------------------------------ downed civilians
local BAR_SIZE = UDim2.new(0, 78, 0, 10)
local BAR_RED = Color3.fromRGB(235, 60, 55)
local function watchCivilian(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local bar: BillboardGui? = nil
	local conn: RBXScriptConnection? = nil
	local function update()
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		local head = model:FindFirstChild("Head")
		local want = model:GetAttribute("Downed") == true and humanoid ~= nil and humanoid.Health > 0 and head ~= nil
		if not want then
			if bar then
				bar:Destroy()
				bar = nil
			end
			if conn then
				conn:Disconnect()
				conn = nil
			end
			return
		end
		local h = humanoid :: Humanoid
		if not bar then
			local b = Instance.new("BillboardGui")
			b.Name = "DownedBar"
			b.Adornee = head :: BasePart
			b.Size = BAR_SIZE
			b.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0) -- (world space: straight above the head from any camera angle; a StudsOffset leans with the camera, 2026-12-10)
			b.AlwaysOnTop = true
			b.MaxDistance = 120
			local back = Instance.new("Frame")
			back.Size = UDim2.fromScale(1, 1)
			back.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
			back.BorderSizePixel = 0
			back.Parent = b
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = back
			local stroke = Instance.new("UIStroke")
			stroke.Thickness = 1.5
			stroke.Color = Color3.new(0, 0, 0)
			stroke.Parent = back
			local fill = Instance.new("Frame")
			fill.Name = "Fill"
			fill.BackgroundColor3 = BAR_RED
			fill.BorderSizePixel = 0
			fill.Parent = back
			local fillCorner = corner:Clone()
			fillCorner.Parent = fill
			b.Parent = head
			bar = b
			conn = h.HealthChanged:Connect(update)
		end
		local fill = (bar :: BillboardGui):FindFirstChild("Fill", true) :: Frame
		fill.Size = UDim2.fromScale(math.clamp(h.Health / math.max(h.MaxHealth, 1), 0, 1), 1)
	end
	model:GetAttributeChangedSignal("Downed"):Connect(update)
	update()
end
for _, model in CollectionService:GetTagged("Civilian") do
	watchCivilian(model)
end
CollectionService:GetInstanceAddedSignal("Civilian"):Connect(watchCivilian)
