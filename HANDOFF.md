# How this project runs — Michael + Edison + Devin

*Settled by Michael on 2026-12-21. The repo + project board is the collaboration
surface. This file ships with every project repo so the model travels with the work.*

## The settled rules

- **The repo is the source of truth for everything** on a project that has one.
- **Devin writes the code — always.** Edison contributes specs, issues, docs,
  and assets, not code.
- **Google Drive is shared ground** — both Edison and Devin can contribute
  docs and files there.
- **Content starts with Edison.** For the pieces that are Devin's (Remotion,
  HeyGen, ElevenLabs, automation glue), Edison tags Devin in the repo to hand
  them off.
- Michael is the router; Edison and Devin are specialists who hand off through
  artifacts (repos, Drive folders, Spaces), not back-and-forth conversation.
- **Planning is a Michael + Edison collab.** Edison drafts the plan and sets up
  the board; Devin reviews the plan, then builds it out. (Michael, 2026-12-24)

## Architecture

```mermaid
flowchart LR
    M["Michael — router<br/>decisions, approvals, real-world actions"]
    E["Edison (Muse)<br/>planning, specs, docs, content,<br/>life ops, research"]
    D["Devin<br/>code — always<br/>Product Engineer + specialist bots"]
    R[("GitHub repo + board<br/>source of truth")]
    G[("Google Drive<br/>shared notes & media")]
    M -->|"briefs, decides"| E
    M -->|"prompts sessions<br/>outside focusOtter/content"| D
    E -->|"files issues: specs +<br/>Route to lines"| R
    D -->|"reviews plan, builds,<br/>opens PRs"| R
    E <-->|"docs, assets"| G
    D <-->|"docs, files"| G
    R -.->|"mention automation<br/>(focusOtter/content only)"| D
```

## The one-line rule

**Devin gets deliverables. Edison gets projects.**

- A **deliverable** has a spec and a review gate, and ends in a pull request → **Devin**
- A **project** has a physical half, a content half, or a life half, and needs
  one owner who sees all of it → **Edison**
- If it ends in a decision, a message, a plan, or something in your life
  getting done → **Edison**
- If you'd want to review the result before it lands → **Devin**

## Route by mode, not by domain

1. **One-off or repeatable?** One-off / exploratory / creative → **Edison**.
   Parametric / repeatable / reproducible → **Devin**.
2. **Where does the output live?** Chat, Michael's files, his life → **Edison**.
   A repo or a versioned store → **Devin**.
3. **Does it need a review gate before it lands?** Yes → **Devin**.
   Just get it done → **Edison**.

Projects *move* between modes — a one-off that Michael loves graduates to
parametric, same as a prototype graduating to a product.

```mermaid
flowchart TD
    A["New task or idea"] --> B{"Ends in a PR with a<br/>spec + review gate?"}
    B -->|"yes"| D1["Devin"]
    B -->|"no"| C{"One-off / exploratory /<br/>creative?"}
    C -->|"yes"| E1["Edison"]
    C -->|"no — parametric /<br/>repeatable"| D1
    E1 --> F{"Output needs to live in<br/>a repo or versioned store?"}
    F -->|"yes"| D1
    F -->|"no — chat, files, life"| E1
    E1 --> G{"Prototype proved valuable?"}
    G -->|"yes — graduates"| D1
    G -->|"no"| H["Done with Edison"]
    D1 --> I["PR → review → Done"]
```

## Who owns what

**Devin — outcome-based software engineering**
- Anything living in a repo: features, bug fixes, refactors, tests, CI
- Production builds: websites, booking tools, integrations between systems
- Automation glue we decide to keep: a Remotion pipeline, a publishing integration
- Firmware or companion-app code inside a maker project, from Edison's spec

**Edison — the personal operating layer**
- Research and synthesis, writing, docs, talk prep
- Communications and life ops: email, calendar, bookings, meal plans
- Creative and media: image and video generation, speaker cards
- Content starting point: figure out what Edison can make, then create GitHub
  tasks for Devin's pieces
- Anything needing Michael's accounts, browser session, memory, or scheduled
  background checking

**Maker projects (woodworking, 3D printing, electronics) — Edison quarterbacks.**
Edison owns planning and design (dimensions, cut lists, bills of materials,
wiring diagrams), parts research, build logs, and the eventual post or video.
Devin owns only the software component when a project grows one that deserves
engineering rigor. Michael should never have to project-manage the seam between
the physical and digital halves.

## The handoff zone — tasks on the board, not conversation

1. **Edison specs it, Devin builds it.** Edison writes the brief; Devin turns
   it into code; Edison reviews the result against the original intent and
   handles everything around it (announcements, docs, demo scheduling).
2. **A prototype graduates.** Something Edison built as a Space proves valuable
   → it moves to Devin to become a real product with a repo and tests.

### Handoff message template

```text
Owner: Devin | Edison
Route to: Product Engineer (all code) — REQUIRED when tagging Devin: a mention
  starts a generic Devin session, so the issue must name the bot that owns the
  work. Other bots when relevant: Video Producer, Writer, Builder, Cloud
  Enablement, Wood Working, 3D Print, Electronics, Super Otter.
  Testing/QA routes to EDISON, not Devin (the QA Engineer bot was deleted
  2026-12-24): Edison does spec-compliance review and live verification;
  Michael pastes the PR/issue link to trigger a test pass.
Deliverable:
Context: (link the brief / Space / thread)
Done when:
Review gate: (PR / Michael approves in thread / none)
```

### Board shape

One project board per repo, set up by Edison during the planning pass with
Michael; Devin reviews the plan, then builds against the board.
Columns: `Backlog` → `Ready` (brief complete, owner named) → `In progress` →
`Review` (PR or Michael's approval) → `Done`. A task is only "Ready" when it
names its owner (Devin / Edison / Michael) and its done-when.

## Identity notes (why tagging Devin works)

- Edison acts **as Michael** on GitHub (@mtliendo) — there is no separate
  Edison bot identity there. Every Edison write asks for Michael's fresh
  approval first; reads are quiet. Where provenance matters, Edison signs
  "— via Edison."
- Tagging Devin: the Devin GitHub App (devin-ai-integration) is installed on
  Michael's personal repos and the focusOtter org (verified Dec 24, 2026). A
  mention alone does NOT wake a Devin session — except in focusOtter/content,
  where a Devin automation (set up Dec 24, 2026) starts a session when Devin
  is mentioned in a new issue or issue comment. Everywhere else, Michael
  prompts a Devin session to check the repo. Either way, the issue must carry
  its "Route to" line (above) naming the owning Devin bot.
- The only place Edison has his own identity is Muse Mail (focusotter@muse.ai).
