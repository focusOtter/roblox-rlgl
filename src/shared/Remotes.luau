--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "RLGL_Remotes"

local REMOTE_EVENTS = {
	"RoundStateChanged",
	"StartRoundRequest",
	"LightStateChanged",
	"TimerUpdated",
	"RunnerEliminated",
	"RunnerFinished",
	"CoinAwarded",
	"KnifeStateChanged",
	"StabRequest",
	"StabVisual",
	"GuardShot",
	"SpectatorTargetsUpdated",
	"PowerUpCollected",
	"Announcement",
}

local Remotes = {}

local function getOrCreateFolder(): Folder
	local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if existing and existing:IsA("Folder") then
		return existing
	end

	if RunService:IsServer() then
		local folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = ReplicatedStorage
		return folder
	end

	local waited = ReplicatedStorage:WaitForChild(FOLDER_NAME, 15)
	assert(waited and waited:IsA("Folder"), "RLGL_Remotes folder did not replicate in time")
	return waited
end

function Remotes.InitServer(): { [string]: RemoteEvent }
	assert(RunService:IsServer(), "Remotes.InitServer must be called on the server")
	local folder = getOrCreateFolder()
	local events: { [string]: RemoteEvent } = {}

	for _, name in ipairs(REMOTE_EVENTS) do
		local existing = folder:FindFirstChild(name)
		if existing and existing:IsA("RemoteEvent") then
			events[name] = existing
		else
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
			events[name] = remote
		end
	end

	return events
end

function Remotes.GetEvent(name: string): RemoteEvent
	local folder = getOrCreateFolder()
	if RunService:IsServer() then
		local existing = folder:FindFirstChild(name)
		if existing and existing:IsA("RemoteEvent") then
			return existing
		end
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		return remote
	end

	local waited = folder:WaitForChild(name, 15)
	assert(waited and waited:IsA("RemoteEvent"), `RemoteEvent '{name}' not found`)
	return waited
end

return Remotes
