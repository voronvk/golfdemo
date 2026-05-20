local Lighting = game:GetService("Lighting")
local PhysicsService = game:GetService("PhysicsService")

local Constants = require(game:GetService("ReplicatedStorage").Shared.Constants)

local CourseSetup = {}

local COLLISION_GROUP_BALL = "GolfBall"
local COLLISION_GROUP_CHARACTERS = "GolfCharacters"
local COLLISION_GROUP_COURSE = "GolfCourse"

-- Grosor en Z: todo en el plano 2D para que la cámara (desde +Z) no quede tapada
local DEPTH = 0.75

local function registerCollisionGroups()
	local groups = { COLLISION_GROUP_BALL, COLLISION_GROUP_CHARACTERS, COLLISION_GROUP_COURSE }
	for _, name in groups do
		if not PhysicsService:IsCollisionGroupRegistered(name) then
			PhysicsService:RegisterCollisionGroup(name)
		end
	end
	PhysicsService:CollisionGroupSetCollidable(COLLISION_GROUP_BALL, COLLISION_GROUP_CHARACTERS, false)
end

local function setPartProps(part: BasePart, group: string, color: Color3?, material: Enum.Material?)
	part.Anchored = true
	part.CanCollide = true
	part.CastShadow = false
	part.CollisionGroup = group
	if color then
		part.Color = color
	end
	if material then
		part.Material = material
	end
end

local function createPart(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	group: string,
	color: Color3?,
	material: Enum.Material?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	setPartProps(part, group, color or Color3.fromRGB(88, 155, 78), material or Enum.Material.Grass)
	part.Parent = parent
	return part
end

local function setupLighting()
	Lighting.ClockTime = 14
	Lighting.Brightness = 2.2
	Lighting.Ambient = Color3.fromRGB(140, 160, 180)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 170, 190)
end

