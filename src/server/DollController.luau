--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local ArenaManager = require(script.Parent.ArenaManager)

local DollController = {}

type TurnMode = "NeckMotor6D" | "HeadPart" | "UpperBody" | "WholeModel"

local dollModel: Model? = nil
local turnMode: TurnMode = "WholeModel"
local neckMotor: Motor6D? = nil
local targetPart: BasePart? = nil
local eyeLight: PointLight? = nil

local baseCFrame = CFrame.new()
local baseNeckC0 = CFrame.new()
local currentAngle = math.pi -- math.pi = facing away (Green), 0 = facing runners (Red)
local targetAngle = math.pi
local turnConnection: RBXScriptConnection? = nil

local function createFallbackDoll(): Model
	local model = Instance.new("Model")
	model.Name = Config.DollModelName

	local dollPos = ArenaManager.GetDollPosition()
	local facingRunners = CFrame.lookAt(dollPos, ArenaManager.GetStartOrigin())
	local baseRot = facingRunners - facingRunners.Position

	local function addPart(
		name: string,
		size: Vector3,
		offset: Vector3,
		color: Color3,
		shape: Enum.PartType?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = CFrame.new(dollPos) * baseRot * CFrame.new(offset)
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if shape then
			p.Shape = shape
		end
		p.Parent = model
		return p
	end

	-- Legs
	addPart(
		"LeftLeg",
		Vector3.new(1.8, 5, 1.8),
		Vector3.new(-1.3, 2.5, 0),
		Color3.fromRGB(245, 240, 230)
	)
	addPart(
		"RightLeg",
		Vector3.new(1.8, 5, 1.8),
		Vector3.new(1.3, 2.5, 0),
		Color3.fromRGB(245, 240, 230)
	)

	-- Dress / Torso
	local torso = addPart(
		"Torso",
		Vector3.new(5.2, 7, 3.6),
		Vector3.new(0, 8.5, 0),
		Color3.fromRGB(230, 126, 34)
	)

	-- Arms
	addPart(
		"LeftArm",
		Vector3.new(1.5, 5.5, 1.5),
		Vector3.new(-3.4, 8.8, 0),
		Color3.fromRGB(246, 206, 86)
	)
	addPart(
		"RightArm",
		Vector3.new(1.5, 5.5, 1.5),
		Vector3.new(3.4, 8.8, 0),
		Color3.fromRGB(246, 206, 86)
	)

	-- Separate rotatable Head part
	local head = addPart(
		"Head",
		Vector3.new(3.8, 3.8, 3.8),
		Vector3.new(0, 14.1, 0),
		Color3.fromRGB(245, 210, 180),
		Enum.PartType.Ball
	)

	-- Face details welded to Head so they turn with it
	local function addFaceFeature(name: string, size: Vector3, localOffset: Vector3, color: Color3)
		local feat = Instance.new("Part")
		feat.Name = name
		feat.Size = size
		feat.CFrame = head.CFrame * CFrame.new(localOffset)
		feat.Color = color
		feat.Material = Enum.Material.SmoothPlastic
		feat.Anchored = false
		feat.CanCollide = false
		feat.Parent = model

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = feat
		weld.Parent = feat
	end

	addFaceFeature(
		"LeftEye",
		Vector3.new(0.6, 0.6, 0.3),
		Vector3.new(-0.85, 0.4, -1.75),
		Color3.fromRGB(25, 25, 25)
	)
	addFaceFeature(
		"RightEye",
		Vector3.new(0.6, 0.6, 0.3),
		Vector3.new(0.85, 0.4, -1.75),
		Color3.fromRGB(25, 25, 25)
	)
	addFaceFeature(
		"Hair",
		Vector3.new(4.1, 2.2, 4.0),
		Vector3.new(0, 1.1, 0.2),
		Color3.fromRGB(35, 28, 25)
	)

	model.PrimaryPart = torso
	model.Parent = workspace
	return model
end

local function findJointForPart(model: Model, part: BasePart): Motor6D?
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("Motor6D") and (desc.Part1 == part or desc.Name == "Neck") then
			return desc
		end
	end
	return nil
end

local function inspectAndBindDoll(model: Model)
	local baseParts: { BasePart } = {}
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") then
			table.insert(baseParts, desc)
		end
	end

	local head = model:FindFirstChild("Head", true)
	local upperTorso = model:FindFirstChild("UpperTorso", true)
		or model:FindFirstChild("Torso", true)

	if head and head:IsA("BasePart") and #baseParts > 1 then
		local motor = findJointForPart(model, head)
		if motor then
			turnMode = "NeckMotor6D"
			neckMotor = motor
			baseNeckC0 = motor.C0
			print(
				`[RLGL][Doll] Head check PASSED: found Neck Motor6D ({motor:GetFullName()}). Rotating Head via Motor6D.`
			)
		else
			turnMode = "HeadPart"
			targetPart = head
			baseCFrame = head.CFrame
			print(
				`[RLGL][Doll] Head check PASSED: found separate Head BasePart ({head:GetFullName()}). Rotating Head part.`
			)
		end
	elseif upperTorso and upperTorso:IsA("BasePart") and #baseParts > 1 then
		turnMode = "UpperBody"
		targetPart = upperTorso
		baseCFrame = upperTorso.CFrame
		warn(
			`[RLGL][Doll] Head check FALLBACK: no separate Head part found in '{model.Name}'. Rotating upper body ({upperTorso.Name}) instead.`
		)
	else
		turnMode = "WholeModel"
		baseCFrame = model:GetPivot()
		warn(
			`[RLGL][Doll] Head check FALLBACK: '{model.Name}' has no separate Head or UpperTorso ({#baseParts} BaseParts). Rotating whole Doll model instead.`
		)
	end

	-- Add subtle red-light indicator light on the doll's head or primary part
	local lightHost: BasePart? = if head and head:IsA("BasePart")
		then head
		elseif model.PrimaryPart then model.PrimaryPart
		else baseParts[1]

	if lightHost then
		local existing = lightHost:FindFirstChild("RLGL_RedEyeLight")
		if existing and existing:IsA("PointLight") then
			eyeLight = existing
		else
			local light = Instance.new("PointLight")
			light.Name = "RLGL_RedEyeLight"
			light.Color = Color3.fromRGB(255, 45, 45)
			light.Range = 28
			light.Brightness = 0
			light.Parent = lightHost
			eyeLight = light
		end
	end
end

local function applyAngle(angle: number)
	local model = dollModel
	if not model then
		return
	end

	if turnMode == "NeckMotor6D" and neckMotor then
		neckMotor.C0 = baseNeckC0 * CFrame.Angles(0, angle, 0)
	elseif (turnMode == "HeadPart" or turnMode == "UpperBody") and targetPart then
		targetPart.CFrame = baseCFrame * CFrame.Angles(0, angle, 0)
	else
		model:PivotTo(baseCFrame * CFrame.Angles(0, angle, 0))
	end
end

function DollController.Init()
	local existing = workspace:FindFirstChild(Config.DollModelName, true)
	if existing and existing:IsA("Model") then
		dollModel = existing
		print(`[RLGL][Doll] Found Studio Doll model: {existing:GetFullName()}`)
	else
		print(
			"[RLGL][Doll] No 'Doll' Model found in Workspace; spawning articulated fallback Doll."
		)
		dollModel = createFallbackDoll()
	end

	if dollModel then
		inspectAndBindDoll(dollModel)
		-- Start facing away (Green Light ready)
		currentAngle = math.pi
		targetAngle = math.pi
		applyAngle(currentAngle)
	end

	if turnConnection then
		turnConnection:Disconnect()
	end

	turnConnection = RunService.Heartbeat:Connect(function(dt: number)
		local diff = targetAngle - currentAngle
		if math.abs(diff) < 0.005 then
			if currentAngle ~= targetAngle then
				currentAngle = targetAngle
				applyAngle(currentAngle)
			end
			return
		end

		local speed = math.pi / math.max(0.05, Config.DollTurnDuration)
		local step = math.sign(diff) * math.min(math.abs(diff), speed * dt)
		currentAngle += step
		applyAngle(currentAngle)
	end)
end

function DollController.SetFacingRunners(facingRunners: boolean)
	targetAngle = if facingRunners then 0 else math.pi
	if eyeLight then
		eyeLight.Brightness = if facingRunners then 4 else 0
	end
end

function DollController.GetTurnMode(): TurnMode
	return turnMode
end

return DollController
