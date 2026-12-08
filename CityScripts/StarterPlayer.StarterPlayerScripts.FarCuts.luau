-- Far-away cuts (2026-12-08 late, developer: "do heavy optimisation, my game was quite laggy when I playtested it";
-- picker: small far-away cuts, up close the same). Client only, nothing replicates:
--   civilians and traffic cars past FAR studs from the camera are hidden (LocalTransparencyModifier) and shown again
--   when they come back in range;
--   phones (touch) also drop the shadows of small props (characters keep theirs) and halve particle rates.
-- Mesh detail by distance is the engine's (MeshPart.RenderFidelity Automatic, set in Edit), and faces are only posed
-- within 80 studs (Crew.Faces).
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local PHONE = UserInputService.PreferredInput == Enum.PreferredInput.Touch
local FAR = if PHONE then 170 else 300
local FOLDERS = { "Civilians", "Traffic" }
local SMALL = 4 -- studs: a phone drops the shadow of a prop smaller than this

local hidden: { [Model]: boolean } = {}

local function setHidden(model: Model, hide: boolean)
	if (hidden[model] == true) == hide then
		return
	end
	hidden[model] = if hide then true else nil
	local value = if hide then 1 else 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = value
		end
	end
end

task.spawn(function()
	while true do
		local eye = Workspace.CurrentCamera.CFrame.Position
		for _, name in FOLDERS do
			local folder = Workspace:FindFirstChild(name)
			if folder then
				for _, model in folder:GetChildren() do
					if model:IsA("Model") then
						setHidden(model, (model:GetPivot().Position - eye).Magnitude > FAR)
					end
				end
			end
		end
		for model in hidden do
			if not model.Parent then
				hidden[model] = nil
			end
		end
		task.wait(0.5)
	end
end)

if PHONE then
	local function lighten(d: Instance)
		if d:IsA("BasePart") then
			if d.CastShadow and math.max(d.Size.X, d.Size.Y, d.Size.Z) < SMALL then
				local model = d:FindFirstAncestorOfClass("Model")
				if not (model and model:FindFirstChildOfClass("Humanoid")) and not d:FindFirstAncestorOfClass("Accessory") then
					d.CastShadow = false
				end
			end
		elseif d:IsA("ParticleEmitter") and not d:GetAttribute("PhoneRate") then
			d:SetAttribute("PhoneRate", true)
			d.Rate *= 0.5
		end
	end
	Workspace.DescendantAdded:Connect(lighten)
	for i, d in Workspace:GetDescendants() do
		lighten(d)
		if i % 5000 == 0 then
			task.wait() -- spread over frames on join
		end
	end
end
