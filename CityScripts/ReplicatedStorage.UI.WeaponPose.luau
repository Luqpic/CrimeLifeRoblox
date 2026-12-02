--!strict
-- Lays a weapon's catalog Blaster model out for a ViewportFrame: the weapon page's 3D stage and the crate cards
-- (2026-12-03, one copy for both). Invisible parts out, centred on the origin, the longest extent across the screen
-- (melee: up), the thinnest toward the camera, the entry's ShopViewRotation on top, then a gun's muzzle to the right
-- and above the centre. A bounding box is symmetric, so the box alone left 25 of 50 guns backwards (developer: "some
-- of them are not facing front"); the muzzle is read before the invisible parts go, because on half the guns it hangs
-- on one of them. Returns the box's extents, longest first.
local WeaponPose = {}

function WeaponPose.lay(model: Model, entry: Instance, flat: boolean?): (number, number, number)
	local melee = entry:GetAttribute("Category") == "Melee"
	local muzzle = model:FindFirstChild("MuzzleAttachment", true) :: Attachment?
	local muzzleLocal = if muzzle then model:GetPivot():PointToObjectSpace(muzzle.WorldPosition) else nil

	-- Invisible parts would inflate the box (the Knife's Body is 3.32 studs of nothing); kept if all are invisible.
	local visible = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			visible += 1
		end
	end
	if visible > 0 then
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency >= 1 then
				d:Destroy()
			end
		end
	end

	local box = model:GetBoundingBox()
	model:PivotTo(CFrame.new(-box.Position) * model:GetPivot())
	local oriented, size = model:GetBoundingBox()
	local axes = {
		{ v = oriented.RightVector, len = size.X },
		{ v = oriented.UpVector, len = size.Y },
		{ v = -oriented.LookVector, len = size.Z },
	}
	table.sort(axes, function(a, b)
		return a.len > b.len
	end)
	local long, mid = axes[1].v, axes[2].v
	local thin = long:Cross(mid).Unit -- rebuilt so the basis stays right-handed (a left-handed one mirrors the model)
	mid = thin:Cross(long).Unit
	if melee and not flat then -- `flat`: the crate cards lay melee along the card too
		model:PivotTo(CFrame.fromMatrix(Vector3.zero, mid, long, -thin):Inverse() * model:GetPivot())
	else
		model:PivotTo(CFrame.fromMatrix(Vector3.zero, long, mid, thin):Inverse() * model:GetPivot())
	end

	local override = entry:GetAttribute("ShopViewRotation") :: Vector3?
	if override then
		model:PivotTo(CFrame.Angles(math.rad(override.X), math.rad(override.Y), math.rad(override.Z)) * model:GetPivot())
	end

	if muzzleLocal and not melee then
		local m = model:GetPivot():PointToWorldSpace(muzzleLocal) - model:GetBoundingBox().Position
		if m.X < 0 then -- muzzle on the left: turn about the vertical
			model:PivotTo(CFrame.Angles(0, math.pi, 0) * model:GetPivot())
			m = Vector3.new(-m.X, m.Y, -m.Z)
		end
		if m.Y < 0 then -- upside down (the barrel sits above the grip): roll over about the barrel
			model:PivotTo(CFrame.Angles(math.pi, 0, 0) * model:GetPivot())
		end
	end
	return axes[1].len, axes[2].len, axes[3].len
end

return WeaponPose
