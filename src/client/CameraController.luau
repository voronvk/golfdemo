local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)

local CameraController = {}
CameraController._viewPan = Vector2.zero
CameraController._panning = false
CameraController._ballPosition = Vector3.zero
CameraController._recentering = false

function CameraController.isPanning(): boolean
	return CameraController._panning
end

function CameraController.setBallPosition(position: Vector3)
	CameraController._ballPosition = position
end

function CameraController.recenterOnShot()
	CameraController._recentering = true
end

local function applyScreenPan(delta: Vector2)
	local scale = Constants.CAMERA_STUDS_PER_PIXEL
	CameraController._viewPan += Vector2.new(delta.X * scale, -delta.Y * scale)

	local max = Constants.MAX_VIEW_PAN
	CameraController._viewPan = Vector2.new(
		math.clamp(CameraController._viewPan.X, -max.X, max.X),
		math.clamp(CameraController._viewPan.Y, -max.Y, max.Y)
	)
end

function CameraController.resetPan()
	CameraController._viewPan = Vector2.zero
end

function CameraController.start()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable

	UserInputService.InputBegan:Connect(function(input, _gameProcessed)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			CameraController._panning = true
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			CameraController._panning = false
		end
	end)

	local activeTouches: { [InputObject]: Vector2 } = {}

	UserInputService.TouchStarted:Connect(function(touch, gameProcessed)
		if gameProcessed then
			return
		end
		activeTouches[touch] = touch.Position
	end)

	UserInputService.TouchEnded:Connect(function(touch)
		activeTouches[touch] = nil
	end)

	UserInputService.TouchMoved:Connect(function(touch)
		if activeTouches[touch] == nil then
			return
		end
		local touchCount = 0
		for _ in activeTouches do
			touchCount += 1
		end
		if touchCount < 2 then
			return
		end
		local prev = activeTouches[touch]
		activeTouches[touch] = touch.Position
		if prev then
			applyScreenPan(touch.Position - prev)
		end
	end)

	RunService.RenderStepped:Connect(function()
		if CameraController._panning then
			local delta = UserInputService:GetMouseDelta()
			if delta.Magnitude > 0 then
				applyScreenPan(delta)
			end
		elseif CameraController._recentering then
			CameraController._viewPan = CameraController._viewPan:Lerp(Vector2.zero, Constants.CAMERA_RECENTER_SPEED)
			if CameraController._viewPan.Magnitude < 0.15 then
				CameraController._viewPan = Vector2.zero
				CameraController._recentering = false
			end
		end

		local cam = workspace.CurrentCamera
		if not cam then
			return
		end

		local focus = CameraController._ballPosition
			+ Vector3.new(CameraController._viewPan.X, CameraController._viewPan.Y, 0)

		local camPos = focus + Constants.CAMERA_OFFSET
		cam.CFrame = CFrame.lookAt(camPos, focus)
	end)
end

return CameraController
