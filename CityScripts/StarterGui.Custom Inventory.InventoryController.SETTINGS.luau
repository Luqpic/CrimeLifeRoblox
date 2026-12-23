local module = {OBJECTS = {}, SETTINGS = {}, slotAmount = 4}
module.OBJECTS.HotBar = {}
module.OBJECTS.Inventory = {}

-- SETTINGS
local SETTINGS = module.SETTINGS
-- Hotbar slot colours, retuned to the redesign palette (ReplicatedStorage.UI.Theme). This package
-- sets these on every slot at runtime, so they OVERRIDE whatever the toolButton template carries --
-- styling the template alone left every slot black. This module is the one owner of slot colour, so
-- the change belongs here.
--
-- Written as literals rather than requiring UI.Theme because this package is capability-sandboxed
-- and a require across that boundary fails. Values are Theme's Raised, Accent and Danger.
SETTINGS.DEFAULT_COLOR = Color3.fromRGB(30, 34, 44) -- Theme Raised #1E222C -- unequipped
SETTINGS.EQUIPPED_COLOR = Color3.fromRGB(203, 242, 60) -- Theme Accent #CBF23C -- equipped
-- The equipped slot used to be a flat block of full-strength acid, which read louder than the
-- weapon icon sitting on it. Semi-transparent, with the UIGradient on the toolButton template
-- turning it into a vertical ramp, keeps the selection obvious without shouting.
-- 2026-11-30 GUI revamp: the slot is now a kit image (UI.Kit Slot / SlotSelected, gold rim when
-- equipped), so the gradient ramp no longer fades it.
SETTINGS.EQUIPPED_TRANSPARENCY = 0
SETTINGS.DEFAULT_TRANSPARENCY = 0

-- Applied to the slot's UIGradient, NOT to BackgroundTransparency. The hover effect further down
-- caches BackgroundTransparency into a RestingTransparency attribute on MouseEnter and tweens it,
-- so anything written there during a hover is overwritten mid-interaction -- measured: equipping a
-- slot while the cursor was on it left it back at 0. UIGradient.Transparency is untouched by that
-- effect, so the equipped slot keeps its ramp whatever the pointer is doing.
local function paintEquipState(frame: GuiObject, equipped: boolean)
	local gradient = frame:FindFirstChildOfClass("UIGradient")
	if gradient then
		gradient.Transparency = NumberSequence.new(
			if equipped then SETTINGS.EQUIPPED_TRANSPARENCY else SETTINGS.DEFAULT_TRANSPARENCY
		)
	end
end
SETTINGS.DISABLED_COLOR = Color3.fromRGB(255, 75, 75) -- Theme Danger #FF4B4B -- disabled

-- Hover outline. A slot's existing hover is a 0.15 lift in BackgroundTransparency, which on a dark
-- slot is easy to miss; this puts an accent edge around the slot the pointer is actually on.
-- Created at rest fully transparent and faded in, so hovering never changes the slot's layout.
SETTINGS.HOVER_STROKE_COLOR = SETTINGS.EQUIPPED_COLOR -- Theme Accent #CBF23C, same green as equipped
-- 0 since the GUI revamp: a Border stroke is a square box around the rounded kit slot.
SETTINGS.HOVER_STROKE_THICKNESS = 0
SETTINGS.HOVER_STROKE_TWEEN = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- Equip/unequip click feedback.
--
-- Built here rather than through ReplicatedStorage.UI.Sounds for the same reason the colours above
-- are literals: this package is capability-sandboxed and a require across that boundary fails. The
-- find-or-create against SoundService matches what UI.Sounds does, so however many slots ask for it
-- there is one Sound instance.
SETTINGS.EQUIP_SOUND_ID = "rbxassetid://134782976018004"
local function equipSound(): Sound
	local SoundService = game:GetService("SoundService")
	local sound = SoundService:FindFirstChild("InventoryEquipSound")
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = "InventoryEquipSound"
		sound.SoundId = SETTINGS.EQUIP_SOUND_ID
		sound.Volume = 0.6
		sound.Parent = SoundService
	end
	return sound
end

