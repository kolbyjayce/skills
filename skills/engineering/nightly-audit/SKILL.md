---
name: nightly-audit
description: "Use when running the weeknight audit of the default branch. Skip silently if HEAD is unchanged. Otherwise one read-only explore pass, then at most one unmerged fix PR. Product and UX findings are notify-only."
---

# Nightly audit

Weeknight audit under the engineering lead. Bound the work: at most two specialist agents on a night the branch moved, and zero when it did not.

## Schedule

Weeknights Monday–Friday, about 04:00 in `<timezone>` from private config. Do not run a weekend or daytime copy unless a human asks for a dry run.

## Skip gate

Read the default branch (`main`, unless private config says otherwise) and capture that commit as the target SHA before any other work. Compare it to the last audited SHA in durable memory.

If they match, and nothing from an earlier run is still waiting to be delivered, stop. Send nothing. Start no agents. Do not write a "no change" note.

If a previous run left a pending result for this target (explore finished, a notice or batch not delivered, or a fix PR already opened), finish that delivery. Do not open a second PR. Do not start another explore agent.

If the target differs and nothing is pending, continue. Pass the target SHA to the explore agent as the upper bound. Advance the stored SHA to that target only after explore finishes and the required batch and product notices are delivered. If explore fails, or a required notice is not delivered, leave the stored SHA unchanged and keep the pending result so the same range is retried.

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

Either the skip gate fired, or one explore result exists for the captured target SHA, at most one open PR exists, the required notices were delivered, and the stored SHA advanced only to that target.
