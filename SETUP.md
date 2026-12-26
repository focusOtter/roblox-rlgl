# Rojo Sync, Asset Audit & Playtest Setup Guide

This repo contains the complete **Red Light, Green Light** POC built for **Rojo 7**. All game code lives under `src/` and syncs into Roblox Studio without overwriting your Studio-placed models (`Workspace`, `Lighting`, and `ServerStorage` are untouched by Rojo).

---

## 1. Sync Code into Roblox Studio via Rojo

1. Install the toolchain via **Rokit** (Aftman's successor — Aftman is in minimal maintenance and its Homebrew formula is disabled) plus the **Rojo Studio Plugin**:
   - One-time per machine — install Rokit: `curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash`
   - In the repo root: `rokit install` — fetches the Rojo version pinned for this project (`rokit.toml`).
   - Install the Studio plugin from the Creator Store, or run `rojo plugin install`.
2. From the repo root on your Mac, in any terminal (no editor needed), start the Rojo server:
   ```bash
   rojo serve
   ```
3. Open the **Red Light, Green Light** place (under the **Focus Otter** community) in Roblox Studio.
4. Click **Plugins → Rojo → Connect** (`localhost:34872`).
   - `src/shared` syncs to `ReplicatedStorage.Shared`
   - `src/server` syncs to `ServerScriptService.Server`
   - `src/client` syncs to `StarterPlayer.StarterPlayerScripts.Client`
5. Ensure **File → Experience Settings → Security → Enable Studio Access to API Services** is **ON** (required for Coin DataStore persistence).

> **Works immediately out of the box:** Even before dropping in your Creator Store models, you can hit **Play (F5)** right now — the game automatically creates a fallback sandy stadium, an articulated fallback Doll, fallback green tracksuit `011` bots, and fallback pink-jumpsuit side guards so you can verify the full loop immediately.

---

## 2. Audit Your Free Creator Store Models (Mandatory Gate)

Free Creator Store models are the #1 backdoor vector on Roblox. **Always follow this exact 3-step order — never audit inside the real place:**

1. **Insert into a scratch Baseplate place first:**
   Open a brand-new **Baseplate** place in Roblox Studio (stay in **Edit mode**, where model scripts do not execute) and insert your free Creator Store models there:
   - Stadium / arena map
   - Squid Game-style Doll model
   - Tracksuit `011` player-rig pack
   - Side Guard model(s) (pink-jumpsuit masked guards along the field edges)
2. **Run the Command Bar audit script in the scratch place:**
   - Open **View → Command Bar** and **View → Output**.
   - Select the inserted model(s) in Explorer (or leave nothing selected to scan all of `Workspace`, `Lighting`, and `ServerStorage`).
   - Copy the entire contents of `tools/audit-model.luau`, paste it into the Command Bar, and press **Enter**.
   - The script flags **every embedded script** (since static stadium/doll/rig/guard models should contain zero executable scripts) plus specific CRITICAL/HIGH signatures (`require(<numeric id>)`, `loadstring`, `getfenv`/`setfenv`, `HttpGet`/`HttpPost`, `InsertService:LoadAsset`, `string.char` obfuscation, virus script names like `Virus`/`Anti-Lag`/`Weld`/`Spread`/`Fire`, and scripts hidden inside `BasePart`s or `Lighting`).
   - It also runs an automatic **Doll Head Check** and prints whether the Doll has a separate rotatable `Head` part or will use the automatic fallback.
3. **Move only clean models into the real place:**
   - Only copy/paste (or Save to File → Insert) models that report **`[AUDIT PASSED] 0 scripts found, 0 findings`** into the real **Red Light, Green Light** place.
   - If any script is found, delete all embedded scripts from the model (all gameplay scripts come from this Rojo repo) and re-run `tools/audit-model.luau` until it reports **0 scripts / 0 findings** before moving the model.

---

## 3. Drop the Audited Models into the Real Place

Once audited clean, place the models using these names so the server hooks into them automatically:

| Asset | Where to put it | Expected name(s) | Automatic fallback if omitted |
| --- | --- | --- | --- |
| **Stadium / Arena Map** | `Workspace` | Include BaseParts named `StartLine`, `FinishLine`, `KnifeSpawn1`, and `KnifeSpawn2` (can be invisible/neon markers placed on your sandy field) | Builds a daytime sandy stadium with walls, tree, lines, and 2 mid-field edge knife pads |
| **Doll Model** | `Workspace` | Model named `Doll` | Spawns an articulated fallback Doll with a separate rotating `Head` |
| **Tracksuit Bot Rigs** | `ServerStorage` | Single Model named `TracksuitRig`, OR a Folder named `TracksuitRigs` containing rigged Humanoid Models | Spawns green tracksuit `011` Humanoid rigs |
| **Side Guard Models** | `ServerStorage` **or** `Workspace` | `ServerStorage.GuardRig` (single Model) or `ServerStorage.GuardRigs` (Folder of Models) for auto-placement along both sides, **OR** `Workspace.Guards` (Folder of pre-placed guard Models) | Spawns 6 pink-jumpsuit masked guards with rifles along the left and right edges of the field |

### Guard Shot Muzzle Auto-Detection
On server startup, `GuardManager.luau` automatically hooks into your audited guard models:
- **Pre-placed (`Workspace.Guards`):** uses your exact placed guard positions and fires from the nearest guard.
- **Templates (`ServerStorage.GuardRigs` or `ServerStorage.GuardRig`):** clones and lines them up automatically along both sides of the field, turning the nearest guard to aim at any caught runner.
- **Muzzle origin:** if a guard model contains a `BasePart` or `Attachment` named `Muzzle` (or a part named `RifleBarrel` / `Barrel` / `Rifle` / `Gun` / `Weapon`), the muzzle flash and tracer originate from it; otherwise shots fire from chest/weapon height automatically.

### Doll Head-Turn Fallback Behavior
On server startup, `DollController.luau` inspects `Workspace.Doll` and logs one of:
- **Separate `Head` + `Neck` Motor6D:** smoothly rotates `Neck.C0` 180°.
- **Separate `Head` BasePart:** smoothly rotates `Head.CFrame` 180°.
- **No separate `Head` part:** automatically falls back to rotating `UpperTorso`/`Torso` if separate, or rotating the entire `Doll` model via `PivotTo` — no manual code changes needed.

---

## 4. Solo Playtest Checklist (POC Acceptance)

Hit **Play (F5)** in Studio with just yourself in the server — bots fill the field to 10 total runners and exercise every system:

- [ ] **Light cycle & doll head-turn timing:** Green (3–7s) with original chant banner → `FREEZE!` while the Doll's head smoothly turns 180° → `RED LIGHT — STOP!` starts **only after the head finishes turning**. Moving while the head is turning is safe; stopping before the head locks on keeps you safe.
- [ ] **Guard elimination & fall-down animation:** Moving/jumping after the Doll's head stops turning triggers the nearest side guard to fire a visible muzzle flash + tracer at the caught runner, who ragdolls/falls down briefly before poofing into spectator mode.
- [ ] **Knives & stab animation:** 2 glowing knives spawn at mid-field edges. Walk over one to equip, click (or tap **STAB**) within ~4 studs to play a visible arm lunge + slash arc animation and eliminate a runner instantly (keeping the knife). Standing still on Red and stabbing an adjacent runner does **not** eliminate you.
- [ ] **Bots (4 personalities):**
  - **Cheater** moves on Red → gets poofed by the movement detector.
  - **Nervous** starts late / stops early → safely respects the grace period.
  - **Sprinter** races cleanly to the finish line → tests finish order + timer.
  - **Stabber** beelines for a knife and hunts nearby runners → tests pickups + hit detection solo.
- [ ] **Spectator camera:** When eliminated, camera switches to active runners with `< Prev` / `Next >` buttons (and `Q`/`E` or Left/Right arrows), then restores on the next round.
- [ ] **Coins & Round Reset:** `+25` finish, `+10` per stab, `+50` first across shown on HUD + `leaderstats`, persisted via DataStore, winners announced in finish order, and round resets cleanly.
