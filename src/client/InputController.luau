local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local RemoteNames = require(ReplicatedStorage.Shared.Remotes)
local TrajectoryPredictor = require(ReplicatedStorage.Shared.TrajectoryPredictor)
local ShotCalculator = require(ReplicatedStorage.Shared.ShotCalculator)
local RaycastFilters = require(ReplicatedStorage.Shared.RaycastFilters)

local CameraController = require(script.Parent.CameraController)
local AimUI = require(script.Parent.AimUI)
local ScreenUtils = require(script.Parent.ScreenUtils)
local GolfDebug = require(script.Parent.GolfDebug)
local TrajectoryRenderer = require(script.Parent.TrajectoryRenderer)

local InputController = {}
InputController._ballState = "idle" :: "idle" | "rolling"
InputController._ballPosition = Vector3.zero
InputController._aiming = false
InputController._trajFrame = 0
InputController._dragOverlay = nil :: Vector2?
InputController._lastGameProcessed = false
InputController._lastTrajCount = 0

local function getCamera(): Camera?
	return workspace.CurrentCamera
end

local function getBallScreen(): Vector2
	local camera = getCamera()
	if camera then
		local s = ScreenUtils.worldToOverlay(camera, InputController._ballPosition)
		if s then
			return s
		end
	end
	local vp = camera and camera.ViewportSize or Vector2.new(1920, 1080)
	return Vector2.new(vp.X * 0.5, vp.Y * 0.5)
end

local function captureDragPosition(input: InputObject?): Vector2
	if input and input.UserInputType == Enum.UserInputType.Touch then
		return ScreenUtils.fromInput(input)
	end
	return ScreenUtils.mousePosition()
end

local computeShot: (Vector2) -> (Vector3?, number)

local function buildDebugContext(event: string, extra: { [string]: any }?): GolfDebug.DebugContext
	local camera = getCamera()
	local ballScreenOverlay = getBallScreen()
	local dragOverlay = InputController._dragOverlay or ScreenUtils.mousePosition()
	local mouseGui = ScreenUtils.mouseGui()
	local mouseOverlay = ScreenUtils.mousePosition()
	local inset = ScreenUtils.getInset()

	local ballScreenRaw = nil :: Vector2?
	local direction = nil :: Vector3?
	local power = 0
	local pullWorld = nil :: Vector3?
	local pullLen = 0
	local pullLenRaw = 0
	local visualDrag = dragOverlay

	if camera and InputController._ballPosition then
		local vp, onScreen = camera:WorldToViewportPoint(InputController._ballPosition)
		if onScreen then
			ballScreenRaw = Vector2.new(vp.X, vp.Y)
		end
		direction, power = computeShot(dragOverlay)
		pullWorld, pullLen, pullLenRaw = GolfDebug.computePull(InputController._ballPosition, dragOverlay, camera)
		visualDrag = ShotCalculator.clampDragScreen(InputController._ballPosition, dragOverlay, camera)
	end

	local ctx: GolfDebug.DebugContext = {
		event = event,
		ballState = InputController._ballState,
		aiming = InputController._aiming,
		ballWorld = InputController._ballPosition,
		ballScreenOverlay = ballScreenOverlay,
		ballScreenRaw = ballScreenRaw,
		dragOverlay = dragOverlay,
		mouseGui = mouseGui,
		inset = inset,
		screenStretch = if ballScreenOverlay then dragOverlay - ballScreenOverlay else nil,
		visualDrag = visualDrag,
		screenStretchUI = if ballScreenOverlay then visualDrag - ballScreenOverlay else nil,
		direction = direction,
		power = power,
		pullWorld = pullWorld,
		pullLen = pullLen,
		pullLenRaw = pullLenRaw,
		atMaxPower = pullLenRaw >= Constants.MAX_DRAG_STUDS - 0.05,
		panning = CameraController.isPanning(),
		gameProcessed = InputController._lastGameProcessed,
		trajPointCount = InputController._lastTrajCount,
		cameraPos = if camera then camera.CFrame.Position else nil,
		cameraFocus = if camera then camera.CFrame.Position + camera.CFrame.LookVector * 10 else nil,
		mouseOverlay = mouseOverlay,
		dragVsMouseDelta = dragOverlay - mouseOverlay,
	}

	if extra then
		for k, v in extra do
			(ctx :: any)[k] = v
		end
	end

	return ctx
end

function InputController.setBallState(state: "idle" | "rolling", position: Vector3)
	InputController._ballState = state
	InputController._ballPosition = position
	CameraController.setBallPosition(position)
	if state == "rolling" then
		InputController._aiming = false
		AimUI.endAiming()
		TrajectoryRenderer.hide()
		CameraController.recenterOnShot()
	end
end

