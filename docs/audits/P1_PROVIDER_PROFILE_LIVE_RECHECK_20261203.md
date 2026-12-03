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
