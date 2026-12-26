# Roblox RLGL — POC Spec (v1)

Decided by Michael, 2026-12-25: POC first. One level, free assets, knife mechanics. Feet-not-arms confirmed. Coins stay (plain "Coins", not otter-branded).

## Goal
Prove the core loop end-to-end in one playable round: join → fresh-server waiting lobby → host starts red light/green light with knives and bots → finish or elimination → coins paid → reset. Everything else (levels 2–3, full lobby polish, shop) is post-POC.

## In scope
- **One level:** the free stadium map (daytime), doll at the far end by the tree, finish line. All free assets script-audited by Devin before use (backdoor check is non-negotiable).
- **Fresh-server waiting lobby:** a new server waits in "Waiting for players" with the human count visible, no round timer, and no bots. The first human is the host and sees **Start Round**; if they leave before starting, the button passes to the next human. Pressing Start Round begins countdown → play immediately, with bots filling the field to 10. Later rounds keep the short intermission, and mid-round joiners spectate as before.
- **Spawn orientation:** initial spawns and every round reset place runners at the start line facing downfield toward the finish/doll (`CFrame.lookAt` along the field direction); SpawnLocations are aligned the same way.
- **Doll check first:** is the free doll's head a separate part that can rotate? If yes, head turns with the light changes. If no, flag it in the handoff report and use the best fallback (rotate upper body / swap head part) — Michael decides from there.
- **Light cycle:** green 3–7s random, red 2–5s random, 0.5s grace after red before movement counts. Doll calls the lights; head turn synced to the change.
- **Movement rule (feet, not arms):** elimination is based on character displacement/velocity during red. Arm actions (stabbing) don't count. Moving on red = poof to spectator. Spectators get a spectator camera.
- **Knife:** 2 spawn points at mid-field edges. Walk-over pickup; the holder keeps the knife after a stab (rampage). Click/tap or F to stab, range ~4 studs; the swing is a big full-arm horizontal side slash across the body with a quick slash trail, visible on R15 and R6 whether the runner is moving or standing still. A stab eliminates the victim instantly. Standing next to someone on red and stabbing is safe; chasing them on red gets the chaser eliminated (feet rule).
- **Power-ups:** speed boost (2s ×1.8), shield (blocks one knife hit, up to 4s), and doll cloak. Doll cloak lasts 5s, turns the runner visibly semi-transparent, and makes the doll ignore their movement immediately — including when picked up during red. The red-light anchor continuously re-seats while cloaked, so expiration never retroactively flags movement that happened during the cloak.
- **Bots:** server-driven NPCs in the free tracksuit rigs fill the field to 10 total. Four personalities, each aimed at a system: the cheater (moves on red → tests elimination), the nervous one (stops early/starts late → tests grace), the sprinter (perfect reactions → tests finish + timer), the stabber (beelines for a knife, hunts nearest player → tests pickups/hit detection solo).
- **Round end:** when every runner is finished or eliminated, or the 3:00 timer expires. Winners announced (finish order), then the round resets.
- **Coins:** +25 finish, +10 per stab, +50 for first across. Shown in a simple HUD/leaderboard. Persisted via DataStore. No spending in the POC.

## Out of scope (post-POC)
Levels 2–3 and the tournament ladder, lobby, crown/champions board, cosmetics and coin sinks, monetization, public release polish (incl. the doll IP question).

## Setup
Community route (Roblox renamed Groups to Communities): Michael created the **Focus Otter** community on 2026-12-25 (100 Robux). The POC place lives under the community from day one, so POC → production is the same place, no migration. Devin joins with its OWN Roblox account, gets an edit role on community experiences, Team Create ON. Michael never shares his login. Michael's old template experiences were deleted 2026-12-25 — nothing is carried over from them.

## Tooling callout — Rojo is the build path (changed 2026-12-25)
**Devin builds through Rojo**: all Luau lives in this repo (`default.project.json` + `src/` layout), Michael runs the Rojo server on his Mac, connects the Studio plugin to the community place, playtests, and publishes. Why not Studio MCP: Roblox auth blocked Devin's cloud machines — CAPTCHA stopped the account signup, and Studio's sign-in authorization code fails because the cloud Mac's outbound IP alternates mid-flow (both 2026-12-25). Michael created the account (FocusOtterDevin) himself; Devin may still use it if a sign-in path opens up, but the build does not depend on it.
- The repo is the source of truth for code — reviewable commits/PRs instead of invisible Studio edits.
- Publishing is Michael's click (Rojo syncs into the open place; File → Publish ships it). He stays in the loop by design.
- Studio MCP (Edison's 2026-12-24 review: 8/10, full notes in DESIGN-NOTES.md) is optional background now — revisit only if Devin gets a working Studio session.
- Models don't flow through Rojo: free models are audited as files in the repo (Step 2 of the handoff) and inserted by Michael in Studio.

## Acceptance (Michael playtests)
A fresh server waits for the host to start the first round; runners spawn facing downfield; a full round runs start to finish; eliminations feel fair (grace period works, no cheap deaths); the knife pickup/stab/keep loop works; coins award correctly; bots exercise every system without a second human in the server.

## Handoff
Route to: Roblox Engineer (Michael's dedicated Devin bot for Roblox game dev). Edison drafts, Michael approves, then it files.
