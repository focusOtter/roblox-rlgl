--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local SpectatorController = {}

export type TargetInfo = {
	id: string,
	name: string,
	isBot: boolean,
	character: Model,
}

local localPlayer = Players.LocalPlayer
local isSpectating = false
local targets: { TargetInfo } = {}
local currentIndex = 1
local overviewCFrame = CFrame.new(0, 35, 110)
local onStateChangedCallback: ((boolean, string?) -> ())? = nil

local function notifyHUD(targetName: string?)
	if onStateChangedCallback then
		onStateChangedCallback(isSpectating, targetName)
	end
end

local function applySpectatorCamera()
	local camera = workspace.CurrentCamera
	if not camera or not isSpectating then
		return
	end

	-- Prune invalid targets
	local valid: { TargetInfo } = {}
	for _, t in ipairs(targets) do
		if t.character and t.character.Parent then
			local hum = t.character:FindFirstChildOfClass("Humanoid")
			if hum then
				table.insert(valid, t)
			end
		end
	end
	targets = valid

	if #targets == 0 then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = overviewCFrame
		notifyHUD("Arena Overview")
		return
	end

	if currentIndex > #targets then
		currentIndex = 1
	elseif currentIndex < 1 then
		currentIndex = #targets
	end

	local chosen = targets[currentIndex]
	local humanoid = chosen.character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraType = Enum.CameraType.Custom
		camera.CameraSubject = humanoid
		notifyHUD(chosen.name)
	end
end

function SpectatorController.SetOverviewCFrame(cf: CFrame)
	overviewCFrame = cf
end

function SpectatorController.Enter()
	isSpectating = true
	applySpectatorCamera()
end

function SpectatorController.Exit()
	isSpectating = false
	local camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
		local character = localPlayer.Character
		if character then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				camera.CameraSubject = humanoid
			end
		end
	end
	notifyHUD(nil)
end

function SpectatorController.NextTarget()
	if not isSpectating or #targets == 0 then
		return
	end
	currentIndex = (currentIndex % #targets) + 1
	applySpectatorCamera()
end

function SpectatorController.PrevTarget()
	if not isSpectating or #targets == 0 then
		return
	end
	currentIndex = ((currentIndex - 2) % #targets) + 1
	applySpectatorCamera()
end

function SpectatorController.OnStateChanged(callback: (boolean, string?) -> ())
	onStateChangedCallback = callback
end

function SpectatorController.Init()
	Remotes.GetEvent("SpectatorTargetsUpdated").OnClientEvent
		:Connect(function(newTargets: { TargetInfo })
			targets = newTargets or {}
			if isSpectating then
				applySpectatorCamera()
			end
		end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed or not isSpectating then
			return
		end
		if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.Right then
			SpectatorController.NextTarget()
		elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.Left then
			SpectatorController.PrevTarget()
		end
	end)
end

return SpectatorController
