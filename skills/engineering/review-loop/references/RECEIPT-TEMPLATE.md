# Validation Receipt Template

Print this receipt in chat when `review-loop` finishes. Keep it concise so it can be pasted directly into a PR description (or handed to the `pr` skill).

## Signed Off

```markdown
## Validation Receipt

- **Status:** SIGNED OFF (`<rounds_run> / <max_rounds>` cold review rounds)
- **Fixed point:** `<fixed-point>` (`<short-sha>`)
- **Spec source:** `<issue/file path or "none">`
- **Checks (post-final edit):** `<test/typecheck/lint commands — all green>`
- **Coverage:** `<checked>/<total> prod files checked; <checked>/<total> rules checked; unchecked: none`

### Rule List
- `<invariant>` — checked (`tested: yes | n/a — <brief reason>`) *(or "None — trivial diff")*

### Review Rounds
- **Round 1** (`Standards, Spec, Correctness`): `<B1>` blocking, `<N1>` non-blocking — `<1-line summary of class fixes>`
- **Round 2** (`Correctness, Spec`): `0` blocking (`0` missed earlier, `0` caused by fix), `<N2>` non-blocking — signed off

### Waived Non-Blocking Items
- None *(or bullet list: `file:symbol` — `<smell/note>`: `<1-line rationale>`)*
```

## Halted / Escalated

```markdown
## Validation Receipt

- **Status:** HALTED on Round `<round> / <max_rounds>` — `<reason: max rounds | stagnation | oscillation | ambiguous spec | out-of-scope structural tension | coverage gap>`
- **Fixed point:** `<fixed-point>` (`<short-sha>`)
- **Spec source:** `<issue/file path or "none">`
- **Checks (current state):** `<pass/fail summary>`
- **Coverage:** `<checked>/<total> prod files checked; unchecked: <list or none>`

### Rule List
- `<invariant>` — `<checked | unchecked>` (`tested: yes | no | n/a`)

### Unresolved Blocking Findings
- `<axis>` [`<missed-earlier | caused-by-fix | round-1>`] — `<file/symbol>`: `<exact finding + rule/spec line>`

### What Was Tried
- **Round 1:** `<summary>`
- **Round 2:** `<summary + origin breakdown>`

### Decisions Needed From Human
*(Pose via the `grilling` skill format: numbered frontier questions with recommended answers.)*

### Waived Non-Blocking Items
- None *(or bullet list)*
```
