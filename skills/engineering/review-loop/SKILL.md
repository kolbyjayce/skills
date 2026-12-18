---
name: review-loop
description: Run iterative cold code-review and fix rounds until independent reviewers sign off or a convergence rule halts.
argument-hint: "<fixed-point> [max-rounds=4]"
disable-model-invocation: true
---

Run an autonomous **review -> fix -> verify -> re-review** loop on changes since a fixed point until cold reviewers sign off or a guardrail halts.

**Autonomy rule:** Execute implementation fixes end-to-end without pausing. Interrupt the user **only** when a genuine human decision, out-of-scope structural tradeoff, re-raised waiver, or convergence halt requires input. Whenever user decisions are required, invoke the `grilling` skill (call the Skill tool with `"grilling"`, or read `skills/productivity/grilling/SKILL.md`) to pose the frontier decisions cleanly with recommended answers.

Use [scripts/loop-state.sh](scripts/loop-state.sh) (`LOOP_STATE`) for snapshots, file inventories, stage diffs, and origin checks so git mechanics stay deterministic and low-context.

## Setup (once, before Round 1)

1. **Initialize state and inspect scope.** Run `bash <skill-dir>/scripts/loop-state.sh init <fixed-point>` and save `STATE_DIR`. Locate the originating spec using `code-review`'s order (commit issue refs -> user path -> `docs/` / `specs/` / `.scratch/` -> ask user).
   - **PR size check:** If the diff bundles multiple independent high-risk changes that make autonomous fixing unsafe, invoke `grilling` to ask whether to split first or review as-is. Otherwise proceed autonomously.
2. **Verify deterministic checks.** Discover test, typecheck, and lint commands (`package.json`, `Makefile`, `pyproject.toml`, CI workflow) and run them once; fix obvious build/test failures before spending Round 1.
3. **Build the Rule List (proportional to risk).** For diffs touching state, money/data integrity, auth, concurrency, or multi-file logic, write down the few invariants that must always hold (from spec, repo docs, and the diff) and search the codebase — **including outside the diff** — for every site that could break each rule. Keep to 1–3 bullets or skip for trivial/docs/cosmetic diffs.
   - **Cold invariant:** Include only rules and candidate sites — never earlier findings, fixes, or waivers. Update it only when a user decision or a missed-earlier bug reveals a new rule or site.
4. **Initialize loop state.**
   - `max_rounds`: `4` unless specified.
   - **Finding Ledger**: `(round, axis, impact, origin, file/symbol, rule, status)`.
   - **Waiver Ledger**: non-blocking judgement calls intentionally skipped, each with a 1-line evidence-backed rationale.

## Loop (Rounds `1..max_rounds`)

### 1. Cold review and coverage closure

Invoke `code-review` (Skill tool `"code-review"`, or read `skills/engineering/code-review/SKILL.md`) against the **cumulative diff since `<fixed-point>`** — passing the Rule List (if any) to **Spec** and **Correctness** as a floor, not a ceiling.

- **Cold independence:** Every review subagent starts with a **fresh context window** and receives only the cumulative diff, commit list, spec, standards sources, checklists, and Rule List. Pass no fixer history or Waiver Ledger.
- **Axis schedule:** Round 1 runs all three axes (`Standards`, `Spec`, `Correctness`). Round 2+ runs `Correctness` + `Spec` only; re-run `Standards` in a later round only if `snapshot` shows substantial new code since the last Standards run.
- **Close coverage gaps:** Compare reviewer `Coverage` reports against `loop-state.sh files "$STATE_DIR"` and the Rule List. If any production file or rule-list entry is `unchecked`, run **at most one** targeted cold follow-up pass covering only the unchecked items. A round cannot sign off with unchecked production files or rule-list entries.
- If the user asked for cross-model sign-off and the harness supports delegating to a second model, run the final verification review on that second model.

### 2. Classify by impact and check origin

