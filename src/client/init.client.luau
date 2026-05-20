local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.Remotes)

local PlayerController = require(script.PlayerController)
local CameraController = require(script.CameraController)
local InputController = require(script.InputController)
local GameUI = require(script.GameUI)
local GolfDebug = require(script.GolfDebug)

GolfDebug.init()
PlayerController.start()
CameraController.start()
InputController.start()

local remotes = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER_NAME)

local ballStateChanged = remotes:WaitForChild(RemoteNames.BALL_STATE_CHANGED) :: RemoteEvent
ballStateChanged.OnClientEvent:Connect(function(state: string, position: Vector3)
	if state == "idle" or state == "rolling" then
		InputController.setBallState(state :: "idle" | "rolling", position)
	end
end)

GameUI.start(function()
	local retry = remotes:WaitForChild(RemoteNames.REQUEST_RETRY) :: RemoteEvent
	retry:FireServer()
end)

print("[Golf] Client ready")
