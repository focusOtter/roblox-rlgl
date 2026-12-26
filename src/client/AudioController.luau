--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)

local AudioController = {}

local soundCache: { [string]: Sound } = {}

local function getSound(key: string): Sound?
	local existing = soundCache[key]
	if existing then
		return existing
	end

	local soundId = (Config.Sounds :: { [string]: string })[key]
	if not soundId or soundId == "" then
		return nil
	end

	local sound = Instance.new("Sound")
	sound.Name = `RLGL_{key}`
	sound.SoundId = soundId
	sound.Volume = 0.65
	sound.Parent = SoundService
	soundCache[key] = sound
	return sound
end

function AudioController.Play(key: string, playbackSpeed: number?, volume: number?)
	local sound = getSound(key)
	if not sound then
		return
	end

	pcall(function()
		sound.Looped = false
		sound.PlaybackSpeed = playbackSpeed or 1
		sound.Volume = volume or 0.65
		sound:Stop()
		sound:Play()
	end)
end

function AudioController.PlayLoop(key: string, volume: number?)
	local sound = getSound(key)
	if not sound then
		return
	end

	pcall(function()
		sound.Looped = true
		sound.PlaybackSpeed = 1
		sound.Volume = volume or 0.45
		if not sound.IsPlaying then
			sound:Play()
		end
	end)
end

function AudioController.Stop(key: string)
	local sound = soundCache[key]
	if sound then
		pcall(function()
			sound:Stop()
		end)
	end
end

return AudioController