-- Finds the slot's hover outline, creating it on first hover. Not built with the slot because slots
-- are cloned from a template this package owns and reparented on every swap; attaching lazily means
-- one code path covers hotbar slots, inventory slots and anything rebuilt by a drag.
local function hoverStroke(frame: GuiObject): UIStroke
	local stroke = frame:FindFirstChild("HoverOutline")
	if not stroke or not stroke:IsA("UIStroke") then
		stroke = Instance.new("UIStroke")
		stroke.Name = "HoverOutline"
		stroke.Color = SETTINGS.HOVER_STROKE_COLOR
		stroke.Thickness = SETTINGS.HOVER_STROKE_THICKNESS
		stroke.Transparency = 1
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = frame
	end
	return stroke
end
-- Kit pieces (ReplicatedStorage.UI.Kit PIECES Slot / SlotSelected), literals because this package
-- cannot require across its sandbox. The template carries the matching SliceCenter.
SETTINGS.DEFAULT_IMAGEID = "rbxassetid://112596867825711"
SETTINGS.EQUIPPED_IMAGEID = "rbxassetid://115926860577156"
SETTINGS.DISABLED_IMAGEID = "rbxassetid://112596867825711"
SETTINGS.INVENTORY_KEYBIND = nil -- KeyCode to open the Inventory itself (set to nil to disable the Inventory or Backpack)
SETTINGS.DRAG_OUTSIDE_TO_DROP = false -- If set to true any tool you drag outside of the Inventory or HotBar will be dropped to the floor
SETTINGS.SHOW_EMPTY_TOOL_FRAMES_IN_HOTBAR = false -- If set to true it will display all the tool frames in the HotBar even if they are empty and the Inventory closed
SETTINGS.SCROLL_HOTBAR_WITH_WHEEL = false -- If set to true it will enable you to scroll the HotBar with the mouse wheel
SETTINGS.EQUIP_TOUCH_SENSITIVITY = 60 -- The limit of how much you can drag a tool before it dosent equips/unequips it when you release it
SETTINGS.OPEN_BUTTON = true
SETTINGS.ALWAYS_SHOW_TOOL_NAME = false

































-- services
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

-- Equipping goes through the server (see ServerScriptService.Weapons.Scripts.EquipService). A
-- client-side Humanoid:EquipTool() only moves the Tool in this client's own view; the server keeps
-- it in the Backpack, and validateShot rejects every shot from a weapon that is not parented to the
-- character. So the request is sent instead of applied locally, and the slot's own AncestryChanged
-- handler (see updateEquipped) repaints the frame when the server's reparent replicates back.
local equipRequest = ReplicatedStorage.Weapons.Remotes.EquipRequest

--// PLAYER
local player = game:GetService("Players").LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mouse = player:GetMouse()

--// INVENTORY_SYSTEM \\--
local inventoryGui = script.Parent.Parent
local hotbar = inventoryGui.hotBar
local inventoryFrame = inventoryGui.Inventory
local toolButton = script.Parent.toolButton

-- Brief feedback for a completed drag-drop: a quick pop plus a white flash that fades out on its
-- own. Self-cleaning, so every call site can fire-and-forget it.
--
-- The pop is driven by a UIScale rather than the frame's Size: both the hotbar and the inventory
-- grid are UIGridLayouts, which rewrite every child's Size on each layout pass, so a Size tween is
-- silently overridden. Measured on a live slot: writing Size * 1.12 left AbsoluteSize at 53x53,
-- while a UIScale of 1.12 rendered 59.36x59.36. UIScale sits outside the layout's control.
local function playDropFeedback(frame: ImageButton)
	local flash = Instance.new("UIStroke")
	flash.Name = "DropFlash"
	flash.Color = Color3.new(1, 1, 1)
	flash.Thickness = 4
	flash.Transparency = 0.2
	flash.Parent = frame

	local existing = frame:FindFirstChild("DropPop")
	if existing then
		existing:Destroy()
	end
	local pop = Instance.new("UIScale")
	pop.Name = "DropPop"
	pop.Scale = 1
	pop.Parent = frame

	TweenService:Create(pop, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Scale = 1.12,
	}):Play()
	task.delay(0.08, function()
		if pop.Parent then
			local settle = TweenService:Create(pop, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Scale = 1,
			})
			settle:Play()
			settle.Completed:Connect(function()
				pop:Destroy()
			end)
		end
	end)

	local fadeTween = TweenService:Create(
		flash,
		TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Transparency = 1 }
	)
	fadeTween:Play()
	fadeTween.Completed:Connect(function()
		flash:Destroy()
	end)