function CourseSetup.setup(): Folder
	registerCollisionGroups()
	setupLighting()

	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end

	local existing = workspace:FindFirstChild("Course")
	if existing then
		existing:Destroy()
	end

	local course = Instance.new("Folder")
	course.Name = "Course"
	course.Parent = workspace

	local hole = Instance.new("Folder")
	hole.Name = "Hole01"
	hole.Parent = course

	local planeZ = Constants.PLANE_Z
	local centerX = 45

	-- Fondo lejos de la cámara (Z negativo respecto al plano de juego)
	local sky = Instance.new("Part")
	sky.Name = "PlayPlane"
	sky.Size = Vector3.new(120, 70, 1)
	sky.CFrame = CFrame.new(centerX, 12, planeZ - 12)
	sky.Anchored = true
	sky.CanCollide = false
	sky.CanQuery = false
	sky.Color = Color3.fromRGB(120, 185, 230)
	sky.Material = Enum.Material.SmoothPlastic
	sky.Transparency = 0
	sky.Parent = hole

	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = hole

	local hills = Instance.new("Part")
	hills.Name = "Hills"
	hills.Size = Vector3.new(130, 40, 1)
	hills.CFrame = CFrame.new(centerX, 5, planeZ - 11)
	hills.Anchored = true
	hills.CanCollide = false
	hills.CanQuery = false
	hills.Color = Color3.fromRGB(72, 130, 68)
	hills.Material = Enum.Material.Grass
	hills.Parent = decor

	local ground = Instance.new("Folder")
	ground.Name = "Ground"
	ground.Parent = hole

	local fairway = Color3.fromRGB(95, 168, 82)
	local rampColor = Color3.fromRGB(110, 150, 90)
	local wallColor = Color3.fromRGB(55, 88, 52)

	-- Tee elevado (inicio ~X=8)
	createPart(ground, "FloorTee", Vector3.new(18, 2.5, DEPTH), CFrame.new(9, 10, planeZ), COLLISION_GROUP_COURSE, fairway)

	-- Rampa hacia el fairway principal
	createPart(
		ground,
		"Ramp",
		Vector3.new(16, 2.5, DEPTH),
		CFrame.new(24, 6.5, planeZ) * CFrame.Angles(0, 0, math.rad(-14)),
		COLLISION_GROUP_COURSE,
		rampColor
	)

	-- Fairway central
	createPart(ground, "FloorMain", Vector3.new(42, 2.5, DEPTH), CFrame.new(48, 2, planeZ), COLLISION_GROUP_COURSE, fairway)

	-- Bajada hacia el hoyo
	createPart(
		ground,
		"FloorDrop",
		Vector3.new(18, 2.5, DEPTH),
		CFrame.new(70, -1, planeZ) * CFrame.Angles(0, 0, math.rad(10)),
		COLLISION_GROUP_COURSE,
		fairway
	)

	-- Green / zona del hoyo
	createPart(ground, "FloorGreen", Vector3.new(16, 2.5, DEPTH), CFrame.new(82, -3, planeZ), COLLISION_GROUP_COURSE, Color3.fromRGB(70, 145, 70))

	-- Límites en Y (techo y suelo del nivel) — no bloquean la cámara
	local function wall(name: string, size: Vector3, cf: CFrame)
		local w = createPart(ground, name, size, cf, COLLISION_GROUP_COURSE, wallColor, Enum.Material.Slate)
		return w
	end

	wall("WallTop", Vector3.new(100, 2.5, DEPTH), CFrame.new(centerX, 26, planeZ))
	wall("WallBottom", Vector3.new(100, 2.5, DEPTH), CFrame.new(centerX, -10, planeZ))
	wall("WallStart", Vector3.new(DEPTH, 38, DEPTH), CFrame.new(0, 8, planeZ))
	wall("WallEnd", Vector3.new(DEPTH, 38, DEPTH), CFrame.new(94, 8, planeZ))

	-- Ball spawn + spawn del jugador
	local ballSpawn = Instance.new("Part")
	ballSpawn.Name = "BallSpawn"
	ballSpawn.Size = Vector3.new(1, 1, 1)
	ballSpawn.CFrame = CFrame.new(9, 11.8, planeZ)
	ballSpawn.Anchored = true
	ballSpawn.CanCollide = false
	ballSpawn.Transparency = 1
	ballSpawn.Parent = hole

	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Name = "PlayerSpawn"
	spawnLocation.Size = Vector3.new(6, 1, DEPTH)
	spawnLocation.CFrame = CFrame.new(9, 12.5, planeZ)
	spawnLocation.Anchored = true
	spawnLocation.CanCollide = true
	spawnLocation.Transparency = 1
	spawnLocation.Neutral = true
	spawnLocation.Duration = 0
	spawnLocation.Parent = hole

	-- Cup
	local cup = Instance.new("Part")
	cup.Name = "Cup"
	cup.Shape = Enum.PartType.Cylinder
	cup.Size = Vector3.new(1.2, Constants.CUP_RADIUS * 2, Constants.CUP_RADIUS * 2)
	cup.CFrame = CFrame.new(82, -1.8, planeZ) * CFrame.Angles(0, 0, math.rad(90))
	cup.Anchored = true
	cup.CanCollide = false
	cup.Color = Color3.fromRGB(25, 25, 30)
	cup.Material = Enum.Material.Metal
	cup:SetAttribute("IsCup", true)
	cup.Parent = hole

	local cupFlag = Instance.new("Part")
	cupFlag.Name = "CupFlag"
	cupFlag.Size = Vector3.new(0.25, 5, DEPTH)
	cupFlag.CFrame = CFrame.new(82, 1.5, planeZ)
	cupFlag.Anchored = true
	cupFlag.CanCollide = false
	cupFlag.Color = Color3.fromRGB(230, 60, 55)
	cupFlag.Material = Enum.Material.SmoothPlastic
	cupFlag.Parent = hole

	-- Marco visual del hoyo (sin colisión)
	local cupRing = Instance.new("Part")
	cupRing.Name = "CupRing"
	cupRing.Shape = Enum.PartType.Cylinder
	cupRing.Size = Vector3.new(0.4, 5, 5)
	cupRing.CFrame = CFrame.new(82, -1.8, planeZ) * CFrame.Angles(0, 0, math.rad(90))
	cupRing.Anchored = true
	cupRing.CanCollide = false
	cupRing.Color = Color3.fromRGB(240, 240, 240)
	cupRing.Material = Enum.Material.SmoothPlastic
	cupRing.Parent = decor

	local bounds = Instance.new("Part")
	bounds.Name = "CameraBounds"
	bounds.Size = Vector3.new(100, 40, 1)
	bounds.CFrame = CFrame.new(centerX, 10, planeZ)
	bounds.Anchored = true
	bounds.CanCollide = false
	bounds.Transparency = 1
	bounds.Parent = hole

	return hole
end

function CourseSetup.getBallSpawnCFrame(hole: Folder): CFrame
	local spawn = hole:FindFirstChild("BallSpawn") :: Part?
	if spawn then
		return spawn.CFrame
	end
	return CFrame.new(9, 11.8, Constants.PLANE_Z)
end

function CourseSetup.getCupPosition(hole: Folder): Vector3
	local cup = hole:FindFirstChild("Cup") :: Part?
	if cup then
		return cup.Position
	end
	return Vector3.new(82, -1.8, Constants.PLANE_Z)
end

function CourseSetup.getRaycastFilter(ball: BasePart?, character: Model?): { Instance }
	local filter: { Instance } = {}
	if ball then
		table.insert(filter, ball)
	end
	if character then
		table.insert(filter, character)
	end
	local course = workspace:FindFirstChild("Course")
	if course then
		for _, inst in course:GetDescendants() do
			if inst:IsA("BasePart") and not inst.CanCollide then
				table.insert(filter, inst)
			end
		end
	end
	return filter
end

function CourseSetup.assignCharacterCollision(character: Model)
	for _, desc in character:GetDescendants() do
		if desc:IsA("BasePart") then
			desc.CollisionGroup = COLLISION_GROUP_CHARACTERS
		end
	end
end

return CourseSetup
