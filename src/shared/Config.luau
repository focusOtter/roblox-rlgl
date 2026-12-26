--!strict

local Config = {
	-- Round loop
	IntermissionDuration = 5,
	CountdownDuration = 3,
	RoundDuration = 180, -- 3:00 timer
	RoundEndDisplayDuration = 6,
	TargetRunnerCount = 10, -- Humans + Bots = 10 total runners

	-- Light cycle
	GreenMinDuration = 3.0,
	GreenMaxDuration = 7.0,
	RedMinDuration = 2.0,
	RedMaxDuration = 5.0,
	RedGracePeriod = 0.65, -- Matches DollTurnDuration; movement only counts after head turn finishes
	DollTurnDuration = 0.65,

	-- Elimination & side guards
	EliminationFallDuration = 1.35, -- Brief ragdoll/fall before switching to spectator camera
	GuardCountPerSide = 3, -- Fallback guards lined up along each side of the field

	-- Movement detection (feet, not arms)
	MaxRedDisplacement = 0.65, -- Horizontal XZ studs from grace-end snapshot
	MaxRedHorizontalSpeed = 1.75, -- Horizontal studs/sec during active Red
	MaxRedVerticalSpeed = 3.5, -- Catches jumping during active Red
	MaxMoveDirectionMagnitude = 0.15,

	-- Knife mechanics
	KnifeSpawnCount = 2,
	FinishKnifeSpawnCount = 4,
	KnifePickupRadius = 4.5,
	KnifeStabRange = 4.5, -- ~4 studs per POC spec
	KnifeStabCooldown = 0.6,
	KnifeToolName = "Knife",
	FinishKnifeKnockback = 28,

	-- Power-ups
	PowerUpPickupRadius = 4.5,
	SpeedBoostDuration = 2.0,
	SpeedBoostMultiplier = 1.8,
	ShieldDuration = 4.0,
	DollInvisibilityDuration = 5.0,

	-- Coins (plain "Coins", persisted via DataStore)
	CoinsDataStoreName = "RLGL_Coins_v1",
	CoinsPerFinish = 25,
	CoinsPerStab = 10,
	CoinsFirstAcrossBonus = 50,

	-- Arena defaults (used when Studio map doesn't supply marker parts)
	DefaultFieldWidth = 90,
	DefaultFieldLength = 440,
	DefaultFloorY = 2,
	StartLineZ = 190, -- Runners start here and run toward FinishLineZ (-Z)
	FinishLineZ = -190,
	DollZ = -207,
	RunnerWalkSpeed = 16,

	-- Expected Studio asset names (optional — automatic fallbacks created if absent)
	DollModelName = "Doll",
	TracksuitRigName = "TracksuitRig",
	TracksuitRigsFolderName = "TracksuitRigs",
	WorkspaceGuardsFolderName = "Guards",
	GuardRigName = "GuardRig",
	GuardRigsFolderName = "GuardRigs",
	ArenaFolderName = "RLGL_Arena",
	StartLinePartName = "StartLine",
	FinishLinePartName = "FinishLine",
	KnifeSpawn1Name = "KnifeSpawn1",
	KnifeSpawn2Name = "KnifeSpawn2",

	-- Bot personalities
	BotPersonalities = { "Cheater", "Nervous", "Sprinter", "Stabber" },

	-- Audio cues (optional Roblox asset IDs; leave "" to use safe default built-in/silent fallback)
	Sounds = {
		GreenLightCue = "rbxassetid://9119713951",
		GreenLightMusic = "rbxassetid://9119713951",
		RedLightCue = "rbxassetid://9119720940",
		DollTurn = "rbxassetid://9119707211",
		GuardShot = "rbxassetid://9119715808",
		EliminationPoof = "rbxassetid://9119715808",
		KnifePickup = "rbxassetid://9119717056",
		KnifeStab = "rbxassetid://9119719376",
		PowerUpPickup = "rbxassetid://9119717056",
		FinishChime = "rbxassetid://9119713951",
		CountdownTick = "rbxassetid://9119707211",
	},
}

return table.freeze(Config)
