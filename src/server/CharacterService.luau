local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local RaycastFilters = require(ReplicatedStorage.Shared.RaycastFilters)

local CharacterService = {}
CharacterService._standCf = nil :: CFrame?

local function raycastGround(x: number, yHint: number): number?
	local params = RaycastFilters.buildCourseOnly()
	local origin = Vector3.new(x, yHint + 25, Constants.PLANE_Z)
	local hit = workspace:Raycast(origin, Vector3.new(0, -60, 0), params)
	if not hit then
		return nil
	end
	return hit.Position.Y
end

function CharacterService.getStandCFrame(ballPos: Vector3, character: Model, lookTarget: Vector3): CFrame
	local hum = character:FindFirstChildOfClass("Humanoid")
	local hip = if hum then hum.HipHeight else 2

	local groundY = raycastGround(ballPos.X, ballPos.Y) or (ballPos.Y - hip)
	local stand = Vector3.new(ballPos.X, groundY + hip + 0.05, Constants.PLANE_Z)
	local look = Vector3.new(lookTarget.X, stand.Y, Constants.PLANE_Z)

	return CFrame.lookAt(stand, look)
end

function CharacterService.place(player: Player, ballPos: Vector3, lookTarget: Vector3)
	local char = player.Character
	if not char then
		return
	end

	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then
		return
	end

	local cf = CharacterService.getStandCFrame(ballPos, char, lookTarget)
	CharacterService._standCf = cf

	hum.PlatformStand = true
	hum.WalkSpeed = 0
	hum.JumpHeight = 0
	hum.AutoRotate = false

	root.Anchored = true
	char:PivotTo(cf)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

function CharacterService.start(getBall: () -> BasePart?, getState: () -> string, getCup: () -> Vector3)
	RunService.Heartbeat:Connect(function()
		local ball = getBall()
		if not ball then
			return
		end

		local cup = getCup()
		local idle = getState() == "idle"

		for _, plr in Players:GetPlayers() do
			local char = plr.Character
			if not char then
				continue
			end

			local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not root or not hum then
				continue
			end

			hum.PlatformStand = true
			hum.WalkSpeed = 0
			root.Anchored = true

			if idle then
				local cf = CharacterService.getStandCFrame(ball.Position, char, cup)
				CharacterService._standCf = cf
				if (root.Position - cf.Position).Magnitude > 0.8 then
					char:PivotTo(cf)
				end
			elseif CharacterService._standCf then
				char:PivotTo(CharacterService._standCf)
			end

			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end
	end)
end

return CharacterService
