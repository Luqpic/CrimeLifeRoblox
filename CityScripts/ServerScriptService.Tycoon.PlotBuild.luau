--!strict
-- Puts ServerStorage.TycoonTemplate on a plate and adds to it. Everything is found by name, so the builder's rooms can
-- replace the template's without a change here: Shell, Markers, Sheets.<Room>, Rooms.<Room>, Purchases.<id>.
-- A built plot is Workspace.Tycoons.<PlotName> with attributes Owner, Frame, Owned, Jobs, HotUntil, Run.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.CityMap.Config)
local Catalog = require(ReplicatedStorage.Tycoon.Catalog)

local PlotBuild = {}

local function template(): Instance
	return ServerStorage:WaitForChild("TycoonTemplate")
end

local function folder(): Instance
	local f = workspace:FindFirstChild("Tycoons")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Tycoons"
		f.Parent = workspace
	end
	return f :: Instance
end

-- The plan's centre on the plate's top, turned so the gates meet the road.
function PlotBuild.frame(plotName: string): CFrame
	local plate = workspace.Plots[plotName] :: BasePart
	return CFrame.new(plate.Position + Vector3.new(0, plate.Size.Y / 2, 0)) * CFrame.Angles(0, math.rad(Config.PLOT_FACING[plotName] or 0), 0)
end

-- Where a marker of the template stands on this plate, built or not.
function PlotBuild.markerCFrame(plotName: string, name: string): CFrame?
	local part = template().Markers:FindFirstChild(name)
	return if part and part:IsA("BasePart") then PlotBuild.frame(plotName) * part.CFrame else nil
end

-- PivotTo and not each part's CFrame: a prop inside keeps its own pivot right.
local function place(source: Instance, frame: CFrame, parent: Instance): Instance
	local copy = source:Clone()
	for _, m in if copy:IsA("Model") then { copy } else copy:GetChildren() do
		if m:IsA("Model") then
			m:PivotTo(frame * m:GetPivot())
		end
	end
	copy.Parent = parent
	return copy
end

function PlotBuild.get(plotName: string): Model?
	local f = workspace:FindFirstChild("Tycoons")
	local plot = f and f:FindFirstChild(plotName)
	return if plot and plot:IsA("Model") then plot else nil
end

-- The ground, the walls, the Foundry's shell and the sheeted rooms: up as soon as the plot has an owner, before their
-- save has loaded.
function PlotBuild.build(plotName: string, owner: Player): Model
	PlotBuild.clear(plotName)
	local frame = PlotBuild.frame(plotName)
	local plot = Instance.new("Model")
	plot.Name = plotName
	plot:SetAttribute("Owner", owner.UserId)
	plot:SetAttribute("OwnerName", owner.DisplayName)
	plot:SetAttribute("Frame", frame)
	plot:SetAttribute("Owned", "")
	plot:SetAttribute("Jobs", "{}")
	plot:SetAttribute("HotUntil", 0)
	plot:SetAttribute("Run", 0)
	for _, name in { "Rooms", "Purchases" } do
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = plot
	end
	plot.Parent = folder()
	for _, name in { "Markers", "Shell", "Sheets" } do
		place(template()[name], frame, plot)
	end
	return plot
end

-- One buy lands: its room opens with the first one.
function PlotBuild.add(plot: Model, id: string)
	local buy = Catalog.byId[id]
	local purchases, rooms = plot:FindFirstChild("Purchases"), plot:FindFirstChild("Rooms")
	if not (buy and purchases and rooms) or purchases:FindFirstChild(id) then
		return
	end
	local frame = plot:GetAttribute("Frame") :: CFrame
	local room = template().Rooms:FindFirstChild(buy.room)
	if room and not rooms:FindFirstChild(buy.room) then
		local sheet = plot:FindFirstChild("Sheets") and plot.Sheets:FindFirstChild(buy.room)
		if sheet then
			sheet:Destroy()
		end
		place(room, frame, rooms)
	end
	local source = template().Purchases:FindFirstChild(id)
	if source then
		place(source, frame, purchases)
	end
end

function PlotBuild.clear(plotName: string)
	local plot = PlotBuild.get(plotName)
	if plot then
		plot:Destroy()
	end
end

function PlotBuild.marker(plot: Instance?, name: string): BasePart?
	local markers = plot and plot:FindFirstChild("Markers")
	local part = markers and markers:FindFirstChild(name)
	return if part and part:IsA("BasePart") then part else nil
end

-- Where a worker stands at purchase `id`.
function PlotBuild.spot(plot: Instance?, id: string): BasePart?
	local purchases = plot and plot:FindFirstChild("Purchases")
	local model = purchases and purchases:FindFirstChild(id)
	local part = model and model:FindFirstChild("Spot_1")
	return if part and part:IsA("BasePart") then part else nil
end

-- Is `position` on this plot's plate (up to 60 studs above it)?
function PlotBuild.contains(plotName: string, position: Vector3): boolean
	local at = PlotBuild.frame(plotName):PointToObjectSpace(position)
	return math.abs(at.X) <= 181 and math.abs(at.Z) <= 151 and at.Y > -3 and at.Y < 60
end

return PlotBuild
