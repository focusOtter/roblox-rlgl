--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ArenaManager = require(script.Parent.ArenaManager)

local GuardManager = {}

type GuardEntry = {
	model: Model,
	isManaged: boolean,
	basePosition: Vector3,
}

local guardsFolder: Folder? = nil
local guards: { GuardEntry } = {}
local rng = Random.new()

local MASK_SYMBOLS = { "O", "Δ", "□" }

local function findGuardTemplates(): { Model }
	local templates: { Model } = {}
	local folder = ServerStorage:FindFirstChild(Config.GuardRigsFolderName)
	if folder then
		for _, child in ipairs(folder:GetChildren()) do
			if child:IsA("Model") then
				table.insert(templates, child)
			end
		end
	end

	if #templates == 0 then
		local single = ServerStorage:FindFirstChild(Config.GuardRigName)
		if single and single:IsA("Model") then
			table.insert(templates, single)
		end
	end

	return templates
end

local function createFallbackGuard(name: string, symbol: string): Model
	local model = Instance.new("Model")
	model.Name = name

	local jumpsuitPink = Color3.fromRGB(224, 48, 108)
	local darkGear = Color3.fromRGB(28, 30, 36)
	local rifleMetal = Color3.fromRGB(48, 52, 60)

	local function addPart(
		partName: string,
		size: Vector3,
		offset: CFrame,
		color: Color3,
		material: Enum.Material?,
		shape: Enum.PartType?
	): Part
		local p = Instance.new("Part")
		p.Name = partName
		p.Size = size
		p.CFrame = offset
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if shape then
			p.Shape = shape
		end
		p.Parent = model
		return p
	end

	-- Legs & boots (feet at Y = 0)
	addPart("LeftLeg", Vector3.new(0.85, 2.2, 0.85), CFrame.new(-0.5, 1.1, 0), jumpsuitPink)
	addPart("RightLeg", Vector3.new(0.85, 2.2, 0.85), CFrame.new(0.5, 1.1, 0), jumpsuitPink)
	addPart("LeftBoot", Vector3.new(0.92, 0.55, 1.1), CFrame.new(-0.5, 0.28, -0.08), darkGear)
	addPart("RightBoot", Vector3.new(0.92, 0.55, 1.1), CFrame.new(0.5, 0.28, -0.08), darkGear)

	-- Torso + tactical belt
	local torso = addPart("Torso", Vector3.new(2.0, 2.2, 1.05), CFrame.new(0, 3.3, 0), jumpsuitPink)
	addPart("Belt", Vector3.new(2.1, 0.32, 1.15), CFrame.new(0, 2.35, 0), darkGear)

	-- Arms raised slightly forward holding the rifle
	addPart(
		"LeftArm",
		Vector3.new(0.75, 1.9, 0.75),
		CFrame.new(-1.15, 3.45, -0.55) * CFrame.Angles(math.rad(68), math.rad(14), 0),
		jumpsuitPink
	)
	addPart(
		"RightArm",
		Vector3.new(0.75, 1.9, 0.75),
		CFrame.new(1.15, 3.45, -0.55) * CFrame.Angles(math.rad(68), math.rad(-14), 0),
		jumpsuitPink
	)

	-- Hooded masked head
	local head = addPart(
		"Head",
		Vector3.new(1.45, 1.45, 1.45),
		CFrame.new(0, 5.15, 0),
		darkGear,
		Enum.Material.SmoothPlastic,
		Enum.PartType.Ball
	)
	addPart(
		"Hood",
		Vector3.new(1.62, 1.55, 1.1),
		CFrame.new(0, 5.2, 0.25),
		jumpsuitPink,
		Enum.Material.SmoothPlastic
	)

	-- White geometric symbol on the front of the black mask
	local maskGui = Instance.new("SurfaceGui")
	maskGui.Face = Enum.NormalId.Front
	maskGui.Parent = head
	local maskLabel = Instance.new("TextLabel")
	maskLabel.Size = UDim2.fromScale(1, 1)
	maskLabel.BackgroundTransparency = 1
	maskLabel.Text = symbol
	maskLabel.TextColor3 = Color3.fromRGB(245, 245, 245)
	maskLabel.Font = Enum.Font.GothamBold
	maskLabel.TextScaled = true
	maskLabel.Parent = maskGui

	-- Rifle held forward (-Z is forward in Roblox CFrame)
	addPart(
		"RifleBody",
		Vector3.new(0.28, 0.42, 2.2),
		CFrame.new(0.45, 3.35, -1.25),
		rifleMetal,
		Enum.Material.Metal
	)
	addPart(
		"RifleBarrel",
		Vector3.new(0.14, 0.14, 1.35),
		CFrame.new(0.45, 3.45, -2.75),
		darkGear,
		Enum.Material.Metal
	)

	local muzzle = Instance.new("Part")
	muzzle.Name = "Muzzle"
	muzzle.Size = Vector3.new(0.2, 0.2, 0.2)
	muzzle.CFrame = CFrame.new(0.45, 3.45, -3.48)
	muzzle.Transparency = 1
	muzzle.Anchored = true
	muzzle.CanCollide = false
	muzzle.Parent = model

	model.PrimaryPart = torso
	return model
end

local function positionModelOnFloor(model: Model, floorPos: Vector3, lookAtPos: Vector3)
	local flatLook = Vector3.new(lookAtPos.X, floorPos.Y, lookAtPos.Z)
	local targetCF = CFrame.lookAt(floorPos, flatLook)
	model:PivotTo(targetCF)

	local boxCF, boxSize = model:GetBoundingBox()
	local bottomY = boxCF.Position.Y - (boxSize.Y * 0.5)
	local deltaY = floorPos.Y - bottomY
	if math.abs(deltaY) > 0.01 then
		model:PivotTo(targetCF + Vector3.new(0, deltaY, 0))
	end