end

local EnumKeys = {
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Four,
	Enum.KeyCode.Five,
	Enum.KeyCode.Six,
	Enum.KeyCode.Seven,
	Enum.KeyCode.Eight,
	Enum.KeyCode.Nine,
}
-- tool object methods
local toolObjectMetatable = {}
toolObjectMetatable.__index = toolObjectMetatable

function toolObjectMetatable:isEquipped() -- Checks if the current object.Tool is equipped
	local character = player.Character

	if character then
		return self.Tool.Parent == player.Character
	else
		return false
	end
end

function toolObjectMetatable:DisconnectAll() -- Makes a cleanup of connections and binds as well as deletes object.Frame
	for _, v in pairs(self.CONNECTIONS) do
		v:Disconnect()
	end

	self.didRemoval = true

	if (inventoryFrame.Visible or module.SETTINGS.SHOW_EMPTY_TOOL_FRAMES_IN_HOTBAR) and self.Frame.Parent ~= inventoryGui and self.Frame.Parent ~= inventoryFrame.Frame then
		local toolName = self.Frame:FindFirstChild("toolName")
		local toolAmount = self.Frame:FindFirstChild("toolAmount")
		local toolIcon = self.Frame:FindFirstChild("toolIcon")

		if toolName and toolAmount and toolIcon then
			toolName.Text = ""
			toolAmount.Text = ""
			toolIcon.Image = ""
		end
		self.Frame.BackgroundColor3 = SETTINGS.DEFAULT_COLOR
		self.Frame.Image = SETTINGS.DEFAULT_IMAGEID
	else
		self.Frame:Destroy()
	end

	if self.Parent == "HotBar" and self.Position then
		ContextActionService:UnbindAction(self.Position .. "hotBar")
		module.OBJECTS.HotBar[self.Position] = nil
	elseif self.Parent == "Inventory" then
		module.OBJECTS.Inventory[self.Tool.Name] = nil
	end
	self = nil
end

function toolObjectMetatable:updateIcon() -- Updates the tool Texture
	local tool = self.Tool
	local frame = self.Frame
	local textureId = tool.TextureId

	if textureId == "" or textureId == nil then
		frame.toolName.Visible = true
		frame.toolIcon.Visible = false
		frame.toolIcon.Image = ""
	else
		frame.toolName.Visible = SETTINGS.ALWAYS_SHOW_TOOL_NAME
		frame.toolIcon.Visible = true
		frame.toolIcon.Image = textureId
	end
end

function toolObjectMetatable:getParentInstance()
	return self.Parent == "Inventory" and inventoryFrame.Frame or hotbar
end

function toolObjectMetatable:showDescription() -- Shows the object.Tool.ToolTip
	local toolDescription = self.Tool.ToolTip
	local frame = self.Frame
	if toolDescription == "" then
		return
	end

	local descriptionFrame = Instance.new("TextLabel")
	descriptionFrame.Name = "descriptionFrame"
	descriptionFrame.AnchorPoint = Vector2.new(0.5, 0)
	descriptionFrame.Font = Enum.Font.SourceSansSemibold
	descriptionFrame.TextColor = BrickColor.Black()
	descriptionFrame.TextSize = 14
	descriptionFrame.BorderSizePixel = 0
	descriptionFrame.BackgroundColor = BrickColor.White()
	descriptionFrame.ZIndex = 99
	descriptionFrame.TextWrapped = true
	descriptionFrame.Parent = inventoryGui

	local corner = Instance.new("UICorner")
	corner.Parent = descriptionFrame
	corner.CornerRadius = UDim.new(0.12, 0)

	local textBounds = TextService:GetTextSize(toolDescription, descriptionFrame.TextSize, descriptionFrame.Font, Vector2.new(400, 1000)) + Vector2.new(10, 4)
	descriptionFrame.Size = UDim2.new(0, textBounds.X, 0, textBounds.Y)
	descriptionFrame.Position = UDim2.new(0, frame.AbsolutePosition.X + (frame.AbsoluteSize.X / 2), 0, frame.AbsolutePosition.Y - textBounds.Y - 2 + 57)
	descriptionFrame.Text = toolDescription
	self.DescriptionFrame = descriptionFrame
	game:GetService("Debris"):AddItem(descriptionFrame, 15)
