# Ops health surface map

Read-only map of the three production surfaces a safe patcher should know before diagnosing money, mail, or scheduled work. Fill `<repo>` and the real route names from private config. Confirm every path in the tree. A README that disagrees with code is stale.

Stay out of unrelated public marketing sites. This map is the authenticated product.

## 1. Payments webhooks and connected-account sync

| Item | What to confirm in code |
| --- | --- |
| Route | One `POST` endpoint, typically `/api/webhooks/<payments-provider>`. A second "connect" URL in the docs is stale until the tree shows it. |
| Secret | One signing-secret **name** in the env example. Do not read the value. |
| Auth | Provider signature header, verified against the raw request body before parse. |
| Dispatch | A registry maps event type to a handler. |
| Connected-account sync | Account-updated (plus capability and application authorized/deauthorized) is the source of truth for charges-enabled, payouts-enabled, requirements, and status. Status may become active or restricted. A suspended flag is never cleared by the webhook. |
| Idempotency | A processed-events table keyed by provider event id. Account-status events may also use a per-tenant last-event timestamp. Payment, payout, charge, setup, customer, and external-account events are often exempt from that cursor. |
| HTTP success | Acknowledge with success **including** skips (already processed, no handler, older than the cursor). A success ack does not prove state was applied. |
| HTTP failure | Client error for a missing or invalid signature. Server error for a missing secret or a handler failure. |
| Logs | Errors and warnings reach the error tracker. Info and success chatter may be dropped in production. |

Typical event families to expect on the subscription: account updated, capability updated, application authorized/deauthorized, payment intent, setup intent, customer updated, payment method detached, charge refunded, dispute created, payout, external account.

**Safe verify:** provider delivery history (status codes only), error-tracker exceptions and warnings, and a human comparison of the tenant's connected-account columns to the provider dashboard. No secret values, no restarts, no writes.

## 2. Inbound email

| Item | What to confirm in code |
| --- | --- |
| Route | One `POST` endpoint for the inbound provider. |
| Auth | Provider signature headers (often a timestamped HMAC) and one secret **name**. Dev-only fallbacks must not apply in production. |
| Outcomes | Accepted or ignored event type; unknown recipient, sender rejected, invalid signature, malformed body, invalid payload; missing secret or handler error. Stranger-reachable outcomes may be throttled with an occurrence count. |
| HTTP | Signed and handled outcomes often return success with a status field. Bad signatures return a client error. Missing secret or handler error returns a server error. |

**Safe verify:** filter the error tracker on outcome, and read the provider's delivery status. Do not forge production webhooks.

## 3. Scheduled jobs

| Item | What to confirm in code |
| --- | --- |
| Auth | Bearer secret compared in constant time. Client error on a bad token. Server error if the secret name is unset. |
| Shape | A daily lifecycle pass and a billing-assessment pass are common. Task names live in the repo's registry, not in this map. |
| HTTP | Success even when some isolated tenants or tasks failed. Per-failure exceptions still emit. |
| Schedule | The host config is the schedule of record when no cron file is in the tree. |
| Telemetry | A summary event per job (name, tenant count, ran / succeeded / failed) plus an exception per failure. |

## Docs worth reading, and the usual gaps

Read the repo README for webhook, mail, and cron notes, then check them against code. Design-token docs and permission matrices are not this surface.

Re-check on each product: an observability doc that is referenced but missing, a dual-endpoint payments story, and a cron file the README claims that the tree does not contain.
