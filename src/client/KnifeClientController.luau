--!strict

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local AudioController = require(script.Parent.AudioController)

local KnifeClientController = {}

local localPlayer = Players.LocalPlayer
local hasKnife = false
local toolActivatedConn: RBXScriptConnection? = nil
local onKnifeStateCallback: ((boolean) -> ())? = nil

local baseMotorC0: { [Motor6D]: CFrame } = {}
local baseToolGrip: { [Tool]: CFrame } = {}
local stabGenerationByCharacter: { [Model]: number } = {}

local function getBaseC0(motor: Motor6D): CFrame
	local cached = baseMotorC0[motor]
	if cached then
		return cached
	end
	baseMotorC0[motor] = motor.C0
	motor.Destroying:Connect(function()
		baseMotorC0[motor] = nil
	end)
	return motor.C0
end

local function getBaseGrip(tool: Tool): CFrame
	local cached = baseToolGrip[tool]
	if cached then
		return cached
	end
	baseToolGrip[tool] = tool.Grip
	tool.Destroying:Connect(function()
		baseToolGrip[tool] = nil
	end)
	return tool.Grip
end

local function findMotorByNames(character: Model, names: { string }): Motor6D?
	for _, desc in ipairs(character:GetDescendants()) do
		if desc:IsA("Motor6D") then
			for _, name in ipairs(names) do
				if desc.Name == name then
					return desc
				end
			end
		end
	end
	return nil
end

local function spawnSlashArc(character: Model, hit: boolean)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end

	local startCF = root.CFrame
		* CFrame.new(0.6, 0.35, -2.0)
		* CFrame.Angles(math.rad(15), math.rad(35), math.rad(-25))
	local endCF = root.CFrame
		* CFrame.new(-0.5, 0.15, -3.1)
		* CFrame.Angles(math.rad(-10), math.rad(-40), math.rad(-35))

	local slash = Instance.new("Part")
	slash.Name = "RLGL_KnifeSlash"
	slash.Size = Vector3.new(2.6, 0.14, 0.75)
	slash.CFrame = startCF
	slash.Color = if hit then Color3.fromRGB(255, 85, 85) else Color3.fromRGB(235, 242, 255)
	slash.Material = Enum.Material.Neon
	slash.Transparency = 0.15
	slash.Anchored = true
	slash.CanCollide = false
	slash.CastShadow = false
	slash.Parent = workspace

	TweenService
		:Create(slash, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = endCF,
			Size = Vector3.new(3.4, 0.05, 0.25),
			Transparency = 1,
		})
		:Play()

	Debris:AddItem(slash, 0.22)
end

