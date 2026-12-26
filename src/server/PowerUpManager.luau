--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)
local ArenaManager = require(script.Parent.ArenaManager)
local RunnerRegistry = require(script.Parent.RunnerRegistry)

local PowerUpManager = {}

type PickupEntry = {
	powerUpType: Types.PowerUpType,
	model: Model,
	basePosition: Vector3,
	active: boolean,
}

local pickupsFolder: Folder? = nil
local pickups: { PickupEntry } = {}
local heartbeatConn: RBXScriptConnection? = nil
local elapsed = 0

local POWER_UP_STYLES: { [Types.PowerUpType]: { color: Color3, label: string } } = {
	SpeedBoost = {
		color = Color3.fromRGB(70, 210, 255),
		label = "BOOST",
	},
	Shield = {
		color = Color3.fromRGB(120, 130, 255),
		label = "SHIELD",
	},
	DollInvisibility = {
		color = Color3.fromRGB(210, 100, 255),
		label = "CLOAK",
	},
}

local POWER_UP_ORDER: { Types.PowerUpType } = {
	"SpeedBoost",
	"Shield",
	"DollInvisibility",
}

local INVISIBILITY_TRANSPARENCY = 0.55
local PRE_CLOAK_TRANSPARENCY_ATTRIBUTE = "RLGL_PreCloakTransparency"
local DOLL_INVISIBLE_ATTRIBUTE = "RLGL_DollInvisible"

local function createPickupModel(
	powerUpType: Types.PowerUpType,
	position: Vector3,
	index: number
): Model
	local style = POWER_UP_STYLES[powerUpType]
	local model = Instance.new("Model")
	model.Name = `PowerUp_{powerUpType}_{index}`

	local orb = Instance.new("Part")
	orb.Name = "Orb"
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.new(2.1, 2.1, 2.1)
	orb.CFrame = CFrame.new(position)
	orb.Color = style.color
	orb.Material = Enum.Material.Neon
	orb.Anchored = true
	orb.CanCollide = false
	orb.CastShadow = false
	orb.Parent = model

	local ring = Instance.new("Part")
	ring.Name = "Ring"
	ring.Size = Vector3.new(3.2, 0.12, 3.2)
	ring.CFrame = CFrame.new(position - Vector3.new(0, 1.1, 0))
	ring.Color = style.color
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.35
	ring.Anchored = true
	ring.CanCollide = false
	ring.CastShadow = false
	ring.Parent = model

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "PowerUpLabel"
	billboard.Size = UDim2.fromOffset(92, 28)
	billboard.StudsOffset = Vector3.new(0, 2.2, 0)
	billboard.AlwaysOnTop = false
	billboard.MaxDistance = 80
	billboard.Parent = orb

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = style.color
	label.TextStrokeTransparency = 0.35
	label.Text = style.label
	label.Parent = billboard

	local light = Instance.new("PointLight")
	light.Color = style.color
	light.Range = 9
	light.Brightness = 1.5
	light.Parent = orb

	model.PrimaryPart = orb
	return model
end

