--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local AudioController = require(script.Parent.AudioController)

local KnifeClientController = {}

local localPlayer = Players.LocalPlayer
local hasKnife = false
local toolActivatedConn: RBXScriptConnection? = nil
local onKnifeStateCallback: ((boolean) -> ())? = nil

function KnifeClientController.RequestStab()
	if not hasKnife then
		return
	end
	Remotes.GetEvent("StabRequest"):FireServer()
end

function KnifeClientController.OnKnifeStateChanged(callback: (boolean) -> ())
	onKnifeStateCallback = callback
end

local function bindKnifeTool(character: Model)
	local function hookTool(child: Instance)
		if child:IsA("Tool") and child.Name == Config.KnifeToolName then
			if toolActivatedConn then
				toolActivatedConn:Disconnect()
			end
			toolActivatedConn = child.Activated:Connect(function()
				KnifeClientController.RequestStab()
			end)
		end
	end

	for _, child in ipairs(character:GetChildren()) do
		hookTool(child)
	end
	character.ChildAdded:Connect(hookTool)
end

function KnifeClientController.Init()
	localPlayer.CharacterAdded:Connect(bindKnifeTool)
	if localPlayer.Character then
		bindKnifeTool(localPlayer.Character)
	end

	Remotes.GetEvent("KnifeStateChanged").OnClientEvent:Connect(function(equipped: boolean)
		hasKnife = equipped
		if equipped then
			AudioController.Play("KnifePickup", 1.0, 0.7)
		end
		if onKnifeStateCallback then
			onKnifeStateCallback(equipped)
		end
	end)

	Remotes.GetEvent("StabVisual").OnClientEvent:Connect(function(data: { hit: boolean })
		AudioController.Play("KnifeStab", if data.hit then 1.0 else 1.25, 0.75)
	end)
end

return KnifeClientController
