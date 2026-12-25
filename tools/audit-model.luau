--!strict
--[[
===============================================================================
  ROBLOX RLGL — STUDIO COMMAND BAR CREATOR STORE ASSET AUDIT SCRIPT
===============================================================================
  SAFE WORKFLOW (MANDATORY — NEVER AUDIT INSIDE THE REAL PLACE):
    1. Open a brand-new SCRATCH Baseplate place in Roblox Studio (Edit mode,
       where model scripts do NOT execute).
    2. Insert the free Creator Store model(s) into the scratch place.
    3. Select the inserted model(s) in Explorer (or select nothing to scan all
       of Workspace, Lighting, and ServerStorage), open View -> Command Bar,
       paste this entire script, and press Enter.
    4. Review the Output window. ONLY copy/move models that report
       "AUDIT PASSED (0 findings)" into the real Red Light, Green Light place.
       If ANY suspicious script is found, either delete the model or strip
       all flagged scripts and re-run this audit until it reports 0 findings.
===============================================================================
]]

local Selection = game:GetService("Selection")
local Lighting = game:GetService("Lighting")
local ServerStorage = game:GetService("ServerStorage")

local VIRUS_NAME_PATTERNS = {
	"virus",
	"anti%-lag",
	"antilag",
	"spread",
	"vaccine",
	"infection",
	"rosync",
	"4d being",
	"propergrind",
	"^weld$",
	"^fire$",
	"^debris$",
	"^snap$",
}

local CODE_RULES: { { id: string, pattern: string, severity: string, note: string } } = {
	{
		id = "NUMERIC_REQUIRE",
		pattern = "require%s*%(%s*0?[xX]?%x+[%d_]*%s*%)",
		severity = "CRITICAL",
		note = "External asset require(<numeric id>) — classic Roblox backdoor loader",
	},
	{
		id = "LOADSTRING",
		pattern = "%f[%w_]loadstring%f[^%w_]",
		severity = "CRITICAL",
		note = "Dynamic code execution via loadstring",
	},
	{
		id = "GETFENV_SETFENV",
		pattern = "%f[%w_][gs]etfenv%f[^%w_]",
		severity = "CRITICAL",
		note = "Environment tampering / obfuscated backdoor loader (getfenv/setfenv)",
	},
	{
		id = "HTTP_CALL",
		pattern = "HttpGet|HttpPost|HttpService|RequestAsync|GetAsync|PostAsync",
		severity = "HIGH",
		note = "Outbound HTTP call (check endpoint manually or remove)",
	},
	{
		id = "INSERT_ASSET",
		pattern = "InsertService|LoadAsset",
		severity = "HIGH",
		note = "Runtime asset insertion (LoadAsset)",
	},
	{
		id = "STRING_CHAR_OBFUSCATION",
		pattern = "string%.char%s*%([^%)]+,[^%)]+,[^%)]+,[^%)]+",
		severity = "HIGH",
		note = "Multi-byte string.char obfuscation",
	},
	{
		id = "PROMPT_PURCHASE",
		pattern = "PromptPurchase|PromptGamePassPurchase|PromptProductPurchase",
		severity = "MEDIUM",
		note = "Unexpected monetization prompt inside a free model",
	},
	{
		id = "TELEPORT_SERVICE",
		pattern = "TeleportService",
		severity = "MEDIUM",
		note = "Unexpected TeleportService usage inside a free model",
	},
}

local function matchesAnyPattern(line: string, pipeSeparated: string): boolean
	for pat in string.gmatch(pipeSeparated, "[^|]+") do
		if string.find(line, pat) then
			return true
		end
	end
	return false
end

local function isSuspiciousScriptName(name: string): string?
	local lower = string.lower(name)
	for _, pat in ipairs(VIRUS_NAME_PATTERNS) do
		if string.find(lower, pat) then
			return pat
		end
	end
	return nil
end

local function inspectDollHierarchy(model: Model)
	local parts = 0
	local headPart: BasePart? = nil
	local neckMotor: Motor6D? = nil
	local upperTorso: BasePart? = nil

	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") then
			parts += 1
			if desc.Name == "Head" then
				headPart = desc
			elseif desc.Name == "UpperTorso" or desc.Name == "Torso" then
				upperTorso = desc
			end
		elseif desc:IsA("Motor6D") and desc.Name == "Neck" then
			neckMotor = desc
		end
	end

	print("-------------------------------------------------------------------------------")
	print(`[DOLL CHECK] Model: {model:GetFullName()} ({parts} BaseParts)`)
	if headPart and parts > 1 then
		if neckMotor then
			print(
				`[DOLL CHECK] PASS — Separate Head + Neck Motor6D found ({neckMotor:GetFullName()}). Head-turn will rotate Neck Motor6D.`
			)
		else
			print(
				`[DOLL CHECK] PASS — Separate Head BasePart found ({headPart:GetFullName()}). Head-turn will rotate Head CFrame.`
			)
		end
	elseif upperTorso and parts > 1 then
		warn(
			`[DOLL CHECK] FALLBACK — No separate Head part. DollController will rotate {upperTorso.Name}.`
		)
	else
		warn(
			"[DOLL CHECK] FALLBACK — Single mesh / no separate Head or Torso. DollController will rotate the whole Doll model."
		)
	end
