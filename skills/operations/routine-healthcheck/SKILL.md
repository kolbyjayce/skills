---
name: routine-healthcheck
description: "Use when auditing scheduled routines for token or compute waste, including cadence, empty runs, dead jobs, and duplicates. Stay quiet when nothing is verified."
---

# Routine healthcheck

Scan the fleet's schedules for token and compute waste. Stay quiet when nothing is worth proposing.

## Inventory

1. Prefer a live list of each agent's schedules. A folder of local agent files is not a complete inventory when schedules live on the host.
2. If that live list is unavailable, say so plainly and only flag what you can verify (this agent's own schedules, plus durable memory you trust). Do not invent schedules.
3. Do not edit another agent's schedules unless the user says to. The report is a proposal.

## What to flag

| Flag | When |
| --- | --- |
| too frequent | Cadence tighter than the decision latency (a poll every few minutes for a non-urgent digest). Prefer the coarsest useful weekday window. |
| off-hours waste | A schedule with an unbounded day or hour and no explicit overnight or weekend reason. A nightly job that must run overnight is fine — name that reason. |
| long-chat churn | A standing run that always reloads a huge transcript for empty work. Suggest quiet-on-empty or a thinner prompt. |
| noisy empty runs | Repeated wakes that ping the user with filler when quiet was allowed. |
| dead | Enabled but failing, auth-blocked, or paused for a handoff that never arrived. |
| duplicate | Two schedules that do the same job for the same agent and scope. |

## Report

Short list only: agent, routine, flag, suggested fix. Do not create or change schedules from the report until the user picks one.

A Monday check in `<timezone>` is a reasonable standing template for the router bot. Quiet when the list is empty.

## Done

Either a verified flag list exists, or you ended with no message because nothing was verified.
