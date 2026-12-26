# Roblox Family Red Light Green Light — Design Notes

Status: scoping turned into live design on 2026-12-24 (Christmas Eve). Michael paused the session at 23:15 CST for family Christmas video time. Pick up exactly here when he returns.

## Concept
Family-only Roblox game (Michael, his wife, 3 kids — 5 players) on a free private server. Squid Game Red Light Green Light with a Call of Duty knife twist. Tournament structure across levels.

## Locked decisions (Michael's, 2026-12-24)
- **Match loop:** Lobby (tracksuits, bots fill field to 10, reigning champion wears the crown) → Level 1 daytime: top 3 advance → Level 2 golden hour: 3 players, longer field, twitchier light timing, more knives, top 2 advance → Level 3 night: duel, first across wins → Podium: crown + Otter Coins payout → back to lobby.
- **Elimination:** moving on red light = poof to spectator (family-friendly). Spectators get a real spectator camera.
- **Advancement on timeout:** if the timer dies before 3 finish, the closest 3 by distance advance.
- **A stab eliminates the victim on the spot** (Michael's tap, 2026-12-24 23:15 CST).
- **Knife: you keep it — rampage mode** (Michael's tap, 2026-12-24 23:15 CST). No break/drop after a stab.
- **Feet vs. arm rule (Edison's default, Michael has not vetoed):** the doll watches feet, not arms. Standing next to a victim on red = stab lands safely. Chasing on red = the doll eliminates the chaser too.
- **Grace period:** ~0.5s after red before movement counts (lag fairness).
- **Bots:** server-driven NPCs fill the field and double as the test team. Personalities specced: the cheater (moves on red), the nervous one (stops early/starts late), the sprinter (perfect reactions), the stabber (beelines for a knife, hunts nearest player). Bots stay eliminated once out; bots also fill slots on nights when not all 5 family members play.
- **Rewards:** no Robux prizes (Roblox prohibits in-game Robux awards; group payouts are manual, for collaborators, and group funds only come from sales). Winners get Otter Coins, cosmetics, crown, champions board. Real-world stakes (winner picks dinner, gift card from Dad) stay outside the game.
- **Look:** Michael picked concept styles 2 (golden hour, premium) and 3 (night red-light dramatic) of the three Edison generated 2026-12-24 — which map to Levels 2 and 3 lighting. Level 1 = daytime playground (style 1).

## Assets found by Michael (all FREE, Creator Store, 2026-12-24 evening)
- The doll model (Squid Game style). OPEN CHECK: is the head a separate part so it can rotate? Make-or-break for the head-turn.
- Tracksuit player rigs (all numbered 011) — the bot roster, pre-dressed.
- Full stadium/arena map (sandy field, sky walls, doll end, finish line, wall speakers).
- NON-NEGOTIABLE: Devin audits every free model for hidden/backdoor scripts before use (whole maps are the biggest carriers). IP note: doll is recognizably the show's — fine for a private family server; swap for an original design if the game ever goes public.

## Build/setup plan (agreed direction, not yet executed)
- Platform economics: Studio free, publishing/hosting/private servers free. Only spend = 100 Robux (~$1.25) to create the group. Group creation cost reference: smallest Robux bundle is 400 for $4.99.
- **Group route (recommended, Michael was about to start):** Michael creates a Roblox Group and the game lives under it; Devin uses its OWN Roblox account, joins the group, gets an edit role; Team Create ON so Michael opens the same place in his Studio and sees Devin's changes. Do NOT share Michael's login with Devin (full account access + datacenter-login security flags).
- Alternative: repo route (Rojo/.rbxl in GitHub) — zero shared access, slower iteration.
- **Roblox Studio MCP reviewed by Edison 2026-12-24: 8/10.** Built into Studio (local stdio; Mac binary StudioMCP). ~44 tools: script_read/search/grep/multi_edit, execute_luau, search_game_tree, insert_asset, generate_mesh/material/animation, start_stop_play, get_console_output, screen_capture, character_navigation + simulated keyboard/mouse input. Devin connects as a custom stdio MCP server on its own machine (not in Quick connect presets). Gaps: no publish tool (human click — fits Michael's in-the-loop rule), solo playtests only (fine — bots are server-side), Studio must stay open, execute_luau is arbitrary code execution (scope it in MCP Permissions).
- Publishing facts: publish is minutes (File → Publish, permissions → Public); delays are asset moderation and the content maturity questionnaire, not a review queue.
- Browser-vs-Roblox call: this game is HARDER in browser (multiplayer accounts/hosting/sync is the 90%); Roblox gives it free. Edison can't run Studio; build is Devin's lane (Product Engineer) per the standing division.

## Bigger thread (context, not committed)
Michael's gold-rush insight (2026-12-24, from his Seattle trip): winners sell shovels. Roblox monetization rundown given: game passes, developer products, engagement payouts, DevEx $0.0038/Robux after Roblox's 30% fee, power-law platform (100M+ DAU, $1B+/yr creator payouts, median creator ~nothing; retention + update cadence is the business). AI-era openings Edison named: iteration speed, more shots on goal, and Michael's unfair advantage — audience + content engine ("building a Roblox game with Devin over MCP" as a series) as distribution. Shovel plays that fall out of this build: a vetted RLGL kit for the Creator Store, the content series, a template repo. Nothing committed; Michael was reflecting, not assigning.

## Open items when the session resumes
1. Finish the game-loop spec (remaining: coin economy details — earn rates/spend sinks; knife spawn counts per level; round timer lengths; doll song/timing randomization ranges).
2. Michael creates the group (needs the 400 Robux bundle purchase — his money, his click).
3. Devin account + group role + Team Create + Studio MCP config on Devin's machine.
4. Devin handoff via the usual route (Product Engineer) once the spec is written — per workflow, Edison drafts the spec/handoff, Michael approves.

## Setup progress (2026-12-25)
- Michael deleted his old template experiences (free-asset places, nothing published) rather than auditing them — fresh start; nothing may be carried over from them into the new place.
- **Roblox "Groups" are now called "Communities"** (Roblox rebrand; /groups redirects). Same feature: owner, roles, community-owned experiences.
- **Community created by Michael on 2026-12-25: "Focus Otter"** (his brand name — matches the GitHub org, X handle, and Focus Otter Solutions). Manual approval entry. He already had 270 Robux (group cost 100) and bought more anyway.
- Repo created: **focusOtter/roblox-rlgl** (from project-template, public) with README, POC-SPEC.md, and these notes pushed (commit a03e182c).
- Community page is live (2026-12-25): Michael uploaded Edison's emblem (the original badge otter — he did not pick any of the three alternates Edison generated after) and cover banner. The community **description is stuck in Roblox moderation** — three versions all moderated (likely a review hold on a new community, possibly tripped by weapon words / his real name / emojis). Parked at Michael's call ("no biggy"); revisit later, it blocks nothing.
- **Experience published 2026-12-25: "Red Light, Green Light"** under the Focus Otter community, private (only Michael + collaborators), **Team Create ON** (enabled in the publish flow). Edison caught a "Greeen" typo in the name field pre-publish; Michael fixed it.
- **Michael's setup COMPLETE 2026-12-25:** Studio Access to API Services enabled (Experience Settings → Security; verified by his screenshot — note for future guidance: in current Studio the path is File → Experience Settings, not the Home ribbon). Community + experience + Team Create + API access all done.
- Devin handoff lives in the repo as `DEVIN-HANDOFF.md` (Michael's call 2026-12-25: file = source of truth, issue = thin pointer). Pushed 2026-12-25 (commit 4659718c); pointer issue filed: **focusOtter/roblox-rlgl#1** — https://github.com/focusOtter/roblox-rlgl/issues/1
- Next: Michael starts a Devin session manually (the mention automation does NOT fire in this repo) and points it at issue #1. Devin's first reply there should be its Roblox username → Michael adds it to the Focus Otter community with an edit-only role → Devin configures Studio MCP, runs the asset audit, reports the doll head check, then builds.
- **Routing update (2026-12-25):** Michael created a dedicated Devin bot, **Roblox Engineer**, for Roblox game dev. It owns this project's build, superseding the Product Engineer default for the Roblox lane. Route-to updated in DEVIN-HANDOFF.md, POC-SPEC.md, README.md, and issue #1.
- **Devin's Roblox identity (2026-12-25):** The plan was for Devin to register with **qa-tester@focusotter.com** (a Google Workspace user Michael created for Devin), but **Roblox's CAPTCHA blocked Devin's automated signup**. Michael created the account himself on his laptop: username **FocusOtterDevin**, new password stored in his 1Password. Access still comes only from Michael adding FocusOtterDevin to the Focus Otter community with the edit role — the account existing grants nothing by itself.
- **Playtest round 1 changes (Michael's feedback to Devin, 2026-12-25 evening):** (1) **Head-turn timing fix:** red-light movement detection now starts only after the doll's head-turn tween finishes, so players can watch the head turn and stop in time (the 0.5s grace alone felt unfair against the 0.35s turn). QA note for the PR: the displacement anchor snapshot must move to when detection starts, not when Red begins, or legal stoppers get flagged. (2) **Elimination presentation CHANGED:** the family-friendly poof is replaced by side guards firing a visible shot/tracer plus a ragdoll fall-over before the victim switches to spectator — Michael's deliberate call from playtesting, superseding the locked poof decision above. His reasoning (2026-12-25): the POC doubles as a mechanics lab — ragdoll and knife-swing animation systems are worth testing now because they transfer to more complex future games; that they also fit the show is a consequence, not the intent. Placeholder guards ship in the PR and auto-swap for audited models later. (3) Knife swing/lunge animation on stab. (4) Custom/store guard models join the asset list (stadium, doll, rigs, guards) under the same scratch-place audit gate.
- **BUILD PATH CHANGED to Rojo (Michael's call, 2026-12-25):** Devin (Roblox Engineer) got into the GitHub issue fine and posted its username, but **Roblox Studio sign-in on Devin's cloud Mac failed at the final step** — "Authorization code may not be used from this device" — because the cloud Mac's outbound IP alternates between two addresses mid-flow (Quick Sign-in also failed: needs same-network devices). Michael declined Devin's proposal to run Studio on his own Mac with Devin connected to it (Edison's advice: if that route were used, Studio must be signed in as FocusOtterDevin, never as Michael — and Rojo avoids the foothold entirely). **Decision: Rojo.** Devin writes all Luau in the repo (default.project.json scaffold), Michael runs rojo serve + the Studio plugin on his Mac, playtests, and publishes. Studio MCP demoted to optional. Asset audit adapted: Michael saves candidate models as .rbxm/.rbxmx files into the repo, Devin audits script sources in the files, Michael inserts only audited-clean models. Handoff Step 1/2, POC spec tooling callout, and issue #1 updated accordingly.

## POC decision (2026-12-25, Michael)
- POC first: **one level, free assets, knife mechanics.** Full spec: `~/workspace/roblox-rlgl/POC-SPEC.md`.
- **Feet-not-arms is confirmed** (Michael: "feet no arms is good though it would rarely matter").
- **Coins stay, plain "Coins"** — Michael likes the coin idea but they don't have to be otter-branded. POC pays +25 finish / +10 stab / +50 first across, DataStore-persisted, no spending yet.
- **Group setup: yes for the POC.** Not strictly required (repo route exists), but the group is what makes Devin iteration fast (Team Create on a group-owned place), it's a one-time ~100 Robux, and the POC place becomes the production place — no migration later. Michael creates it; Devin joins with its own account.
- Edison's proposed defaults for the full-game spec (coin rates, knives 2/3/1 per level, timers 3:00/3:30/2:00, doll timing ranges incl. L2 fake-out bursts) were presented 2026-12-25 but NOT yet blessed — they apply to the full game, post-POC. Don't treat them as locked.
