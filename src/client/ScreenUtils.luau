local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

--[[
	Overlay = ventana completa (WorldToViewportPoint, ScreenGui IgnoreGuiInset).
	GUI = GetMouseLocation / touch (con inset restado).
]]
local ScreenUtils = {}

function ScreenUtils.getInset(): Vector2
	return GuiService:GetGuiInset()
end

function ScreenUtils.guiToOverlay(pos: Vector2): Vector2
	local inset = ScreenUtils.getInset()
	return Vector2.new(pos.X + inset.X, pos.Y + inset.Y)
end

function ScreenUtils.overlayToGui(pos: Vector2): Vector2
	local inset = ScreenUtils.getInset()
	return Vector2.new(pos.X - inset.X, pos.Y - inset.Y)
end

function ScreenUtils.mouseGui(): Vector2
	return UserInputService:GetMouseLocation()
end

function ScreenUtils.mousePosition(): Vector2
	return ScreenUtils.guiToOverlay(ScreenUtils.mouseGui())
end

function ScreenUtils.fromInput(input: InputObject): Vector2
	if input.UserInputType == Enum.UserInputType.Touch then
		return ScreenUtils.guiToOverlay(Vector2.new(input.Position.X, input.Position.Y))
	end
	-- En ratón, input.Position != GetMouseLocation → UI desalineada
	return ScreenUtils.mousePosition()
end

function ScreenUtils.worldToOverlay(camera: Camera, world: Vector3): Vector2?
	local vp = camera:WorldToViewportPoint(world)
	if vp.Z < 0 then
		return nil
	end
	return Vector2.new(vp.X, vp.Y)
end

return ScreenUtils
