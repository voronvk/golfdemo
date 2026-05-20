local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)

local AimUI = {}

-- Colores muy visibles sobre el cielo azul
local C_LINE = Color3.fromRGB(255, 230, 40)
local C_KNOB = Color3.fromRGB(50, 220, 255)
local C_BALL = Color3.fromRGB(255, 255, 255)
local C_TRAJ = Color3.fromRGB(255, 255, 255)
local C_STROKE = Color3.fromRGB(20, 30, 40)

local _gui = nil :: ScreenGui?
local _root = nil :: Frame?
local _pullLine = nil :: Frame?
local _pullKnob = nil :: Frame?
local _ballDot = nil :: Frame?
local _powerLabel = nil :: TextLabel?
local _maxRing = nil :: Frame?
local _trajDots: { Frame } = {}
local _visible = false

local MAX_TRAJ_DOTS = 80

local function asVector2(pos: Vector2 | Vector3): Vector2
	if typeof(pos) == "Vector2" then
		return pos :: Vector2
	end
	local v = pos :: Vector3
	return Vector2.new(v.X, v.Y)
end

local function ensureGui()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("AimOverlay")
	if old then
		old:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "AimOverlay"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 50
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = true
	gui.Parent = playerGui

	-- Contenedor: los Frame DEBEN estar bajo un GuiObject, no un Folder
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Active = false
	root.ClipsDescendants = false
	root.Parent = gui

	local maxRing = Instance.new("Frame")
	maxRing.Name = "MaxRing"
	maxRing.AnchorPoint = Vector2.new(0.5, 0.5)
	maxRing.Size = UDim2.fromOffset(160, 160)
	maxRing.BackgroundTransparency = 1
	maxRing.Visible = false
	maxRing.ZIndex = 1
	maxRing.Parent = root
	local maxStroke = Instance.new("UIStroke")
	maxStroke.Color = C_LINE
	maxStroke.Thickness = 3
	maxStroke.Transparency = 0.35
	maxStroke.Parent = maxRing
	Instance.new("UICorner", maxRing).CornerRadius = UDim.new(1, 0)

	local ballDot = Instance.new("Frame")
	ballDot.Name = "BallDot"
	ballDot.AnchorPoint = Vector2.new(0.5, 0.5)
	ballDot.Size = UDim2.fromOffset(44, 44)
	ballDot.BackgroundColor3 = C_BALL
	ballDot.BorderSizePixel = 0
	ballDot.Visible = false
	ballDot.ZIndex = 10
	ballDot.Parent = root
	Instance.new("UICorner", ballDot).CornerRadius = UDim.new(1, 0)
	local ballStroke = Instance.new("UIStroke")
	ballStroke.Color = C_STROKE
	ballStroke.Thickness = 4
	ballStroke.Parent = ballDot

	local pullLine = Instance.new("Frame")
	pullLine.Name = "PullLine"
	pullLine.AnchorPoint = Vector2.new(0.5, 0.5)
	pullLine.BackgroundColor3 = C_LINE
	pullLine.BorderSizePixel = 0
	pullLine.Visible = false
	pullLine.ZIndex = 8
	pullLine.Parent = root
	Instance.new("UICorner", pullLine).CornerRadius = UDim.new(1, 0)
	local ls = Instance.new("UIStroke")
	ls.Color = C_STROKE
	ls.Thickness = 2
	ls.Parent = pullLine

	local pullKnob = Instance.new("Frame")
	pullKnob.Name = "PullKnob"
	pullKnob.AnchorPoint = Vector2.new(0.5, 0.5)
	pullKnob.Size = UDim2.fromOffset(28, 28)
	pullKnob.BackgroundColor3 = C_KNOB
	pullKnob.Visible = false
	pullKnob.ZIndex = 11
	pullKnob.Parent = root
	Instance.new("UICorner", pullKnob).CornerRadius = UDim.new(1, 0)
	local ks = Instance.new("UIStroke")
	ks.Color = C_STROKE
	ks.Thickness = 3
	ks.Parent = pullKnob

	local powerLabel = Instance.new("TextLabel")
	powerLabel.Name = "PowerLabel"
	powerLabel.AnchorPoint = Vector2.new(0.5, 1)
	powerLabel.Size = UDim2.fromOffset(80, 36)
	powerLabel.BackgroundTransparency = 0.15
	powerLabel.BackgroundColor3 = C_STROKE
	powerLabel.Font = Enum.Font.GothamBold
	powerLabel.TextSize = 26
	powerLabel.TextColor3 = C_LINE
	powerLabel.Text = "0%"
	powerLabel.Visible = false
	powerLabel.ZIndex = 12
	powerLabel.Parent = root
	Instance.new("UICorner", powerLabel).CornerRadius = UDim.new(0, 8)

	_trajDots = {}
	for i = 1, MAX_TRAJ_DOTS do
		local f = Instance.new("Frame")
		f.Name = "T" .. i
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Size = UDim2.fromOffset(10, 10)
		f.BackgroundColor3 = C_TRAJ
		f.BorderSizePixel = 0
		f.Visible = false
		f.ZIndex = 5
		f.Parent = root
		Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
		local stroke = Instance.new("UIStroke")
		stroke.Color = C_STROKE
		stroke.Thickness = 1
		stroke.Parent = f
		_trajDots[i] = f
	end

	_gui = gui
	_root = root
	_maxRing = maxRing
	_ballDot = ballDot
	_pullLine = pullLine
	_pullKnob = pullKnob
	_powerLabel = powerLabel
