--!strict
-- SHARED BETWEEN THE "FPS System" AND "Robbery System" PLACES.
-- The EXECUTABLE CODE is identical in both copies -- keep it that way, so merging the two places is
-- a folder union rather than a reconciliation. Only the surrounding commentary differs, where each
-- place cites its own call sites.
--
-- Fade in / fade out for whole GUI trees, so nothing ever pops on or off.
--
-- WHY NOT JUST TWEEN THE ROOT: neither ScreenGui nor Frame has a single "group alpha" property, so
-- a fade has to drive every descendant's own transparency. (CanvasGroup does have
-- GroupTransparency, but adopting it would mean re-parenting every existing panel's children into a
-- new node, breaking the paths the controllers look elements up by.)
--
-- WHY THE HIDE IS DEFERRED: an exit animation is impossible to play if the thing is already hidden.
-- Callers set `.Enabled = false` / `.Visible = false` directly from many paths. Rather than rewrite
-- every call site, this observes the flag, immediately puts it back, plays the fade, and only then
-- really hides -- so existing code animates for free.

local TweenService = game:GetService("TweenService")

local Transitions = {}

local DEFAULT_DURATION = 0.22

-- Pop and fade (CityMergeDeviation, 2026-11-30, developer: "I need teh transition between each GUI to be have like a
-- interactive transition, not just a sudden cut here and there"; picker "Pop and fade"): a bind given `opts.pop` (the
-- panel frame) also grows that frame from POP_FROM to 1 with a small overshoot (Back) while it fades in, and shrinks it
-- back to POP_FROM while it fades out over POP_OUT seconds. The Robbery place is frozen, so this module no longer
-- matches its copy there byte for byte.
local POP_FROM = 0.92
local POP_OUT = 0.15

-- The UIScale a pop drives: the frame's own "Pop" (made when missing). Nil when the frame carries another UIScale (a
-- fit or responsive scale has another owner, and two UIScales on one object conflict): that frame fades only.
local function popScale(target: GuiObject?): UIScale?
	if not target then
		return nil
	end
	local pop = target:FindFirstChild("Pop")
	if pop and pop:IsA("UIScale") then
		return pop
	end
	if target:FindFirstChildOfClass("UIScale") then
		return nil
	end
	local made = Instance.new("UIScale")
	made.Name = "Pop"
	made.Parent = target
	return made
end

