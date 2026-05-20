local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local RemoteNames = require(ReplicatedStorage.Shared.Remotes)
local RaycastFilters = require(ReplicatedStorage.Shared.RaycastFilters)
local CourseSetup = require(script.Parent.CourseSetup)

export type BallState = "idle" | "rolling"

local BallService = {}
BallService._ball = nil :: Part?
BallService._state = "idle" :: BallState
BallService._spawnCFrame = CFrame.new(5, 9.5, Constants.PLANE_Z)
BallService._stopFrameCount = 0
BallService._onStateChanged = nil :: ((BallState) -> ())?

local BALL_GROUP = "GolfBall"

function BallService.getBall(): Part?
	return BallService._ball
end

function BallService.getState(): BallState
	return BallService._state
end

function BallService.setOnStateChanged(callback: (BallState) -> ())
	BallService._onStateChanged = callback
end

local function setState(newState: BallState)
	if BallService._state == newState then
		return
	end
	BallService._state = newState
	if BallService._onStateChanged then
		BallService._onStateChanged(newState)
	end
	local remotes = ReplicatedStorage:FindFirstChild(RemoteNames.FOLDER_NAME)
	local evt = remotes and remotes:FindFirstChild(RemoteNames.BALL_STATE_CHANGED) :: RemoteEvent?
	if evt and BallService._ball then
		evt:FireAllClients(newState, BallService._ball.Position)
	end
end

function BallService.spawnAt(cframe: CFrame)
	if BallService._ball then
		BallService._ball:Destroy()
	end

	local ball = Instance.new("Part")
	ball.Name = "GolfBall"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Constants.BALL_SIZE
	ball.CFrame = cframe
	ball.CustomPhysicalProperties = Constants.BALL_PHYSICS
	ball.CanCollide = true
	ball.Parent = workspace

	if not PhysicsService:IsCollisionGroupRegistered(BALL_GROUP) then
		PhysicsService:RegisterCollisionGroup(BALL_GROUP)
	end
	ball.CollisionGroup = BALL_GROUP

	BallService._ball = ball
	BallService._stopFrameCount = 0
	setState("idle")

	task.defer(function()
		local remotes = ReplicatedStorage:FindFirstChild(RemoteNames.FOLDER_NAME)
		local evt = remotes and remotes:FindFirstChild(RemoteNames.BALL_STATE_CHANGED) :: RemoteEvent?
		if evt then
			evt:FireAllClients("idle", ball.Position)
		end
	end)
end

function BallService.resetBall()
	BallService.spawnAt(BallService._spawnCFrame)
end

function BallService.init(spawnCFrame: CFrame)
	BallService._spawnCFrame = spawnCFrame
	BallService.spawnAt(spawnCFrame)
end

function BallService.lock2D()
	local ball = BallService._ball
	if not ball then
		return
	end

	local vel = ball.AssemblyLinearVelocity
	if math.abs(vel.Z) > 0.001 then
		ball.AssemblyLinearVelocity = Vector3.new(vel.X, vel.Y, 0)
	end

	local pos = ball.Position
	if math.abs(pos.Z - Constants.PLANE_Z) > 0.02 then
		ball.Position = Vector3.new(pos.X, pos.Y, Constants.PLANE_Z)
	end
end

function BallService.isOnGround(ball: Part): boolean
	local params = RaycastFilters.buildCourseOnly()
	local r = Constants.BALL_SIZE.X * 0.5
	local origin = ball.Position + Vector3.new(0, r * 0.5, 0)
	local hit = workspace:Raycast(origin, Vector3.new(0, -(r + 0.4), 0), params)
	return hit ~= nil
end

function BallService.applyRollingDrag(dt: number)
	if BallService._state ~= "rolling" then
		return
	end

	local ball = BallService._ball
	if not ball then
		return
	end

	-- En el aire: solo gravedad de Roblox (igual que el preview)
	if not BallService.isOnGround(ball) then
		return
	end

	local vel = ball.AssemblyLinearVelocity
	local speed = vel.Magnitude
	if speed < 0.05 then
		return
	end

	local dragFactor = math.exp(-Constants.ROLLING_DRAG * dt)
	if speed < Constants.GROUND_DRAG_SPEED then
		dragFactor *= 0.92
	end
	ball.AssemblyLinearVelocity = Vector3.new(vel.X, vel.Y, 0) * dragFactor
end

function BallService.updateStopped()
	if BallService._state ~= "rolling" then
		return
	end

	local ball = BallService._ball
	if not ball then
		return
	end

	local speed = ball.AssemblyLinearVelocity.Magnitude
	if speed < Constants.STOP_THRESHOLD then
		BallService._stopFrameCount += 1
		if BallService._stopFrameCount >= Constants.STOP_FRAMES then
			ball.AssemblyLinearVelocity = Vector3.zero
			ball.AssemblyAngularVelocity = Vector3.zero
			setState("idle")
		end
	else
		BallService._stopFrameCount = 0
	end
end

function BallService.tryShot(player: Player, direction: Vector3, power: number): boolean
	if BallService._state ~= "idle" then
		return false
	end

	local ball = BallService._ball
	if not ball then
		return false
	end

	local character = player.Character
	if not character then
		return false
	end

	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end

	local flatDir = Vector3.new(direction.X, direction.Y, 0)
	if flatDir.Magnitude < 0.01 then
		return false
	end
	flatDir = flatDir.Unit

	power = math.clamp(power, 0, Constants.MAX_POWER)
	if power < Constants.MIN_POWER then
		return false
	end

	local distToBall = (root.Position - ball.Position).Magnitude
	if distToBall > Constants.MAX_SHOT_DISTANCE_FROM_BALL then
		return false
	end

	-- Pequeño offset para no quedar incrustada en el suelo
	local launchPos = ball.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { ball }
	local down = workspace:Raycast(launchPos + Vector3.new(0, 2, 0), Vector3.new(0, -6, 0), params)
	if down then
		local r = Constants.BALL_SIZE.X * 0.5
		ball.CFrame = CFrame.new(down.Position + down.Normal * (r + 0.05))
	end

	ball.AssemblyLinearVelocity = flatDir * power
	ball.AssemblyAngularVelocity = Vector3.zero
	BallService._stopFrameCount = 0
	setState("rolling")
	return true
end

function BallService.freeze()
	local ball = BallService._ball
	if ball then
		ball.Anchored = true
		ball.AssemblyLinearVelocity = Vector3.zero
		ball.AssemblyAngularVelocity = Vector3.zero
		setState("idle")
	end
end

function BallService.unfreeze()
	local ball = BallService._ball
	if ball then
		ball.Anchored = false
	end
end

RunService.Heartbeat:Connect(function(dt)
	BallService.lock2D()
	BallService.applyRollingDrag(dt)
	BallService.updateStopped()
end)

return BallService
