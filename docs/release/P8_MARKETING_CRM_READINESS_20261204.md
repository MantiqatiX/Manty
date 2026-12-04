# P8 Marketing / CRM Security Readiness — 2026-12-04

## Scope

P8 covers marketing campaign planning, CRM leads/provider profiles, business-scoped access, partner invitations and the internal campaign lifecycle. This work is source-only and does not authorize a Production rollout.

## Read-only Production verification — 2026-12-04

Target project: `MANTIQATIX FINAL`, PostgreSQL 17.6.1.155, status `ACTIVE_HEALTHY`.

- Live migration ledger: **328 rows**, latest `20261203195847`.
- Exact source migration IDs for RC452, RC453, RC115, RC116 and RC935–RC943 are absent from the live ledger. This is a version identity gap; physical effects must be reconciled individually.
- `public.marketing_campaigns` and `public.marketing_campaign_participants` do not exist in Production, and the RC453 campaign RPCs are absent. The internal campaign workspace is therefore not yet backed by the Production campaign schema. RC935 now provides a forward-only table bootstrap, RC936 installs strict RPCs, and RC941 installs the confirmed-Auth scoped read policies.
- `marketing_leads` has a broad role-only CRM manager SELECT policy and a legacy requester-only INSERT policy; no business-row correlation was observed in the live policy definitions.
- `marketing_provider_profiles` has a broad role-only CRM manager SELECT policy, a broad owner `ALL` policy, and a public ACTIVE SELECT policy. Read-only ACL checks confirm `anon` has `SELECT` and `MAINTAIN`; authenticated had `INSERT`, `UPDATE`, `DELETE`, and `MAINTAIN` at table level.
- The raw public provider-profile exposure was tracked in PR #1228 / RC931. The live production `public.is_platform_admin()` helper is still a non-SECURITY-DEFINER function over broadly assigned `public.user_memberships`, which does not satisfy RC931's registry-backed helper precondition. P8 therefore carries a separately reviewed `private.mnty_marketing_is_platform_admin()` helper and an adapted forward retirement migration (RC942/RC943); it does not depend on that legacy helper.

## Source findings and changes in this PR

- Existing RC453 supplies an internal campaign-planning workflow, partner invitations, lifecycle transitions, audit records, idempotency and tenant/business checks. It does not publish ads automatically to Meta/TikTok/Google.
- Existing RC453 campaign authorization treated missing `is_anonymous` as `false`; this was fail-open for incomplete claims.
- Existing RC115/RC116 business-scoped CRM policy source was not reflected in the live Production policy definitions read on 2026-12-04.
- RC935 creates the two missing campaign tables and indexes with RLS enabled and no anonymous/direct-write privileges.
- RC936 installs the five campaign authorization functions and accepts only an explicit `is_anonymous=false` claim. Missing, NULL and true claims fail closed.
- RC941 adds restrictive confirmed-Auth policies and business/partner-scoped campaign and invitation reads.
- RC942 creates a P8-specific registry-backed platform-admin helper using only `private.platform_admins`, strict confirmed-Auth, empty search path and authenticated-only execution. It avoids the live legacy `public.is_platform_admin()` implementation.
- RC943 retires raw global provider-profile SELECT policy for both `anon` and ordinary authenticated users, scopes provider/lead CRM reads by exact business + tenant membership or protected platform registry, and restricts owner JSONB settings updates to the logo path. It preserves curated public directory reads through service-role Edge projections.
- RC937 adds restrictive confirmed-Auth policies to `marketing_leads` and `marketing_provider_profiles`.
- RC940 removes all direct table privileges from `anon` on `marketing_provider_profiles` (including the observed MAINTAIN privilege); RC943 removes the global public ACTIVE RLS policy. Public directory access remains through curated Edge projections.
- RC938 is a forward-only business/tenant-scoped CRM read repair that calls the RC942 protected registry helper for global reads; it explicitly denies local tenant memberships any `MNTY-PLATFORM` business scope.
- RC939 is a forward-only reapplication of the reviewed RC116 constrained CRM lead insert and owner-profile policies. It strips legacy authenticated table/column privileges, restores table SELECT only, and grants UPDATE only on `profile_image_path`, `settings`, and `updated_at`; the RC943 trigger limits JSON settings changes to `branding.logo_path`.
- RC940 is intentionally ordered before CRM policy repairs to revoke all raw `anon` table privileges (including `MAINTAIN`) as early as possible.
- Adds PostgreSQL 17 integration regressions and a dedicated CI workflow with campaign schema/RPC/read, CRM-read/write, provider anon and authenticated table/column ACLs, provider global-read retirement/owner preservation, protected registry, Deno Edge type-check, and campaign UI contract gates.
- SMM gateway remains hard-disabled in source until a separate post-launch approval and narrow-read contract are complete.

## Token refresh behavior

Supabase documents that an anonymous account linked to an email, phone or OAuth identity can keep an `is_anonymous=true` claim in its existing JWT until the session is refreshed. Clients must refresh the session after linking before invoking these confirmed-user CRM/campaign operations; otherwise the restrictive checks intentionally deny the stale token.

## Required release gates

1. Exact-head GitHub Actions must complete all five PostgreSQL 17 security/workflow gates and the repo-wide migration-version/collision checks.
2. Reconcile RC452/RC453/RC115/RC116/RC935–RC943 source effects against Production's physical objects and the 328-row ledger. Do not synthesize ledger rows or replay the entire chain without the approved crosswalk.
3. Reconcile PR #1228 / RC931 against live physical helper differences. The P8 RC943 adaptation must pass exact-head tests and be reviewed with the owner-controlled backup/restore plan; verify public directory data still flows only through curated service-role projections.
4. Verify the campaign workspace with confirmed Auth identities against a disposable PostgreSQL 17 database and an isolated Preview.
5. Verify marketing lead creation through `marketing-lead-create`, provider onboarding, business isolation, campaign creation, invitations, responses, lifecycle transitions, audit and idempotency.
6. Complete an encrypted backup/restore and rollback review before any live migration.
7. Keep SMM deferred unless its separate post-launch approval and narrow-read service-role boundary are complete.

## Release decision

`P8_SOURCE_GUARDS_ADDED`; `P8_PRODUCTION_GATE=BLOCKED / NOT CERTIFIED`. RC935–RC943 are branch-only candidates and have not been applied to the live database or Edge Functions.

No Production SQL, migration, Auth, RLS/GRANT, Storage, Edge Function, campaign, budget, wallet, payment or customer/business data was changed.
