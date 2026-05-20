local Constants = require(script.Parent.Constants)

local TrajectoryPredictor = {}

local BALL_RADIUS = Constants.BALL_SIZE.X * 0.5

local function flatVel(v: Vector3): Vector3
	return Vector3.new(v.X, v.Y, 0)
end

local function reflect(velocity: Vector3, normal: Vector3): Vector3
	local n = normal.Unit
	local v = flatVel(velocity)
	local vn = v:Dot(n)
	if vn >= 0 then
		return v
	end
	local reflected = v - 2 * vn * n
	local nPart = reflected:Dot(n) * n * Constants.PREVIEW_RESTITUTION
	local tangent = reflected - reflected:Dot(n) * n
	return flatVel(tangent * (1 - Constants.PREVIEW_FRICTION) + nPart)
end

local function sphereCast(from: Vector3, delta: Vector3, params: RaycastParams): RaycastResult?
	local dist = delta.Magnitude
	if dist < 1e-5 then
		return nil
	end
	local r = BALL_RADIUS * 0.9
	local steps = math.max(1, math.ceil(dist / (r * 0.5)))
	local step = delta / steps
	local pos = from
	for _ = 1, steps do
		local hit = workspace:Spherecast(pos, r, step, params)
		if hit then
			return hit
		end
		pos += step
	end
	return nil
end

function TrajectoryPredictor.getStartPosition(ballPos: Vector3, params: RaycastParams): Vector3
	local origin = Vector3.new(ballPos.X, ballPos.Y + 8, Constants.PLANE_Z)
	local hit = workspace:Raycast(origin, Vector3.new(0, -20, 0), params)
	if hit then
		return Vector3.new(
			ballPos.X,
			hit.Position.Y + BALL_RADIUS,
			Constants.PLANE_Z
		)
	end
	return Vector3.new(ballPos.X, ballPos.Y, Constants.PLANE_Z)
end

function TrajectoryPredictor.predict(
	ballPosition: Vector3,
	direction: Vector3,
	power: number,
	params: RaycastParams
): { Vector3 }
	local points: { Vector3 } = {}
	local pos = TrajectoryPredictor.getStartPosition(ballPosition, params)
	local vel = flatVel(direction.Unit * power)
	local dt = Constants.PREVIEW_DT
	local g = workspace.Gravity
	local t = 0
	local bounces = 0
	local sincePoint = 0

	table.insert(points, pos)

	while t < Constants.PREVIEW_MAX_TIME and bounces <= Constants.MAX_BOUNCES do
		vel = vel + Vector3.new(0, -g * dt, 0)
		vel = flatVel(vel)
		local move = vel * dt
		local hit = sphereCast(pos, move, params)

		if hit then
			pos = Vector3.new(
				hit.Position.X + hit.Normal.X * (BALL_RADIUS + 0.03),
				hit.Position.Y + hit.Normal.Y * (BALL_RADIUS + 0.03),
				Constants.PLANE_Z
			)
			vel = reflect(vel, hit.Normal)
			bounces += 1
			sincePoint = 0
		else
			pos = Vector3.new(pos.X + move.X, pos.Y + move.Y, Constants.PLANE_Z)
		end

		t += dt
		sincePoint += move.Magnitude
		if sincePoint >= Constants.PREVIEW_POINT_SPACING then
			table.insert(points, pos)
			sincePoint = 0
		end

		if vel.Magnitude < 0.4 and pos.Y < BALL_RADIUS + 3 then
			break
		end
	end

	if (points[#points] - pos).Magnitude > 0.05 then
		table.insert(points, pos)
	end

	return points
end

return TrajectoryPredictor