local function getTrajectoryParams(): RaycastParams
	local player = Players.LocalPlayer
	local ball = workspace:FindFirstChild("GolfBall") :: Part?
	return RaycastFilters.buildForTrajectory(player.Character, ball)
end

function computeShot(dragScreen: Vector2): (Vector3?, number)
	local camera = getCamera()
	if not camera then
		return nil, 0
	end
	return ShotCalculator.computeFromScreen(InputController._ballPosition, dragScreen, camera)
end

local function worldPointsToScreen(worldPoints: { Vector3 }): { Vector2 }
	local camera = getCamera()
	if not camera then
		return {}
	end
	local out: { Vector2 } = {}
	for _, w in worldPoints do
		local s = ScreenUtils.worldToOverlay(camera, w)
		if s then
			table.insert(out, s)
		end
	end
	return out
end

local function updateTrajectory(direction: Vector3, power: number)
	if direction and power >= Constants.MIN_POWER then
		local params = getTrajectoryParams()
		local points = TrajectoryPredictor.predict(InputController._ballPosition, direction, power, params)
		InputController._lastTrajCount = #points
		AimUI.setTrajectoryScreenPoints(worldPointsToScreen(points))
		TrajectoryRenderer.show(points, power)
	else
		InputController._lastTrajCount = 0
		AimUI.clearTrajectory()
		TrajectoryRenderer.hide()
	end
end

local function updateAimVisuals()
	local ballScreen = getBallScreen()
	if not ballScreen then
		return
	end

	local dragScreen: Vector2
	if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
		dragScreen = ScreenUtils.mousePosition()
	else
		dragScreen = InputController._dragOverlay or ScreenUtils.mousePosition()
	end
	InputController._dragOverlay = dragScreen
	local direction, power = computeShot(dragScreen)

	local camera = getCamera()
	local visualDrag = dragScreen
	local maxPullPx: number? = nil
	if camera then
		visualDrag = ShotCalculator.clampDragScreen(InputController._ballPosition, dragScreen, camera)
		maxPullPx = ShotCalculator.maxDragScreen(
			InputController._ballPosition,
			ballScreen,
			dragScreen - ballScreen,
			camera
		)
	end

	AimUI.showAiming(ballScreen, visualDrag, power, maxPullPx)

	updateTrajectory(direction, power)
	GolfDebug.update(buildDebugContext("aim"))
end

local function fireShot()
	InputController._dragOverlay = ScreenUtils.mousePosition()

	local direction, power = computeShot(InputController._dragOverlay)
	if not direction or power < Constants.MIN_POWER then
		GolfDebug.flush(buildDebugContext("shot_rejected", {
			shotRejected = if not direction then "no_direction" else "power_too_low",
		}), true)
		return
	end

	updateTrajectory(direction, power)
	GolfDebug.update(buildDebugContext("shot_fired"))

	CameraController.recenterOnShot()
	local remotes = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER_NAME)
	local requestShot = remotes:WaitForChild(RemoteNames.REQUEST_SHOT) :: RemoteEvent
	requestShot:FireServer(direction, power)
end

local function stopAiming(fire: boolean, releaseInput: InputObject?)
	if not InputController._aiming then
		return
	end
	InputController._aiming = false

	if fire then
		InputController._dragOverlay = captureDragPosition(releaseInput)
		fireShot()
	else
		GolfDebug.flush(buildDebugContext("aim_cancel"), true)
	end
	AimUI.endAiming()
	TrajectoryRenderer.hide()
end

local function canStartAim(): boolean
	return InputController._ballState == "idle" and not CameraController.isPanning()
end

function InputController.start()
	AimUI.init()

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		InputController._lastGameProcessed = gameProcessed
		if not canStartAim() then
			return
		end
		-- Permitir apuntar aunque gameProcessed (p. ej. clic cerca del HUD)
		if gameProcessed and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			return
		end
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			InputController._aiming = true
			InputController._trajFrame = 0
			InputController._dragOverlay = captureDragPosition(input)
			updateAimVisuals()
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if not InputController._aiming then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			stopAiming(true, input)
		elseif input.UserInputType == Enum.UserInputType.Touch then
			stopAiming(true, input)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not InputController._aiming then
			return
		end
		if input.UserInputType == Enum.UserInputType.Touch then
			InputController._dragOverlay = ScreenUtils.fromInput(input)
			updateAimVisuals()
		end
	end)

	RunService.RenderStepped:Connect(function()
		local ball = workspace:FindFirstChild("GolfBall") :: Part?
		if ball then
			InputController._ballPosition = ball.Position
			CameraController.setBallPosition(ball.Position)
		end

		if InputController._aiming and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
			updateAimVisuals()
		end
	end)
end

return InputController
