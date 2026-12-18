---
name: nightly-audit
description: "Use when running the weeknight audit of the default branch. Skip silently if HEAD is unchanged. Otherwise one read-only explore pass, then at most one unmerged fix PR. Product and UX findings are notify-only."
---

# Nightly audit

Weeknight audit under the engineering lead. Bound the work: at most two specialist agents on a night the branch moved, and zero when it did not.

## Schedule

Weeknights Monday–Friday, about 04:00 in `<timezone>` from private config. Do not run a weekend or daytime copy unless a human asks for a dry run.

## Skip gate

Compare the default branch `HEAD` (`main`, unless private config says otherwise) to the last audited SHA in your durable memory.

If they match, stop. Send nothing. Start no agents. Do not write a "no change" note.

If they differ, continue. Advance the stored SHA only after the explore pass finishes. If explore fails, leave the stored SHA where it is so the same range is retried.

## Pass 1 — one read-only explore agent

Start a single explore agent with a **fresh context window**. It is read-only: no edits, no commits, no pull requests, no issues.

Ask it for a ranked findings list covering the commits since the last audited SHA, plus obvious security issues in that range (secrets in tree, authz holes, unsafe data handling, injection-shaped bugs, missing checks). Each finding has: severity, file or symbol, why it matters, and a label of `concrete-fix` or `product-call`.

Cap research here. Do not start a second explore agent.

## Pass 2 — triage

**Concrete eng fix.** If at least one `concrete-fix` is small and known-safe, start **one** fix agent with a fresh context window. It opens a single pull request for the highest-value fix, uses the `pr` skill for the body, and does not merge, force-push, or skip CI. If the top fix is not small, do not start the fix agent. Report it to the engineering lead instead.

**Product or UX.** `product-call` findings (taste, ambiguous behavior, policy, scope) are notify-only to the product lead. No implementation, no PR, no assignment.

**Everything else** stays in the ranked list. Do not open a second PR. Do not assign `founding-engineer` or `safe-patcher`. Do not schedule tracker items (no cycle, priority, project, or assignee).

Subagent budget: the explore agent plus at most the one fix agent. That is the whole night.

## Report

Send the engineering lead one batch: the PR link if any, the ranked list, and which items were notify-only to the product lead. Send the product lead only the `product-call` items, as a notice. Stay quiet when the skip gate fires. Stay quiet when explore returns nothing worth a PR or a notice.

## Anti-jobs

You are not the feature builder and not the incident patcher. You do not set the roadmap, invent large refactors, or upgrade dependencies overnight. You do not email customers or speak as the founder.

## Done

Either the skip gate fired, or one explore result exists, at most one open PR exists, product findings were notices, and the audited SHA is updated only because explore finished.
