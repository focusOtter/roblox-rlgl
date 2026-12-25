--!strict

export type LightState = "Idle" | "Green" | "RedGrace" | "Red"

export type RoundPhase = "Intermission" | "Countdown" | "Playing" | "RoundEnd"

export type RunnerStatus = "Alive" | "Finished" | "Eliminated"

export type BotPersonality = "Cheater" | "Nervous" | "Sprinter" | "Stabber"

export type EliminationReason = "MovedOnRed" | "Stabbed" | "TimeExpired" | "Left"

export type Runner = {
	id: string,
	name: string,
	isBot: boolean,
	player: Player?,
	personality: BotPersonality?,
	character: Model?,
	humanoid: Humanoid?,
	rootPart: BasePart?,
	status: RunnerStatus,
	hasKnife: boolean,
	lastStabTime: number,
	finishRank: number?,
	finishTime: number?,
	stabs: number,
	redAnchorPos: Vector3?,
}

export type WinnerEntry = {
	rank: number,
	name: string,
	isBot: boolean,
	personality: BotPersonality?,
	finishTime: number,
	stabs: number,
}

return {}
