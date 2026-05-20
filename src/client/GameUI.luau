local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.Remotes)

local GameUI = {}

function GameUI.start(onRetry: () -> ())
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "GolfUI"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 5
	screenGui.Parent = playerGui

	local strokesLabel = Instance.new("TextLabel")
	strokesLabel.Name = "StrokesLabel"
	strokesLabel.Size = UDim2.fromOffset(220, 48)
	strokesLabel.Position = UDim2.new(0, 16, 0, 16)
	strokesLabel.BackgroundTransparency = 0.35
	strokesLabel.BackgroundColor3 = Color3.fromRGB(20, 30, 25)
	strokesLabel.TextColor3 = Color3.fromRGB(240, 250, 240)
	strokesLabel.Font = Enum.Font.GothamBold
	strokesLabel.TextSize = 22
	strokesLabel.Text = "Golpes: 0"
	strokesLabel.Parent = screenGui

	local hintLabel = Instance.new("TextLabel")
	hintLabel.Name = "HintLabel"
	hintLabel.Size = UDim2.fromOffset(400, 36)
	hintLabel.Position = UDim2.new(0.5, -200, 1, -52)
	hintLabel.BackgroundTransparency = 1
	hintLabel.TextColor3 = Color3.fromRGB(220, 230, 220)
	hintLabel.Font = Enum.Font.Gotham
	hintLabel.TextSize = 16
	hintLabel.Text = "Mantén y arrastra para apuntar · Clic derecho mueve el mapa"
	hintLabel.Parent = screenGui

	local completeFrame = Instance.new("Frame")
	completeFrame.Name = "CompleteFrame"
	completeFrame.Size = UDim2.fromOffset(320, 180)
	completeFrame.Position = UDim2.new(0.5, -160, 0.5, -90)
	completeFrame.BackgroundColor3 = Color3.fromRGB(25, 40, 32)
	completeFrame.BackgroundTransparency = 0.1
	completeFrame.Visible = false
	completeFrame.Parent = screenGui

	local completeTitle = Instance.new("TextLabel")
	completeTitle.Size = UDim2.new(1, 0, 0, 50)
	completeTitle.BackgroundTransparency = 1
	completeTitle.Font = Enum.Font.GothamBold
	completeTitle.TextSize = 28
	completeTitle.TextColor3 = Color3.fromRGB(120, 255, 150)
	completeTitle.Text = "¡Hoyo completado!"
	completeTitle.Parent = completeFrame

	local completeStrokes = Instance.new("TextLabel")
	completeStrokes.Name = "CompleteStrokes"
	completeStrokes.Size = UDim2.new(1, 0, 0, 40)
	completeStrokes.Position = UDim2.fromOffset(0, 50)
	completeStrokes.BackgroundTransparency = 1
	completeStrokes.Font = Enum.Font.Gotham
	completeStrokes.TextSize = 20
	completeStrokes.TextColor3 = Color3.fromRGB(230, 240, 230)
	completeStrokes.Text = "Golpes: 0"
	completeStrokes.Parent = completeFrame

	local retryButton = Instance.new("TextButton")
	retryButton.Size = UDim2.fromOffset(160, 44)
	retryButton.Position = UDim2.new(0.5, -80, 1, -60)
	retryButton.BackgroundColor3 = Color3.fromRGB(70, 160, 90)
	retryButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	retryButton.Font = Enum.Font.GothamBold
	retryButton.TextSize = 18
	retryButton.Text = "Reintentar"
	retryButton.Parent = completeFrame

	retryButton.MouseButton1Click:Connect(function()
		completeFrame.Visible = false
		onRetry()
	end)

	local remotes = ReplicatedStorage:WaitForChild(RemoteNames.FOLDER_NAME)

	local strokesChanged = remotes:WaitForChild(RemoteNames.STROKES_CHANGED) :: RemoteEvent
	strokesChanged.OnClientEvent:Connect(function(strokes: number)
		strokesLabel.Text = `Golpes: {strokes}`
	end)

	local holeComplete = remotes:WaitForChild(RemoteNames.HOLE_COMPLETE) :: RemoteEvent
	holeComplete.OnClientEvent:Connect(function(strokes: number)
		completeStrokes.Text = `Golpes: {strokes}`
		completeFrame.Visible = true
	end)
end

return GameUI