end

function toolObjectMetatable:removeDescription() -- Destroys the object.DescriptionFrame created by object:showDescription()
	if self.DescriptionFrame then
		self.DescriptionFrame:Destroy()
	end
end

function module:removeCurrentDescription() -- Destroys any current active descriptionFrame
	local descriptionFrame = inventoryGui:FindFirstChild("descriptionFrame")
	if descriptionFrame then
		descriptionFrame:Destroy()
	end
end

function module:getObjectFromTool(tool: Tool) -- Returns the ToolObject of a Tool
	local function searchToolObject(toolParent)
		for _, toolObject in pairs(toolParent) do
			if toolObject.Tool == tool then 
				return toolObject 
			end
		end
	end
	
	return searchToolObject(self.OBJECTS.HotBar) or searchToolObject(self.OBJECTS.Inventory)
end

function module:getToolPosition(tool: Tool) -- Returns the tool position on the hotbar (if in inventory retuns nil)
	local toolObject = self:getObjectFromTool(tool)
	return toolObject and toolObject.Position
end

function module:searchTool() -- Handler for the tool search feature in the inventory
	local toolName: string = inventoryFrame.SearchBox.Text
	if toolName == "" then
		for _, toolObject in pairs(self.OBJECTS["Inventory"]) do
			toolObject.Frame.Visible = true
		end
	elseif toolName then
		for _, toolObject in pairs(self.OBJECTS["Inventory"]) do
			toolObject.Frame.Visible = string.find(toolObject.Name:lower(), toolName:lower()) and true or false
		end
	end
end

function module:lockSlots(unequipCurrentTool: boolean) -- Locks the slots so they cant be equipped or unequipped
	self.slotsLocked = true
	
	if unequipCurrentTool then
		-- Through the server as well, so a death actually takes the weapon out of the character's
		-- hands everywhere rather than only in this client's view.
		equipRequest:FireServer(nil, false)
	end
end
function module:unlockSlots() -- Unlocks the slots so they can be equipped and unequipped again
	self.slotsLocked = false
end
function module:lockSlotsPosition() -- Locks the slots position so they cant be moved around
	self.slotsPositionLocked = true
end
function module:unlockSlotsPosition() -- Unlocks the slots positions so they can be moved again
	self.slotsPositionLocked = false
end

function module:newTool(tool: Tool)
	-- 2026-12-19: a carried supply (attribute IsSupplyCarryTool) is held, not owned: it never takes a slot (developer:
	-- "when I hold an item, tehre's liek a new slot on my loadout").
	if tool:GetAttribute("toolAdded") or not tool:IsA("Tool") or tool:GetAttribute("IsSupplyCarryTool") then
		return
	end

	local length = 0
	for _, _ in pairs(module.OBJECTS.HotBar) do
		length += 1
	end

	module:addTool(tool, length == self.slotAmount and "Inventory" or "HotBar", tool:GetAttribute("position"))
end

