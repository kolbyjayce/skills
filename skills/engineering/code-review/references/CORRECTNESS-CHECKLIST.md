# Correctness Checklist

Adversarial behavioral checks for the **Correctness** axis. Trace execution end-to-end across the diff and its surrounding codebase rather than reading hunks in isolation.

Check every category that applies to the change:

- **Ordering, time, and state transitions**: actions arriving in a different order, on a different day/timezone, across cutoff boundaries, or backdated/retroactive edits after downstream work already happened.
- **Concurrency, retries, and idempotency**: duplicate requests, page reloads, background retries, and two actors mutating related state at once (including lock acquisition order and deadlock risk).
- **External readers and writers**: every other caller, query, export, job, or mutation touching the same tables, records, or invariants — **including files outside the diff**.
- **Regressions against base**: behaviors that worked before `<fixed-point>` (inspect with `git show <merge-base>:<file>`) that are now narrowed, skipped, or broken.
- **Untrusted inputs and trust boundaries**: values supplied by the client, URL, or external caller that the server trusts without re-deriving or validating.

## Required finding format

Every Correctness finding must include a concrete failure scenario:

- **Location:** `file:symbol` (and peer sites if spotted)
- **Failure scenario:** `initial state` + `steps` → `wrong result`
- **Impact:** what breaks (money, data integrity, security, availability, or contract)
