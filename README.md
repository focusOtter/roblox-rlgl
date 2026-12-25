# Roblox RLGL — Family Red Light Green Light

A family-only Roblox game: Squid Game-style Red Light Green Light with a Call of Duty knife twist, built for Michael's family (5 players) on a private server, with bots filling the field.

**Status:** POC spec stage (2026-12-25). One level, free assets, knife mechanics — proving the core loop before the full tournament version.

## Start here
- [POC-SPEC.md](POC-SPEC.md) — what the proof of concept includes, excludes, and how it's accepted.
- [DESIGN-NOTES.md](DESIGN-NOTES.md) — the full game design: locked decisions, open items, assets, and the setup plan.
- [HANDOFF.md](HANDOFF.md) — how Michael, Edison, and Devin work together on this repo.

## The short version
- **Cast:** Michael (router + playtester), Edison (spec, planning, QA), Devin (all code — Roblox lane routes to the dedicated **Roblox Engineer** bot).
- **Setup:** the experience lives under a Roblox group Michael owns; Devin builds with its own Roblox account via Team Create + the Roblox Studio MCP. Michael never shares his login.
- **Asset rule:** every free Creator Store asset gets a script audit by Devin before it enters the place — no exceptions.
- **POC loop:** red light/green light with a 0.5s grace period, feet-not-arms movement rule, knife pickups (stab = elimination, knife is kept), four test-bot personalities, and Coins for finishing, stabs, and winning.