Classify every finding by actual impact rather than the reviewer's label:

- **Hard blocking (unwaivable by agent):** wrong money/calculations, wrong/corrupted data, security vulnerability, or broken spec requirement. Only the user can accept or waive one.
- **Normal blocking:** other functional bugs, regressions, or hard documented repo-standard breaches affecting behavior or maintainability.
- **Non-blocking:** wording, comments, naming, and baseline Fowler smells. Fix low-risk ones in Round 1 or record in the Waiver Ledger — never block sign-off on them.
- **User decision (not a blocking bug):** scope questions, ambiguous/contradictory spec, or any previously waived/deferred finding that a cold reviewer raises again.

**Origin check (Round 2+):** For every blocking finding, run `loop-state.sh origin "$STATE_DIR" <file> [line]` and record `missed-earlier` (already present at `baseline`) or `caused-by-fix` (introduced or altered during the loop). Verify from the baseline snapshot rather than guessing.

Record each finding's fingerprint `(axis, file/symbol, rule)` in the Finding Ledger.

### 3. Check sign-off

**Signed off** when all four hold:
1. **Zero blocking findings** and zero unresolved user decisions.
2. **Full coverage:** every production file in the diff and every Rule List entry is `checked`, and every Rule List entry is covered by a test where practical.
3. **Deterministic checks green** on the exact current working tree.
4. **All non-blocking items accounted for** (fixed or recorded in the Waiver Ledger).

When signed off, run `loop-state.sh cleanup "$STATE_DIR"` and proceed to **Receipt**.

### 4. Check decisions and convergence guardrails

Evaluate in order before editing code:

- **Pending user decisions** (scope question, re-raised waiver, or hard-blocking bug requiring an out-of-scope tradeoff): invoke `grilling` to settle the frontier, update the Rule List if a decision establishes an invariant, and continue (or halt if the user chooses to stop).
- **Round cap reached** (`round >= max_rounds`): halt and escalate.
- **Oscillation** (any previously fixed fingerprint reappears): halt and diagnose.
- **Origin-aware stagnation (Round 2+):** Compute `R_round = (caused-by-fix blocking) + (repeat-fingerprint blocking)`.
  - **Mostly `missed-earlier`:** widen the Rule List with the newly exposed invariant/sites before the next round (do not halt for stagnation).
  - **Mostly `caused-by-fix`, or `R_round >= R_{round-1}` (with `R_round > 0`):** stop patching and follow [references/REPEAT-DIAGNOSIS.md](references/REPEAT-DIAGNOSIS.md) to examine the design.
- **Repeat finding** (same fingerprint in 2 consecutive rounds): follow [references/REPEAT-DIAGNOSIS.md](references/REPEAT-DIAGNOSIS.md) before touching code.

### 5. Fix the class, not the case, and verify

Keep edits **uncommitted** by default (commit only if the user explicitly asks).

- **For every blocking finding:**
  1. Name the underlying rule/invariant it breaks.
  2. Search the codebase for every peer site with the same mistake and fix the whole class together (if fixing the class requires an out-of-scope refactor, escalate via `grilling`).
  3. Add a test for the rule that **fails before the fix** and passes after (where practical).
- **Round 1:** fix all blocking findings plus clear, low-risk non-blocking improvements; waive skipped non-blocking items in the Waiver Ledger.
- **Round 2+:** fix only blocking findings and regressions; add new non-blocking items to the Waiver Ledger.
- **Hard verification gate:** run deterministic checks until green, then record a stage snapshot with `loop-state.sh snapshot "$STATE_DIR" "round-${round}"` before starting `round + 1`. Never start a review round on red checks.

Return to step 1 for `round + 1`.

## Receipt

Run `loop-state.sh cleanup "$STATE_DIR"` if still present, then format the final output in chat using [references/RECEIPT-TEMPLATE.md](references/RECEIPT-TEMPLATE.md). Do not write files into the repo unless the user asks.
