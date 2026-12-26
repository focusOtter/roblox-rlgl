--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)
local AudioController = require(script.Parent.AudioController)
local KnifeClientController = require(script.Parent.KnifeClientController)
local SpectatorController = require(script.Parent.SpectatorController)

local HUDController = {}

local localPlayer = Players.LocalPlayer
local chantGeneration = 0
local spectateDelayGeneration = 0

-- Original non-copyrighted RLGL chant beats played during Green Light
local CHANT_BEATS = {
	"Green light... run!",
	"Step, step, keep going...",
	"Watch the doll...",
	"Ready to freeze...",
}

local function addCorner(parent: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function formatTime(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local mins = math.floor(s / 60)
	local secs = s % 60
	return string.format("%d:%02d", mins, secs)
end

function HUDController.Init()
	local playerGui = localPlayer:WaitForChild("PlayerGui")

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "RLGL_HUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = false
	screenGui.Parent = playerGui

	-- TOP LEFT: compact light indicator beside the timer so the doll is never covered
	local lightBanner = Instance.new("Frame")
	lightBanner.Name = "LightBanner"
	lightBanner.Position = UDim2.fromOffset(152, 12)
	lightBanner.Size = UDim2.fromOffset(156, 46)
	lightBanner.BackgroundColor3 = Color3.fromRGB(30, 35, 45)
	lightBanner.BackgroundTransparency = 0.15
	lightBanner.Parent = screenGui
	addCorner(lightBanner, 12)

	local bannerConstraint = Instance.new("UISizeConstraint")
	bannerConstraint.MaxSize = Vector2.new(156, 46)
	bannerConstraint.Parent = lightBanner

	local lightTitle = Instance.new("TextLabel")
	lightTitle.Size = UDim2.new(1, -12, 0, 25)
	lightTitle.Position = UDim2.fromOffset(6, 3)
	lightTitle.BackgroundTransparency = 1
	lightTitle.Font = Enum.Font.GothamBlack
	lightTitle.TextScaled = true
	lightTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
	lightTitle.Text = "WAITING"
	lightTitle.Parent = lightBanner

	local chantLabel = Instance.new("TextLabel")
	chantLabel.Size = UDim2.new(1, -12, 0, 13)
	chantLabel.Position = UDim2.fromOffset(6, 30)
	chantLabel.BackgroundTransparency = 1
	chantLabel.Font = Enum.Font.GothamMedium
	chantLabel.TextScaled = true
	chantLabel.TextColor3 = Color3.fromRGB(220, 228, 240)
	chantLabel.Text = "Get ready"
	chantLabel.Parent = lightBanner

	-- TOP LEFT: Timer + Alive count
	local timerFrame = Instance.new("Frame")
	timerFrame.Name = "TimerFrame"
	timerFrame.Position = UDim2.fromOffset(12, 12)
	timerFrame.Size = UDim2.fromOffset(132, 46)
	timerFrame.BackgroundColor3 = Color3.fromRGB(22, 26, 34)
	timerFrame.BackgroundTransparency = 0.15
	timerFrame.Parent = screenGui
	addCorner(timerFrame, 12)

	local timerLabel = Instance.new("TextLabel")
	timerLabel.Size = UDim2.new(1, -10, 0, 24)
	timerLabel.Position = UDim2.fromOffset(5, 3)
	timerLabel.BackgroundTransparency = 1
	timerLabel.Font = Enum.Font.GothamBold
	timerLabel.TextScaled = true
	timerLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	timerLabel.Text = "3:00"
	timerLabel.Parent = timerFrame

	local aliveLabel = Instance.new("TextLabel")
	aliveLabel.Size = UDim2.new(1, -10, 0, 16)
	aliveLabel.Position = UDim2.fromOffset(5, 27)
	aliveLabel.BackgroundTransparency = 1
	aliveLabel.Font = Enum.Font.GothamMedium
	aliveLabel.TextScaled = true
	aliveLabel.TextColor3 = Color3.fromRGB(185, 205, 230)
	aliveLabel.Text = "Runners: 10"
	aliveLabel.Parent = timerFrame

	-- TOP RIGHT: Coins display
	local coinsFrame = Instance.new("Frame")
	coinsFrame.Name = "CoinsFrame"
	coinsFrame.AnchorPoint = Vector2.new(1, 0)
	coinsFrame.Position = UDim2.new(1, -12, 0, 12)
	coinsFrame.Size = UDim2.fromOffset(132, 46)
	coinsFrame.BackgroundColor3 = Color3.fromRGB(22, 26, 34)
	coinsFrame.BackgroundTransparency = 0.15
	coinsFrame.Parent = screenGui
	addCorner(coinsFrame, 12)

	local coinsLabel = Instance.new("TextLabel")
	coinsLabel.Size = UDim2.new(1, -12, 1, -8)
	coinsLabel.Position = UDim2.fromOffset(6, 4)
	coinsLabel.BackgroundTransparency = 1
	coinsLabel.Font = Enum.Font.GothamBlack
	coinsLabel.TextScaled = true
	coinsLabel.TextColor3 = Color3.fromRGB(255, 215, 75)
	coinsLabel.Text = "Coins: 0"
	coinsLabel.Parent = coinsFrame

	-- ANNOUNCEMENT TOAST (low on the screen so it never covers the doll)
	local toastLabel = Instance.new("TextLabel")
	toastLabel.Name = "ToastLabel"
	toastLabel.AnchorPoint = Vector2.new(0.5, 1)
	toastLabel.Position = UDim2.new(0.5, 0, 1, -92)
	toastLabel.Size = UDim2.new(0.9, 0, 0, 28)
	toastLabel.BackgroundColor3 = Color3.fromRGB(20, 24, 30)
	toastLabel.BackgroundTransparency = 0.25
	toastLabel.Font = Enum.Font.GothamBold
	toastLabel.TextScaled = true
	toastLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	toastLabel.Visible = false
	toastLabel.Parent = screenGui
	addCorner(toastLabel, 10)

	local toastConstraint = Instance.new("UISizeConstraint")
	toastConstraint.MaxSize = Vector2.new(440, 32)
	toastConstraint.Parent = toastLabel

	local toastGeneration = 0
	local function showToast(text: string, color: Color3?, duration: number?)
		toastGeneration += 1
		local myGen = toastGeneration
		toastLabel.Text = text
		toastLabel.TextColor3 = color or Color3.fromRGB(255, 255, 255)
		toastLabel.Visible = true
		task.delay(duration or 3.0, function()
			if toastGeneration == myGen then
				toastLabel.Visible = false
			end
		end)
	end

	-- BOTTOM CENTER: Spectator Bar
	local spectatorBar = Instance.new("Frame")
	spectatorBar.Name = "SpectatorBar"
	spectatorBar.AnchorPoint = Vector2.new(0.5, 1)
	spectatorBar.Position = UDim2.new(0.5, 0, 1, -24)
	spectatorBar.Size = UDim2.fromOffset(380, 52)
	spectatorBar.BackgroundColor3 = Color3.fromRGB(20, 24, 32)
	spectatorBar.BackgroundTransparency = 0.12
	spectatorBar.Visible = false
	spectatorBar.Parent = screenGui
	addCorner(spectatorBar, 12)

	local prevBtn = Instance.new("TextButton")
	prevBtn.Size = UDim2.fromOffset(78, 36)
	prevBtn.Position = UDim2.fromOffset(8, 8)
	prevBtn.BackgroundColor3 = Color3.fromRGB(52, 62, 82)
	prevBtn.Font = Enum.Font.GothamBold
	prevBtn.TextScaled = true
	prevBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	prevBtn.Text = "< Prev"
	prevBtn.Parent = spectatorBar
	addCorner(prevBtn, 8)
	prevBtn.MouseButton1Click:Connect(function()
		SpectatorController.PrevTarget()
	end)

	local nextBtn = Instance.new("TextButton")
	nextBtn.AnchorPoint = Vector2.new(1, 0)
	nextBtn.Size = UDim2.fromOffset(78, 36)
	nextBtn.Position = UDim2.new(1, -8, 0, 8)
	nextBtn.BackgroundColor3 = Color3.fromRGB(52, 62, 82)
	nextBtn.Font = Enum.Font.GothamBold
	nextBtn.TextScaled = true
	nextBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	nextBtn.Text = "Next >"
	nextBtn.Parent = spectatorBar
	addCorner(nextBtn, 8)
	nextBtn.MouseButton1Click:Connect(function()
		SpectatorController.NextTarget()
	end)

	local specLabel = Instance.new("TextLabel")
	specLabel.Size = UDim2.new(1, -176, 1, -8)
	specLabel.Position = UDim2.fromOffset(88, 4)
	specLabel.BackgroundTransparency = 1
	specLabel.Font = Enum.Font.GothamBold
	specLabel.TextScaled = true
	specLabel.TextColor3 = Color3.fromRGB(255, 235, 160)
	specLabel.Text = "SPECTATING"
	specLabel.Parent = spectatorBar

	SpectatorController.OnStateChanged(function(active: boolean, targetName: string?)
		spectatorBar.Visible = active
		if active then
			specLabel.Text = `SPECTATING: {targetName or "..."}`
		end
	end)

	-- BOTTOM RIGHT: Stab Button (great for mobile/tablet + visual cue on desktop)
	local stabBtn = Instance.new("TextButton")
	stabBtn.Name = "StabButton"
	stabBtn.AnchorPoint = Vector2.new(1, 1)
	stabBtn.Position = UDim2.new(1, -24, 1, -24)
	stabBtn.Size = UDim2.fromOffset(144, 62)
	stabBtn.BackgroundColor3 = Color3.fromRGB(205, 45, 45)
	stabBtn.Font = Enum.Font.GothamBlack
	stabBtn.TextScaled = true
	stabBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	stabBtn.Text = "STAB (F)"
	stabBtn.Visible = false
	stabBtn.Parent = screenGui
	addCorner(stabBtn, 14)

	stabBtn.MouseButton1Click:Connect(function()
		KnifeClientController.RequestStab()
	end)

	KnifeClientController.OnKnifeStateChanged(function(equipped: boolean)
		stabBtn.Visible = equipped
	end)

	-- CENTER MODAL: Round End Winners
	local winnersModal = Instance.new("Frame")
	winnersModal.Name = "WinnersModal"
	winnersModal.AnchorPoint = Vector2.new(0.5, 0.5)
	winnersModal.Position = UDim2.fromScale(0.5, 0.5)
	winnersModal.Size = UDim2.fromOffset(420, 310)
	winnersModal.BackgroundColor3 = Color3.fromRGB(18, 22, 30)
	winnersModal.BackgroundTransparency = 0.08
	winnersModal.Visible = false
	winnersModal.Parent = screenGui
	addCorner(winnersModal, 16)

	local winnersHeader = Instance.new("TextLabel")
	winnersHeader.Size = UDim2.new(1, -24, 0, 42)
	winnersHeader.Position = UDim2.fromOffset(12, 12)
	winnersHeader.BackgroundTransparency = 1
	winnersHeader.Font = Enum.Font.GothamBlack
	winnersHeader.TextScaled = true
	winnersHeader.TextColor3 = Color3.fromRGB(255, 215, 75)
	winnersHeader.Text = "ROUND COMPLETE"
	winnersHeader.Parent = winnersModal

	local winnersBody = Instance.new("TextLabel")
	winnersBody.Size = UDim2.new(1, -28, 1, -66)
	winnersBody.Position = UDim2.fromOffset(14, 58)
	winnersBody.BackgroundTransparency = 1
	winnersBody.Font = Enum.Font.GothamMedium
	winnersBody.TextSize = 20
	winnersBody.TextColor3 = Color3.fromRGB(235, 240, 248)
	winnersBody.TextXAlignment = Enum.TextXAlignment.Left
	winnersBody.TextYAlignment = Enum.TextYAlignment.Top
	winnersBody.TextWrapped = true
	winnersBody.Text = ""
	winnersBody.Parent = winnersModal

	-- CENTER PANEL: fresh-server waiting lobby
	local waitingModal = Instance.new("Frame")
	waitingModal.Name = "WaitingLobby"
	waitingModal.AnchorPoint = Vector2.new(0.5, 0.5)
	waitingModal.Position = UDim2.fromScale(0.5, 0.42)
	waitingModal.Size = UDim2.new(0.72, 0, 0, 154)
	waitingModal.BackgroundColor3 = Color3.fromRGB(18, 22, 30)
	waitingModal.BackgroundTransparency = 0.08
	waitingModal.Visible = false
	waitingModal.Parent = screenGui
	addCorner(waitingModal, 16)

	local waitingConstraint = Instance.new("UISizeConstraint")
	waitingConstraint.MaxSize = Vector2.new(390, 154)
	waitingConstraint.Parent = waitingModal

	local waitingTitle = Instance.new("TextLabel")
	waitingTitle.Size = UDim2.new(1, -24, 0, 34)
	waitingTitle.Position = UDim2.fromOffset(12, 10)
	waitingTitle.BackgroundTransparency = 1
	waitingTitle.Font = Enum.Font.GothamBlack
	waitingTitle.TextScaled = true
	waitingTitle.TextColor3 = Color3.fromRGB(255, 215, 75)
	waitingTitle.Text = "WAITING FOR PLAYERS"
	waitingTitle.Parent = waitingModal

	local waitingCount = Instance.new("TextLabel")
	waitingCount.Size = UDim2.new(1, -24, 0, 25)
	waitingCount.Position = UDim2.fromOffset(12, 45)
	waitingCount.BackgroundTransparency = 1
	waitingCount.Font = Enum.Font.GothamBold
	waitingCount.TextScaled = true
	waitingCount.TextColor3 = Color3.fromRGB(235, 240, 248)
	waitingCount.Text = "Humans in lobby: 1"
	waitingCount.Parent = waitingModal

	local waitingHint = Instance.new("TextLabel")
	waitingHint.Size = UDim2.new(1, -24, 0, 24)
	waitingHint.Position = UDim2.fromOffset(12, 72)
	waitingHint.BackgroundTransparency = 1
	waitingHint.Font = Enum.Font.GothamMedium
	waitingHint.TextScaled = true
	waitingHint.TextColor3 = Color3.fromRGB(180, 195, 215)
	waitingHint.Text = "Waiting for the host to start"
	waitingHint.Parent = waitingModal

	local startButton = Instance.new("TextButton")
	startButton.Name = "StartRoundButton"
	startButton.AnchorPoint = Vector2.new(0.5, 1)
	startButton.Position = UDim2.new(0.5, 0, 1, -12)
	startButton.Size = UDim2.new(0.64, 0, 0, 42)
	startButton.BackgroundColor3 = Color3.fromRGB(45, 165, 90)
	startButton.Font = Enum.Font.GothamBlack
	startButton.TextScaled = true
	startButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	startButton.Text = "START ROUND"
	startButton.Visible = false
	startButton.Parent = waitingModal
	addCorner(startButton, 10)
	startButton.MouseButton1Click:Connect(function()
		Remotes.GetEvent("StartRoundRequest"):FireServer()
	end)

	-- Sync Coins label with leaderstats
	local function bindLeaderstats()
		local leaderstats = localPlayer:WaitForChild("leaderstats", 15)
		if not leaderstats then
			return
		end
		local coinsVal = leaderstats:WaitForChild("Coins", 15)
		if coinsVal and coinsVal:IsA("IntValue") then
			coinsLabel.Text = `Coins: {coinsVal.Value}`
			coinsVal.Changed:Connect(function(newVal: number)
				coinsLabel.Text = `Coins: {newVal}`
			end)
		end
	end
	task.spawn(bindLeaderstats)

	-- RemoteEvent listeners
	Remotes.GetEvent("LightStateChanged").OnClientEvent:Connect(function(data: {
		state: Types.LightState,
		duration: number,
		graceDuration: number,
	})
		chantGeneration += 1
		local myChant = chantGeneration

		if data.state == "Green" then
			lightBanner.BackgroundColor3 = Color3.fromRGB(32, 156, 78)
			lightTitle.Text = "GREEN"
			AudioController.Play("GreenLightCue", 1.0, 0.5)
			AudioController.PlayLoop("GreenLightMusic", 0.35)

			-- Original rhythmic chant subtitles during Green Light
			task.spawn(function()
				local beatIndex = 1
				while chantGeneration == myChant do
					chantLabel.Text = CHANT_BEATS[beatIndex]
					beatIndex = (beatIndex % #CHANT_BEATS) + 1
					task.wait(1.1)
				end
			end)
		elseif data.state == "RedGrace" then
			AudioController.Stop("GreenLightMusic")
			lightBanner.BackgroundColor3 = Color3.fromRGB(220, 145, 30)
			lightTitle.Text = "FREEZE"
			chantLabel.Text = "Doll turning"
			AudioController.Play("DollTurn", 1.0, 0.75)
			AudioController.Play("RedLightCue", 1.0, 0.75)
		elseif data.state == "Red" then
			AudioController.Stop("GreenLightMusic")
			lightBanner.BackgroundColor3 = Color3.fromRGB(205, 40, 45)
			lightTitle.Text = "RED"
			chantLabel.Text = "Stay still"
		else
			AudioController.Stop("GreenLightMusic")
			lightBanner.BackgroundColor3 = Color3.fromRGB(30, 35, 45)
			lightTitle.Text = "RLGL"
			chantLabel.Text = "Get ready"
		end
	end)

	Remotes.GetEvent("RoundStateChanged").OnClientEvent:Connect(function(data: {
		phase: Types.RoundPhase,
		roundNumber: number,
		winners: { Types.WinnerEntry }?,
		lateJoin: boolean?,
		spectatorCFrame: CFrame?,
		aliveCount: number?,
		humanCount: number?,
		hostUserId: number?,
	})
		if data.spectatorCFrame then
			SpectatorController.SetOverviewCFrame(data.spectatorCFrame)
		end

		local isWaiting = data.phase == "Waiting"
		waitingModal.Visible = isWaiting
		timerFrame.Visible = not isWaiting

		if data.phase == "Waiting" then
			spectateDelayGeneration += 1
			winnersModal.Visible = false
			SpectatorController.Exit()

			local humanCount = data.humanCount or 1
			local isHost = data.hostUserId == localPlayer.UserId
			waitingCount.Text = `Humans in lobby: {humanCount}`
			startButton.Visible = isHost
			waitingHint.Text = if isHost
				then "Start when everyone is in"
				else "Waiting for the host to start"

			lightBanner.BackgroundColor3 = Color3.fromRGB(35, 45, 62)
			lightTitle.Text = "WAITING"
			chantLabel.Text = "Lobby open"
		elseif data.phase == "Intermission" then
			spectateDelayGeneration += 1
			winnersModal.Visible = false
			SpectatorController.Exit()
			lightBanner.BackgroundColor3 = Color3.fromRGB(35, 45, 62)
			lightTitle.Text = `ROUND {data.roundNumber}`
			chantLabel.Text = "Starting soon"
		elseif data.phase == "Countdown" then
			spectateDelayGeneration += 1
			winnersModal.Visible = false
			if data.lateJoin then
				SpectatorController.Enter()
				showToast(
					"Round starting — spectating until next round!",
					Color3.fromRGB(255, 225, 130),
					4
				)
			else
				SpectatorController.Exit()
			end
			lightBanner.BackgroundColor3 = Color3.fromRGB(60, 82, 130)
			lightTitle.Text = "READY"
			chantLabel.Text = "At the start line"
			timerLabel.Text = "GET READY"
		elseif data.phase == "Playing" then
			winnersModal.Visible = false
			if data.lateJoin then
				SpectatorController.Enter()
				showToast(
					"Round in progress — spectating until next round!",
					Color3.fromRGB(255, 225, 130),
					4
				)
			end
			if data.aliveCount then
				aliveLabel.Text = `Runners: {data.aliveCount}`
			end
		elseif data.phase == "RoundEnd" then
			local winners = data.winners or {}
			local lines: { string } = {}
			if #winners == 0 then
				table.insert(lines, "No runners crossed the finish line!")
			else
				for _, entry in ipairs(winners) do
					local tag = if entry.isBot then ` [{entry.personality or "Bot"}]` else ""
					local stabSuffix = if entry.stabs > 0 then ` • {entry.stabs} stab(s)` else ""
					table.insert(
						lines,
						string.format(
							"#%d  %s%s — %.1fs%s",
							entry.rank,
							entry.name,
							tag,
							entry.finishTime,
							stabSuffix
						)
					)
				end
			end
			winnersBody.Text = table.concat(lines, "\n")
			winnersModal.Visible = true
		end
	end)

	Remotes.GetEvent("TimerUpdated").OnClientEvent:Connect(function(data: {
		phase: Types.RoundPhase,
		remaining: number,
		aliveCount: number?,
	})
		if data.phase == "Playing" then
			timerLabel.Text = formatTime(data.remaining)
		elseif data.phase == "Countdown" then
			timerLabel.Text = `GO IN {data.remaining}`
			AudioController.Play("CountdownTick", 1.15, 0.55)
		else
			timerLabel.Text = `NEXT: {data.remaining}s`
		end

		if data.aliveCount ~= nil then
			aliveLabel.Text = `Runners: {data.aliveCount}`
		end
	end)

	Remotes.GetEvent("RunnerEliminated").OnClientEvent:Connect(function(data: {
		name: string,
		playerUserId: number?,
		reason: Types.EliminationReason,
		killerName: string?,
		aliveCount: number,
		spectateDelay: number?,
	})
		aliveLabel.Text = `Runners: {data.aliveCount}`
		if data.reason ~= "MovedOnRed" and data.reason ~= "TimeExpired" then
			AudioController.Play("EliminationPoof", 1.0, 0.5)
		end

		if data.reason == "Stabbed" and data.killerName then
			showToast(`{data.killerName} stabbed {data.name}!`, Color3.fromRGB(255, 110, 110), 3)
		elseif data.reason == "MovedOnRed" then
			showToast(`{data.name} moved on Red Light!`, Color3.fromRGB(255, 150, 120), 2.5)
		elseif data.reason == "TimeExpired" then
			showToast("Time expired!", Color3.fromRGB(255, 190, 110), 3)
		end

		if data.playerUserId == localPlayer.UserId then
			local delaySeconds = data.spectateDelay or 0
			if delaySeconds > 0 then
				spectateDelayGeneration += 1
				local myGen = spectateDelayGeneration
				task.delay(delaySeconds, function()
					if spectateDelayGeneration == myGen then
						SpectatorController.Enter()
					end
				end)
			else
				SpectatorController.Enter()
			end
		end
	end)

	Remotes.GetEvent("RunnerFinished").OnClientEvent:Connect(function(data: {
		name: string,
		playerUserId: number?,
		rank: number,
		aliveCount: number,
	})
		aliveLabel.Text = `Runners: {data.aliveCount}`
		showToast(
			`#{data.rank} {data.name} crossed the finish line!`,
			Color3.fromRGB(110, 245, 155),
			3
		)

		if data.playerUserId == localPlayer.UserId then
			AudioController.Play("FinishChime", 1.1, 0.8)
		end
	end)

	Remotes.GetEvent("CoinAwarded").OnClientEvent:Connect(function(data: {
		amount: number,
		total: number,
		reason: string,
	})
		coinsLabel.Text = `Coins: {data.total}`
		showToast(`+{data.amount} Coins — {data.reason}`, Color3.fromRGB(255, 220, 85), 3.2)
	end)

	Remotes.GetEvent("PowerUpCollected").OnClientEvent:Connect(function(data: {
		powerUpType: Types.PowerUpType,
		runnerName: string,
		playerUserId: number?,
	})
		local labels: { [Types.PowerUpType]: string } = {
			SpeedBoost = "SPEED BOOST",
			Shield = "SHIELD",
			DollInvisibility = "DOLL CLOAK",
		}
		local label = labels[data.powerUpType] or "POWER-UP"
		showToast(`{data.runnerName} got {label}!`, Color3.fromRGB(125, 220, 255), 2.2)
		if data.playerUserId == localPlayer.UserId then
			AudioController.Play("PowerUpPickup", 1.15, 0.75)
		end
	end)

	Remotes.GetEvent("Announcement").OnClientEvent:Connect(function(data: {
		text: string,
		color: Color3?,
		duration: number?,
	})
		showToast(data.text, data.color, data.duration)
	end)
end

return HUDController
