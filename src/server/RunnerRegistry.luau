--!strict

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)
local CoinManager = require(script.Parent.CoinManager)

local RunnerRegistry = {}

local runnersById: { [string]: Types.Runner } = {}
local runnersByPlayer: { [Player]: Types.Runner } = {}
local runnersByCharacter: { [Model]: Types.Runner } = {}
local finishOrder: { Types.WinnerEntry } = {}
local runnerConnections: { RBXScriptConnection } = {}

local function watchRunnerLifecycle(runner: Types.Runner)
	local diedConn = runner.humanoid.Died:Connect(function()
		if runner.status == "Alive" then
			RunnerRegistry.Eliminate(runner, "Left", nil)
		end
	end)
	local ancestryConn = runner.character.AncestryChanged:Connect(function(_, parent)
		if not parent and runner.status == "Alive" then
			RunnerRegistry.Eliminate(runner, "Left", nil)
		end
	end)
	table.insert(runnerConnections, diedConn)
	table.insert(runnerConnections, ancestryConn)
end

local function spawnPoofEffect(position: Vector3, reason: Types.EliminationReason)
	local holder = Instance.new("Part")
	holder.Name = "RLGL_PoofEffect"
	holder.Size = Vector3.new(1, 1, 1)
	holder.CFrame = CFrame.new(position)
	holder.Anchored = true
	holder.CanCollide = false
	holder.Transparency = 1
	holder.Parent = workspace

	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = if reason == "Stabbed"
		then ColorSequence.new(Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 220, 220))
		else ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(220, 230, 255))
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.5),
		NumberSequenceKeypoint.new(0.5, 3.2),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Lifetime = NumberRange.new(0.45, 0.85)
	emitter.Speed = NumberRange.new(6, 16)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rate = 0
	emitter.Parent = holder
	emitter:Emit(28)

	Debris:AddItem(holder, 1.5)
end

local function collectSpectatorTargets(): {
	{
		id: string,
		name: string,
		isBot: boolean,
		character: Model,
	}
}
	local targets: { { id: string, name: string, isBot: boolean, character: Model } } = {}
	for _, runner in pairs(runnersById) do
		if runner.status == "Alive" and runner.character and runner.character.Parent then
			table.insert(targets, {
				id = runner.id,
				name = runner.name,
				isBot = runner.isBot,
				character = runner.character,
			})
		end
	end
	return targets
end

local function broadcastSpectatorTargets()
	Remotes.GetEvent("SpectatorTargetsUpdated"):FireAllClients(collectSpectatorTargets())
end

function RunnerRegistry.SendSpectatorTargetsToPlayer(player: Player)
	Remotes.GetEvent("SpectatorTargetsUpdated"):FireClient(player, collectSpectatorTargets())
end

function RunnerRegistry.Clear()
	for _, conn in ipairs(runnerConnections) do
		conn:Disconnect()
	end
	table.clear(runnerConnections)
	table.clear(runnersById)
	table.clear(runnersByPlayer)
	table.clear(runnersByCharacter)
	table.clear(finishOrder)
end

function RunnerRegistry.RegisterHuman(player: Player, character: Model): Types.Runner?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not (rootPart and rootPart:IsA("BasePart")) then
		return nil
	end

	local id = `player_{player.UserId}`
	local runner: Types.Runner = {
		id = id,
		name = player.DisplayName,
		isBot = false,
		player = player,
		personality = nil,
		character = character,
		humanoid = humanoid,
		rootPart = rootPart,
		status = "Alive",
		hasKnife = false,
		lastStabTime = 0,
		finishRank = nil,
		finishTime = nil,
		stabs = 0,
		redAnchorPos = nil,
	}

	runnersById[id] = runner
	runnersByPlayer[player] = runner
	runnersByCharacter[character] = runner
	watchRunnerLifecycle(runner)
	broadcastSpectatorTargets()
	return runner
end

function RunnerRegistry.RegisterBot(
	id: string,
	name: string,
	personality: Types.BotPersonality,
	character: Model
): Types.Runner?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not (rootPart and rootPart:IsA("BasePart")) then
		return nil
	end

	local runner: Types.Runner = {
		id = id,
		name = name,
		isBot = true,
		player = nil,
		personality = personality,
		character = character,
		humanoid = humanoid,
		rootPart = rootPart,
		status = "Alive",
		hasKnife = false,
		lastStabTime = 0,
		finishRank = nil,
		finishTime = nil,
		stabs = 0,
		redAnchorPos = nil,
	}

	runnersById[id] = runner
	runnersByCharacter[character] = runner
	watchRunnerLifecycle(runner)
	broadcastSpectatorTargets()
	return runner
