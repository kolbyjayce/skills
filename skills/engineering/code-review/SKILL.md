---
name: code-review
description: "Review changes since a fixed point (commit, branch, tag, or merge-base) along three axes: Standards (documented repo conventions + smell baseline), Spec (requirements and scope), and Correctness (adversarial behavioral tracing with concrete failure scenarios). Runs axes in parallel fresh-context subagents and reports them side by side with coverage. Use when the user wants to review a branch, a PR, work-in-progress changes, or asks to \"review since X\"."
metadata:
  upstream: "https://github.com/mattpocock/skills/tree/main/skills/engineering/code-review"
---

Three-axis review of changes since a fixed point:

- **Standards**: does the code conform to documented repo standards and avoid baseline smells?
- **Spec**: does the code faithfully implement the originating issue / spec without missing pieces or scope creep?
- **Correctness**: does the code behave right under edge-case ordering, concurrency, external callers, and base-version comparisons?

Run active axes as **parallel subagents**, each with a **fresh context window**, then aggregate their reports without cross-axis reranking. A caller (such as `review-loop`) may request a subset of axes (e.g., `Correctness + Spec`) or supply a **rule list** of invariants and candidate sites.

## Process

### 1. Pin the fixed point

Use the fixed point the user or caller supplied (`main`, SHA, tag, `HEAD~5`, etc.); ask if omitted.

Confirm `git rev-parse --verify <fixed-point>` succeeds and that the cumulative diff (`git diff --merge-base <fixed-point>` plus `git ls-files --others --exclude-standard`) is non-empty. Capture commits with `git log <fixed-point>..HEAD --oneline`. Fail here on a bad ref or empty diff rather than inside parallel subagents.

### 2. Gather inputs

- **Spec source** (in order): (1) issue refs in commits fetched via the repo's tracker CLI/workflow, (2) user-supplied path, (3) matching file in `docs/`, `specs/`, or `.scratch/`, (4) ask the user. If none exists, skip the **Spec** axis and note it in the report.
- **Standards sources**: search the repo for documented coding-standard files (`CODING_STANDARDS.md`, `CONTRIBUTING.md`, design/style guides). Read [references/SMELL-BASELINE.md](references/SMELL-BASELINE.md) to inline into the Standards prompt.
- **Correctness checklist**: read [references/CORRECTNESS-CHECKLIST.md](references/CORRECTNESS-CHECKLIST.md) to inline into the Correctness prompt.
- **Rule list (optional)**: if supplied by the caller, pass it verbatim to **Spec** and **Correctness** as a **floor, not a ceiling** (every entry must be checked, and reviewers still report unlisted issues).

### 3. Spawn active axes in parallel

Launch all active axis subagents together, each in a **fresh context window**. Inline the reference checklists into the prompts so sandboxed subagents do not need filesystem access to this skill directory.

Include these **universal reviewer rules** in every subagent prompt:

- Report **every** finding you identify — apply no length cap and no "top N" truncation.
- End with a `### Coverage` section classifying every file in the diff (and every rule-list entry, if given) as `checked`, `n/a` (generated/lockfile/non-prod), or `unchecked` (with reason). "No defect found" counts **only** for items marked `checked`.
- Leave the working tree unmodified. Trace statically by default; if your harness allows read-only shell commands without touching the working tree, you may run existing tests or a `/tmp` scratch check to prove a high-stakes bug.

Axis-specific briefs (each also receives the diff commands and commit list):

- **Standards**: include repo standards files + full [references/SMELL-BASELINE.md](references/SMELL-BASELINE.md). Brief: report per file/hunk (a) every documented-standard breach citing file + rule, and (b) every baseline smell with quoted hunk. Label documented breaches separately from judgement-call smells; repo overrides baseline; skip tooling-enforced rules.
- **Spec**: include spec path/contents + rule list (if given). Brief: report (a) missing or partial requirements, (b) unrequested behavior (scope creep), and (c) implemented requirements whose behavior looks wrong. Quote the spec line for each finding and verify every rule-list entry.
- **Correctness**: include full [references/CORRECTNESS-CHECKLIST.md](references/CORRECTNESS-CHECKLIST.md) + rule list (if given). Brief: trace runtime behavior end-to-end — including callers, readers, and writers outside the diff and comparisons against the merge-base version. Give every finding a concrete failure scenario (`state + steps -> wrong result`), verify every rule-list entry, and note any missing invariant or site you uncover.

### 4. Aggregate

Present each active report under `## Standards`, `## Spec`, and `## Correctness`, verbatim or lightly cleaned. Preserve axis separation — keep findings grouped by axis rather than merged into one ranked list.

Add a `## Coverage Summary` stating checked counts per axis and explicitly listing any **unchecked** production files or rule-list entries.

End with a one-line summary: total findings per axis and the worst issue *within each axis* (if any).

## Why three axes

A change can pass two axes and fail the third:

- Clean code that matches the spec on the happy path but deadlocks under concurrent requests or breaks an external reader → **Standards pass, Spec pass, Correctness fail.**
- Bug-free, idiomatic code that omits a requirement or adds unrequested behavior → **Standards pass, Correctness pass, Spec fail.**
- Correct, spec-faithful code that breaks project conventions → **Spec pass, Correctness pass, Standards fail.**

Separating the three axes stops style noise, requirement checklists, and deep behavioral tracing from crowding each other out.