local function playProceduralStab(character: Model, hit: boolean)
	if not character.Parent then
		return
	end

	local shoulder = findMotorByNames(character, { "RightShoulder", "Right Shoulder" })
	local elbow = findMotorByNames(character, { "RightElbow" })
	local waist = findMotorByNames(character, { "Waist" })
	local toolInst = character:FindFirstChild(Config.KnifeToolName)
	local knifeTool: Tool? = if toolInst and toolInst:IsA("Tool") then toolInst else nil

	local shoulderBase = if shoulder then getBaseC0(shoulder) else nil
	local elbowBase = if elbow then getBaseC0(elbow) else nil
	local waistBase = if waist then getBaseC0(waist) else nil
	local gripBase = if knifeTool then getBaseGrip(knifeTool) else nil

	-- Standard R6 Right Shoulder C0 has RightVector along Z; R15 & fallback bots use X
	local isStandardR6Shoulder = shoulder ~= nil
		and shoulder.Name == "Right Shoulder"
		and shoulderBase ~= nil
		and math.abs(shoulderBase.RightVector.Z) > 0.5

	local nextGen = (stabGenerationByCharacter[character] or 0) + 1
	stabGenerationByCharacter[character] = nextGen

	local windupDur = 0.07
	local lungeDur = 0.09
	local recoverDur = 0.16
	local totalDur = windupDur + lungeDur + recoverDur
	local startTime = os.clock()
	local spawnedArc = false

	local function makeShoulderOffset(pitchRad: number, yawRad: number, rollRad: number): CFrame
		if isStandardR6Shoulder then
			return CFrame.Angles(rollRad, yawRad, pitchRad)
		end
		return CFrame.Angles(pitchRad, yawRad, rollRad)
	end

	local windupShoulder = makeShoulderOffset(math.rad(-28), math.rad(-18), math.rad(14))
	local lungeShoulder = makeShoulderOffset(math.rad(102), math.rad(28), math.rad(-18))

	local windupElbow = CFrame.Angles(math.rad(42), 0, 0)
	local lungeElbow = CFrame.Angles(math.rad(-15), 0, 0)

	local windupWaist = CFrame.Angles(0, math.rad(-14), 0)
	local lungeWaist = CFrame.Angles(0, math.rad(20), 0)

	local windupGrip = CFrame.new(0, 0, 0.2) * CFrame.Angles(math.rad(18), 0, 0)
	local lungeGrip = CFrame.new(0, 0, -0.75) * CFrame.Angles(math.rad(-28), 0, 0)

	local conn: RBXScriptConnection? = nil
	conn = RunService.RenderStepped:Connect(function()
		if stabGenerationByCharacter[character] ~= nextGen or not character.Parent then
			if conn then
				conn:Disconnect()
			end
			return
		end

		local elapsed = os.clock() - startTime
		local shoulderOffset: CFrame
		local elbowOffset: CFrame
		local waistOffset: CFrame
		local gripOffset: CFrame

		if elapsed < windupDur then
			local alpha = elapsed / windupDur
			shoulderOffset = CFrame.new():Lerp(windupShoulder, alpha)
			elbowOffset = CFrame.new():Lerp(windupElbow, alpha)
			waistOffset = CFrame.new():Lerp(windupWaist, alpha)
			gripOffset = CFrame.new():Lerp(windupGrip, alpha)
		elseif elapsed < windupDur + lungeDur then
			if not spawnedArc then
				spawnedArc = true
				spawnSlashArc(character, hit)
			end
			local alpha = (elapsed - windupDur) / lungeDur
			local eased = 1 - math.pow(1 - alpha, 2)
			shoulderOffset = windupShoulder:Lerp(lungeShoulder, eased)
			elbowOffset = windupElbow:Lerp(lungeElbow, eased)
			waistOffset = windupWaist:Lerp(lungeWaist, eased)
			gripOffset = windupGrip:Lerp(lungeGrip, eased)
		elseif elapsed < totalDur then
			local alpha = (elapsed - windupDur - lungeDur) / recoverDur
			shoulderOffset = lungeShoulder:Lerp(CFrame.new(), alpha)
			elbowOffset = lungeElbow:Lerp(CFrame.new(), alpha)
			waistOffset = lungeWaist:Lerp(CFrame.new(), alpha)
			gripOffset = lungeGrip:Lerp(CFrame.new(), alpha)
		else
			if shoulder and shoulderBase and shoulder.Parent then
				shoulder.C0 = shoulderBase
			end
			if elbow and elbowBase and elbow.Parent then
				elbow.C0 = elbowBase
			end
			if waist and waistBase and waist.Parent then
				waist.C0 = waistBase
			end
			if knifeTool and gripBase and knifeTool.Parent then
				knifeTool.Grip = gripBase
			end
			if conn then
				conn:Disconnect()
			end
			return
		end

		if shoulder and shoulderBase and shoulder.Parent then
			shoulder.C0 = shoulderBase * shoulderOffset
		end
		if elbow and elbowBase and elbow.Parent then
			elbow.C0 = elbowBase * elbowOffset
		end
		if waist and waistBase and waist.Parent then
			waist.C0 = waistBase * waistOffset
		end
		if knifeTool and gripBase and knifeTool.Parent then
			knifeTool.Grip = gripBase * gripOffset
		end
	end)
end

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

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.F then
			KnifeClientController.RequestStab()
		end
	end)

	Remotes.GetEvent("KnifeStateChanged").OnClientEvent:Connect(function(equipped: boolean)
		hasKnife = equipped
		if equipped then
			AudioController.Play("KnifePickup", 1.0, 0.7)
		end
		if onKnifeStateCallback then
			onKnifeStateCallback(equipped)
		end
	end)

	Remotes.GetEvent("StabVisual").OnClientEvent:Connect(function(data: {
		attackerCharacter: Model?,
		hit: boolean,
	})
		AudioController.Play("KnifeStab", if data.hit then 1.0 else 1.25, 0.75)
		if data.attackerCharacter and data.attackerCharacter:IsA("Model") then
			playProceduralStab(data.attackerCharacter, data.hit)
		end
	end)
end

return KnifeClientController
