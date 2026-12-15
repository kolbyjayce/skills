# Validation Receipt Template

Print this receipt in chat when `review-loop` finishes. Keep it concise so it can be pasted directly into a PR description (or handed to the `pr` skill).

## Signed Off

```markdown
## Validation Receipt

- **Status:** SIGNED OFF (`<rounds_run> / <max_rounds>` cold review rounds)
- **Fixed point:** `<fixed-point>` (`<short-sha>`)
- **Spec source:** `<issue/file path or "none">`
- **Checks (post-final edit):** `<test/typecheck/lint commands — all green>`

### Review Rounds
- **Round 1:** `<B1>` blocking, `<J1>` judgement calls — `<1-line summary of fixes>`
- **Round 2:** `0` blocking, `<J2>` judgement calls — signed off

### Waived Judgement Calls
- None *(or bullet list: `file:symbol` — `<smell/note>`: `<1-line rationale>`)*
```

## Halted / Escalated

```markdown
## Validation Receipt

- **Status:** HALTED on Round `<round> / <max_rounds>` — `<reason: max rounds | stagnation | oscillation | ambiguous spec | out-of-scope structural tension>`
- **Fixed point:** `<fixed-point>` (`<short-sha>`)
- **Spec source:** `<issue/file path or "none">`
- **Checks (current state):** `<pass/fail summary>`

### Unresolved Blocking Findings
- `<axis>` — `<file/symbol>`: `<exact finding + quoted spec/standard line>`

### What Was Tried
- **Round 1:** `<summary>`
- **Round 2:** `<summary>`

### Decision Needed From Human
1. `<concrete question with recommended option>`

### Waived Judgement Calls
- None *(or bullet list)*
```
