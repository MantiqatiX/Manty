# P1 Provider-profile base-table privacy — Production live recheck

**Checked:** 2026-12-03  
**Production project:** `MANTIQATIX FINAL` / `moyhiluyhjsujhwlyeuu`, PostgreSQL 17.6.1.155  
**Tracking issue:** [#928 — Anonymous Auth policy and provider-profile privacy](https://github.com/MantiqatiX/Manty/issues/928)  
**Scope:** read-only catalog/ACL/policy inspection. No provider/profile rows or personal values were read.

## Effective live state

- `public.marketing_provider_profiles` has 19 columns. It includes `business_id`, `owner_user_id`, `settings`, `portfolio`, `service_areas`, `ranking_weight` and `profile_image_path`.
- RLS and FORCE RLS are both enabled.
- Direct table SELECT is granted to both `anon` and `authenticated`.
- `Public can view active marketing providers` remains a permissive SELECT policy for roles `anon, authenticated`, with only `status='ACTIVE'`.
- `CRM managers view marketing providers` remains a permissive authenticated SELECT policy for any active SUPER_ADMIN/ADMIN/OWNER/MANAGER/BUSINESS_OWNER membership; its predicate has no tenant/business binding.
- The owner ALL policy remains self-bound by `auth.uid() = owner_user_id` and rejects `is_anonymous=true`, but it does not restrict reads through the two permissive SELECT policies.
- The restrictive policy `marketing_provider_profiles_confirmed_auth_select` is absent.

## Additional confirmed table-grant/write boundary

The same read-only ACL snapshot shows:
- `anon`: table-level SELECT, plus SELECT on all 19 columns.
- `authenticated`: table-level SELECT, INSERT, UPDATE and DELETE; column-level INSERT and UPDATE grants cover all 19 columns.
- `service_role`: server-side full table privileges.

The live permissive owner ALL policy is self-bound by `auth.uid() = owner_user_id` and rejects anonymous Auth sessions, but this does not replace the source's narrower field/operation contract. In Production, the broad authenticated table and column grants remain present.

Current main contains two additional source migrations not yet applied live:
- RC115 `20261125130000`: business/tenant-scoped CRM manager SELECT; anonymous Auth sessions are excluded. Its platform-wide full-control branch still derives authority from a PLATFORM membership and must be replaced by the canonical registry-only check as part of the P0 helper release.
- RC116 `20261125140000`: drops the broad owner ALL policy, creates own-profile read and branding-only update policies, revokes authenticated INSERT/UPDATE/DELETE table grants, and grants UPDATE only for `profile_image_path`, `settings`, and `updated_at`.

Fresh ledger lookup found **none** of RC115, RC116, RC479, RC479-forward, or RC926 in Production.

## Public discovery compatibility

The canonical catalog frontend does not directly query this base table. Both `public-catalog` and `public-catalog-directory` use server-side `service_role` clients and select only:
`business_id,name_ar,name_en,provider_kind,description,slug,status,is_verified,is_featured`.
Their response bodies are explicitly mapped; the primary frontend uses these curated Edge routes. The old `/web` entrypoint redirects to the canonical catalog and its legacy boot is guarded.

This is a path to remove direct public base-table reads while preserving discovery. Owner/CRM consumers still need regression testing before changing authenticated grants or the remaining read policies.

## Existing source fixes and current limitations

Current main already contains:
- RC479 raw-anon revoke `20261118190000`.
- RC479 anonymous Auth restrictive SELECT forward repair `20261120193000`.
- RC926 strict confirmed-identity repair `20261125110000`.

RC926 deliberately requires an explicit `auth.jwt()->>'is_anonymous' IS NOT DISTINCT FROM 'false'`, so true, missing and null claims are denied; raw anon SELECT is revoked, while the intended authenticated/service-role SELECT grants and owner DML contract are preserved.

All three migration IDs are absent from the live 328-row Production ledger. The source integration tests cover raw anon, anonymous Auth, missing claims, confirmed-user compatibility and owner update behavior. These are source/isolated evidence, not Production application.

Even after RC926, the existing public-active SELECT policy still allows **confirmed authenticated users** to read the entire base-row projection, and the CRM manager policy remains globally unscoped. The separate data-minimization and tenant/business projection task is not closed by RC926. Preserve public discovery using the curated public catalog Edge projection rather than exposing the raw base table.

## Disposition

P1 privacy/least-privilege gap remains open. Do not apply RC479/RC926 alone or revoke authenticated SELECT without verifying owner/admin UI consumers and the curated public discovery path. Include the migrations in the current reconciled chronological release, test all anonymous/confirmed/owner/CRM cases in disposable PostgreSQL 17, and separately design the confirmed-user column/tenant projection change.

No Production GRANT/RLS/Auth/migration/Edge/Storage or application data mutation occurred.
