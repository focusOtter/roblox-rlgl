--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)
local ArenaManager = require(script.Parent.ArenaManager)
local KnifeManager = require(script.Parent.KnifeManager)
local LightCycleManager = require(script.Parent.LightCycleManager)
local RunnerRegistry = require(script.Parent.RunnerRegistry)

local BotManager = {}

type BotAgent = {
	runner: Types.Runner,
	personality: Types.BotPersonality,
	laneOffset: number,
	greenDelay: number,
	greenStartTime: number,
	redStartTime: number,
	stopEarlyAt: number,
	cheatAt: number,
}

local botsFolder: Folder? = nil
local agents: { BotAgent } = {}
local updateConn: RBXScriptConnection? = nil
local rng = Random.new()
local aiActive = false

local PERSONALITY_COLORS: { [Types.BotPersonality]: Color3 } = {
	Cheater = Color3.fromRGB(235, 85, 85),
	Nervous = Color3.fromRGB(240, 200, 75),
	Sprinter = Color3.fromRGB(80, 215, 130),
	Stabber = Color3.fromRGB(190, 95, 240),
}

local function findTracksuitTemplate(): Model?
	local folder = ServerStorage:FindFirstChild(Config.TracksuitRigsFolderName)
	if folder then
		local rigs: { Model } = {}
		for _, child in ipairs(folder:GetChildren()) do
			if child:IsA("Model") and child:FindFirstChildOfClass("Humanoid") then
				table.insert(rigs, child)
			end
		end
		if #rigs > 0 then
			return rigs[rng:NextInteger(1, #rigs)]
		end
	end

	local single = ServerStorage:FindFirstChild(Config.TracksuitRigName)
	if single and single:IsA("Model") and single:FindFirstChildOfClass("Humanoid") then
		return single
	end

	return nil
end

local function createFallbackTracksuitRig(botName: string, numberText: string): Model
	local model = Instance.new("Model")
	model.Name = botName

	local tracksuitGreen = Color3.fromRGB(28, 122, 102)
	local skinTone = Color3.fromRGB(234, 192, 158)

	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Size = Vector3.new(2, 2, 1)
	hrp.Transparency = 1
	hrp.CanCollide = false
	hrp.Parent = model

	local torso = Instance.new("Part")
	torso.Name = "Torso"
	torso.Size = Vector3.new(2, 2, 1)
	torso.Color = tracksuitGreen
	torso.Material = Enum.Material.SmoothPlastic
	torso.Parent = model

	-- White stripe + 011 badge on torso
	local badgeGui = Instance.new("SurfaceGui")
	badgeGui.Face = Enum.NormalId.Front
	badgeGui.Parent = torso
	local numLabel = Instance.new("TextLabel")
	numLabel.Size = UDim2.fromScale(1, 1)
	numLabel.BackgroundTransparency = 1
	numLabel.Text = numberText
	numLabel.TextColor3 = Color3.fromRGB(245, 245, 245)
	numLabel.Font = Enum.Font.GothamBold
	numLabel.TextScaled = true
	numLabel.Parent = badgeGui

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(1.3, 1.3, 1.3)
	head.Shape = Enum.PartType.Ball
	head.Color = skinTone
	head.Material = Enum.Material.SmoothPlastic
	head.Parent = model

	local leftArm = Instance.new("Part")
	leftArm.Name = "Left Arm"
	leftArm.Size = Vector3.new(0.8, 2, 0.8)
	leftArm.Color = tracksuitGreen
	leftArm.CanCollide = false
	leftArm.Parent = model

	local rightArm = Instance.new("Part")
	rightArm.Name = "Right Arm"
	rightArm.Size = Vector3.new(0.8, 2, 0.8)
	rightArm.Color = tracksuitGreen
	rightArm.CanCollide = false
	rightArm.Parent = model

	local leftLeg = Instance.new("Part")
	leftLeg.Name = "Left Leg"
	leftLeg.Size = Vector3.new(0.85, 2, 0.85)
	leftLeg.Color = tracksuitGreen
	leftLeg.CanCollide = false
	leftLeg.Parent = model

	local rightLeg = Instance.new("Part")
	rightLeg.Name = "Right Leg"
	rightLeg.Size = Vector3.new(0.85, 2, 0.85)
	rightLeg.Color = tracksuitGreen
	rightLeg.CanCollide = false
	rightLeg.Parent = model

	local function motor(name: string, p0: BasePart, p1: BasePart, c0: CFrame, c1: CFrame)
		local m = Instance.new("Motor6D")
		m.Name = name
		m.Part0 = p0
		m.Part1 = p1
		m.C0 = c0
		m.C1 = c1
		m.Parent = p0
	end

	motor("RootJoint", hrp, torso, CFrame.new(), CFrame.new())
	motor("Neck", torso, head, CFrame.new(0, 1.5, 0), CFrame.new())
	motor("Left Shoulder", torso, leftArm, CFrame.new(-1.45, 0.1, 0), CFrame.new())
	motor("Right Shoulder", torso, rightArm, CFrame.new(1.45, 0.1, 0), CFrame.new())
	motor("Left Hip", torso, leftLeg, CFrame.new(-0.5, -2, 0), CFrame.new())
	motor("Right Hip", torso, rightLeg, CFrame.new(0.5, -2, 0), CFrame.new())

	local humanoid = Instance.new("Humanoid")
	humanoid.WalkSpeed = Config.RunnerWalkSpeed
	humanoid.HipHeight = 2.0
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = model

	model.PrimaryPart = hrp
	return model
end

local function attachNameTag(
	character: Model,
	displayName: string,
	personality: Types.BotPersonality
)
	local head = character:FindFirstChild("Head")
	if not (head and head:IsA("BasePart")) then
		return
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "RLGL_BotTag"
	billboard.Size = UDim2.fromOffset(140, 34)
	billboard.StudsOffset = Vector3.new(0, 2.5, 0)
	billboard.AlwaysOnTop = false
	billboard.MaxDistance = 90
	billboard.Parent = head

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(20, 24, 30)
	label.BackgroundTransparency = 0.35
	label.TextColor3 = PERSONALITY_COLORS[personality] or Color3.fromRGB(255, 255, 255)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = `{displayName} ({personality})`
	label.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = label
end

local function findNearestTarget(selfRunner: Types.Runner): Types.Runner?
	local selfRoot = selfRunner.rootPart
	if not selfRoot or not selfRoot.Parent then
		return nil
	end

	local nearest: Types.Runner? = nil
	local nearestDist = math.huge

	for _, other in ipairs(RunnerRegistry.GetAlive()) do
		if other.id ~= selfRunner.id and other.rootPart and other.rootPart.Parent then
			local dist = (other.rootPart.Position - selfRoot.Position).Magnitude
			if dist < nearestDist then
				nearestDist = dist
				nearest = other
			end
		end
	end

	return nearest
end

local function findNearestPickup(pos: Vector3): Vector3?
	local pickups = KnifeManager.GetAvailablePickupPositions()
	local best: Vector3? = nil
	local bestDist = math.huge

	for _, p in ipairs(pickups) do
		local dist = (p - pos).Magnitude
		if dist < bestDist then
			bestDist = dist
			best = p
		end
	end

	return best
end

local function stopBot(agent: BotAgent)
	local humanoid = agent.runner.humanoid
	local root = agent.runner.rootPart
	if humanoid and root and root.Parent then
		humanoid:MoveTo(root.Position)
		humanoid:Move(Vector3.zero, false)
	end
end

local function moveBotToward(agent: BotAgent, destination: Vector3)
	local humanoid = agent.runner.humanoid
	if humanoid then
		humanoid:MoveTo(destination)
	end
end

local function getFinishGoal(agent: BotAgent): Vector3
	local finishOrigin = ArenaManager.GetFinishOrigin()
	local rightDir = ArenaManager.GetRightDirection()
	local runDir = ArenaManager.GetRunDirection()
	return finishOrigin + rightDir * agent.laneOffset + runDir * 10
end

local function updateBotAgent(agent: BotAgent, lightState: Types.LightState, now: number)
	local runner = agent.runner
	if runner.status ~= "Alive" or not runner.rootPart or not runner.rootPart.Parent then
		return
	end

	-- Stabber can stab even on Red Light if already standing next to a victim (feet rule!)
	if runner.hasKnife then
		local nearest = findNearestTarget(runner)
		if nearest and nearest.rootPart then
			local dist = (nearest.rootPart.Position - runner.rootPart.Position).Magnitude
			if dist <= Config.KnifeStabRange then
				KnifeManager.AttemptStab(runner)
			end
		end
	end

	if lightState == "Green" then
		local timeInGreen = now - agent.greenStartTime

		if agent.personality == "Nervous" then
			if timeInGreen < agent.greenDelay or timeInGreen > agent.stopEarlyAt then
				stopBot(agent)
				return
			end
			moveBotToward(agent, getFinishGoal(agent))
		elseif agent.personality == "Stabber" then
			if not runner.hasKnife then
				local pickupPos = findNearestPickup(runner.rootPart.Position)
				if pickupPos then
					moveBotToward(agent, pickupPos)
					return
				end
			else
				local target = findNearestTarget(runner)
				if target and target.rootPart then
					moveBotToward(agent, target.rootPart.Position)
					return
				end
			end
			moveBotToward(agent, getFinishGoal(agent))
		else
			-- Sprinter and Cheater run straight for the finish line on Green
			moveBotToward(agent, getFinishGoal(agent))
		end
	elseif lightState == "RedGrace" or lightState == "Red" then
		if agent.personality == "Cheater" then
			local timeInRed = now - agent.redStartTime
			if timeInRed >= agent.cheatAt then
				-- Cheater tries to sneak forward during Red -> tests MovementDetector elimination!
				moveBotToward(agent, getFinishGoal(agent))
			else
				stopBot(agent)
			end
		else
			-- Nervous, Sprinter, and Stabber stop cleanly during RedGrace/Red
			stopBot(agent)
		end
	else
		stopBot(agent)
	end
end

function BotManager.ClearBots()
	aiActive = false
	for _, agent in ipairs(agents) do
		if agent.runner.character and agent.runner.character.Parent then
			agent.runner.character:Destroy()
		end
	end
	table.clear(agents)

	if botsFolder and botsFolder.Parent then
		botsFolder:ClearAllChildren()
	end
end

function BotManager.SpawnBotsForRound(
	humanCount: number,
	startSlotIndex: number,
	totalSlots: number
)
	BotManager.ClearBots()

	local botCount = math.max(0, Config.TargetRunnerCount - humanCount)
	if botCount <= 0 then
		return
	end

	if not botsFolder or not botsFolder.Parent then
		local folder = Instance.new("Folder")
		folder.Name = "RLGL_Bots"
		folder.Parent = workspace
		botsFolder = folder
	end

	local template = findTracksuitTemplate()
	local personalities = Config.BotPersonalities

	for i = 1, botCount do
		local personality = personalities[((i - 1) % #personalities) + 1] :: Types.BotPersonality
		local botId = `bot_{i}`
		local botName = `Player 011-{i}`

		local model: Model
		if template then
			model = template:Clone()
			model.Name = botName
		else
			model = createFallbackTracksuitRig(botName, "011")
		end

		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = if personality == "Sprinter"
				then Config.RunnerWalkSpeed + 1.5
				elseif personality == "Nervous" then Config.RunnerWalkSpeed - 1.0
				else Config.RunnerWalkSpeed
			humanoid.AutoRotate = true
		end

		-- Unanchor all parts so Humanoid:MoveTo works reliably
		for _, desc in ipairs(model:GetDescendants()) do
			if desc:IsA("BasePart") then
				desc.Anchored = false
			end
		end

		local slot = startSlotIndex + (i - 1)
		local spawnCFrame = ArenaManager.GetSpawnCFrame(slot, totalSlots)
		model.Parent = botsFolder
		model:PivotTo(spawnCFrame)

		attachNameTag(model, botName, personality)

		local runner = RunnerRegistry.RegisterBot(botId, botName, personality, model)
		if runner then
			local halfWidth = (ArenaManager.GetFieldWidth() * 0.5) - 8
			local lane = rng:NextNumber(-halfWidth, halfWidth)
			table.insert(agents, {
				runner = runner,
				personality = personality,
				laneOffset = lane,
				greenDelay = rng:NextNumber(0.65, 1.15),
				greenStartTime = os.clock(),
				redStartTime = os.clock(),
				stopEarlyAt = rng:NextNumber(2.1, 2.8),
				cheatAt = rng:NextNumber(0.6, 1.3),
			})
		end
	end
end

function BotManager.SetAIActive(active: boolean)
	aiActive = active
	if not active then
		for _, agent in ipairs(agents) do
			stopBot(agent)
		end
	end
end

function BotManager.Init()
	LightCycleManager.OnStateChanged(function(newState: Types.LightState)
		local now = os.clock()
		for _, agent in ipairs(agents) do
			if newState == "Green" then
				agent.greenStartTime = now
				agent.greenDelay = rng:NextNumber(0.65, 1.15)
				agent.stopEarlyAt = rng:NextNumber(2.1, 2.8)
			elseif newState == "RedGrace" then
				agent.redStartTime = now
				agent.cheatAt = Config.DollTurnDuration + rng:NextNumber(0.15, 0.85)
			end
		end
	end)

	if updateConn then
		updateConn:Disconnect()
	end

	local accumulator = 0
	updateConn = RunService.Heartbeat:Connect(function(dt: number)
		if not aiActive then
			return
		end

		accumulator += dt
		if accumulator < 0.1 then
			return
		end
		accumulator = 0

		local lightState = LightCycleManager.GetState()
		local now = os.clock()
		for _, agent in ipairs(agents) do
			updateBotAgent(agent, lightState, now)
		end
	end)
end

return BotManager