local function getSpawnPositions(): { { powerUpType: Types.PowerUpType, position: Vector3 } }
	local startOrigin = ArenaManager.GetStartOrigin()
	local finishOrigin = ArenaManager.GetFinishOrigin()
	local runDir = ArenaManager.GetRunDirection()
	local rightDir = ArenaManager.GetRightDirection()
	local fieldLength = (finishOrigin - startOrigin):Dot(runDir)
	local lateralMax = math.max(8, ArenaManager.GetFieldWidth() * 0.28)
	local floorY = ArenaManager.GetFloorY()

	local results: { { powerUpType: Types.PowerUpType, position: Vector3 } } = {}
	local fractions = { 0.25, 0.5, 0.75 }
	local lateralOffsets = { -lateralMax, 0, lateralMax }

	for rowIndex, fraction in ipairs(fractions) do
		for columnIndex, lateralOffset in ipairs(lateralOffsets) do
			local powerUpType = POWER_UP_ORDER[((rowIndex + columnIndex - 2) % #POWER_UP_ORDER) + 1]
			local position = startOrigin
				+ runDir * (fieldLength * fraction)
				+ rightDir * lateralOffset
				+ Vector3.new(0, 2.7, 0)
			position = Vector3.new(position.X, floorY + 2.7, position.Z)
			table.insert(results, {
				powerUpType = powerUpType,
				position = position,
			})
		end
	end

	return results
end

local function refreshShieldVisual(runner: Types.Runner)
	local character = runner.character
	if not character then
		return
	end

	local existing = character:FindFirstChild("RLGL_PowerUpShield")
	if existing then
		existing:Destroy()
	end

	if os.clock() < runner.shieldUntil then
		local forceField = Instance.new("ForceField")
		forceField.Name = "RLGL_PowerUpShield"
		forceField.Visible = true
		forceField.Parent = character
	end
end

local function applyDollInvisibilityVisual(runner: Types.Runner)
	local character = runner.character
	if not character or runner.status == "Eliminated" then
		return
	end

	character:SetAttribute(DOLL_INVISIBLE_ATTRIBUTE, true)
	for _, desc in ipairs(character:GetDescendants()) do
		if desc:IsA("BasePart") or desc:IsA("Decal") then
			if desc:GetAttribute(PRE_CLOAK_TRANSPARENCY_ATTRIBUTE) == nil then
				desc:SetAttribute(PRE_CLOAK_TRANSPARENCY_ATTRIBUTE, desc.Transparency)
			end

			local originalTransparency = desc:GetAttribute(PRE_CLOAK_TRANSPARENCY_ATTRIBUTE)
			if typeof(originalTransparency) == "number" then
				local cloakedTransparency =
					math.max(originalTransparency, INVISIBILITY_TRANSPARENCY)
				if desc.Transparency < cloakedTransparency then
					desc.Transparency = cloakedTransparency
				end
			end
		end
	end
end

local function restoreDollInvisibilityVisual(runner: Types.Runner)
	local character = runner.character
	if not character or runner.status == "Eliminated" then
		return
	end

	character:SetAttribute(DOLL_INVISIBLE_ATTRIBUTE, nil)
	for _, desc in ipairs(character:GetDescendants()) do
		if desc:IsA("BasePart") or desc:IsA("Decal") then
			local originalTransparency = desc:GetAttribute(PRE_CLOAK_TRANSPARENCY_ATTRIBUTE)
			if typeof(originalTransparency) == "number" then
				desc.Transparency = originalTransparency
				desc:SetAttribute(PRE_CLOAK_TRANSPARENCY_ATTRIBUTE, nil)
			end
		end
	end
end

local function applyDollInvisibility(runner: Types.Runner)
	runner.dollInvisibleUntil = os.clock() + Config.DollInvisibilityDuration
	applyDollInvisibilityVisual(runner)

	task.delay(Config.DollInvisibilityDuration, function()
		if os.clock() >= runner.dollInvisibleUntil - 0.05 then
			runner.dollInvisibleUntil = 0
			restoreDollInvisibilityVisual(runner)
		end
	end)
end

local function applySpeedBoost(runner: Types.Runner)
	local humanoid = runner.humanoid
	runner.speedBoostUntil = os.clock() + Config.SpeedBoostDuration
	if humanoid then
		humanoid.WalkSpeed = runner.baseWalkSpeed * Config.SpeedBoostMultiplier
	end

	task.delay(Config.SpeedBoostDuration, function()
		if os.clock() >= runner.speedBoostUntil - 0.05 and humanoid and humanoid.Parent then
			humanoid.WalkSpeed = runner.baseWalkSpeed
		end
	end)
end

local function applyShield(runner: Types.Runner)
	runner.shieldUntil = os.clock() + Config.ShieldDuration
	refreshShieldVisual(runner)

	task.delay(Config.ShieldDuration, function()
		if os.clock() >= runner.shieldUntil - 0.05 then
			runner.shieldUntil = 0
			refreshShieldVisual(runner)
		end
	end)
end

local function applyPowerUp(runner: Types.Runner, powerUpType: Types.PowerUpType)
	if powerUpType == "SpeedBoost" then
		applySpeedBoost(runner)
	elseif powerUpType == "Shield" then
		applyShield(runner)
	elseif powerUpType == "DollInvisibility" then
		applyDollInvisibility(runner)
	end

	Remotes.GetEvent("PowerUpCollected"):FireAllClients({
		powerUpType = powerUpType,
		runnerName = runner.name,
		playerUserId = if runner.player then runner.player.UserId else nil,
	})
end

function PowerUpManager.IsDollInvisibilityPickupInRange(runner: Types.Runner): boolean
	if not runner.rootPart or not runner.rootPart.Parent then
		return false
	end

	for _, entry in ipairs(pickups) do
		if
			entry.active
			and entry.powerUpType == "DollInvisibility"
			and entry.model.Parent
			and (runner.rootPart.Position - entry.basePosition).Magnitude
				<= Config.PowerUpPickupRadius
		then
			return true
		end
	end

	return false
end

function PowerUpManager.ClearPickups()
	for _, entry in ipairs(pickups) do
		if entry.model and entry.model.Parent then
			entry.model:Destroy()
		end
	end
	table.clear(pickups)
end

function PowerUpManager.SpawnRoundPowerUps()
	PowerUpManager.ClearPickups()

	if not pickupsFolder or not pickupsFolder.Parent then
		local folder = Instance.new("Folder")
		folder.Name = "RLGL_PowerUps"
		folder.Parent = workspace
		pickupsFolder = folder
	end

	for index, spawn in ipairs(getSpawnPositions()) do
		local model = createPickupModel(spawn.powerUpType, spawn.position, index)
		model.Parent = pickupsFolder
		table.insert(pickups, {
			powerUpType = spawn.powerUpType,
			model = model,
			basePosition = spawn.position,
			active = true,
		})
	end
end

function PowerUpManager.Init()
	if heartbeatConn then
		heartbeatConn:Disconnect()
	end

	heartbeatConn = RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt

		local now = os.clock()
		for _, runner in ipairs(RunnerRegistry.GetAll()) do
			if runner.dollInvisibleUntil > now and runner.status ~= "Eliminated" then
				applyDollInvisibilityVisual(runner)
			end
		end

		if #pickups == 0 then
			return
		end

		local aliveRunners = RunnerRegistry.GetAlive()
		for _, entry in ipairs(pickups) do
			if entry.active and entry.model.Parent then
				local bobY = math.sin(elapsed * 3.4) * 0.28
				local spin = CFrame.Angles(0, elapsed * 1.8, 0)
				entry.model:PivotTo(CFrame.new(entry.basePosition + Vector3.new(0, bobY, 0)) * spin)

				for _, runner in ipairs(aliveRunners) do
					if runner.rootPart and runner.rootPart.Parent then
						local dist = (runner.rootPart.Position - entry.basePosition).Magnitude
						if dist <= Config.PowerUpPickupRadius then
							entry.active = false
							entry.model:Destroy()
							applyPowerUp(runner, entry.powerUpType)
							break
						end
					end
				end
			end
		end
	end)
end

return PowerUpManager
