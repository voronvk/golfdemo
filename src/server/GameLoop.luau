local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local RemoteNames = require(ReplicatedStorage.Shared.Remotes)
local BallService = require(script.Parent.BallService)
local CourseSetup = require(script.Parent.CourseSetup)
local CharacterService = require(script.Parent.CharacterService)

local GameLoop = {}
GameLoop._hole = nil :: Folder?
GameLoop._strokes = 0
GameLoop._holeComplete = false

local function remotes()
	return ReplicatedStorage:WaitForChild(RemoteNames.FOLDER_NAME) :: Folder
end

local function fireStrokes(plr: Player)
	local e = remotes():FindFirstChild(RemoteNames.STROKES_CHANGED) :: RemoteEvent?
	if e then
		e:FireClient(plr, GameLoop._strokes)
	end
end

local function onIdle()
	if GameLoop._holeComplete then
		return
	end
	local plr = Players:GetPlayers()[1]
	if not plr then
		return
	end
	local ball = BallService.getBall()
	if not ball then
		return
	end
	CharacterService.place(plr, ball.Position, CourseSetup.getCupPosition(GameLoop._hole :: Folder))
end

function GameLoop.checkCup()
	if GameLoop._holeComplete then
		return
	end
	local ball = BallService.getBall()
	local hole = GameLoop._hole
	if not ball or not hole then
		return
	end

	local cup = CourseSetup.getCupPosition(hole)
	local d = (Vector3.new(ball.Position.X, ball.Position.Y, 0) - Vector3.new(cup.X, cup.Y, 0)).Magnitude
	if d <= Constants.CUP_RADIUS then
		GameLoop._holeComplete = true
		BallService.freeze()
		local plr = Players:GetPlayers()[1]
		if plr then
			local e = remotes():FindFirstChild(RemoteNames.HOLE_COMPLETE) :: RemoteEvent?
			if e then
				e:FireClient(plr, GameLoop._strokes)
			end
		end
	end
end

function GameLoop.registerShot(plr: Player)
	if GameLoop._holeComplete then
		return false
	end
	GameLoop._strokes += 1
	fireStrokes(plr)
	return true
end

function GameLoop.resetRound()
	GameLoop._strokes = 0
	GameLoop._holeComplete = false
	BallService.unfreeze()
	BallService.resetBall()
	local plr = Players:GetPlayers()[1]
	if plr then
		fireStrokes(plr)
		task.defer(onIdle)
	end
end

function GameLoop.init(hole: Folder)
	GameLoop._hole = hole
	BallService.setOnStateChanged(function(state)
		if state == "idle" then
			onIdle()
		end
		GameLoop.checkCup()
	end)

	local function hook(plr: Player)
		fireStrokes(plr)
		plr.CharacterAdded:Connect(function()
			task.wait(0.3)
			onIdle()
		end)
	end

	Players.PlayerAdded:Connect(hook)
	for _, plr in Players:GetPlayers() do
		hook(plr)
		if plr.Character then
			task.defer(onIdle)
		end
	end

	RunService.Heartbeat:Connect(GameLoop.checkCup)

	CharacterService.start(
		function()
			return BallService.getBall()
		end,
		function()
			return BallService.getState()
		end,
		function()
			return CourseSetup.getCupPosition(GameLoop._hole :: Folder)
		end
	)
end

return GameLoop
