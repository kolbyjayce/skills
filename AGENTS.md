# AGENTS.md

Provider-agnostic Agent Skills repository following the [Agent Skills](https://agentskills.io) specification.

## Layout

Skills live in domain buckets under `skills/<domain>/<skill-name>/`:

- `skills/engineering/` — software engineering workflows
- `skills/product/` — product framing, journeys, research, and revenue
- `skills/operations/` — fleet routing, bot design, voice, and routine audits
- `skills/personal/` — personal workflows that stay siloed from company work
- `skills/productivity/` — cross-cutting workflow primitives (usable across domains)

Future domain buckets (`marketing/`) follow the same layout.

Composable bot manifests live in `bots/`. The rebuild guide and the private-config example live in `fleet/`. Those directories are not skills. `scripts/validate-skills.mjs` and `scripts/link-skills.sh` ignore them.

Skill names must be **globally unique across all buckets** because agent harnesses install skills into a flat namespace (e.g., `~/.agents/skills/<skill-name>`).

Every skill folder contains:

- `SKILL.md` — required frontmatter (`name`, `description`) and instructions
- `agents/openai.yaml` — Codex/OpenAI picker metadata and invocation policy
- Optional `references/`, `scripts/`, `assets/` for progressive disclosure

## Invocation Rules

Every skill is either **model-invoked** or **user-invoked**:

- **Model-invoked** (default): reachable autonomously by the agent or directly by the user. Omit `disable-model-invocation` in `SKILL.md` and omit `policy` in `agents/openai.yaml`. Write `description` as a trigger pointer ("Use when...").
- **User-invoked**: reachable only when the user invokes it explicitly. Set `disable-model-invocation: true` in `SKILL.md` **and** `policy.allow_implicit_invocation: false` in `agents/openai.yaml`. Write `description` as a one-line human summary with trigger lists stripped.

Keep `SKILL.md` and `agents/openai.yaml` in sync. Only model-invoked skills may be called by other skills.

## Provider-Agnostic Conventions

- Keep instructions harness-neutral: avoid hard-coding provider-specific slash prefixes, proprietary hook paths, or single-vendor tool names without a plain fallback.
- When a skill dispatches subagents, state explicitly to start each subagent with a **fresh context window** (some harnesses fork parent context by default).
- Use progressive disclosure: keep `SKILL.md` concise and move branch-specific reference material into `references/` or deterministic logic into `scripts/`.
- Preserve upstream attribution in `metadata.upstream` / `CREDITS.md` when adapting external skills.

## Maintenance

When adding, renaming, or removing a skill:

1. Update the bucket's `skills/<domain>/README.md` and the top-level `README.md`.
2. Run `node scripts/validate-skills.mjs` and ensure it exits `0`.
