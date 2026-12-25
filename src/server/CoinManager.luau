--!strict

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local CoinManager = {}

local coinsStore: DataStore? = nil
local sessionCoins: { [number]: number } = {}
local dirtyPlayers: { [number]: boolean } = {}
local storeAvailable = false

local function getStore(): DataStore?
	if coinsStore then
		return coinsStore
	end

	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.CoinsDataStoreName)
	end)

	if ok and result then
		coinsStore = result
		storeAvailable = true
		return result
	end

	warn(`[RLGL][Coins] DataStore unavailable (Studio API access may be off): {tostring(result)}`)
	storeAvailable = false
	return nil
end

local function ensureLeaderstats(player: Player): (IntValue, IntValue)
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		local folder = Instance.new("Folder")
		folder.Name = "leaderstats"
		folder.Parent = player
		leaderstats = folder
	end

	local coinsValue = leaderstats:FindFirstChild("Coins")
	if not (coinsValue and coinsValue:IsA("IntValue")) then
		local val = Instance.new("IntValue")
		val.Name = "Coins"
		val.Value = 0
		val.Parent = leaderstats
		coinsValue = val
	end

	local winsValue = leaderstats:FindFirstChild("Wins")
	if not (winsValue and winsValue:IsA("IntValue")) then
		local val = Instance.new("IntValue")
		val.Name = "Wins"
		val.Value = 0
		val.Parent = leaderstats
		winsValue = val
	end

	return coinsValue :: IntValue, winsValue :: IntValue
end

local function loadPlayerCoins(player: Player)
	local coinsValue, _ = ensureLeaderstats(player)
	local store = getStore()
	local savedCoins = 0

	if store then
		local key = `player_{player.UserId}`
		local ok, data = pcall(function()
			return store:GetAsync(key)
		end)
		if ok and type(data) == "number" then
			savedCoins = math.max(0, math.floor(data))
		elseif not ok then
			warn(`[RLGL][Coins] Failed to load coins for {player.Name}: {tostring(data)}`)
		end
	end

	sessionCoins[player.UserId] = savedCoins
	dirtyPlayers[player.UserId] = false
	coinsValue.Value = savedCoins
end

local function savePlayerCoins(player: Player)
	local userId = player.UserId
	local amount = sessionCoins[userId]
	if amount == nil or not dirtyPlayers[userId] then
		return
	end

	local store = getStore()
	if not store or not storeAvailable then
		return
	end

	local key = `player_{userId}`
	local ok, err = pcall(function()
		store:UpdateAsync(key, function(oldValue: any)
			local current = if type(oldValue) == "number" then oldValue else 0
			return math.max(current, amount)
		end)
	end)

	if ok then
		dirtyPlayers[userId] = false
	else
		warn(`[RLGL][Coins] Failed to save coins for {player.Name}: {tostring(err)}`)
	end
end

function CoinManager.Init()
	getStore()

	Players.PlayerAdded:Connect(function(player: Player)
		task.spawn(loadPlayerCoins, player)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		savePlayerCoins(player)
		sessionCoins[player.UserId] = nil
		dirtyPlayers[player.UserId] = nil
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(loadPlayerCoins, player)
	end

	game:BindToClose(function()
		for _, player in ipairs(Players:GetPlayers()) do
			savePlayerCoins(player)
		end
	end)
end

function CoinManager.AwardCoins(player: Player, amount: number, reason: string)
	if amount <= 0 then
		return
	end

	local coinsValue, _ = ensureLeaderstats(player)
	local current = sessionCoins[player.UserId] or coinsValue.Value
	local updated = current + amount

	sessionCoins[player.UserId] = updated
	dirtyPlayers[player.UserId] = true
	coinsValue.Value = updated

	Remotes.GetEvent("CoinAwarded"):FireClient(player, {
		amount = amount,
		total = updated,
		reason = reason,
	})
end

function CoinManager.RecordWin(player: Player)
	local _, winsValue = ensureLeaderstats(player)
	winsValue.Value += 1
end

function CoinManager.GetCoins(player: Player): number
	return sessionCoins[player.UserId] or 0
end

return CoinManager
