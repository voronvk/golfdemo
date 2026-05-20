local TrajectoryRenderer = {}
TrajectoryRenderer._folder = nil :: Folder?
TrajectoryRenderer._dots = {} :: { Part }

local function ensureFolder(): Folder
	if TrajectoryRenderer._folder and TrajectoryRenderer._folder.Parent then
		return TrajectoryRenderer._folder
	end
	local folder = Instance.new("Folder")
	folder.Name = "TrajectoryPreview3D"
	folder.Parent = workspace
	TrajectoryRenderer._folder = folder
	return folder
end

local function getDot(index: number): Part
	if TrajectoryRenderer._dots[index] then
		return TrajectoryRenderer._dots[index]
	end
	local dot = Instance.new("Part")
	dot.Name = "TrajectoryDot_" .. index
	dot.Shape = Enum.PartType.Ball
	dot.Size = Vector3.new(0.45, 0.45, 0.45)
	dot.Anchored = true
	dot.CanCollide = false
	dot.CanQuery = false
	dot.CanTouch = false
	dot.Material = Enum.Material.Neon
	dot.Color = Color3.fromRGB(255, 255, 120)
	dot.Transparency = 0.2
	dot.Parent = ensureFolder()
	TrajectoryRenderer._dots[index] = dot
	return dot
end

function TrajectoryRenderer.show(points: { Vector3 }, _power: number)
	ensureFolder()
	local maxDots = 40
	local step = math.max(1, math.floor(#points / maxDots))

	local shown = 0
	for i = 1, #points, step do
		shown += 1
		local dot = getDot(shown)
		dot.CFrame = CFrame.new(points[i])
		dot.Transparency = 0.15 + (shown / maxDots) * 0.5
	end

	for i = shown + 1, #TrajectoryRenderer._dots do
		TrajectoryRenderer._dots[i].Transparency = 1
	end
end

function TrajectoryRenderer.hide()
	for _, dot in TrajectoryRenderer._dots do
		dot.Transparency = 1
	end
end

return TrajectoryRenderer
