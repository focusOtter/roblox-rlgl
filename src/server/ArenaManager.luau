--!strict

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local ArenaManager = {}

local startOrigin = Vector3.new(0, Config.DefaultFloorY, Config.StartLineZ)
local finishOrigin = Vector3.new(0, Config.DefaultFloorY, Config.FinishLineZ)
local runDirection = Vector3.new(0, 0, -1)
local rightDirection = Vector3.new(1, 0, 0)
local fieldWidth = Config.DefaultFieldWidth
local fieldLength = Config.DefaultFieldLength
local floorY = Config.DefaultFloorY
local finishProjection = 0
local finishHalfWidth = Config.DefaultFieldWidth * 0.5
local knifeSpawns: { Vector3 } = {}
local dollSpawnPos = Vector3.new(0, Config.DefaultFloorY, Config.DollZ)
local spectatorCFrame = CFrame.new(0, Config.DefaultFloorY + 35, Config.StartLineZ + 25)

local function makePart(props: {
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	canCollide: boolean?,
	transparency: number?,
	parent: Instance,
}): Part
	local part = Instance.new("Part")
	part.Name = props.name
	part.Size = props.size
	part.CFrame = props.cframe
	part.Color = props.color
	part.Material = props.material or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if props.canCollide ~= nil then
		part.CanCollide = props.canCollide
	end
	if props.transparency ~= nil then
		part.Transparency = props.transparency
	end
	part.Parent = props.parent
	return part
end

local function createFallbackArena(): Folder
	local existing = workspace:FindFirstChild(Config.ArenaFolderName)
	if existing and existing:IsA("Folder") then
		return existing
	end

	local folder = Instance.new("Folder")
	folder.Name = Config.ArenaFolderName
	folder.Parent = workspace

	local width = Config.DefaultFieldWidth
	local length = Config.DefaultFieldLength
	local y = Config.DefaultFloorY

	-- Sandy playground floor
	makePart({
		name = "SandyField",
		size = Vector3.new(width + 20, 4, length + 60),
		cframe = CFrame.new(0, y - 2, 0),
		color = Color3.fromRGB(218, 192, 146),
		material = Enum.Material.Sand,
		parent = folder,
	})

	-- Stadium perimeter walls (sky-mural style)
	local wallHeight = 28
	local wallColor = Color3.fromRGB(145, 198, 228)
	makePart({
		name = "WallLeft",
		size = Vector3.new(4, wallHeight, length + 60),
		cframe = CFrame.new(-(width / 2 + 8), y + wallHeight / 2, 0),
		color = wallColor,
		material = Enum.Material.Concrete,
		parent = folder,
	})
	makePart({
		name = "WallRight",
		size = Vector3.new(4, wallHeight, length + 60),
		cframe = CFrame.new(width / 2 + 8, y + wallHeight / 2, 0),
		color = wallColor,
		material = Enum.Material.Concrete,
		parent = folder,
	})
	makePart({
		name = "WallBack",
		size = Vector3.new(width + 20, wallHeight, 4),
		cframe = CFrame.new(0, y + wallHeight / 2, length / 2 + 28),
		color = wallColor,
		material = Enum.Material.Concrete,
		parent = folder,
	})
	makePart({
		name = "WallFar",
		size = Vector3.new(width + 20, wallHeight, 4),
		cframe = CFrame.new(0, y + wallHeight / 2, -(length / 2 + 28)),
		color = wallColor,
		material = Enum.Material.Concrete,
		parent = folder,
	})

	-- Start line (spans full interior between side walls)
	makePart({
		name = Config.StartLinePartName,
		size = Vector3.new(width + 12, 0.2, 3),
		cframe = CFrame.new(0, y + 0.1, Config.StartLineZ),
		color = Color3.fromRGB(245, 245, 245),
		material = Enum.Material.Neon,
		canCollide = false,
		parent = folder,
	})

	-- Finish line (spans full interior between side walls)
	makePart({
		name = Config.FinishLinePartName,
		size = Vector3.new(width + 12, 0.2, 3.5),
		cframe = CFrame.new(0, y + 0.1, Config.FinishLineZ),
		color = Color3.fromRGB(235, 65, 65),
		material = Enum.Material.Neon,
		canCollide = false,
		parent = folder,
	})

	-- Simple tree behind the doll at the far end
	makePart({
		name = "TreeTrunk",
		size = Vector3.new(4, 18, 4),
		cframe = CFrame.new(0, y + 9, Config.DollZ - 10),
		color = Color3.fromRGB(115, 78, 48),
		material = Enum.Material.Wood,
		parent = folder,
	})

	-- Climbable trunk ladder and a small branch platform in the canopy
	local climbTruss = Instance.new("TrussPart")
	climbTruss.Name = "TreeClimbTruss"
	climbTruss.Size = Vector3.new(2, 20, 2)
	climbTruss.CFrame = CFrame.new(0, y + 10, Config.DollZ - 7.6)
	climbTruss.Color = Color3.fromRGB(126, 86, 54)
	climbTruss.Material = Enum.Material.Wood
	climbTruss.Anchored = true
	climbTruss.Parent = folder

	makePart({
		name = "TreeBranchPlatform",
		size = Vector3.new(10, 1, 8),
		cframe = CFrame.new(0, y + 19.4, Config.DollZ - 10),
		color = Color3.fromRGB(106, 72, 45),
		material = Enum.Material.Wood,
		parent = folder,
	})

	local canopy = makePart({
		name = "TreeCanopy",
		size = Vector3.new(18, 12, 18),
		cframe = CFrame.new(0, y + 20, Config.DollZ - 10),
		color = Color3.fromRGB(76, 146, 72),
		material = Enum.Material.Grass,
		parent = folder,
	})
	canopy.Shape = Enum.PartType.Ball
	canopy.CanCollide = false

	-- 2 mid-field edge knife spawn pads
	local midZ = (Config.StartLineZ + Config.FinishLineZ) / 2
	local edgeOffset = (width / 2) - 6
	makePart({
		name = Config.KnifeSpawn1Name,
		size = Vector3.new(6, 0.3, 6),
		cframe = CFrame.new(-edgeOffset, y + 0.15, midZ),
		color = Color3.fromRGB(255, 196, 60),
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = folder,
	})
	makePart({
		name = Config.KnifeSpawn2Name,
		size = Vector3.new(6, 0.3, 6),
		cframe = CFrame.new(edgeOffset, y + 0.15, midZ),
		color = Color3.fromRGB(255, 196, 60),
		material = Enum.Material.SmoothPlastic,
		canCollide = false,
		parent = folder,
	})

	return folder
