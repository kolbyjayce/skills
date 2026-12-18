# Skills

Personal provider-agnostic [Agent Skills](https://agentskills.io) repository — compatible with Claude Code, OpenAI Codex, Cursor, Gemini CLI, GitHub Copilot, OpenCode, Antigravity, and `npx skills`.

Built around small, composable, editable skills, plus bot manifests that bind those skills into a fleet. Generic on purpose: fill org-specific values in a private config, not in this public tree.

## Structure

```text
skills/
├── engineering/          # Software engineering workflows (15 skills)
├── product/              # Bets, journeys, prototypes, research, revenue (6)
├── operations/           # Routing, bot design, voice, routine audits (4)
├── personal/             # Siloed personal workflows (1)
└── productivity/         # Cross-cutting workflow primitives (4)
bots/                     # Composable bot manifests (not skills)
fleet/                    # Rebuild guide and private-config example
scripts/
├── validate-skills.mjs   # Zero-dependency validator (frontmatter, parity, uniqueness)
└── link-skills.sh        # Local symlink helper for agent harnesses
```

`bots/` and `fleet/` sit outside `skills/` so the validator and the linker ignore them. One agent can load a single skill, or every skill listed on a manifest, and act as that bot. See [bots/README.md](./bots/README.md) and [fleet/bootstrap.md](./fleet/bootstrap.md).

## Skill Catalog

Skills are grouped by invocation type:
- **User-invoked**: triggered only when you call it explicitly (`disable-model-invocation: true`). Zero always-on context cost.
- **Model-invoked**: triggered automatically by the agent when relevant, or called by you or another skill.

### Engineering

**User-invoked**
- **[grill-with-docs](./skills/engineering/grill-with-docs/SKILL.md)** — Relentless design-tree interview that also updates `GLOSSARY.md` and ADRs inline.
- **[improve-codebase-architecture](./skills/engineering/improve-codebase-architecture/SKILL.md)** — Survey a codebase for deep-module opportunities, generate a visual HTML report, and grill through the one you pick.
- **[review-loop](./skills/engineering/review-loop/SKILL.md)** — Autonomous cold code-review and class-fix loop with invariant rule lists, coverage checks, finding-origin tracking, and a sign-off validation receipt.

**Model-invoked**
- **[code-review](./skills/engineering/code-review/SKILL.md)** — Three-axis review of changes since a fixed point (**Standards** + **Spec** + **Correctness**), run in parallel subagents with fresh context windows and coverage reports.
- **[codebase-design](./skills/engineering/codebase-design/SKILL.md)** — Shared vocabulary and principles for designing deep modules, clean seams, and testable interfaces.
- **[diagnosing-bugs](./skills/engineering/diagnosing-bugs/SKILL.md)** — Disciplined debugging loop: tight red repro -> minimize -> hypothesize -> instrument -> fix -> regression test.
- **[domain-modeling](./skills/engineering/domain-modeling/SKILL.md)** — Build and sharpen ubiquitous domain language in `GLOSSARY.md` and architectural decisions in `docs/adr/`.
- **[eng-lead](./skills/engineering/eng-lead/SKILL.md)** — Route engineering work, hold the merge gate, apply the overnight notify-only rule, and delegate durable local setup.
- **[founding-engineer](./skills/engineering/founding-engineer/SKILL.md)** — Implement features, fixes, refactors, and durable local setup. Pull requests only.
- **[nightly-audit](./skills/engineering/nightly-audit/SKILL.md)** — Weeknight audit that skips an unchanged default branch, explores once, and opens at most one unmerged fix.
- **[pr](./skills/engineering/pr/SKILL.md)** — High-signal pull request body format: smallest visual summary, before/after evidence, and merge danger (door type + blast radius).
- **[prototype](./skills/engineering/prototype/SKILL.md)** — Build throwaway single-file HTML logic prototypes or toggleable UI variations to answer design questions fast.
- **[research](./skills/engineering/research/SKILL.md)** — Delegate primary-source research to a fresh-context background agent and capture cited Markdown notes.
- **[safe-patcher](./skills/engineering/safe-patcher/SKILL.md)** — Small known-safe fixes and diagnosis playbooks. Observation mode until a human unlocks changes.
- **[tdd](./skills/engineering/tdd/SKILL.md)** — Vertical-slice red-green-refactor workflow at pre-agreed seams, guarding against brittle or tautological tests.

### Product

**Model-invoked**
- **[product-lead](./skills/product/product-lead/SKILL.md)** — Frame a bet, cut scope, and coordinate coverage, signal, research, prototypes, and revenue.
- **[journey-cartographer](./skills/product/journey-cartographer/SKILL.md)** — Map user journeys into a ledger with draft, runnable, and verified states. Money paths first.
- **[ui-prototyper](./skills/product/ui-prototyper/SKILL.md)** — Turn a rough idea or feedback into a mock, flow, or UI sketch. Never merges.
- **[competitor-intelligence](./skills/product/competitor-intelligence/SKILL.md)** — Passive read-only monitoring and a counterpositioning pulse.
- **[community-signal-miner](./skills/product/community-signal-miner/SKILL.md)** — Read-only mining of named communities into a signal ledger and a periodic digest.
- **[revenue-strategist](./skills/product/revenue-strategist/SKILL.md)** — Pricing, scenarios, and a path to profit, traced to an Assumptions tab.

### Operations

**Model-invoked**
- **[fleet-router](./skills/operations/fleet-router/SKILL.md)** — Clarify once and route to a single lead. Honor a direct mention. Respect silos.
- **[bot-designer](./skills/operations/bot-designer/SKILL.md)** — Design a tight single-job bot with an explicit voice, anti-jobs, and a verified-work bar for coding roles.
- **[founder-voice](./skills/operations/founder-voice/SKILL.md)** — Learn a founder's writing voice and draft in it. Drafts only until a specific send is unlocked.
- **[routine-healthcheck](./skills/operations/routine-healthcheck/SKILL.md)** — Audit recurring schedules for token and compute waste. Quiet when nothing is verified.

### Personal

**Model-invoked**
- **[meal-planner](./skills/personal/meal-planner/SKILL.md)** — Weekly meals, a four-tab spreadsheet, and a grocery pickup cart that stops before checkout.

### Productivity

**User-invoked**
- **[grill-me](./skills/productivity/grill-me/SKILL.md)** — Relentless design-tree interview to sharpen a plan or design before building.
- **[handoff](./skills/productivity/handoff/SKILL.md)** — Compact the current conversation into a dated handoff document for a fresh agent session.

**Model-invoked**
- **[grilling](./skills/productivity/grilling/SKILL.md)** — Reusable round-by-round interview primitive behind `grill-me`, `grill-with-docs`, and future planning/product/marketing workflows.
- **[writing-for-agents](./skills/productivity/writing-for-agents/SKILL.md)** — Reference for authoring and pruning `SKILL.md`, `AGENTS.md`, and pointer-driven agent documentation.

## Installation & Local Usage

### Via `skills` CLI (any supported agent)

```bash
npx skills@latest add kolbyjayce/skills
```

### Local Development (Symlinks)

Keep local harnesses synced directly to this working copy so edits take effect immediately:

```bash
# Preview what will be linked
./scripts/link-skills.sh --dry-run

# Link into ~/.agents/skills (Codex, Gemini CLI, Antigravity, etc.)
./scripts/link-skills.sh

# Link into both ~/.agents/skills and ~/.claude/skills
./scripts/link-skills.sh --all
```

## Validation

Validate frontmatter syntax, naming conventions, global uniqueness, and `SKILL.md` <-> `agents/openai.yaml` invocation parity:

```bash
node scripts/validate-skills.mjs
```

## Attribution

Initial engineering and productivity skills are adapted from [mattpocock/skills](https://github.com/mattpocock/skills) (MIT), with PR visual formats originally credited to [Dex Horthy's `show-me`](https://github.com/humanlayer/skills). See individual `SKILL.md` metadata and `CREDITS.md` files for details.
