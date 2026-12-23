--!strict
-- The cash icon in front of a cash amount (2026-12-01, developer: "Add money logo on every cash GUI indicator").
-- CashIcon.attach(label) puts UI.Icons.Cash just left of the label's DRAWN text and keeps it there as the number changes
-- (any alignment, the kit's padding, the kit's KitText mirror on a skinned button). The text makes room for it: the
-- label's left padding grows by the icon, so a centred amount and its icon stay centred as a pair.
local Icons = require(script.Parent:WaitForChild("Icons"))

local CashIcon = {}

-- labels already bound here (a clone of a bound label carries a dead copy of the icon: it is replaced)
local bound: { [Instance]: ImageLabel } = setmetatable({}, { __mode = "k" }) :: any
local function fresh(label: Instance): ImageLabel?
	local icon = bound[label]
	if icon then
		return icon
	end
	local stale = label:FindFirstChild("CashIcon", true)
	if stale then
		stale:Destroy()
	end
	return nil
end

local GAP = 7 -- clear of the text's own 2 to 3 px outline
local PAD_X, PAD_Y = 8, 4 -- the kit's own padding (Kit.PAD_X, Kit.PAD_Y), kept when this label had none yet

local function alignFactor(label: TextLabel | TextButton): number
	local a = label.TextXAlignment
	return if a == Enum.TextXAlignment.Left then 0 elseif a == Enum.TextXAlignment.Right then 1 else 0.5
end

-- TextBounds are screen pixels, after every UIScale above; positions are not. The icon's own on-screen size over its
-- set size is that scale (2026-12-01: under the crate panel's 0.92 the icon sat on the price's first digit).
local function unscaled(icon: ImageLabel, px: number): number
	local k = if icon.Size.X.Offset > 0 and icon.AbsoluteSize.X > 0 then icon.AbsoluteSize.X / icon.Size.X.Offset else 1
	return px / k
end

-- The text actually drawn: the kit's KitText mirror when the label is skinned, else the label.
local function source(label: TextLabel | TextButton): TextLabel | TextButton
	local drawn = label:FindFirstChild("KitText")
	return if drawn and (drawn:IsA("TextLabel") or drawn:IsA("TextButton")) then drawn else label
end

-- A label not laid out yet (a card built before it is parented, a page not drawn) reads TextBounds 0, and the change
-- once it draws is not always signalled (2026-12-02: the garage's Tyres and Handling prices kept their icon on the
-- "1,"). place() calls this when it had no width to go by: it places again once there is one (a few seconds at most).
local RunService = game:GetService("RunService")
local function whenDrawn(label: TextLabel | TextButton, place: () -> (), state: { waiting: boolean })
	if state.waiting then
		return
	end
	state.waiting = true
	task.spawn(function()
		for _ = 1, 240 do
			RunService.Heartbeat:Wait()
			if source(label).TextBounds.X > 0 then
				break
			end
		end
		state.waiting = false
		if source(label).TextBounds.X > 0 then
			place()
		end
	end)
end

-- The kit pads a Luckiest Guy label down so its capitals look centred (Kit.ink); a child sits in that padded box, so it
-- goes back up by the same amount to stand level with the digits (2026-12-22: every coin sat 2 to 4 px low).
local function inkLift(src: Instance): number
	local ink = src:GetAttribute("KitInk")
	return if typeof(ink) == "Vector3" then -ink.X else 0
end

local function padOf(o: Instance, room: number): UIPadding
	local pad = o:FindFirstChildWhichIsA("UIPadding")
	if not pad then
		local p = Instance.new("UIPadding")
		p.Name = "KitPad" -- the kit sees a padding and leaves it be
		p.PaddingLeft = UDim.new(0, PAD_X)
		p.PaddingRight = UDim.new(0, PAD_X)
		p.PaddingTop = UDim.new(0, PAD_Y)
		p.PaddingBottom = UDim.new(0, PAD_Y)
		p.Parent = o
		pad = p
	end
	local padding = pad :: UIPadding
	if not padding:GetAttribute("CashRoom") then
		padding:SetAttribute("CashRoom", room)
		padding.PaddingLeft += UDim.new(0, room)
	end
	return padding
end