end

local function findBasePartByName(name: string): BasePart?
	local found = workspace:FindFirstChild(name, true)
	if found and found:IsA("BasePart") then
		return found
	end
	return nil
end

local function orientSpawnLocations()
	local spawnLocations: { SpawnLocation } = {}
	for _, descendant in ipairs(workspace:GetDescendants()) do
		if descendant:IsA("SpawnLocation") then
			table.insert(spawnLocations, descendant)
		end
	end

	if #spawnLocations == 0 then
		local spawnLocation = Instance.new("SpawnLocation")
		spawnLocation.Name = "RLGL_StartSpawn"
		spawnLocation.Size = Vector3.new(8, 1, 8)
		spawnLocation.CFrame = CFrame.new(startOrigin - runDirection * 4 + Vector3.new(0, 0.5, 0))
		spawnLocation.Anchored = true
		spawnLocation.Neutral = true
		spawnLocation.Parent = workspace
		table.insert(spawnLocations, spawnLocation)
	end

	for _, spawnLocation in ipairs(spawnLocations) do
		local position = spawnLocation.Position
		spawnLocation.CFrame = CFrame.lookAt(position, position + runDirection)
	end
end

function ArenaManager.Init()
	-- Daytime lighting for Level 1 POC
	Lighting.ClockTime = 13
	Lighting.Brightness = 2
	Lighting.OutdoorAmbient = Color3.fromRGB(130, 130, 130)

	local startPart = findBasePartByName(Config.StartLinePartName)
	local finishPart = findBasePartByName(Config.FinishLinePartName)

	if not startPart or not finishPart then
		print(
			"[RLGL][Arena] StartLine/FinishLine markers not found in Workspace; creating fallback POC arena."
		)
		createFallbackArena()
		startPart = findBasePartByName(Config.StartLinePartName)
		finishPart = findBasePartByName(Config.FinishLinePartName)
	else
		print("[RLGL][Arena] Detected custom Studio arena markers (StartLine + FinishLine).")
	end

	if startPart and finishPart then
		startOrigin = startPart.Position
		finishOrigin = finishPart.Position
		floorY = startPart.Position.Y

		local delta = Vector3.new(finishOrigin.X - startOrigin.X, 0, finishOrigin.Z - startOrigin.Z)
		if delta.Magnitude > 1 then
			runDirection = delta.Unit
			fieldLength = delta.Magnitude
		end

		rightDirection = runDirection:Cross(Vector3.new(0, 1, 0)).Unit
		fieldWidth = math.max(24, math.max(startPart.Size.X, startPart.Size.Z))
		local finishWidth = math.max(24, math.max(finishPart.Size.X, finishPart.Size.Z))
		finishHalfWidth = finishWidth * 0.5
	end

	finishProjection = (finishOrigin - startOrigin):Dot(runDirection)

	-- Knife spawn points (2 mid-field edges)
	knifeSpawns = {}
	local k1 = findBasePartByName(Config.KnifeSpawn1Name)
	local k2 = findBasePartByName(Config.KnifeSpawn2Name)
	if k1 and k2 then
		table.insert(knifeSpawns, k1.Position + Vector3.new(0, 2.5, 0))
		table.insert(knifeSpawns, k2.Position + Vector3.new(0, 2.5, 0))
	else
		local midPoint = startOrigin + runDirection * (fieldLength * 0.5)
		local edgeDist = (fieldWidth * 0.5) - 6
		table.insert(knifeSpawns, midPoint - rightDirection * edgeDist + Vector3.new(0, 2.5, 0))
		table.insert(knifeSpawns, midPoint + rightDirection * edgeDist + Vector3.new(0, 2.5, 0))
	end

	-- Doll spawn position: ~16 studs past the finish line
	dollSpawnPos = finishOrigin + runDirection * 16

	-- Spectator overview camera CFrame
	local overviewPos = startOrigin - runDirection * 25 + Vector3.new(0, 32, 0)
	spectatorCFrame = CFrame.lookAt(overviewPos, finishOrigin + Vector3.new(0, 4, 0))

	orientSpawnLocations()
