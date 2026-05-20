local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteNames = require(ReplicatedStorage.Shared.Remotes)

local RemotesSetup = {}

function RemotesSetup.create(): Folder
	local folder = ReplicatedStorage:FindFirstChild(RemoteNames.FOLDER_NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = RemoteNames.FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end

	local function ensureRemote(name: string, className: string): Instance
		local existing = folder:FindFirstChild(name)
		if existing then
			return existing
		end
		local remote = Instance.new(className)
		remote.Name = name
		remote.Parent = folder
		return remote
	end

	ensureRemote(RemoteNames.REQUEST_SHOT, "RemoteEvent")
	ensureRemote(RemoteNames.BALL_STATE_CHANGED, "RemoteEvent")
	ensureRemote(RemoteNames.HOLE_COMPLETE, "RemoteEvent")
	ensureRemote(RemoteNames.STROKES_CHANGED, "RemoteEvent")
	ensureRemote(RemoteNames.REQUEST_RETRY, "RemoteEvent")

	return folder :: Folder
end

function RemotesSetup.get(): Folder
	return RemotesSetup.create()
end

return RemotesSetup
