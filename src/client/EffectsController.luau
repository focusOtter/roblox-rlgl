--!strict

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local AudioController = require(script.Parent.AudioController)

local EffectsController = {}

local function spawnMuzzleFlash(muzzlePos: Vector3)
	local flash = Instance.new("Part")
	flash.Name = "RLGL_MuzzleFlash"
	flash.Shape = Enum.PartType.Ball
	flash.Size = Vector3.new(1.1, 1.1, 1.1)
	flash.CFrame = CFrame.new(muzzlePos)
	flash.Color = Color3.fromRGB(255, 220, 110)
	flash.Material = Enum.Material.Neon
	flash.Anchored = true
	flash.CanCollide = false
	flash.CastShadow = false
	flash.Parent = workspace

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 195, 80)
	light.Range = 18
	light.Brightness = 5
	light.Parent = flash

	local smoke = Instance.new("ParticleEmitter")
	smoke.Color = ColorSequence.new(Color3.fromRGB(255, 210, 120), Color3.fromRGB(160, 160, 160))
	smoke.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 1.3),
	})
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Lifetime = NumberRange.new(0.18, 0.35)
	smoke.Speed = NumberRange.new(4, 10)
	smoke.SpreadAngle = Vector2.new(45, 45)
	smoke.Rate = 0
	smoke.Parent = flash
	smoke:Emit(10)

	TweenService:Create(
		flash,
		TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.15, 0.15, 0.15), Transparency = 1 }
	):Play()
	TweenService:Create(
		light,
		TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Brightness = 0 }
	):Play()

	Debris:AddItem(flash, 0.45)
end

local function spawnTracer(muzzlePos: Vector3, targetPos: Vector3)
	local delta = targetPos - muzzlePos
	local distance = delta.Magnitude
	if distance < 0.2 then
		return
	end

	local midPoint = muzzlePos + delta * 0.5
	local tracer = Instance.new("Part")
	tracer.Name = "RLGL_GuardTracer"
	tracer.Size = Vector3.new(0.16, 0.16, distance)
	tracer.CFrame = CFrame.lookAt(midPoint, targetPos)
	tracer.Color = Color3.fromRGB(255, 230, 130)
	tracer.Material = Enum.Material.Neon
	tracer.Transparency = 0.05
	tracer.Anchored = true
	tracer.CanCollide = false
	tracer.CastShadow = false
	tracer.Parent = workspace

	TweenService:Create(
		tracer,
		TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Transparency = 1, Size = Vector3.new(0.03, 0.03, distance) }
	):Play()

	Debris:AddItem(tracer, 0.3)
end

local function spawnImpactBurst(targetPos: Vector3)
	local holder = Instance.new("Part")
	holder.Name = "RLGL_ShotImpact"
	holder.Size = Vector3.new(0.4, 0.4, 0.4)
	holder.CFrame = CFrame.new(targetPos)
	holder.Transparency = 1
	holder.Anchored = true
	holder.CanCollide = false
	holder.Parent = workspace

	local sparks = Instance.new("ParticleEmitter")
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 190, 90), Color3.fromRGB(255, 70, 70))
	sparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparks.Lifetime = NumberRange.new(0.18, 0.35)
	sparks.Speed = NumberRange.new(8, 18)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Rate = 0
	sparks.Parent = holder
	sparks:Emit(14)

	Debris:AddItem(holder, 0.5)
end

function EffectsController.Init()
	Remotes.GetEvent("GuardShot").OnClientEvent:Connect(function(data: {
		muzzlePos: Vector3?,
		targetPos: Vector3?,
	})
		if not data or not data.muzzlePos or not data.targetPos then
			return
		end

		AudioController.Play("GuardShot", 1.35, 0.85)
		spawnMuzzleFlash(data.muzzlePos)
		spawnTracer(data.muzzlePos, data.targetPos)
		spawnImpactBurst(data.targetPos)
	end)
end

return EffectsController
