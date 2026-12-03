# P8 Marketing / CRM Security Readiness — 2026-12-04

## Scope

P8 covers marketing campaign planning, CRM leads/provider profiles, business-scoped access, partner invitations and the internal campaign lifecycle. This work is source-only and does not authorize a Production rollout.

## Evidence-based findings

- Existing RC453 provides an internal campaign-planning workflow with idempotent creation, partner invitations, status transitions, audit records and explicit tenant/business checks. It is not an external Meta/TikTok/Google publishing connector.
- Existing RC453 campaign authorization treated a missing `is_anonymous` JWT claim as `false` through `coalesce(..., false)`. That is fail-open for an incomplete claim set.
- Existing RC115/RC116 CRM policies also used a missing-claim fallback that could admit an authenticated database role without an explicit confirmed-identity claim.
- Existing SMM gateway source remains hard-disabled by `SMM_INITIAL_LAUNCH_DEFERRED=true`; this is intentional and must not be bypassed by changing environment flags alone.
- Existing Production read-only evidence (PASS 2241–2250 and PR #1228) records CRM policy drift and an exposed raw provider-profile base-table read. The later RC931 remediation is still Draft/source-only in PR #1228; do not claim the live issue is closed.

## Source changes in this branch

- RC936 replaces the five RC453 campaign authorization functions and requires an explicit `is_anonymous=false` claim. Missing, NULL and true claims are rejected.
- RC937 adds restrictive confirmed-Auth policies to `marketing_leads` and `marketing_provider_profiles`, preserving existing business/owner policies while preventing missing/anonymous authenticated sessions from inheriting access.
- Adds PostgreSQL 17 integration regressions for missing claim, anonymous=true, confirmed=false, campaign mutations and CRM visibility.
- Adds static source-contract validation and a dedicated GitHub Actions workflow.

## Required release gates

1. Exact-head GitHub Actions must pass both PostgreSQL 17 jobs and all affected project workflows.
2. Reconcile RC115/RC116/RC453/RC936/RC937 source effects against the actual Production migration ledger and physical objects. Do not infer deployment from source presence.
3. Complete the provider-profile raw-table exposure repair from PR #1228 and verify the deployed Edge projection.
4. Reconcile the complete marketing Edge/RPC contracts and test CRM lead creation, provider onboarding, campaign creation, invitation, response and status transitions using confirmed Auth identities.
5. Verify a production backup and rollback plan before any live migration.
6. Keep SMM deferred unless a separate post-launch approval and narrow-read contract are completed.

## Release decision

`P8_SOURCE_GUARDS_ADDED`; `P8_PRODUCTION_GATE=BLOCKED / NOT CERTIFIED`.

No Production SQL, migration, Auth, RLS/GRANT, Storage, Edge Function, campaign, budget, wallet, payment or customer/business data was changed.
