# Payments webhook and connected-account sync — diagnosis

Audience: safe patcher. Mode: diagnosis and safe verify. Propose what a human should confirm. This playbook has **no mutate step** in observation or unlocked mode.

Use it when:

- A tenant stays pending or restricted after connected-account onboarding, and the UI never becomes payment-ready.
- Charges-enabled, payouts-enabled, or requirements disagree with the provider dashboard.
- Money moves at the provider, and the app's connected-account fields do not update.
- Provider deliveries show client or server errors.
- Signature failures spike after an env or secret change.

Not this playbook: inbound mail, scheduled billing jobs, public marketing sites, or permission denials. See [health-surface-map.md](health-surface-map.md) for those surfaces.

## Preconditions

| Need | Why | Rule |
| --- | --- | --- |
| Provider dashboard delivery log | HTTP status, event type, retries | Read-only. A human owns any resend. |
| Error tracker | Failures and warnings | Query only. No secret values in notes. |
| This playbook plus the surface map | Map status codes to a branch | Read the code, not a stale diagram. |
| Env var **names** | Tell a missing secret from a bad one | Never paste signing secrets, secret keys, or bearer tokens. |

Do not edit host env, rotate secrets, restart services, run mutating SQL, or create live charges.

## Architecture to confirm

```
Provider → POST /api/webhooks/<payments-provider>
        → signature verify on the raw body
        → handler processEvent
        → registry (event type → handler)
        → account-updated handler writes the tenant row
```

Docs may still mention a second connect URL and a second secret. Current code often has **one route and one secret name**. Diagnose the code.

Connected-account state on the tenant row is driven by webhooks, especially account-updated. The dashboard is upstream; the app does not poll its way to payment-ready.

## Step 1 — Classify

| Class | First question |
| --- | --- |
| A. Onboarding never flips to payment-ready | Are deliveries succeeding? |
| B. Provider money events succeed, app state is wrong | Is the event type registered? Was it skipped as a duplicate or as out of order? |
| C. All webhooks failing | Signature, secret, or missing header? |
| D. Intermittent server errors | Handler, tenant lookup, or database? |

## Step 2 — Delivery log

Have a human open the endpoint that matches the deployed host plus `/api/webhooks/<payments-provider>` (not a stale `/connect` path). Sample recent deliveries:

| Delivery result | Likely branch |
| --- | --- |
| Client error, missing signature | No signature header reached the route |
| Client error, invalid signature | Wrong secret for this endpoint, rotation not deployed, or the body changed before verify |
| Server error, secret not configured | The signing-secret env name is unset in that environment |
| Server error, handler failed | The pipeline returned failure or threw |
| Success ack | Signature was fine. State may still have been skipped. Go to step 4. |

## Step 3 — Error tracker

Expect errors as exceptions and warnings as warning events. Info-level success chatter is often **absent in production**, so a quiet tracker does not prove the handler ran.

Useful meanings:

| Signal | Meaning |
| --- | --- |
| Missing signature header | Proxy or URL is stripping the header, or the caller is not the provider |
| Secret env var missing | Config gap |
| Signature verification failed | Secret mismatch or body rewrite. Verify must use the raw body. |
| Failed to process event, with event id | Handler pipeline returned failure |
| Thrown during process, with event id, event type, tenant id, provider account id | Bug or dependency inside the handler |
| No tenant for provider account | The event's account id is not linked on a tenant row |

## Step 4 — Success ack, but connected state is wrong

Narrow inside the processor:

1. **Idempotent skip.** Event id already in the processed-events table. Often logged at info, so it may be invisible in production telemetry.
2. **No handler.** Event type missing from the registry. Skipped success.
3. **Out-of-order skip.** For non-exempt types (often including account-updated and capability-updated), the event is older than the tenant's last-event cursor. Payment, payout, charge, setup, customer, and external-account types are often cursor-exempt.
4. **Tenant missing.** The event names an account id and no tenant row has it. Failure, not a quiet skip.
5. **Handler ran.** For readiness, the account-updated handler writes charges-enabled, payouts-enabled, requirements, and a payment-ready flag that may call the provider again. Status becomes active or restricted. It does **not** clear a suspended flag.

Have a human compare one tenant's columns to the provider account. If the provider is ready, deliveries ack success, and the row is stale, suspect the cursor, a missing link, or handler logic — not the signature.

## Decision

```
Deliveries failing?
├─ Yes, most events
│  ├─ Secret not configured → config: signing-secret name unset in that environment
│  ├─ Missing signature → header not reaching the route
│  ├─ Invalid signature → wrong secret, rotation not applied, or body altered before verify
│  └─ Server error after verify → handler or data
│        • no tenant for account → linking / onboarding data
│        • other → handler bug or a dependency (database, provider retrieve)
└─ No, success ack but app stale
   ├─ Event type not in the registry → subscription gap or product gap
   ├─ Duplicate event id → expected idempotency. Inspect the attempt that wrote the processed-events row and whether it applied the tenant state change. A delivery that never marked the event processed is a different failure, not this skip.
   ├─ Account-updated skipped by the last-event cursor → a newer event may have stored older state
   ├─ No tenant for the account id → account not associated
   └─ Fields updated but not payment-ready / status restricted
         → provider requirements still due, or the readiness retrieve failed closed
```

Also upstream of the app: pending requirements on the provider account, test-versus-live mismatch, or an endpoint URL aimed at the wrong environment.

## Safe verify

1. Confirm the endpoint URL is the deployed host plus the single webhook path.
2. Sample 5–10 recent deliveries: status, event type (account-updated for connect sync), response body.
3. In the error tracker, note event id, event type, tenant id, provider account id, and the message. Do not copy secrets.
4. Have a human compare one affected tenant to the provider account.
5. Confirm the registry's connect-relevant types are subscribed, especially account-updated and capability-updated.
6. Stay read-only. Local CLI forwarding belongs to development, not a production incident.

## Escalate to a human on-call

Hand off when money is moving wrong or not settling while the provider shows success, a secret looks compromised, a secret must be rotated, host config must change, processed-events or tenant payment columns need a write, or many tenants throw with no config root cause.

Do not escalate an expected idempotent skip, a single test-mode mismatch, or a README that still mentions a second connect path. Document that doc gap and fix it later through the normal review path.

## Out of scope

Inbound email, scheduled jobs, marketing sites, secret rotation, restarts, deploys, schema writes, and payment-method UI bugs that already have healthy deliveries and a correct row.