end

function RunnerRegistry.GetAll(): { Types.Runner }
	local list: { Types.Runner } = {}
	for _, runner in pairs(runnersById) do
		table.insert(list, runner)
	end
	return list
end

function RunnerRegistry.GetAlive(): { Types.Runner }
	local list: { Types.Runner } = {}
	for _, runner in pairs(runnersById) do
		if runner.status == "Alive" then
			table.insert(list, runner)
		end
	end
	return list
end

function RunnerRegistry.GetAliveCount(): number
	local count = 0
	for _, runner in pairs(runnersById) do
		if runner.status == "Alive" then
			count += 1
		end
	end
	return count
end

function RunnerRegistry.GetByPlayer(player: Player): Types.Runner?
	return runnersByPlayer[player]
end

function RunnerRegistry.GetByCharacter(character: Model): Types.Runner?
	return runnersByCharacter[character]
end

function RunnerRegistry.GetFinishOrder(): { Types.WinnerEntry }
	return finishOrder
end

function RunnerRegistry.Eliminate(
	runner: Types.Runner,
	reason: Types.EliminationReason,
	killer: Types.Runner?
)
	if runner.status ~= "Alive" then
		return
	end

	runner.status = "Eliminated"
	runner.hasKnife = false

	local pos = if runner.rootPart then runner.rootPart.Position else Vector3.new(0, 5, 0)
	spawnPoofEffect(pos, reason)

	-- Remove runner from active field (family-friendly poof to spectator)
	if runner.isBot then
		if runner.character then
			runner.character:Destroy()
		end
	else
		local character = runner.character
		if character then
			-- Hide & park character cleanly off-field so spectator camera takes over
			for _, desc in ipairs(character:GetDescendants()) do
				if desc:IsA("BasePart") then
					desc.Transparency = 1
					desc.CanCollide = false
				elseif desc:IsA("Decal") then
					desc.Transparency = 1
				end
			end
			if runner.rootPart then
				runner.rootPart.Anchored = true
				runner.rootPart.CFrame = CFrame.new(0, -80, 0)
			end
			-- Strip any held knife tool
			local knifeTool = character:FindFirstChild(Config.KnifeToolName)
			if knifeTool then
				knifeTool:Destroy()
			end
		end
		if runner.player then
			local backpack = runner.player:FindFirstChildOfClass("Backpack")
			if backpack then
				local knifeTool = backpack:FindFirstChild(Config.KnifeToolName)
				if knifeTool then
					knifeTool:Destroy()
				end
			end
			Remotes.GetEvent("KnifeStateChanged"):FireClient(runner.player, false)
		end
	end

	if killer then
		killer.stabs += 1
		if killer.player then
			CoinManager.AwardCoins(killer.player, Config.CoinsPerStab, `Eliminated {runner.name}!`)
		end
	end

	Remotes.GetEvent("RunnerEliminated"):FireAllClients({
		id = runner.id,
		name = runner.name,
		isBot = runner.isBot,
		playerUserId = if runner.player then runner.player.UserId else nil,
		reason = reason,
		killerName = if killer then killer.name else nil,
		position = pos,
		aliveCount = RunnerRegistry.GetAliveCount(),
	})

	broadcastSpectatorTargets()
end

function RunnerRegistry.MarkFinished(runner: Types.Runner, elapsedTime: number)
	if runner.status ~= "Alive" then
		return
	end

	runner.status = "Finished"
	local rank = #finishOrder + 1
	runner.finishRank = rank
	runner.finishTime = elapsedTime

	table.insert(finishOrder, {
		rank = rank,
		name = runner.name,
		isBot = runner.isBot,
		personality = runner.personality,
		finishTime = elapsedTime,
		stabs = runner.stabs,
	})

	if runner.player then
		CoinManager.AwardCoins(runner.player, Config.CoinsPerFinish, "Crossed the Finish Line!")
		if rank == 1 then
			CoinManager.AwardCoins(runner.player, Config.CoinsFirstAcrossBonus, "1st Across Bonus!")
			CoinManager.RecordWin(runner.player)
		end
	end

	Remotes.GetEvent("RunnerFinished"):FireAllClients({
		id = runner.id,
		name = runner.name,
		isBot = runner.isBot,
		playerUserId = if runner.player then runner.player.UserId else nil,
		rank = rank,
		finishTime = elapsedTime,
		aliveCount = RunnerRegistry.GetAliveCount(),
	})

	broadcastSpectatorTargets()
end

return RunnerRegistry
