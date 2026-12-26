--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)
local ArenaManager = require(script.Parent.ArenaManager)
local BotManager = require(script.Parent.BotManager)
local KnifeManager = require(script.Parent.KnifeManager)
local LightCycleManager = require(script.Parent.LightCycleManager)
local PowerUpManager = require(script.Parent.PowerUpManager)
local RunnerRegistry = require(script.Parent.RunnerRegistry)

local RoundManager = {}

local currentPhase: Types.RoundPhase = "Waiting"
local roundNumber = 0
local waitingForFirstRound = true
local startRoundRequested = false
local hostPlayer: Player? = nil
local watchedPlayers: { [Player]: boolean } = {}

local function broadcastPhase(phase: Types.RoundPhase, payload: { [string]: any }?)
	currentPhase = phase
	local baseData: { [string]: any } = payload or {}
	baseData.phase = phase
	baseData.roundNumber = roundNumber
	baseData.spectatorCFrame = ArenaManager.GetSpectatorCFrame()

	local event = Remotes.GetEvent("RoundStateChanged")
	if phase == "Countdown" or phase == "Playing" then
		for _, player in ipairs(Players:GetPlayers()) do
			local perPlayer = table.clone(baseData)
			perPlayer.lateJoin = RunnerRegistry.GetByPlayer(player) == nil
			event:FireClient(player, perPlayer)
		end
	else
		event:FireAllClients(baseData)
	end
end

local function assignHostIfNeeded(excludedPlayer: Player?)
	if hostPlayer and hostPlayer.Parent == Players and hostPlayer ~= excludedPlayer then
		return
	end

	hostPlayer = nil
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= excludedPlayer then
			hostPlayer = player
			break
		end
	end
end

local function broadcastWaiting()
	if not waitingForFirstRound then
		return
	end

	assignHostIfNeeded()
	local host = hostPlayer
	broadcastPhase("Waiting", {
		humanCount = #Players:GetPlayers(),
		hostUserId = if host then host.UserId else 0,
	})
end

