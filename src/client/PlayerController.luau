local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")

local BLOCKED = {
	Enum.PlayerActions.CharacterForward,
	Enum.PlayerActions.CharacterBackward,
	Enum.PlayerActions.CharacterLeft,
	Enum.PlayerActions.CharacterRight,
	Enum.PlayerActions.CharacterJump,
}

local function blockAction()
	return Enum.ContextActionResult.Sink
end

local function setupCharacter(character: Model)
	if character:GetAttribute("GolfSetup") then
		return
	end
	character:SetAttribute("GolfSetup", true)

	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.WalkSpeed = 0
	humanoid.JumpHeight = 0
	humanoid.AutoRotate = false
	humanoid.PlatformStand = true
end

local function start()
	for _, action in BLOCKED do
		ContextActionService:BindActionAtPriority(
			"Golf_" .. action.Name,
			blockAction,
			false,
			Enum.ContextActionPriority.High.Value,
			action
		)
	end

	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(setupCharacter)
	if player.Character then
		setupCharacter(player.Character)
	end
end

return { start = start }
