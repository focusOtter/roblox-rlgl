--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ArenaManager = require(script.ArenaManager)
local DollController = require(script.DollController)
local GuardManager = require(script.GuardManager)
local CoinManager = require(script.CoinManager)
local MovementDetector = require(script.MovementDetector)
local KnifeManager = require(script.KnifeManager)
local PowerUpManager = require(script.PowerUpManager)
local BotManager = require(script.BotManager)
local RoundManager = require(script.RoundManager)

print("[RLGL] Initializing Red Light, Green Light POC server...")

Remotes.InitServer()
ArenaManager.Init()
DollController.Init()
GuardManager.Init()
CoinManager.Init()
PowerUpManager.Init()
MovementDetector.Init()
KnifeManager.Init()
BotManager.Init()
RoundManager.StartLoop()

print(`[RLGL] Server ready! Doll turn mode: {DollController.GetTurnMode()}`)