local function orientLobbyCharacter(player: Player, character: Model)
	task.defer(function()
		if currentPhase ~= "Waiting" or startRoundRequested or player.Parent ~= Players then
			return
		end

		local rootPart = character:WaitForChild("HumanoidRootPart", 5)
		if currentPhase ~= "Waiting" or startRoundRequested or player.Parent ~= Players then
			return
		end
		if not (rootPart and rootPart:IsA("BasePart")) then
			return
		end

		local players = Players:GetPlayers()
		local slotIndex = table.find(players, player) or 1
		character:PivotTo(ArenaManager.GetSpawnCFrame(slotIndex, math.max(1, #players)))
	end)
end

local function watchPlayer(player: Player)
	if watchedPlayers[player] then
		return
	end
	watchedPlayers[player] = true

	player.CharacterAdded:Connect(function(character)
		orientLobbyCharacter(player, character)
	end)
	if player.Character then
		orientLobbyCharacter(player, player.Character)
	end
end

local function respawnPlayerCharacter(player: Player): Model?
	local nextCharacter: Model? = nil
	local connection = player.CharacterAdded:Connect(function(character)
		nextCharacter = character
	end)

	local ok, err = pcall(function()
		player:LoadCharacter()
	end)
	if not ok then
		connection:Disconnect()
		warn(`[RoundManager] LoadCharacter failed for {player.Name}: {err}`)
		return nil
	end

	local waitStart = os.clock()
	while player.Parent == Players and nextCharacter == nil and (os.clock() - waitStart) < 5 do
		task.wait(0.05)
	end
	connection:Disconnect()

	if player.Parent ~= Players then
		return nil
	end
	return nextCharacter
end

local function preparePlayerForRound(player: Player, spawnCFrame: CFrame): Model?
	if player.Parent ~= Players then
		return nil
	end

	-- Always respawn cleanly so eliminated players return visible and unanchored.
	-- Wait for the replacement CharacterAdded event; pivoting the old character is lost
	-- when LoadCharacter finishes swapping in the new one.
	local character = respawnPlayerCharacter(player)
	if not character then
		return nil
	end

	local rootPart = character:WaitForChild("HumanoidRootPart", 5)
	local humanoid = character:WaitForChild("Humanoid", 5)
	if player.Parent ~= Players or not character.Parent then
		return nil
	end
	if
		not (rootPart and rootPart:IsA("BasePart")) or not (humanoid and humanoid:IsA("Humanoid"))
	then
		return nil
	end

	rootPart.Anchored = true
	character:PivotTo(spawnCFrame)
	humanoid.WalkSpeed = Config.RunnerWalkSpeed

	Remotes.GetEvent("KnifeStateChanged"):FireClient(player, false)
	return character
end

local function setHumansFrozen(frozen: boolean)
	for _, runner in ipairs(RunnerRegistry.GetAll()) do
		if not runner.isBot and runner.rootPart and runner.rootPart.Parent then
			runner.rootPart.Anchored = frozen
		end
	end
end

local function runSingleRound(skipIntermission: boolean)
	roundNumber += 1

	-- 1. INTERMISSION (skipped only for the host-started first round)
	LightCycleManager.Stop()
	BotManager.ClearBots()
	KnifeManager.ClearPickups()
	PowerUpManager.ClearPickups()
	RunnerRegistry.Clear()

	if not skipIntermission then
		broadcastPhase("Intermission", {
			duration = Config.IntermissionDuration,
		})

		for remaining = Config.IntermissionDuration, 1, -1 do
			Remotes.GetEvent("TimerUpdated"):FireAllClients({
				phase = "Intermission",
				remaining = remaining,
			})
			task.wait(1)
		end
	end

	-- Wait until at least 1 human player is in the server before starting a round
	while #Players:GetPlayers() == 0 do
		task.wait(1)
	end

	-- 2. SPAWN HUMANS + BOTS AT START LINE & COUNTDOWN
	-- Mark the phase before potentially slow LoadCharacter calls so anyone joining
	-- during setup is synchronized as a spectator instead of a stranded runner.
	currentPhase = "Countdown"
	local players = Players:GetPlayers()
	local totalSlots = math.max(Config.TargetRunnerCount, #players)

	for i, player in ipairs(players) do
		local spawnCF = ArenaManager.GetSpawnCFrame(i, totalSlots)
		local character = preparePlayerForRound(player, spawnCF)
		if character then
			RunnerRegistry.RegisterHuman(player, character)
		end
	end

	BotManager.SpawnBotsForRound(#players, #players + 1, totalSlots)
	KnifeManager.SpawnRoundKnives()
	PowerUpManager.SpawnRoundPowerUps()

	broadcastPhase("Countdown", {
		duration = Config.CountdownDuration,
		totalRunners = #RunnerRegistry.GetAll(),
	})

	for remaining = Config.CountdownDuration, 1, -1 do
		Remotes.GetEvent("TimerUpdated"):FireAllClients({
			phase = "Countdown",
			remaining = remaining,
		})
		task.wait(1)
	end

	-- 3. PLAYING PHASE (3:00 timer)
	setHumansFrozen(false)
	BotManager.SetAIActive(true)
	LightCycleManager.Start()

	local roundStart = os.clock()
	broadcastPhase("Playing", {
		duration = Config.RoundDuration,
		aliveCount = RunnerRegistry.GetAliveCount(),
	})

	local lastReportedSecond = -1
	while true do
		local elapsed = os.clock() - roundStart
		local remaining = math.max(0, Config.RoundDuration - elapsed)
		local wholeSecond = math.ceil(remaining)

		if wholeSecond ~= lastReportedSecond then
			lastReportedSecond = wholeSecond
			Remotes.GetEvent("TimerUpdated"):FireAllClients({
				phase = "Playing",
				remaining = wholeSecond,
				aliveCount = RunnerRegistry.GetAliveCount(),
			})
		end

		-- Check finish line crossings for all alive runners (humans + bots identically)
		-- Sort simultaneous tick finishers by furthest distance past the finish line
		local crossedThisTick: { { runner: Types.Runner, distance: number } } = {}
		for _, runner in ipairs(RunnerRegistry.GetAlive()) do
			if runner.rootPart and runner.rootPart.Parent then
				local pos = runner.rootPart.Position
				if ArenaManager.HasCrossedFinish(pos) then
					table.insert(crossedThisTick, {
						runner = runner,
						distance = ArenaManager.GetForwardDistance(pos),
					})
				end
			end
		end

		if #crossedThisTick > 1 then
			table.sort(crossedThisTick, function(a, b)
				if a.distance ~= b.distance then
					return a.distance > b.distance
				end
				return a.runner.id < b.runner.id
			end)
		end

		for _, entry in ipairs(crossedThisTick) do
			RunnerRegistry.MarkFinished(entry.runner, elapsed)
		end

		-- End round if every runner is finished or eliminated
		if RunnerRegistry.GetAliveCount() == 0 then
			break
		end

		-- End round if 3:00 timer expires
		if remaining <= 0 then
			for _, runner in ipairs(RunnerRegistry.GetAlive()) do
				RunnerRegistry.Eliminate(runner, "TimeExpired", nil)
			end
			break
		end

		task.wait(0.1)
	end

	-- 4. ROUND END — ANNOUNCE WINNERS IN FINISH ORDER
	LightCycleManager.Stop()
	BotManager.SetAIActive(false)

	local winners = RunnerRegistry.GetFinishOrder()
	broadcastPhase("RoundEnd", {
		duration = Config.RoundEndDisplayDuration,
		winners = winners,
	})

	task.wait(Config.RoundEndDisplayDuration)
end

function RoundManager.StartLoop()
	Remotes.GetEvent("StartRoundRequest").OnServerEvent:Connect(function(player: Player)
		if not waitingForFirstRound or startRoundRequested then
			return
		end

		assignHostIfNeeded()
		if player == hostPlayer then
			startRoundRequested = true
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		watchedPlayers[player] = nil
		if waitingForFirstRound then
			assignHostIfNeeded(player)
			task.defer(broadcastWaiting)
		end

		local runner = RunnerRegistry.GetByPlayer(player)
		if runner and runner.status == "Alive" then
			RunnerRegistry.Eliminate(runner, "Left", nil)
		end
	end)

	local function syncPlayer(player: Player)
		task.defer(function()
			if player.Parent ~= Players then
				return
			end

			if currentPhase == "Waiting" then
				broadcastWaiting()
				return
			end

			-- Late joiners get synced to the current round state so spectator camera works
			local isLateJoin = (currentPhase == "Countdown" or currentPhase == "Playing")
				and RunnerRegistry.GetByPlayer(player) == nil
			Remotes.GetEvent("RoundStateChanged"):FireClient(player, {
				phase = currentPhase,
				roundNumber = roundNumber,
				lateJoin = isLateJoin,
				spectatorCFrame = ArenaManager.GetSpectatorCFrame(),
			})
			if isLateJoin then
				RunnerRegistry.SendSpectatorTargetsToPlayer(player)
			end
		end)
	end

	Players.PlayerAdded:Connect(function(player: Player)
		watchPlayer(player)
		syncPlayer(player)
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		watchPlayer(player)
		syncPlayer(player)
	end

	task.spawn(function()
		local firstRound = true
		while true do
			if waitingForFirstRound then
				broadcastWaiting()
				while waitingForFirstRound and not startRoundRequested do
					task.wait(0.2)
				end
				waitingForFirstRound = false
			end

			local skipIntermission = firstRound
			firstRound = false
			local ok, err = pcall(runSingleRound, skipIntermission)
			if not ok then
				warn(`[RoundManager] Round loop error: {err}`)
				task.wait(2)
			end
		end
	end)
end

return RoundManager
