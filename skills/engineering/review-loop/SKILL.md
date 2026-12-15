---
name: review-loop
description: Run iterative cold code-review and fix rounds until independent reviewers sign off or a convergence rule halts.
argument-hint: "<fixed-point> [max-rounds=4]"
disable-model-invocation: true
---

Run an autonomous **review -> fix -> verify -> re-review** loop on changes since a fixed point until an independent reviewer signs off or a convergence guardrail halts execution for human intervention.

## Setup (once, before Round 1)

1. **Pin the fixed point and spec.** Confirm `<fixed-point>` resolves (`git rev-parse <fixed-point>`) and the cumulative diff (`git diff --merge-base <fixed-point>` plus untracked files) is non-empty. Locate the originating spec using the same order as `code-review` (commit issue refs -> user path -> `docs/` / `specs/` / `.scratch/` -> ask user).
2. **Identify deterministic verification commands.** Check the repo's scripts/config (`package.json`, `Makefile`, `pyproject.toml`, CI workflow, etc.) for test, typecheck, and lint commands. Run them once before Round 1 if they haven't been verified yet; fix obvious build/test failures before spending a review round.
3. **Initialize loop state.**
   - `max_rounds`: `4` unless the user specified another number.
   - **Finding Ledger**: tracks `(round, axis, severity, file/symbol, rule/smell, status)` across rounds so stagnation, oscillation, and repeats are detected mechanically.
   - **Waiver Ledger**: tracks judgement calls intentionally not changed, each with a 1-line evidence-backed rationale.

## Loop (Rounds `1..max_rounds`)

### 1. Cold review
Run the `code-review` skill (call the Skill tool with `"code-review"`, or read `skills/engineering/code-review/SKILL.md`) against the **cumulative diff since `<fixed-point>`** (never just the latest patch).

- **Cold independence:** every review subagent starts with a **fresh context window** and receives **only** the cumulative diff, commit list, spec, standards sources, and smell baseline. Pass no fixer conversation history and no Waiver Ledger to the reviewer.
- If the user asked for cross-model sign-off and the harness supports delegating to a second model, run the final verification review on that second model.

### 2. Reconcile and classify findings
Partition the reviewer's report into two buckets:

- **Blocking:** every **Spec** finding (missing requirement, wrong behavior, scope creep) and every documented repo **Standard** violation.
- **Judgement call:** baseline Fowler code smells and non-blocking style suggestions.

Reconcile against the **Waiver Ledger**:
- If a cold reviewer raises a **judgement call** already recorded in the Waiver Ledger, keep it waived without re-fixing.
- If a cold reviewer escalates a previously waived item into a **blocking** violation or identifies a concrete new bug/regression, un-waive it and treat it as **blocking**.

Record every finding's fingerprint `(axis, file/symbol, rule/smell)` in the Finding Ledger.

### 3. Check sign-off
**Signed off** when all three hold:
1. **Zero blocking findings** across both axes.
2. **Deterministic checks green** (tests, typecheck, lint) on the exact current working tree.
3. **All judgement calls accounted for** (fixed in Round 1 or explicitly recorded in the Waiver Ledger).

When signed off, exit the loop and proceed to **Receipt**.

### 4. Check convergence and repeat guardrails
Before editing any code, evaluate in order:

- **Round cap reached** (`round >= max_rounds`): halt and escalate.
- **Stagnation** (`round >= 2` and blocking count `B_round >= B_{round-1}`): halt and escalate.
- **Oscillation** (any finding fingerprint marked fixed in an earlier round reappears): halt immediately and diagnose the conflict.
- **Repeat finding** (the same fingerprint appears in 2 consecutive rounds): **do not apply another quick patch.** Read [references/REPEAT-DIAGNOSIS.md](references/REPEAT-DIAGNOSIS.md) and follow its root-cause protocol before touching code.

### 5. Fix and verify
Keep edits **uncommitted** by default (commit only if the user explicitly asks).

- **Round 1:** fix all **blocking** findings plus clear, low-risk **judgement calls**. Record any intentionally skipped judgement call in the Waiver Ledger with a 1-line rationale.
- **Round 2+:** fix **only blocking findings and regressions** introduced by earlier rounds. Add any new non-blocking smells to the Waiver Ledger rather than chasing nitpicks.
- **Hard verification gate:** run the repo's deterministic checks (tests, typecheck, lint) after the edits. If any check fails, fix it before starting the next review round. Never trigger a review round on red checks.

Return to step 1 for `round + 1`.

## Receipt

Format the final output in chat using [references/RECEIPT-TEMPLATE.md](references/RECEIPT-TEMPLATE.md). Do not write files into the repo unless the user asks. The receipt must state the outcome (`SIGNED OFF` or `HALTED`), rounds run, final check results, round-by-round progression, and every waived judgement call (or exact escalation questions if halted).