function CashIcon.attach(label: TextLabel | TextButton, size: number?): ImageLabel
	local existing = fresh(label)
	if existing then
		return existing
	end
	local s = size or math.max(14, math.floor(label.TextSize * 1.1 + 0.5))
	local settle = { waiting = false }
	local icon = Instance.new("ImageLabel")
	icon.Name = "CashIcon"
	icon.BackgroundTransparency = 1
	icon.Image = Icons.Cash
	icon.ScaleType = Enum.ScaleType.Fit
	icon.AnchorPoint = Vector2.new(1, 0.5)
	icon.Size = UDim2.fromOffset(s, s)
	bound[label] = icon

	local place: () -> ()
	function place()
		local src = source(label)
		local pad = padOf(src, s + GAP)
		if icon.Parent ~= src then
			icon.Parent = src
		end
		icon.ZIndex = src.ZIndex + 1
		icon.ImageTransparency = src.TextTransparency
		icon.Visible = src.Text ~= ""
		-- a child of a padded label is placed in its padded box, where the text is drawn too: the text's left edge
		-- there is (box - text) * f, f the alignment (0 left, 0.5 centre, 1 right)
		local f = alignFactor(src)
		local w = unscaled(icon, src.TextBounds.X)
		icon.Position = UDim2.new(f, -w * f - GAP, 0.5, inkLift(src))
		if src.Text ~= "" and src.TextBounds.X <= 0 then
			whenDrawn(label, place, settle)
		end
	end

	local hooked: { [Instance]: boolean } = {}
	local function hook(o: Instance)
		if hooked[o] then
			return
		end
		hooked[o] = true
		for _, prop in { "TextBounds", "TextXAlignment", "TextTransparency", "Text" } do
			o:GetPropertyChangedSignal(prop):Connect(place)
		end
		o:GetAttributeChangedSignal("KitInk"):Connect(place)
	end
	hook(label)
	label.ChildAdded:Connect(function(child)
		if child.Name == "KitText" then
			hook(child)
			task.defer(place)
		end
	end)
	local drawn = label:FindFirstChild("KitText")
	if drawn then
		hook(drawn)
	end
	place()
	return icon
end

-- CashIcon.inline(label): for a price inside words ("ROLL  300", "BUY  1,200", "UPGRADE  500"): the icon goes right
-- before the number. The text gets spaces where the icon sits (re-done whenever a controller sets new text); a text
-- with no number at its end ("ROLL  FREE", "OWNED", "MAXED") shows no icon. Plain (non rich) text only.
local TextService = game:GetService("TextService")
local MEASURE = Vector2.new(10000, 10000)
local function widthOf(text: string, size: number): number
	local ok, v = pcall(TextService.GetTextSize, TextService, text, size, Enum.Font.FredokaOne, MEASURE)
	return if ok then v.X else #text * size * 0.5
end

function CashIcon.inline(label: TextLabel | TextButton, size: number?): ImageLabel
	local existing = fresh(label)
	if existing then
		return existing
	end
	local icon = Instance.new("ImageLabel")
	icon.Name = "CashIcon"
	icon.BackgroundTransparency = 1
	icon.Image = Icons.Cash
	icon.ScaleType = Enum.ScaleType.Fit
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Visible = false
	bound[label] = icon
	local written: string? = nil -- the text this module wrote last (its own change is not a new text)
	local prefixShare, gapShare = 0, 0 -- of the whole text's width, as measured (the drawn width can differ)
	local settle = { waiting = false }
	local function iconSize(): number
		return size or math.max(14, math.floor(label.TextSize * 1.05 + 0.5))
	end

	local place: () -> ()
	function place()
		local src = source(label)
		if icon.Parent ~= src then
			icon.Parent = src
		end
		icon.ZIndex = src.ZIndex + 1
		icon.ImageTransparency = src.TextTransparency
		if not icon.Visible then
			return
		end
		if src.TextBounds.X <= 0 then
			whenDrawn(label, place, settle)
		end
		local s = iconSize()
		icon.Size = UDim2.fromOffset(s, s)
		local f = alignFactor(src)
		local w = unscaled(icon, src.TextBounds.X)
		-- in the padded box: text starts at (box - w) * f; the icon sits centred in the spaces after the prefix
		icon.Position = UDim2.new(f, -w * f + w * prefixShare + (w * gapShare - s) / 2, 0.5, inkLift(src))
	end

	local function retext()
		local text = label.Text
		if text == written then
			return
		end
		-- the number is a whole word at the end ("ROLL  FREE x2" has none), or the whole text; long ones are short (1.2M)
		local prefix, number = string.match(text, "^(.*%s)(%d[%d,%.]*[KMBT]?)$")
		if not prefix then
			number = string.match(text, "^(%d[%d,%.]*[KMBT]?)$")
			prefix = if number then "" else nil
		end
		if not prefix or not number or label.RichText then
			icon.Visible = false
			written = nil
			place()
			return
		end
		prefix = string.gsub(prefix, "%s+$", "")
		local s = iconSize()
		local ts = label.TextSize
		local space = math.max(1, widthOf(" ", ts))
		local lead = if prefix == "" then "" else prefix .. " "
		local n = math.ceil((s + GAP * 2) / space)
		written = lead .. string.rep(" ", n) .. number
		local whole = math.max(1, widthOf(written :: string, ts))
		prefixShare = (if lead == "" then 0 else widthOf(lead, ts)) / whole
		gapShare = n * space / whole
		icon.Visible = true
		label.Text = written :: string
		place()
	end

	local hooked: { [Instance]: boolean } = {}
	local function hook(o: Instance)
		if hooked[o] then
			return
		end
		hooked[o] = true
		for _, prop in { "TextBounds", "TextXAlignment", "TextTransparency" } do
			o:GetPropertyChangedSignal(prop):Connect(place)
		end
		o:GetAttributeChangedSignal("KitInk"):Connect(place)
	end
	hook(label)
	label:GetPropertyChangedSignal("Text"):Connect(retext)
	label.ChildAdded:Connect(function(child)
		if child.Name == "KitText" then
			hook(child)
			task.defer(place)
		end
	end)
	local drawn = label:FindFirstChild("KitText")
	if drawn then
		hook(drawn)
	end
	retext()
	place()
	return icon
end

return CashIcon