end

local function hideElements()
	if _ballDot then
		_ballDot.Visible = false
	end
	if _pullLine then
		_pullLine.Visible = false
	end
	if _pullKnob then
		_pullKnob.Visible = false
	end
	if _powerLabel then
		_powerLabel.Visible = false
	end
	if _maxRing then
		_maxRing.Visible = false
	end
	for _, d in _trajDots do
		d.Visible = false
	end
end

function AimUI.init()
	ensureGui()
end

function AimUI.hide()
	_visible = false
	if _gui then
		_gui.Enabled = false
	end
	hideElements()
end

function AimUI.showAiming(ballScreen: Vector2, dragScreen: Vector2, power: number, maxPullPx: number?)
	ensureGui()
	_visible = true
	if _gui then
		_gui.Enabled = true
	end

	ballScreen = asVector2(ballScreen)
	dragScreen = asVector2(dragScreen)

	local ballDot = _ballDot :: Frame
	local pullLine = _pullLine :: Frame
	local pullKnob = _pullKnob :: Frame
	local powerLabel = _powerLabel :: TextLabel
	local maxRing = _maxRing :: Frame

	local screenStretch = dragScreen - ballScreen
	local stretchPx = screenStretch.Magnitude
	local alpha = math.clamp(power / Constants.MAX_POWER, 0, 1)

	ballDot.Visible = true
	ballDot.Position = UDim2.fromOffset(ballScreen.X, ballScreen.Y)

	maxRing.Visible = true
	maxRing.Position = UDim2.fromOffset(ballScreen.X, ballScreen.Y)
	if maxPullPx and maxPullPx > 8 then
		maxRing.Size = UDim2.fromOffset(maxPullPx * 2, maxPullPx * 2)
	end

	if stretchPx > 4 then
		local angle = math.deg(math.atan2(screenStretch.Y, screenStretch.X))
		local mid = ballScreen + screenStretch * 0.5
		pullLine.Visible = true
		pullLine.Position = UDim2.fromOffset(mid.X, mid.Y)
		pullLine.Size = UDim2.fromOffset(math.max(stretchPx, 8), 10)
		pullLine.Rotation = angle
		pullKnob.Visible = true
		pullKnob.Position = UDim2.fromOffset(dragScreen.X, dragScreen.Y)
	else
		pullLine.Visible = false
		pullKnob.Visible = false
	end

	powerLabel.Visible = true
	powerLabel.Position = UDim2.fromOffset(ballScreen.X, ballScreen.Y - 56)
	powerLabel.Text = `{math.floor(alpha * 100)}%`
end

function AimUI.setTrajectoryScreenPoints(points: { Vector2 })
	if not _visible then
		return
	end

	local used = 0
	local step = math.max(1, math.floor(#points / MAX_TRAJ_DOTS))
	for i = 1, #points, step do
		if used >= MAX_TRAJ_DOTS then
			break
		end
		used += 1
		local p = asVector2(points[i])
		local d = _trajDots[used]
		d.Position = UDim2.fromOffset(p.X, p.Y)
		d.Visible = true
		d.BackgroundTransparency = 0.1 + (used / MAX_TRAJ_DOTS) * 0.4
	end

	for i = used + 1, #_trajDots do
		_trajDots[i].Visible = false
	end
end

function AimUI.clearTrajectory()
	for _, d in _trajDots do
		d.Visible = false
	end
end

function AimUI.endAiming()
	AimUI.hide()
end

return AimUI
