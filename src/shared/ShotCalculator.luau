local Constants = require(script.Parent.Constants)
local PlaneUtils = require(script.Parent.PlaneUtils)

local ShotCalculator = {}

--[[
	Tirachinas (Golf Blitz):
	- pull = dedo - bola en el plano del juego (XY)
	- disparo = -pull (estiras a la derecha → bola va a la izquierda)
	- más distancia de pull = más potencia
]]
function ShotCalculator.computeFromScreen(
	ballWorldPosition: Vector3,
	dragScreen: Vector2,
	camera: Camera
): (Vector3?, number)
	local ballVp = camera:WorldToViewportPoint(ballWorldPosition)
	if ballVp.Z < 0 then
		return nil, 0
	end

	local ballScreen = Vector2.new(ballVp.X, ballVp.Y)
	local ballOnPlane = PlaneUtils.screenToWorldOnPlane(ballScreen, camera)
	local dragOnPlane = PlaneUtils.screenToWorldOnPlane(dragScreen, camera)

	if not ballOnPlane or not dragOnPlane then
		return nil, 0
	end

	-- Vector del arrastre en mundo: de la bola hacia el dedo
	local pull = Vector3.new(dragOnPlane.X - ballOnPlane.X, dragOnPlane.Y - ballOnPlane.Y, 0)
	local pullLen = pull.Magnitude

	if pullLen < Constants.MIN_PULL_STUDS then
		return nil, 0
	end

	if pullLen > Constants.MAX_DRAG_STUDS then
		pull = pull.Unit * Constants.MAX_DRAG_STUDS
		pullLen = Constants.MAX_DRAG_STUDS
	end

	local direction = (-pull).Unit
	local power = math.clamp(pullLen * Constants.POWER_SCALE, Constants.MIN_POWER, Constants.MAX_POWER)

	return direction, power
end

-- Posición en pantalla del tope de pull (para que la UI coincida con el clamp del tiro)
function ShotCalculator.clampDragScreen(ballWorldPosition: Vector3, dragScreen: Vector2, camera: Camera): Vector2
	local ballVp, onBall = camera:WorldToViewportPoint(ballWorldPosition)
	if not onBall then
		return dragScreen
	end

	local ballScreen = Vector2.new(ballVp.X, ballVp.Y)
	local ballOnPlane = PlaneUtils.screenToWorldOnPlane(ballScreen, camera)
	local dragOnPlane = PlaneUtils.screenToWorldOnPlane(dragScreen, camera)
	if not ballOnPlane or not dragOnPlane then
		return dragScreen
	end

	local pull = Vector3.new(dragOnPlane.X - ballOnPlane.X, dragOnPlane.Y - ballOnPlane.Y, 0)
	local pullLen = pull.Magnitude
	if pullLen <= Constants.MAX_DRAG_STUDS or pullLen < 1e-4 then
		return dragScreen
	end

	local clampedWorld = ballOnPlane + pull.Unit * Constants.MAX_DRAG_STUDS
	local vp, onScreen = camera:WorldToViewportPoint(clampedWorld)
	if onScreen then
		return Vector2.new(vp.X, vp.Y)
	end
	return dragScreen
end

function ShotCalculator.maxDragScreen(
	ballWorldPosition: Vector3,
	ballScreen: Vector2,
	pullDirScreen: Vector2,
	camera: Camera
): number
	local dir = if pullDirScreen.Magnitude > 4 then pullDirScreen.Unit else Vector2.new(0, -1)
	local farPoint = ballScreen + dir * 2000
	local clamped = ShotCalculator.clampDragScreen(ballWorldPosition, farPoint, camera)
	return (clamped - ballScreen).Magnitude
end

return ShotCalculator
