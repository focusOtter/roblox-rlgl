--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)
local ArenaManager = require(script.Parent.ArenaManager)
local RunnerRegistry = require(script.Parent.RunnerRegistry)

local KnifeManager = {}

type PickupEntry = {
	model: Model,
	basePosition: Vector3,
	active: boolean,
}

local pickupsFolder: Folder? = nil
local pickups: { PickupEntry } = {}
local heartbeatConn: RBXScriptConnection? = nil
local elapsed = 0

local function buildKnifeParts(parent: Instance, handleCFrame: CFrame, anchored: boolean): Part
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.28, 0.28, 0.95)
	handle.CFrame = handleCFrame
	handle.Color = Color3.fromRGB(45, 45, 50)
	handle.Material = Enum.Material.SmoothPlastic
	handle.Anchored = anchored
	handle.CanCollide = false
	handle.Parent = parent

	local guard = Instance.new("Part")
	guard.Name = "Guard"
	guard.Size = Vector3.new(0.55, 0.35, 0.14)
	guard.CFrame = handleCFrame * CFrame.new(0, 0, -0.5)
	guard.Color = Color3.fromRGB(190, 160, 75)
	guard.Material = Enum.Material.Metal
	guard.Anchored = anchored
	guard.CanCollide = false
	guard.Parent = parent

	local blade = Instance.new("Part")
	blade.Name = "Blade"
	blade.Size = Vector3.new(0.12, 0.32, 1.55)
	blade.CFrame = handleCFrame * CFrame.new(0, 0, -1.32)
	blade.Color = Color3.fromRGB(220, 228, 238)
	blade.Material = Enum.Material.Metal
	blade.Reflectance = 0.35
	blade.Anchored = anchored
	blade.CanCollide = false
	blade.Parent = parent

	if not anchored then
		for _, part in ipairs({ guard, blade }) do
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = handle
			weld.Part1 = part
			weld.Parent = part
		end
	end

	return handle
end

local function createPickupModel(position: Vector3, index: number): Model
	local model = Instance.new("Model")
	model.Name = `KnifePickup_{index}`

	local handle =
		buildKnifeParts(model, CFrame.new(position) * CFrame.Angles(0, 0, math.rad(25)), true)
	model.PrimaryPart = handle

	local highlight = Instance.new("Highlight")
	highlight.FillColor = Color3.fromRGB(255, 210, 70)
	highlight.FillTransparency = 0.65
	highlight.OutlineColor = Color3.fromRGB(255, 240, 140)
	highlight.Parent = model

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 215, 90)
	light.Range = 10
	light.Brightness = 1.8
	light.Parent = handle

	return model
end

local function giveHumanKnifeTool(runner: Types.Runner)
	local player = runner.player
	local character = runner.character
	local humanoid = runner.humanoid
	if not player or not character or not humanoid then
		return
	end

	local existing = character:FindFirstChild(Config.KnifeToolName)
	if existing then
		existing:Destroy()
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		local bpKnife = backpack:FindFirstChild(Config.KnifeToolName)
		if bpKnife then
			bpKnife:Destroy()
		end
	end

	local tool = Instance.new("Tool")
	tool.Name = Config.KnifeToolName
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool.GripPos = Vector3.new(0, 0, 0.25)

	buildKnifeParts(tool, CFrame.new(), false)

	tool.Parent = backpack or character
	humanoid:EquipTool(tool)

	Remotes.GetEvent("KnifeStateChanged"):FireClient(player, true)
end

local function attachBotKnifeVisual(runner: Types.Runner)
	local character = runner.character
	if not character then
		return
	end

	local rightArm = character:FindFirstChild("RightHand")
		or character:FindFirstChild("Right Arm")
		or character:FindFirstChild("RightLowerArm")
		or runner.rootPart
	if not (rightArm and rightArm:IsA("BasePart")) then
		return
	end

	local holder = Instance.new("Model")
	holder.Name = "BotKnifeVisual"
	holder.Parent = character

	local handle = buildKnifeParts(holder, rightArm.CFrame * CFrame.new(0, -0.8, -0.6), false)

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = rightArm
	weld.Part1 = handle
	weld.Parent = handle
end

