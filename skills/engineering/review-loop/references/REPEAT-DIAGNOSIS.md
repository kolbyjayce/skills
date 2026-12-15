# Repeat-Issue Diagnosis Protocol

Consult this file whenever the **same finding fingerprint** `(axis, file/symbol, rule/smell)` appears in 2 consecutive rounds, or a previously fixed finding reappears (**oscillation**).

A repeat finding means a local patch is not enough. Classify the root cause into exactly one bucket below before taking action:

## 1. Shallow fix or hidden bug

**Tell:** the reviewer points out that a bug, edge case, or behavior gap still exists despite an attempted fix.

**Action:**
1. Invoke the `diagnosing-bugs` skill (call the Skill tool with `"diagnosing-bugs"`, or read `skills/engineering/diagnosing-bugs/SKILL.md`).
2. Build a tight failing reproduction test for the exact finding before editing implementation code.
3. Verify the test goes red -> green, then continue the loop.

## 2. Structural or design tension

**Tell:** two rules or smells pull in opposite directions (for example, eliminating duplication creates speculative generality, or fixing Feature Envy triggers Shotgun Surgery across shallow modules).

**Action:**
1. Invoke the `codebase-design` skill (call the Skill tool with `"codebase-design"`, or read `skills/engineering/codebase-design/SKILL.md`) to check whether the underlying module seam is wrong.
2. If deepening or moving the seam stays cleanly within the PR's scope, make that structural fix once and re-verify.
3. If fixing the root seam requires a broader refactor outside the PR's scope, **halt and escalate** to the user with the concrete tradeoff options.

## 3. Ambiguous or contradictory spec

**Tell:** the reviewer and fixer reasonably interpret a requirement differently, or two requirements conflict.

**Action:**
- **Halt immediately and escalate to the user.**
- Quote the exact conflicting or ambiguous spec lines, state both interpretations, and recommend a resolution. Do not guess through another round.

## 4. False positive or intentional tradeoff

**Tell:** the finding is a **judgement call** (baseline smell) or misapplied heuristic where a documented repo standard, external API contract, or deliberate constraint justifies the current code.

**Action:**
- Never waive a failing automated check or an unfulfilled hard spec requirement.
- Record an explicit entry in the **Waiver Ledger**: `(fingerprint, cited standard or concrete constraint, 1-line rationale)`.
- Every waived item must appear verbatim in the final **Validation Receipt** so the human reviewer can accept or overturn it at a glance.
