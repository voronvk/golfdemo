local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.Remotes)

local CourseSetup = require(script.CourseSetup)
local RemotesSetup = require(script.RemotesSetup)
local BallService = require(script.BallService)
local GameLoop = require(script.GameLoop)

local function hookPlayer(player: Player)
	local function onCharacter(character: Model)
		CourseSetup.assignCharacterCollision(character)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
end

Players.PlayerAdded:Connect(hookPlayer)
for _, player in Players:GetPlayers() do
	hookPlayer(player)
end

RemotesSetup.create()

local hole = CourseSetup.setup()
local spawnCFrame = CourseSetup.getBallSpawnCFrame(hole)
BallService.init(spawnCFrame)
GameLoop.init(hole)

local remotes = RemotesSetup.get()
local requestShot = remotes:WaitForChild(RemoteNames.REQUEST_SHOT) :: RemoteEvent

requestShot.OnServerEvent:Connect(function(player: Player, direction: Vector3, power: number)
	if typeof(direction) ~= "Vector3" or typeof(power) ~= "number" then
		return
	end
	if BallService.tryShot(player, direction, power) then
		GameLoop.registerShot(player)
	end
end)

local requestRetry = remotes:WaitForChild(RemoteNames.REQUEST_RETRY) :: RemoteEvent
requestRetry.OnServerEvent:Connect(function(_player: Player)
	GameLoop.resetRound()
end)

print("[Golf] Server ready — Hole01 loaded")