local function awardKnifeToRunner(runner: Types.Runner)
	if runner.hasKnife or runner.status ~= "Alive" then
		return
	end

	runner.hasKnife = true
	if runner.isBot then
		attachBotKnifeVisual(runner)
	else
		giveHumanKnifeTool(runner)
	end

	Remotes.GetEvent("Announcement"):FireAllClients({
		text = `{runner.name} picked up a KNIFE!`,
		color = Color3.fromRGB(255, 200, 75),
		duration = 2.5,
	})
end

function KnifeManager.ClearPickups()
	for _, entry in ipairs(pickups) do
		if entry.model and entry.model.Parent then
			entry.model:Destroy()
		end
	end
	table.clear(pickups)
end

function KnifeManager.SpawnRoundKnives()
	KnifeManager.ClearPickups()

	if not pickupsFolder or not pickupsFolder.Parent then
		local folder = Instance.new("Folder")
		folder.Name = "RLGL_KnifePickups"
		folder.Parent = workspace
		pickupsFolder = folder
	end

	local positions = ArenaManager.GetKnifeSpawnPositions()
	for i, pos in ipairs(positions) do
		local model = createPickupModel(pos, i)
		model.Parent = pickupsFolder
		table.insert(pickups, {
			model = model,
			basePosition = pos,
			active = true,
		})
	end
end

function KnifeManager.GetAvailablePickupPositions(): { Vector3 }
	local available: { Vector3 } = {}
	for _, entry in ipairs(pickups) do
		if entry.active then
			table.insert(available, entry.basePosition)
		end
	end
	return available
end

function KnifeManager.AttemptStab(attacker: Types.Runner): boolean
	if attacker.status ~= "Alive" or not attacker.hasKnife then
		return false
	end

	local now = os.clock()
	if now - attacker.lastStabTime < Config.KnifeStabCooldown then
		return false
	end
	attacker.lastStabTime = now

	local attackerRoot = attacker.rootPart
	if not attackerRoot or not attackerRoot.Parent then
		return false
	end

	-- Find nearest alive target within stab range (~4.5 studs)
	local bestVictim: Types.Runner? = nil
	local bestDist = Config.KnifeStabRange

	for _, candidate in ipairs(RunnerRegistry.GetAlive()) do
		if candidate.id ~= attacker.id and candidate.rootPart and candidate.rootPart.Parent then
			local dist = (candidate.rootPart.Position - attackerRoot.Position).Magnitude
			if dist <= bestDist then
				bestDist = dist
				bestVictim = candidate
			end
		end
	end

	Remotes.GetEvent("StabVisual"):FireAllClients({
		attackerId = attacker.id,
		attackerName = attacker.name,
		attackerCharacter = attacker.character,
		position = attackerRoot.Position,
		hit = bestVictim ~= nil,
	})

	if bestVictim then
		-- Instant elimination; attacker keeps the knife (rampage mode)
		RunnerRegistry.Eliminate(bestVictim, "Stabbed", attacker)
		return true
	end

	return false
end

function KnifeManager.Init()
	Remotes.GetEvent("StabRequest").OnServerEvent:Connect(function(player: Player)
		local runner = RunnerRegistry.GetByPlayer(player)
		if runner then
			KnifeManager.AttemptStab(runner)
		end
	end)

	if heartbeatConn then
		heartbeatConn:Disconnect()
	end

	heartbeatConn = RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		local aliveRunners = RunnerRegistry.GetAlive()

		for _, entry in ipairs(pickups) do
			if entry.active and entry.model.Parent then
				-- Spin and gently bob the pickup
				local bobY = math.sin(elapsed * 3) * 0.35
				local rot = CFrame.Angles(0, elapsed * 2.2, math.rad(25))
				entry.model:PivotTo(CFrame.new(entry.basePosition + Vector3.new(0, bobY, 0)) * rot)

				-- Walk-over pickup check (identical for humans and bots)
				for _, runner in ipairs(aliveRunners) do
					if not runner.hasKnife and runner.rootPart and runner.rootPart.Parent then
						local dist = (runner.rootPart.Position - entry.basePosition).Magnitude
						if dist <= Config.KnifePickupRadius then
							entry.active = false
							entry.model:Destroy()
							awardKnifeToRunner(runner)
							break
						end
					end
				end
			end
		end
	end)
end

return KnifeManager