end

local roots: { Instance } = Selection:Get()
if #roots == 0 then
	roots = { workspace, Lighting, ServerStorage }
	print("[AUDIT] Nothing selected — scanning Workspace, Lighting, and ServerStorage...")
else
	print(`[AUDIT] Scanning {#roots} selected instance(s)...`)
end

local scriptsScanned = 0
local totalFindings = 0
local seenScripts: { [Instance]: boolean } = {}

local function auditScript(scr: LuaSourceContainer)
	if seenScripts[scr] then
		return
	end
	seenScripts[scr] = true
	scriptsScanned += 1

	local fullPath = scr:GetFullName()
	local scriptFindings = 0

	-- 0. Embedded script gate: static art/rig models from the Creator Store should
	-- contain zero scripts; any embedded script requires manual inspection or removal.
	local isDisabled = (scr:IsA("BaseScript") and scr.Disabled)
	scriptFindings += 1
	totalFindings += 1
	warn(
		`[AUDIT][REVIEW] Embedded {scr.ClassName} ({if isDisabled then "Disabled" else "ENABLED"}) at {fullPath} — strip or manually review before moving into the real place`
	)

	-- 1. Suspicious script name check
	local badName = isSuspiciousScriptName(scr.Name)
	if badName then
		scriptFindings += 1
		totalFindings += 1
		warn(
			`[AUDIT][HIGH] Suspicious script name '{scr.Name}' (matched '{badName}') at {fullPath}`
		)
	end

	-- 2. Hidden-script location check (scripts inside BaseParts, Lighting, or ServerStorage)
	local parent = scr.Parent
	if parent and parent:IsA("BasePart") then
		scriptFindings += 1
		totalFindings += 1
		warn(`[AUDIT][MEDIUM] Script hidden inside BasePart '{parent.Name}' at {fullPath}`)
	elseif scr:IsDescendantOf(Lighting) then
		scriptFindings += 1
		totalFindings += 1
		warn(`[AUDIT][HIGH] Script hidden inside Lighting at {fullPath}`)
	end

	-- 3. Source code scan
	local ok, source = pcall(function()
		return (scr :: any).Source :: string
	end)
	if not ok or type(source) ~= "string" then
		scriptFindings += 1
		totalFindings += 1
		warn(`[AUDIT][HIGH] Could not read Source of {fullPath}`)
		return
	end

	local lineNo = 0
	for line in string.gmatch(source .. "\n", "(.-)\n") do
		lineNo += 1
		for _, rule in ipairs(CODE_RULES) do
			if matchesAnyPattern(line, rule.pattern) then
				scriptFindings += 1
				totalFindings += 1
				warn(`[AUDIT][{rule.severity}] {rule.id} at {fullPath}:{lineNo} — {rule.note}`)
				warn(`    > {string.sub(line, 1, 140)}`)
			end
		end
	end

	if scriptFindings == 1 then
		print(
			`[AUDIT][INFO] No known backdoor signatures matched ({lineNo} lines), but script still requires manual review or removal: {fullPath}`
		)
	end
end

for _, root in ipairs(roots) do
	if root:IsA("LuaSourceContainer") then
		auditScript(root)
	end
	if root:IsA("Model") and string.find(string.lower(root.Name), "doll") then
		inspectDollHierarchy(root)
	end
	for _, desc in ipairs(root:GetDescendants()) do
		if desc:IsA("LuaSourceContainer") then
			auditScript(desc)
		elseif desc:IsA("Model") and string.find(string.lower(desc.Name), "doll") then
			inspectDollHierarchy(desc)
		end
	end
end

print("===============================================================================")
if scriptsScanned == 0 and totalFindings == 0 then
	print(
		"[AUDIT PASSED] 0 scripts found, 0 findings. Model contains no executable code and is safe to move into the real place!"
	)
else
	warn(
		`[AUDIT FAILED] Found {scriptsScanned} script(s) and {totalFindings} finding(s)! Delete all embedded scripts (or manually inspect every line) and re-run until 0 scripts / 0 findings before moving into the real place.`
	)
end
print("===============================================================================")
