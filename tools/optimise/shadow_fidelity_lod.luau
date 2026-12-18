-- Shadow and mesh-fidelity level of detail for the city (2026-12-18, CrimeLife optimisation; pickers "Shadows off small
-- props", "Simpler far meshes"). Run in Studio's command bar or an Edit execute_luau. Re-runnable; UNDO = true puts back
-- exactly what it changed (attributes ShadowLOD and FidelityLOD mark each part).
-- Measured on 2026-12-18: 46,600 visible shadow casters -> 23,831 (22,769 small or thin props), 198 Precise meshes and
-- unions -> Automatic. Characters (any model with a Humanoid) are left alone; WorldLOD drops far characters' shadows.
local UNDO = false
local SMALL = 6 -- studs: a part whose longest side is under this casts no shadow
local THIN, THIN_VOLUME = 0.35, 20 -- or a thin small part (trim, wires, signs)

local function inCharacter(p: Instance): boolean
	local m = p:FindFirstAncestorOfClass("Model")
	while m do
		if m:FindFirstChildOfClass("Humanoid") then
			return true
		end
		m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
	end
	return false
end

local shadows, fidelity, n = 0, 0, 0
for _, d in workspace:GetDescendants() do
	n += 1
	if n % 15000 == 0 then
		task.wait()
	end
	if not d:IsA("BasePart") then
		continue
	end
	if UNDO then
		if d:GetAttribute("ShadowLOD") then
			d.CastShadow = true
			d:SetAttribute("ShadowLOD", nil)
			shadows += 1
		end
		if d:GetAttribute("FidelityLOD") then
			(d :: any).RenderFidelity = Enum.RenderFidelity[d:GetAttribute("FidelityLOD")]
			d:SetAttribute("FidelityLOD", nil)
			fidelity += 1
		end
		continue
	end
	if inCharacter(d) then
		continue
	end
	local s = d.Size
	local small = math.max(s.X, s.Y, s.Z) < SMALL or (math.min(s.X, s.Y, s.Z) < THIN and s.X * s.Y * s.Z < THIN_VOLUME)
	if d.CastShadow and d.Transparency < 1 and small then
		d.CastShadow = false
		d:SetAttribute("ShadowLOD", true)
		shadows += 1
	end
	if (d:IsA("MeshPart") or d:IsA("PartOperation")) and (d :: any).RenderFidelity == Enum.RenderFidelity.Precise then
		d:SetAttribute("FidelityLOD", "Precise")
		;(d :: any).RenderFidelity = Enum.RenderFidelity.Automatic
		fidelity += 1
	end
end
print(("[shadow_fidelity_lod] %s: shadows %d, fidelity %d"):format(if UNDO then "undone" else "applied", shadows, fidelity))
