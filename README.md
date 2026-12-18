# Skills

Personal provider-agnostic [Agent Skills](https://agentskills.io) repository — compatible with Claude Code, OpenAI Codex, Cursor, Gemini CLI, GitHub Copilot, OpenCode, Antigravity, and `npx skills`.

Built around small, composable, editable skills. Starting with core engineering workflows and structured to grow into `product/`, `marketing/`, and `operations/` over time.

## Structure

```text
skills/
├── engineering/          # Software engineering workflows (11 skills)
└── productivity/         # Cross-cutting workflow primitives (4 skills)
scripts/
├── validate-skills.mjs   # Zero-dependency validator (frontmatter, parity, uniqueness)
└── link-skills.sh        # Local symlink helper for agent harnesses
```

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
- **[pr](./skills/engineering/pr/SKILL.md)** — High-signal pull request body format: smallest visual summary, before/after evidence, and merge danger (door type + blast radius).
- **[prototype](./skills/engineering/prototype/SKILL.md)** — Build throwaway single-file HTML logic prototypes or toggleable UI variations to answer design questions fast.
- **[research](./skills/engineering/research/SKILL.md)** — Delegate primary-source research to a fresh-context background agent and capture cited Markdown notes.
- **[tdd](./skills/engineering/tdd/SKILL.md)** — Vertical-slice red-green-refactor workflow at pre-agreed seams, guarding against brittle or tautological tests.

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