end

function ArenaManager.GetSpawnCFrame(slotIndex: number, totalCount: number): CFrame
	local count = math.max(1, totalCount)
	local usableWidth = math.max(12, fieldWidth - 12)
	local t = if count == 1 then 0.5 else (slotIndex - 1) / (count - 1)
	local lateralOffset = (t - 0.5) * usableWidth
	local pos = startOrigin
		+ rightDirection * lateralOffset
		- runDirection * 4
		+ Vector3.new(0, 3.5, 0)
	return CFrame.lookAt(pos, pos + runDirection)
end

function ArenaManager.GetForwardDistance(position: Vector3): number
	return (position - startOrigin):Dot(runDirection)
end

function ArenaManager.HasCrossedFinish(position: Vector3): boolean
	local progress = (position - startOrigin):Dot(runDirection)
	if progress < finishProjection then
		return false
	end

	local lateralOffset = math.abs((position - finishOrigin):Dot(rightDirection))
	return lateralOffset <= finishHalfWidth + 1.5
end

function ArenaManager.GetProgressRatio(position: Vector3): number
	if finishProjection <= 0 then
		return 0
	end
	local progress = (position - startOrigin):Dot(runDirection)
	return math.clamp(progress / finishProjection, 0, 1)
end

function ArenaManager.GetRunDirection(): Vector3
	return runDirection
end

function ArenaManager.GetRightDirection(): Vector3
	return rightDirection
end

function ArenaManager.GetFinishOrigin(): Vector3
	return finishOrigin
end

function ArenaManager.GetStartOrigin(): Vector3
	return startOrigin
end

function ArenaManager.GetFieldWidth(): number
	return fieldWidth
end

function ArenaManager.GetFloorY(): number
	return floorY
end

function ArenaManager.GetKnifeSpawnPositions(): { Vector3 }
	return knifeSpawns
end

function ArenaManager.GetFinishKnifeSpawnPositions(): { Vector3 }
	local positions: { Vector3 } = {}
	local count = math.max(1, Config.FinishKnifeSpawnCount)
	local lateralSpread = math.min(fieldWidth * 0.32, 24)

	for i = 1, count do
		local row = math.floor((i - 1) / 2)
		local side = if i % 2 == 1 then -1 else 1
		local lateral = side * lateralSpread * (0.35 + row * 0.35)
		local depth = 9 + row * 7
		table.insert(
			positions,
			finishOrigin + runDirection * depth + rightDirection * lateral + Vector3.new(0, 2.5, 0)
		)
	end

	return positions
end

function ArenaManager.GetDollPosition(): Vector3
	return dollSpawnPos
end

function ArenaManager.GetSpectatorCFrame(): CFrame
	return spectatorCFrame
end

return ArenaManager
