# Repeat-Issue Diagnosis Protocol

Consult this file whenever:
- the **same finding fingerprint** `(axis, file/symbol, rule)` appears in 2 consecutive rounds,
- a previously fixed finding reappears (**oscillation**), or
- Round 2+ blocking findings are **mostly `caused-by-fix`** (or `R_round >= R_{round-1}` with `R_round > 0`).

A repeat or fix-caused cluster means local patching is failing. Classify the root cause into one bucket below before editing code:

## 1. Shallow fix or hidden bug

**Tell:** a bug, edge case, or peer callsite still breaks the same rule despite an attempted fix.

**Action:**
1. Invoke `diagnosing-bugs` (Skill tool `"diagnosing-bugs"`, or read `skills/engineering/diagnosing-bugs/SKILL.md`).
2. Sweep every sibling site governed by the same rule and write a tight failing-first test for the rule.
3. Verify the test goes red -> green across the class of bug, then continue the loop.

## 2. Structural or design tension

**Tell:** fixes keep introducing regressions (`caused-by-fix`), or two rules pull against each other across shallow seams.

**Action:**
1. Invoke `codebase-design` (Skill tool `"codebase-design"`, or read `skills/engineering/codebase-design/SKILL.md`) to evaluate whether the underlying module seam is wrong.
2. If deepening or moving the seam stays cleanly within the PR's scope, make that structural fix once and re-verify.
3. If fixing the root seam requires a broader refactor outside the PR's scope, **halt and invoke `grilling`** to put the tradeoff options to the user.

## 3. Ambiguous or contradictory spec

**Tell:** reviewer and fixer reasonably interpret a requirement differently, or two requirements conflict.

**Action:**
- **Pause and invoke `grilling`** with the conflicting/ambiguous spec lines, both interpretations, and a recommended resolution. Update the Rule List once the user decides.

## 4. Non-blocking tradeoff or false positive

**Tell:** the finding is a **non-blocking** judgement call (wording, naming, baseline smell) or misapplied heuristic justified by a documented standard or deliberate constraint.

**Action:**
- Never waive a failing automated check or a **hard-blocking** issue (wrong money/data, security hole, broken spec requirement) — only the user can accept one.
- Record non-blocking waivers in the **Waiver Ledger**: `(fingerprint, cited standard or constraint, 1-line rationale)`.
- If a later cold review raises a previously waived item again, route it to the user via `grilling` instead of silently re-waiving.
