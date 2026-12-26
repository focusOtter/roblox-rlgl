--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)
local DollController = require(script.Parent.DollController)

local LightCycleManager = {}

local currentState: Types.LightState = "Idle"
local running = false
local cycleGeneration = 0
local listeners: { (Types.LightState, number) -> () } = {}
local rng = Random.new()

local function setState(newState: Types.LightState, duration: number)
	currentState = newState

	if newState == "Green" or newState == "Idle" then
		DollController.SetFacingRunners(false)
	end

	Remotes.GetEvent("LightStateChanged"):FireAllClients({
		state = newState,
		duration = duration,
		graceDuration = Config.DollTurnDuration,
	})

	for _, callback in ipairs(listeners) do
		task.spawn(callback, newState, duration)
	end
end

function LightCycleManager.OnStateChanged(callback: (Types.LightState, number) -> ())
	table.insert(listeners, callback)
end

function LightCycleManager.GetState(): Types.LightState
	return currentState
end

function LightCycleManager.Start()
	running = true
	cycleGeneration += 1
	local myGen = cycleGeneration

	task.spawn(function()
		while running and cycleGeneration == myGen do
			-- GREEN LIGHT (3-7s random)
			local greenDuration = rng:NextNumber(Config.GreenMinDuration, Config.GreenMaxDuration)
			setState("Green", greenDuration)
			task.wait(greenDuration)
			if not running or cycleGeneration ~= myGen then
				break
			end

			-- DOLL TURNING (RedGrace): movement is safe while the head is turning;
			-- Red movement detection only starts once the head-turn tween finishes.
			setState("RedGrace", Config.DollTurnDuration)
			local turnCompleted = DollController.TurnAndWait(true)
			if not turnCompleted or not running or cycleGeneration ~= myGen then
				break
			end

			-- RED LIGHT ACTIVE (2-5s random; head is locked on runners, feet movement eliminates)
			local redDuration = rng:NextNumber(Config.RedMinDuration, Config.RedMaxDuration)
			setState("Red", redDuration)
			task.wait(redDuration)
		end
	end)
end

function LightCycleManager.Stop()
	running = false
	cycleGeneration += 1
	setState("Idle", 0)
end

return LightCycleManager
