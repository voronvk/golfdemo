local Constants = require(script.Parent.Constants)

local PlaneUtils = {}

function PlaneUtils.screenToWorldOnPlane(screenPos: Vector2, camera: Camera, planeZ: number?): Vector3?
	local z = planeZ or Constants.PLANE_Z
	local ray = camera:ViewportPointToRay(screenPos.X, screenPos.Y)
	if math.abs(ray.Direction.Z) < 1e-6 then
		return nil
	end
	local t = (z - ray.Origin.Z) / ray.Direction.Z
	if t < 0 then
		return nil
	end
	local hit = ray.Origin + ray.Direction * t
	return Vector3.new(hit.X, hit.Y, z)
end

-- Alias antiguo
function PlaneUtils.screenToPlane(screenPos: Vector2, camera: Camera, planeZ: number?): Vector3?
	return PlaneUtils.screenToWorldOnPlane(screenPos, camera, planeZ)
end

function PlaneUtils.flatten(v: Vector3, planeZ: number?): Vector3
	local z = planeZ or Constants.PLANE_Z
	return Vector3.new(v.X, v.Y, z)
end

return PlaneUtils
