local RaycastFilters = {}

local function getCourseCollidables(): { Instance }
	local list: { Instance } = {}
	local course = workspace:FindFirstChild("Course")
	if not course then
		return list
	end
	for _, inst in course:GetDescendants() do
		if inst:IsA("BasePart") and inst.CanCollide then
			table.insert(list, inst)
		end
	end
	return list
end

function RaycastFilters.buildCourseOnly(): RaycastParams
	local params = RaycastParams.new()
	local include = getCourseCollidables()
	if #include > 0 then
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = include
	end
	return params
end

function RaycastFilters.buildForTrajectory(localCharacter: Model?, ball: BasePart?): RaycastParams
	local params = RaycastParams.new()
	local include = getCourseCollidables()

	if #include > 0 then
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = include
	else
		params.FilterType = Enum.RaycastFilterType.Exclude
		local exclude: { Instance } = {}
		if localCharacter then
			table.insert(exclude, localCharacter)
		end
		if ball then
			table.insert(exclude, ball)
		end
		params.FilterDescendantsInstances = exclude
	end

	return params
end

return RaycastFilters
