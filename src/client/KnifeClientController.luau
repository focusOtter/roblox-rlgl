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

	local rootCF = root.CFrame
	local origin = rootCF.Position
	local right = rootCF.RightVector
	local forward = rootCF.LookVector
	local up = rootCF.UpVector

	local holder = Instance.new("Folder")
	holder.Name = "RLGL_KnifeSlashTrail"
	holder.Parent = workspace

	local function slashPoint(alpha: number): Vector3
		local lateral = 2.0 - 4.0 * alpha
		local forwardDistance = 0.85 + 1.35 * math.sin(math.pi * alpha)
		local height = 0.45 + 0.5 * math.sin(math.pi * alpha)
		return origin + right * lateral + forward * forwardDistance + up * height
	end

	local segmentCount = 7
	for index = 0, segmentCount - 1 do
		local alpha = index / (segmentCount - 1)
		local position = slashPoint(alpha)
		local tangent = slashPoint(math.min(1, alpha + 0.04))
			- slashPoint(math.max(0, alpha - 0.04))
		local horizontalTangent = tangent - up * tangent:Dot(up)
		local xAxis = if horizontalTangent.Magnitude > 0.01 then horizontalTangent.Unit else -right

		local segment = Instance.new("Part")
		segment.Name = "RLGL_KnifeSlash"
		segment.Size = Vector3.new(1.1, 0.12, 0.38)
		segment.CFrame = CFrame.fromMatrix(position, xAxis, up)
		segment.Color = if hit then Color3.fromRGB(255, 65, 65) else Color3.fromRGB(220, 238, 255)
		segment.Material = Enum.Material.Neon
		segment.Transparency = if hit then 0.05 else 0.12
		segment.Anchored = true
		segment.CanCollide = false
		segment.CastShadow = false
		segment.Parent = holder

		local endAlpha = math.min(1, alpha + 0.12)
		local endPosition = slashPoint(endAlpha)
		local endCF = CFrame.fromMatrix(endPosition, xAxis, up)
		local delay = index * 0.012
		TweenService:Create(
			segment,
			TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay),
			{
				CFrame = endCF,
				Size = Vector3.new(0.45, 0.04, 0.16),
				Transparency = 1,
			}
		):Play()

		Debris:AddItem(segment, 0.34 + delay)
	end

	Debris:AddItem(holder, 0.45)
end

local function playProceduralSlash(character: Model, hit: boolean)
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

	local windupDur = 0.1
	local slashDur = 0.16
	local recoverDur = 0.2
	local totalDur = windupDur + slashDur + recoverDur
	local startTime = os.clock()
	local spawnedArc = false

	local function makeShoulderOffset(pitchRad: number, yawRad: number, rollRad: number): CFrame
		if isStandardR6Shoulder then
			return CFrame.Angles(rollRad, yawRad, pitchRad)
		end
		return CFrame.Angles(pitchRad, yawRad, rollRad)
	end

	-- Big horizontal slash: the right arm sweeps from far outside the shoulder,
	-- across the chest, then recovers. The large yaw/roll delta is intentional so
	-- the move reads clearly even while a run animation is playing underneath.
	local windupShoulder = makeShoulderOffset(math.rad(-18), math.rad(-78), math.rad(58))
	local slashShoulder = makeShoulderOffset(math.rad(48), math.rad(86), math.rad(-52))

	local windupElbow = CFrame.Angles(math.rad(54), 0, 0)
	local slashElbow = CFrame.Angles(math.rad(-6), 0, 0)

	local windupWaist = CFrame.Angles(0, math.rad(-26), 0)
	local slashWaist = CFrame.Angles(0, math.rad(30), 0)

	local windupGrip = CFrame.new(0.15, 0, 0.25)
		* CFrame.Angles(math.rad(30), math.rad(-55), math.rad(20))
	local slashGrip = CFrame.new(-0.35, 0, -0.25)
		* CFrame.Angles(math.rad(-15), math.rad(70), math.rad(-30))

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
		elseif elapsed < windupDur + slashDur then
			if not spawnedArc then
				spawnedArc = true
				spawnSlashArc(character, hit)
			end
			local alpha = (elapsed - windupDur) / slashDur
			local eased = 1 - math.pow(1 - alpha, 2)
			shoulderOffset = windupShoulder:Lerp(slashShoulder, eased)
			elbowOffset = windupElbow:Lerp(slashElbow, eased)
			waistOffset = windupWaist:Lerp(slashWaist, eased)
			gripOffset = windupGrip:Lerp(slashGrip, eased)
		elseif elapsed < totalDur then
			local alpha = (elapsed - windupDur - slashDur) / recoverDur
			shoulderOffset = slashShoulder:Lerp(CFrame.new(), alpha)
			elbowOffset = slashElbow:Lerp(CFrame.new(), alpha)
			waistOffset = slashWaist:Lerp(CFrame.new(), alpha)
			gripOffset = slashGrip:Lerp(CFrame.new(), alpha)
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
			playProceduralSlash(data.attackerCharacter, data.hit)
		end
	end)
end

return KnifeClientController
