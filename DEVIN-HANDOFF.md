# Devin Handoff — Build the Red Light, Green Light POC

**Route to:** Roblox Engineer (Michael's dedicated Devin bot for Roblox game dev)

**Read first:**
- POC spec (the contract for this build): https://github.com/focusOtter/roblox-rlgl/blob/main/POC-SPEC.md
- Design notes (full-game design + Studio MCP review): https://github.com/focusOtter/roblox-rlgl/blob/main/DESIGN-NOTES.md
- Collaboration rules: https://github.com/focusOtter/roblox-rlgl/blob/main/HANDOFF.md

## Context
Family Roblox game: Squid Game-style Red Light, Green Light with a knife twist, for Michael, his wife, and their 3 kids on a free private server. This handoff is the **POC only**: one level, free assets, knife mechanics, bots, coins. The full game (3 levels, lobby, crown, cosmetics) is designed in the notes but explicitly **out of scope** here.

The experience already exists: **"Red Light, Green Light"**, owned by the **Focus Otter** community (Roblox's renamed Groups), private, Team Create ON, Studio Access to API Services ON. Michael publishes — no publish tool exists in Studio MCP, and that's by design.

## Step 0 — Access (do this first)
1. The Roblox account already exists: **FocusOtterDevin**. (Roblox's CAPTCHA blocked automated signup, so Michael created it himself on 2026-12-25; credentials come from Michael — the password lives in his 1Password. Never ask for Michael's own login — account sharing is not on the table.)
2. Michael adds **FocusOtterDevin** to the **Focus Otter** community with a role that can edit community experiences — nothing more (no payouts, no admin). If you can't see the place, say so in this issue.
3. Join the place via Team Create and confirm access with a comment in this issue.

## Step 1 — Build path: Rojo (decided 2026-12-25)
Roblox auth blocked Devin's cloud machines (CAPTCHA on signup; the Studio sign-in's authorization code fails because the cloud Mac's outbound IP alternates mid-flow), so **the build runs through Rojo, not Studio MCP**:
- **You write all Luau in this repo.** Scaffold it: `default.project.json` mapping `src/server` → ServerScriptService, `src/client` → StarterPlayerScripts, `src/shared` → ReplicatedStorage. The repo is the source of truth for code; changes arrive as commits/PRs Michael can review.
- **Michael's Mac is the sync point:** he runs the Rojo server (VS Code extension / `rojo serve`), opens the place in Studio, connects the Rojo plugin, playtests, and publishes. You never run on his machine and never need his login.
- Studio MCP is **optional** now — only if a Devin-side Studio session ever becomes possible. Don't block on it.
- Models are the exception: Rojo moves code, not models. Free models enter through Studio on Michael's side (see Step 2 for how the audit works under Rojo).

## Step 2 — ASSET AUDIT GATE (non-negotiable, before anything enters the place)
Free Creator Store models are the #1 backdoor vector on Roblox. **Audit every script in every free asset before it is inserted into the place.** Under Rojo, the mechanics are: Michael saves each candidate model as a file (.rbxm/.rbxmx) into this repo, you audit the script sources in the file (they're readable in the XML/binary), and only audited-clean models get inserted into the place by Michael in Studio. Reject or strip anything containing: `require(<numeric asset id>)`, `loadstring`, `getfenv`, HttpGet/HttpPost to unknown endpoints, or self-copying scripts (classic names: Virus, Anti-Lag, Weld, Spread, Fire). Check inside model parts, Lighting, and ServerStorage — scripts hide there. Assets in scope (Michael found these free in the Creator Store):
- Full stadium/arena map (sandy field, sky-mural walls, tree at the far end, finish line, wall speakers)
- Squid Game-style doll model
- Tracksuit player-rig pack (all numbered 011) — the bot roster

**Report the audit results in this issue before building.** Nothing unaudited goes in. Michael's old template experiences were deleted rather than trusted — do not pull assets from anywhere else without the same audit.

## Step 3 — Doll head check (report before building around it)
Is the doll model's **head a separate part** that can rotate independently? The light cycle needs the head-turn beat. Report yes/no with evidence (screenshot of the model's hierarchy). If no: propose the best fallback (rotate the upper body, or swap in a separate head part) and **wait for Michael's call** before proceeding on that piece.

## Step 4 — Build the POC (per POC-SPEC.md)
- One level: the audited stadium map, daytime lighting, doll at the far end by the tree, finish line.
- Light cycle: green 3–7s random, red 2–5s random, **0.5s grace period** after red before movement counts. Original "red light, green light" chant (not the show's song — IP).
- Movement rule: **feet, not arms** — elimination is based on character displacement/velocity during red. A stab does not move the attacker's feet, so stabbing someone you're already standing next to is legal during red.
- Knives: 2 spawn points at mid-field edges, walk-over pickup, click/tap to stab at ~4 studs, a stab eliminates the victim instantly, **the holder keeps the knife** (rampage mode).
- Bots: tracksuit-rig NPCs fill the field to 10 total runners. Four personalities: **the cheater** (moves on red — tests elimination), **the nervous one** (stops early, starts late — tests the grace period), **the sprinter** (perfect reactions — tests finish line + timer), **the stabber** (beelines for a knife, hunts the nearest player — tests pickups and hit detection with no second human in the server). Game logic treats bots and humans identically.
- Round: ends when every runner has finished or been eliminated, or the **3:00 timer** expires. Winners announced in finish order. Round resets.
- **Coins** (in-game currency — plain Coins): **+25** finish, **+10** per stab, **+50** first across. Simple HUD/leaderboard. Persisted via DataStore. No spending in the POC.
- Eliminated players get a spectator camera.

## Acceptance (Michael playtests)
- A full round runs start to finish with no second human in the server (bots exercise every system).
- Eliminations feel fair: the grace period works, no cheap deaths.
- Knife pickup → stab → keep loop works.
- Coins award correctly and persist.
- Report back in this issue per system: what was built, which repo files implement it, and anything Michael should look at in his playtest (console errors he sees in Studio are the signal — he'll paste them back here).

## Out of scope (post-POC, do not build)
Levels 2–3 and the tournament ladder, lobby, champion's crown and board, cosmetics and coin sinks, monetization, public-release polish (including the doll IP question).

---
Note for Michael: the mention automation does not run in this repo (it's scoped to focusOtter/content), so start the Devin session manually and point it at this issue.