function module:addTool(tool: Tool, parent: string, position: number, isUserDrop: boolean?)
	tool:SetAttribute("position", nil)
	if position == -1 then
		parent = "Inventory"
		position = nil
	end

	if not position and parent == "HotBar" then
		for index = 1, self.slotAmount do
			if self.OBJECTS.HotBar[index] == nil then
				position = index
				break
			end
		end
	end

	if position and hotbar:FindFirstChild(position) then
		hotbar:FindFirstChild(position):Destroy()
	end

	local frame = toolButton:Clone()
	local amount = tool:GetAttribute("amount") or 1
	if amount > 1 then
		frame.toolAmount.Text = "x" .. amount
	end
	frame.toolName.Text = tool.Name
	frame.Parent = parent == "Inventory" and inventoryFrame.Frame or hotbar
	frame.Name = parent == "Inventory" and tool.Name or position
	frame.toolNumber.Text = parent == "Inventory" and "" or position

	local object = {}
	setmetatable(object, toolObjectMetatable)

	object.Tool = tool
	object.Frame = frame
	object.Parent = parent
	object.Position = position
	object.Name = tool.Name
	self.OBJECTS[parent][position == nil and frame.Name or position] = object
	local function manageTool(_, inputState, inputObject)
		if inputObject and inputObject.UserInputType ~= Enum.UserInputType.Keyboard and inputObject.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if
			not humanoid
			or humanoid.Health <= 0
			or not tool.Parent
			or inputState == Enum.UserInputState.End
			or self.slotsLocked
		then
			return
		end

		if object:isEquipped() then -- if tool is equipped then unequip it
			equipRequest:FireServer(tool, false)
			frame.BackgroundColor3 = SETTINGS.DEFAULT_COLOR
			frame.Image = SETTINGS.DEFAULT_IMAGEID
			module.currentlyEquipped = nil
		elseif tool.Enabled then -- if tool isnt equipped then equip it
			equipRequest:FireServer(tool, true)
			if module.currentlyEquipped and module.currentlyEquipped.Parent then
				module.currentlyEquipped.BackgroundColor3 = SETTINGS.DEFAULT_COLOR
				module.currentlyEquipped.Image = SETTINGS.DEFAULT_IMAGEID
			end
			module.currentlyEquipped = frame
			frame.BackgroundColor3 = SETTINGS.EQUIPPED_COLOR
			frame.Image = SETTINGS.EQUIPPED_IMAGEID
			paintEquipState(frame, true)
		end
	end

	local function updateEquipped()
		if object:isEquipped() and tool.Enabled then
			if module.currentlyEquipped and module.currentlyEquipped.Parent then
				module.currentlyEquipped.BackgroundColor3 = SETTINGS.DEFAULT_COLOR
				module.currentlyEquipped.Image = SETTINGS.DEFAULT_IMAGEID
			end
			module.currentlyEquipped = frame
			frame.BackgroundColor3 = SETTINGS.EQUIPPED_COLOR
			frame.Image = SETTINGS.EQUIPPED_IMAGEID
			paintEquipState(frame, true)
		else
			frame.BackgroundColor3 = SETTINGS.DEFAULT_COLOR
			frame.Image = SETTINGS.DEFAULT_IMAGEID
			paintEquipState(frame, false)
			module.currentlyEquipped = nil
		end
	end

	local function updateEnabled()
		if tool.Enabled then
			frame.Image = SETTINGS.DEFAULT_IMAGEID
			frame.BackgroundColor3 = SETTINGS.DEFAULT_COLOR
			frame.ImageTransparency = 0
			frame.toolIcon.ImageTransparency = 0
			frame.toolName.TextTransparency = 0
			frame.toolNumber.TextTransparency = 0
			frame.toolAmount.TextTransparency = 0

			frame.toolAmount.UIStroke.Transparency = 0
			--frame.toolNumber.Transparency = 0
			frame.toolName.UIStroke.Transparency = 0
		else
			frame.Image = SETTINGS.DISABLED_IMAGEID
			frame.BackgroundColor3 = SETTINGS.DISABLED_COLOR
			frame.ImageTransparency = 0.35
			frame.toolIcon.ImageTransparency = 0.5
			frame.toolName.TextTransparency = 0.6
			frame.toolNumber.TextTransparency = 0.6
			frame.toolAmount.TextTransparency = 0.6

			frame.toolAmount.UIStroke.Transparency = 0.6
			--frame.toolNumber.Transparency = 0.6
			frame.toolName.UIStroke.Transparency = 0.6
		end
	end
	updateEnabled()
	updateEquipped()
	object:updateIcon()

	--// CONNECTIONS
	object.CONNECTIONS = {}
	object.CONNECTIONS.EnabledConn = tool:GetPropertyChangedSignal("Enabled"):Connect(updateEnabled)
	object.CONNECTIONS.ToolRemoved = tool.AncestryChanged:Connect(function(_, newParent)
		if player and (newParent == nil or (newParent ~= player.Backpack and newParent ~= player.Character)) then
			object:DisconnectAll()
			tool:SetAttribute("toolAdded", false)
		end
		updateEquipped()
	end)
	object.CONNECTIONS.NameChanged = tool:GetPropertyChangedSignal("Name"):Connect(function()
		frame.toolName.Text = tool.Name
		object.Name = tool.Name
	end)
	object.CONNECTIONS.TextureIdChanged = tool:GetPropertyChangedSignal("TextureId"):Connect(function()
		object:updateIcon()
	end)
	object.CONNECTIONS.AmountChanged = tool:GetAttributeChangedSignal("amount"):Connect(function()
		amount = tool:GetAttribute("amount") or 1
		if amount > 1 then
			frame.toolAmount.Text = "x" .. amount
		else
			frame.toolAmount.Text = ""
		end
	end)
	object.CONNECTIONS.MouseEnter = frame.MouseEnter:Connect(function()
		if object.isGrabbed then
			return
		end
		object:showDescription()
		-- Resting value captured fresh on each hover-in rather than adjusted back incrementally on
		-- hover-out, so repeated hovers cannot drift it, and equipped or disabled slots each return
		-- to their own state rather than a hardcoded default.
		frame:SetAttribute("RestingTransparency", frame.BackgroundTransparency)
		-- a slot with a clear background (the kit image is its look) gets no lift: it would show a box
		if frame.BackgroundTransparency < 1 then
			TweenService:Create(frame, TweenInfo.new(0.12), { BackgroundTransparency = math.max(frame.BackgroundTransparency - 0.15, 0) }):Play()
		end
		TweenService:Create(hoverStroke(frame), SETTINGS.HOVER_STROKE_TWEEN, { Transparency = 0 }):Play()
		TweenService:Create(frame.toolIcon, SETTINGS.HOVER_STROKE_TWEEN, { Size = UDim2.fromScale(0.76, 0.76) }):Play() -- the icon grows under the mouse (2026-12-23)
	end)
	object.CONNECTIONS.MouseLeave = frame.MouseLeave:Connect(function()
		object:removeDescription()
		local resting = frame:GetAttribute("RestingTransparency")
		if resting then
			TweenService:Create(frame, TweenInfo.new(0.12), { BackgroundTransparency = resting }):Play()
		end
		TweenService:Create(hoverStroke(frame), SETTINGS.HOVER_STROKE_TWEEN, { Transparency = 1 }):Play()
		TweenService:Create(frame.toolIcon, SETTINGS.HOVER_STROKE_TWEEN, { Size = UDim2.fromScale(0.62, 0.62) }):Play()
	end)
	object.CONNECTIONS.GrabConn = frame.MouseButton1Down:Connect(function()
		if self.slotsPositionLocked then
			return
		end

		local mouseEnd
		local mouseConn
		local newFrame
		local glowStroke: UIStroke? = nil
		local glowTween: Tween? = nil
		local CellSize = inventoryFrame.Frame.Grid.CellSize
		-- Where the CURSOR was when the press started. The drag test below needs how far the mouse
		-- MOVED, which is a delta -- the previous version captured the slot's own AbsolutePosition here
		-- and then measured from it to the cursor, comparing two unrelated absolute positions. A click
		-- in the middle of a 56px slot already sits ~39px from that corner and nearer the bottom-right
		-- exceeds the 60px limit outright, so clicking a slot often refused to equip; and with a weapon
		-- equipped the cursor is locked to screen centre (MouseBehavior LockCenter), putting it ~237px
		-- away so the test failed every time. That is why clicking a slot played no equip sound: the
		-- equip never ran at all.
		local mouseStartPosition = Vector2.new(mouse.X, mouse.Y)
		object:removeDescription()

		local function endGrab()
			mouseEnd:Disconnect()
			mouseConn:Disconnect()
			-- Captured BEFORE the reset below. The snap-back branch further down needs to know
			-- whether a real drag happened rather than a plain click, and by the time it runs
			-- isGrabbed has already been cleared -- testing it there would never fire.
			local wasGrabbed = object.isGrabbed
			object.isGrabbed = false

			-- Unconditional, so the drag glow cannot survive any path out of this function.
			if glowTween then
				glowTween:Cancel()
				glowTween = nil
			end
			if glowStroke then
				glowStroke:Destroy()
				glowStroke = nil
			end

			local droppedGuis = playerGui:GetGuiObjectsAtPosition(mouse.X, mouse.Y)
			local wasSwapped = false
			local dropTool = true
			for _, newSlot in pairs(droppedGuis) do
				if newSlot:IsA("ImageButton") and (newSlot.Parent == hotbar or newSlot.Parent == inventoryFrame.Frame) then
					local newSlotObject = self.OBJECTS[newSlot.Parent == hotbar and "HotBar" or "Inventory"][newSlot.Parent == hotbar and tonumber(newSlot.Name) or newSlot.Name]
					if newSlotObject == object then
						dropTool = false
						if newFrame then
							newFrame:Destroy()
						end
						continue
					end

					if newSlotObject then -- Swap between tools
						wasSwapped = true
						
						object:DisconnectAll()
						newSlotObject:DisconnectAll()

						self:addTool(newSlotObject.Tool, parent, position, true)
						self:addTool(tool, newSlotObject.Parent, newSlotObject.Position, true)

						if newFrame then
							newFrame:Destroy()
						end
					elseif newSlot.Parent == hotbar then -- Send to Hotbar
						wasSwapped = true
						
						object:DisconnectAll()
						self:addTool(tool, "HotBar", tonumber(newSlot.Name), true)
						if parent == "Inventory" and newFrame then
							newFrame:Destroy()
						end
						newSlot:Destroy()
					end

					if newSlotObject then
						newSlotObject:removeDescription()
					end
					if object then
						object:removeDescription()
					end
				elseif newSlot:IsA("ImageLabel") and newSlot == inventoryFrame and not wasSwapped and parent == "HotBar" then -- Send to Inventory
					wasSwapped = true
					object:DisconnectAll()
					self:addTool(tool, "Inventory", nil, true)
					self:searchTool()
					break
				end
			end
			
			if not wasSwapped then
				if newFrame then
					newFrame:Destroy()
				end
				frame.Parent = object:getParentInstance()

				-- A single stray mouse.Move with zero cursor displacement is enough to flip
				-- isGrabbed, so it alone is not a reliable "was this a drag" signal -- measured: a
				-- click that moved 0.0px still set it, and still reparented the frame. Reuse the
				-- same distance test the equip decision below already uses, so a click-to-equip and
				-- a real drag are classified one way only.
				local wasClick = (mouseStartPosition - Vector2.new(mouse.X, mouse.Y)).Magnitude
					<= SETTINGS.EQUIP_TOUCH_SENSITIVITY
				if wasGrabbed and not wasClick then
					playDropFeedback(frame)
				end
				
				if SETTINGS.DRAG_OUTSIDE_TO_DROP and dropTool and tool.CanBeDropped then
					local character = player.Character
					if character then
						tool.Parent = character
						RunService.RenderStepped:Wait()
						tool.Parent = workspace
					end
				end
				
				if wasClick then
					-- Played on the click that decides it, not inside manageTool, so the number-key
					-- binding and the death-time forced unequip stay silent -- this is click feedback.
					equipSound():Play()
					manageTool()
				end
			end
		end
		mouseEnd = UserInputService.InputEnded:Connect(function(inputObject)
			if
				inputObject.UserInputType == Enum.UserInputType.MouseButton1
				or inputObject.UserInputType == Enum.UserInputType.Touch
			then
				endGrab()
			end
		end)

		local function updateFramePos()
			if not object.isGrabbed then
				object.isGrabbed = true
				newFrame = toolButton:Clone()
				newFrame.toolName.Text = ""
				newFrame.toolAmount.Text = ""
				newFrame.toolNumber.Text = position or ""
				newFrame.Name = frame.Name
				newFrame.Size = frame.Size
				newFrame.Parent = object:getParentInstance()

				frame.Size = CellSize
				frame.Parent = inventoryGui

				glowStroke = Instance.new("UIStroke")
				glowStroke.Name = "DragGlow"
				glowStroke.Color = Color3.new(1, 1, 1)
				glowStroke.Thickness = 3
				glowStroke.Transparency = 0.4
				glowStroke.Parent = frame

				-- A slow breathing pulse rather than a static outline, so a held item reads as
				-- "alive" rather than just tagged with a border.
				glowTween = TweenService:Create(
					glowStroke,
					TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
					{ Transparency = 0.75 }
				)
				glowTween:Play()
			end

			local mousePos = Vector2.new(mouse.X, mouse.Y)
			frame.Position = UDim2.new(0, mousePos.X - (CellSize.X.Offset / 2), 0, mousePos.Y - (CellSize.Y.Offset / 2))
		end
		mouseConn = mouse.Move:Connect(updateFramePos)
	end)

	tool:SetAttribute("toolAdded", true)
	if parent == "HotBar" and position then
		ContextActionService:BindAction(position .. "hotBar", manageTool, false, EnumKeys[position])
	end

	-- Only when this addTool came from a user drag resolving, not from a tool simply being granted.
	if isUserDrop then
		playDropFeedback(frame)
	end
end

return module