end

local function getMuzzlePosition(model: Model, targetPos: Vector3): Vector3
	local muzzle = model:FindFirstChild("Muzzle", true)
	if muzzle then
		if muzzle:IsA("Attachment") then
			return muzzle.WorldPosition
		elseif muzzle:IsA("BasePart") then
			return muzzle.Position
		end
	end

	for _, weaponName in ipairs({ "RifleBarrel", "Barrel", "Rifle", "Gun", "Weapon" }) do
		local weapon = model:FindFirstChild(weaponName, true)
		if weapon and weapon:IsA("BasePart") then
			return weapon.Position + weapon.CFrame.LookVector * (weapon.Size.Z * 0.5)
		end
	end

	local pivot = model:GetPivot().Position
	local toTarget = targetPos - pivot
	local flatDir = Vector3.new(toTarget.X, 0, toTarget.Z)
	local dir = if flatDir.Magnitude > 0.01 then flatDir.Unit else Vector3.new(0, 0, -1)
	return pivot + Vector3.new(0, 2.2, 0) + dir * 2.0
end

local function aimManagedGuard(entry: GuardEntry, targetPos: Vector3)
	if not entry.isManaged or not entry.model.Parent then
		return
	end
	local currentPivot = entry.model:GetPivot()
	local pos = currentPivot.Position
	local flatTarget = Vector3.new(targetPos.X, pos.Y, targetPos.Z)
	if (flatTarget - pos).Magnitude > 0.1 then
		entry.model:PivotTo(CFrame.lookAt(pos, flatTarget))
	end
end

function GuardManager.Init()
	table.clear(guards)

	-- Option A: Pre-placed Studio guards in Workspace.Guards
	local studioGuardsFolder = workspace:FindFirstChild(Config.WorkspaceGuardsFolderName)
	if studioGuardsFolder and studioGuardsFolder:IsA("Folder") then
		for _, child in ipairs(studioGuardsFolder:GetChildren()) do
			if child:IsA("Model") then
				table.insert(guards, {
					model = child,
					isManaged = false,
					basePosition = child:GetPivot().Position,
				})
			end
		end
		if #guards > 0 then
			print(
				`[RLGL][Guards] Using {#guards} pre-placed Studio guard(s) from Workspace.{Config.WorkspaceGuardsFolderName}.`
			)
			return
		end
	end

	-- Option B / C: Spawn managed guards along both sides of the field
	if guardsFolder and guardsFolder.Parent then
		guardsFolder:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = "RLGL_Guards"
	folder.Parent = workspace
	guardsFolder = folder

	local templates = findGuardTemplates()
	local usingTemplates = #templates > 0
	if usingTemplates then
		print(
			`[RLGL][Guards] Found {#templates} audited guard template(s) in ServerStorage; spawning side guards.`
		)
	else
		print(
			"[RLGL][Guards] No Studio guards found in Workspace.Guards or ServerStorage.GuardRigs; spawning fallback pink-jumpsuit guards."
		)
	end

	local startOrigin = ArenaManager.GetStartOrigin()
	local finishOrigin = ArenaManager.GetFinishOrigin()
	local runDir = ArenaManager.GetRunDirection()
	local rightDir = ArenaManager.GetRightDirection()
	local fieldLength = (finishOrigin - startOrigin):Dot(runDir)
	local sideOffset = math.max(8, (ArenaManager.GetFieldWidth() * 0.5) - 3.5)
	local floorY = ArenaManager.GetFloorY()
	local countPerSide = math.max(1, Config.GuardCountPerSide)

	local guardIndex = 0
	for _, sideSign in ipairs({ -1, 1 }) do
		for i = 1, countPerSide do
			guardIndex += 1
			local t = i / (countPerSide + 1)
			local centerPoint = startOrigin + runDir * (fieldLength * t)
			local rawPos = centerPoint + rightDir * (sideSign * sideOffset)
			local floorPos = Vector3.new(rawPos.X, floorY, rawPos.Z)
			local lookTarget = Vector3.new(centerPoint.X, floorY, centerPoint.Z)

			local model: Model
			if usingTemplates then
				local template = templates[rng:NextInteger(1, #templates)]
				model = template:Clone()
				model.Name = `Guard_{guardIndex}`
				for _, desc in ipairs(model:GetDescendants()) do
					if desc:IsA("BasePart") then
						desc.Anchored = true
						desc.CanCollide = false
					end
				end
			else
				local symbol = MASK_SYMBOLS[((guardIndex - 1) % #MASK_SYMBOLS) + 1]
				model = createFallbackGuard(`Guard_{guardIndex}`, symbol)
			end

			model.Parent = folder
			positionModelOnFloor(model, floorPos, lookTarget)

			table.insert(guards, {
				model = model,
				isManaged = true,
				basePosition = floorPos,
			})
		end
	end
end

function GuardManager.FireAt(targetPosition: Vector3): Vector3?
	local bestEntry: GuardEntry? = nil
	local bestDist = math.huge

	for _, entry in ipairs(guards) do
		if entry.model.Parent then
			local dist = (entry.model:GetPivot().Position - targetPosition).Magnitude
			if dist < bestDist then
				bestDist = dist
				bestEntry = entry
			end
		end
	end

	if not bestEntry then
		return nil
	end

	aimManagedGuard(bestEntry, targetPosition)
	local muzzlePos = getMuzzlePosition(bestEntry.model, targetPosition)

	Remotes.GetEvent("GuardShot"):FireAllClients({
		muzzlePos = muzzlePos,
		targetPos = targetPosition,
	})

	return muzzlePos
end

return GuardManager