-- Plays the pop on `target` (true = in, false = out). Used by every bind with `opts.pop` and by panels that build their
-- frame on open (PlayerCard).
function Transitions.pop(target: GuiObject, shown: boolean, duration: number?)
	local scale = popScale(target)
	if not scale then
		return
	end
	if shown then
		scale.Scale = POP_FROM
		TweenService:Create(scale, TweenInfo.new(duration or DEFAULT_DURATION, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	else
		TweenService:Create(scale, TweenInfo.new(duration or POP_OUT, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = POP_FROM }):Play()
	end
end

-- Resting transparency per node, so a fade-in returns each element to what it was AUTHORED as
-- rather than forcing everything to 0 (which would make deliberately-translucent panels opaque).
--
-- Weak-keyed on purpose: a panel that is cloned on open and destroyed on close (the FPS place's
-- PlayerCard) would otherwise leave one dead entry behind per open, for the whole session.
local cache = (setmetatable({}, { __mode = "k" }) :: any) :: { [Instance]: { [Instance]: { [string]: number } } }

-- Where every fader last left each tree (2026-11-30): its alpha, and its last fade's tweens. Two faders can drive one
-- tree (the puzzles' focus mode fades the HUD while UI.Panels' hide also fades it), so a re-read of the resting look
-- is safe only when no fader holds the tree faded (alpha 0) and none is mid-fade. Reading it while the focus mode
-- held the HUD at 1 recorded "rest = invisible" and the HUD came back transparent.
local alphaOf = (setmetatable({}, { __mode = "k" }) :: any) :: { [Instance]: number }
-- Each tree's running fade tweens. A fade's onDone runs when ONE of its tweens completes; the others can finish a frame
-- later and write their goal back, so a direct set first cancels them (2026-11-30: the HUD came back transparent).
local running = (setmetatable({}, { __mode = "k" }) :: any) :: { [Instance]: { Tween } }
-- Asks the tweens themselves, not the clock (2026-12-24: after a frame that took seconds the fade's time was over but its
-- tweens had not moved yet; a menu opened then read the HUD at transparency 1 as its rest, and the minimap, the MENU
-- tray and the crew strip stayed blank for good).
local function atRest(root: Instance): boolean
	if (alphaOf[root] or 0) ~= 0 then
		return false
	end
	for _, tween in running[root] or {} do
		local state = tween.PlaybackState
		if state == Enum.PlaybackState.Begin or state == Enum.PlaybackState.Delayed or state == Enum.PlaybackState.Playing then
			return false
		end
	end
	return true
end
local function cancelRunning(root: Instance)
	local tweens = running[root]
	if tweens then
		running[root] = nil
		for _, tween in tweens do
			tween:Cancel()
		end
	end
end

local function tweenInfo(duration: number): TweenInfo
	return TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
end

-- Every transparency-ish property a node owns. A TextLabel has two (background AND text), so this
-- returns a list rather than one name.
local function fadeProps(inst: Instance): { string }
	local props = {}
	if inst:IsA("GuiObject") then
		table.insert(props, "BackgroundTransparency")
	end
	if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
		table.insert(props, "TextTransparency")
		table.insert(props, "TextStrokeTransparency")
	elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") or inst:IsA("ViewportFrame") then
		-- (a 3D portrait too, 2026-12-24: on a small phone the crew strip only fades, and its faces lay over every menu)
		table.insert(props, "ImageTransparency")
	elseif inst:IsA("UIStroke") then
		table.insert(props, "Transparency")
	end
	return props
end

-- A GuiObject parented INSIDE a script is a template, not something on screen -- e.g. the hotbar
-- slot at Custom Inventory.InventoryController.toolButton. Fading one achieves nothing visually,
-- and it actively corrupts the UI: while the tree is hidden the template sits at transparency 1, so
-- any clone taken in that window is born invisible, and DescendantAdded then records THAT as the
-- clone's RESTING value -- leaving the new element permanently invisible even after the tree fades
-- back in. That is exactly how equipping a weapon with a panel open emptied the hotbar.
-- Templates kept as an ordinary child of the tree (the Robbery place's NotificationTemplate) cannot
-- be detected structurally, so they opt out explicitly with a UITransitionIgnore attribute. Checked
-- up the ancestry so tagging the template root covers everything inside it.
local function isTemplate(inst: Instance): boolean
	if inst:FindFirstAncestorWhichIsA("LuaSourceContainer") then
		return true
	end
	local node: Instance? = inst
	while node do
		if node:GetAttribute("UITransitionIgnore") == true then
			return true
		end
		node = node.Parent
	end
	return false
end

local function makeTracker(root: Instance)
	local base: { [Instance]: { [string]: number } } = {}
	local function capture(inst: Instance)
		if isTemplate(inst) then return end
		local props = fadeProps(inst)
		if #props == 0 then return end
		local entry = {}
		for _, prop in ipairs(props) do
			entry[prop] = (inst :: any)[prop]
		end
		base[inst] = entry
	end
	for _, d in ipairs(root:GetDescendants()) do capture(d) end
	if root:IsA("GuiObject") then capture(root) end
	-- A page inside this tree that is mid-swap or held faded shows a passing look, not its rest: its own last reading
	-- stands (2026-12-01: the crate panel opened while its Reveal page faded in, read the page at transparency 1 as its
	-- rest, and the reward screen stayed blank but for the weapon picture).
	for sub, subBase in pairs(cache) do
		if sub ~= root and not atRest(sub) and sub:IsDescendantOf(root) then
			for inst, entry in pairs(subBase) do
				if base[inst] then
					base[inst] = table.clone(entry)
				end
			end
		end
	end
	return base, capture
end

local function baseFor(root: Instance)
	local base = cache[root]
	if not base then
		base = (makeTracker(root))
		cache[root] = base
	end
	return base
end

-- Re-read a tree's resting look (elements added since, a controller's own changes) before driving it with fade().
-- Only while it is at rest: a tree held faded keeps its last reading (see atRest).
function Transitions.refresh(root: Instance)
	if atRest(root) then
		cache[root] = (makeTracker(root))
	end
end

-- alpha 0 = fully at rest, 1 = fully invisible.
function Transitions.fade(root: Instance, alpha: number, duration: number?, onDone: (() -> ())?)
	local base = baseFor(root)
	local info = tweenInfo(duration or DEFAULT_DURATION)
	alphaOf[root] = alpha
	cancelRunning(root)
	local tweens = {}
	running[root] = tweens
	local last: Tween? = nil
	for inst, entry in pairs(base) do
		if inst.Parent then
			local goal = {}
			for prop, restValue in pairs(entry) do
				goal[prop] = restValue + (1 - restValue) * alpha
			end
			local tween = TweenService:Create(inst, info, goal)
			table.insert(tweens, tween)
			tween:Play()
			last = tween
		end
	end
	if onDone then
		if last then
			last.Completed:Connect(function() onDone() end)
		else
			onDone()
		end
	end
end

-- Applies an alpha instantly, with no tween. Used to pre-hide a tree before its entrance.
function Transitions.set(root: Instance, alpha: number)
	alphaOf[root] = alpha
	cancelRunning(root)
	for inst, entry in pairs(baseFor(root)) do
		if inst.Parent then
			for prop, restValue in pairs(entry) do
				(inst :: any)[prop] = restValue + (1 - restValue) * alpha
			end
		end
	end
end

-- Page change inside a panel (2026-12-01, developer: "There's no transitions between changing frames such as changing
-- the page and whatnot, add interactive transitions between them"): the old page drifts PAGE_SHIFT px toward the way
-- you are going and fades out while the new one drifts in from the other side and fades in, over PAGE_TIME.
-- `direction` 1 = forward (pages move left), -1 = back (move right), 0 = straight cross-fade with a small pop.
-- Pages keep their own resting Position (read the first time a page is swapped, never mid-move).
local PAGE_TIME = 0.26
local PAGE_SHIFT = 36
local pageRest = (setmetatable({}, { __mode = "k" }) :: any) :: { [GuiObject]: UDim2 }
local pageGeneration = (setmetatable({}, { __mode = "k" }) :: any) :: { [GuiObject]: number }

function Transitions.swap(from: GuiObject?, to: GuiObject?, direction: number?)
	local dir = direction or 1
	local info = TweenInfo.new(PAGE_TIME, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	local function restOf(page: GuiObject): UDim2
		local rest = pageRest[page]
		if not rest then
			rest = page.Position
			pageRest[page] = rest
		end
		return rest
	end
	if from and from ~= to and from.Visible then
		local rest = restOf(from)
		local generation = (pageGeneration[from] or 0) + 1
		pageGeneration[from] = generation
		Transitions.refresh(from)
		local move = TweenService:Create(from, TweenInfo.new(PAGE_TIME * 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = rest + UDim2.fromOffset(-dir * PAGE_SHIFT, 0),
		})
		move:Play()
		Transitions.fade(from, 1, PAGE_TIME * 0.6, function()
			if pageGeneration[from] ~= generation then
				return
			end
			-- the drift stops first (2026-12-01): a panel closing mid-swap cancels the fade, so this ran while the drift
			-- was still moving and the drift then left the page 36 px off (the weapon grid over the loadout slots)
			move:Cancel()
			from.Visible = false
			from.Position = rest
			Transitions.set(from, 0)
		end)
	end
	if to then
		local rest = restOf(to)
		pageGeneration[to] = (pageGeneration[to] or 0) + 1
		if not to.Visible then
			Transitions.refresh(to)
			Transitions.set(to, 1)
			to.Position = rest + UDim2.fromOffset(dir * PAGE_SHIFT, 0)
			to.Visible = true
		end
		TweenService:Create(to, info, { Position = rest }):Play()
		Transitions.fade(to, 0, PAGE_TIME)
		if dir == 0 then
			Transitions.pop(to, true, PAGE_TIME)
		end
	end
end

-- Each bound GUI's LOGICAL state (2026-12-02): false from the moment it is closed, though it stays on screen for its
-- exit fade. DeathScreen records this, not the raw property: a puzzle closed at death was caught mid-fade (on) and
-- switched back on at respawn.
local shownState = (setmetatable({}, { __mode = "k" }) :: any) :: { [Instance]: boolean }
function Transitions.shown(root: Instance): boolean?
	return shownState[root]
end

-- Core binding. `property` is "Enabled" (ScreenGui) or "Visible" (GuiObject).
--
-- onShow/onHide report the LOGICAL state, never the momentary re-show this performs to play the
-- exit. Consumers must use these rather than watching the property themselves, or they will see a
-- spurious show/hide pair on every close.
local function bind(root: Instance, property: string, opts)
	opts = opts or {}
	local duration = opts.duration or DEFAULT_DURATION
	local popTarget: GuiObject? = opts.pop
	local outDuration = if popTarget then POP_OUT else duration
	local generation = 0

	local base, capture = makeTracker(root)
	cache[root] = base

	-- The resting look is read again at each open and close (2026-11-30), not only once at bind time: the map's ROUTE SET
	-- button, the admin panel's tabs and the crate pages change their own transparency while open or shut, and a fade
	-- back to a stale rest undid it. Only while the tree is at rest (atRest: no fader holds it faded or is mid-fade),
	-- else the last reading stands. A finished close puts the tree back at rest while hidden, so the next open starts
	-- from what its controller set.
	local function recapture()
		if not atRest(root) then return end
		base, capture = makeTracker(root)
		cache[root] = base
	end

	local function isOn(): boolean
		return (root :: any)[property] == true
	end
	shownState[root] = isOn()

	-- Self-writes are COUNTED, not flagged.
	--
	-- Roblox runs Deferred signal behaviour: a property-changed callback runs AFTER the assignment
	-- returns, so the obvious `suppress = true; write; suppress = false` is already cleared by the
	-- time the callback fires. The re-show performed to play an exit then reads as a brand-new
	-- entrance, the fade reverses, and the GUI never actually closes.
	--
	-- A counter is correct under BOTH behaviours: each real change queues exactly one callback and
	-- callbacks fire in order, so consuming one credit per self-write always pairs up. Writing the
	-- value it already holds fires nothing, so that case must not take a credit either.
	local selfWrites = 0
	local function write(value: boolean)
		if isOn() == value then return end
		selfWrites += 1;
		(root :: any)[property] = value
	end

	-- Children created later must join the tree at the alpha it is currently showing, not at full
	-- opacity. Since 2026-11-30 a hidden tree rests at its own look (a finished close puts it back), so only a child
	-- added during a fade-out joins faded; one added while hidden keeps its look (the map's pins and the fingerprint's
	-- rings are built while their panel is shut, and the open re-reads the resting look).
	local currentAlpha = 0
	root.DescendantAdded:Connect(function(d)
		capture(d)
		local entry = base[d]
		if entry and currentAlpha > 0 then
			for prop, restValue in pairs(entry) do
				(d :: any)[prop] = restValue + (1 - restValue) * currentAlpha
			end
		end
	end)

	local function onChanged()
		if selfWrites > 0 then
			selfWrites -= 1
			return
		end
		generation += 1
		local myGeneration = generation

		if isOn() then
			shownState[root] = true
			recapture()
			currentAlpha = 0
			Transitions.set(root, 1)
			Transitions.fade(root, 0, duration)
			if popTarget then Transitions.pop(popTarget, true, duration) end
			if opts.onShow then opts.onShow() end
		else
			shownState[root] = false
			write(true)
			recapture()
			currentAlpha = 1
			if opts.onHide then opts.onHide() end
			if popTarget then Transitions.pop(popTarget, false, outDuration) end
			Transitions.fade(root, 1, outDuration, function()
				if myGeneration ~= generation then return end
				write(false)
				currentAlpha = 0
				Transitions.set(root, 0)
			end)
		end
	end

	root:GetPropertyChangedSignal(property):Connect(onChanged)
	return root
end

function Transitions.bindScreen(screen: ScreenGui, opts)
	return bind(screen, "Enabled", opts)
end

function Transitions.bindFrame(frame: GuiObject, opts)
	return bind(frame, "Visible", opts)
end

return Transitions
