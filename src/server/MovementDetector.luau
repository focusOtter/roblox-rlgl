--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Types = require(ReplicatedStorage.Shared.Types)
local DollController = require(script.Parent.DollController)
local LightCycleManager = require(script.Parent.LightCycleManager)
local PowerUpManager = require(script.Parent.PowerUpManager)
local RunnerRegistry = require(script.Parent.RunnerRegistry)

local MovementDetector = {}

local heartbeatConn: RBXScriptConnection? = nil

local function snapshotAnchors()
	for _, runner in ipairs(RunnerRegistry.GetAlive()) do
		if runner.rootPart and runner.rootPart.Parent then
			runner.redAnchorPos = runner.rootPart.Position
		else
			runner.redAnchorPos = nil
		end
	end
end

local function clearAnchors()
	for _, runner in ipairs(RunnerRegistry.GetAll()) do
		runner.redAnchorPos = nil
	end
end

local function isMovingFeet(runner: Types.Runner): boolean
	local rootPart = runner.rootPart
	local humanoid = runner.humanoid
	if not rootPart or not rootPart.Parent or not humanoid then
		return false
	end

	-- Feet, not arms: inspect root displacement, linear velocity, and MoveDirection.
	-- Arm animations / knife swings never move HumanoidRootPart or MoveDirection.
	local pos = rootPart.Position
	local anchor = runner.redAnchorPos
	if anchor then
		local dx = pos.X - anchor.X
		local dz = pos.Z - anchor.Z
		local horizontalDisp = math.sqrt(dx * dx + dz * dz)
		if horizontalDisp > Config.MaxRedDisplacement then
			return true
		end
	end

	local vel = rootPart.AssemblyLinearVelocity
	local horizontalSpeed = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
	if horizontalSpeed > Config.MaxRedHorizontalSpeed then
		return true
	end

	if math.abs(vel.Y) > Config.MaxRedVerticalSpeed then
		return true
	end

	if humanoid.MoveDirection.Magnitude > Config.MaxMoveDirectionMagnitude then
		return true
	end

	return false
end

function MovementDetector.Init()
	LightCycleManager.OnStateChanged(function(newState: Types.LightState)
		if newState == "Red" then
			-- Snapshot baseline right after the 0.5s grace period expires
			snapshotAnchors()
		else
			clearAnchors()
		end
	end)

	if heartbeatConn then
		heartbeatConn:Disconnect()
	end

	heartbeatConn = RunService.Heartbeat:Connect(function()
		if LightCycleManager.GetState() ~= "Red" or not DollController.IsWatching() then
			return
		end

		local now = os.clock()
		for _, runner in ipairs(RunnerRegistry.GetAlive()) do
			-- Pickup and elimination checks both run on Heartbeat. Treat a runner touching
			-- the cloak pickup as already cloaked so frame ordering cannot eliminate them
			-- in the same step that the pickup is collected.
			if
				runner.dollInvisibleUntil >= now
				or PowerUpManager.IsDollInvisibilityPickupInRange(runner)
			then
				if runner.rootPart and runner.rootPart.Parent then
					runner.redAnchorPos = runner.rootPart.Position
				end
			elseif isMovingFeet(runner) then
				RunnerRegistry.Eliminate(runner, "MovedOnRed", nil)
			end
		end
	end)
end

return MovementDetector
