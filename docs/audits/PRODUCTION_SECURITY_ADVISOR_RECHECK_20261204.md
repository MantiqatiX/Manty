# Production Security Advisor and SECURITY DEFINER recheck — 2026-12-04

## Scope

Read-only Supabase Security Advisor, function catalog, ACL, and definition checks against Production project `moyhiluyhjsujhwlyeuu`. No SQL writes, Auth setting changes, grants, policy changes, or Edge deployments.

## Security Advisor result

- Critical security findings returned: **0**.
- Warning: **1 anon-executable SECURITY DEFINER RPC** — `public.get_mnty_targeted_advertisements(...)`.
- Warning: **92 anonymous-access RLS policy findings**. This advisor group includes a mix of cron and public-schema tables; the count is not proof that all 92 policies expose sensitive data. Each policy requires role, command, predicate, grants, and anonymous-session behavioral review before changing it.
- Warning: **69 authenticated-executable SECURITY DEFINER functions**. This is not by itself a vulnerability count; each RPC must be reviewed for actor binding, role/scope checks, ACL, and side effects.
- Warning: leaked-password protection is disabled in Supabase Auth.

## Anon-executable SECURITY DEFINER RPC review

`get_mnty_targeted_advertisements(...)` is the only anon-executable SECURITY DEFINER function returned by the advisor. Its current definition:
- Uses an empty search_path and schema-qualified tables.
- Returns only ACTIVE, APPROVED advertisements inside their configured start/end window.
- Applies geographic targeting and optional ad-space filtering.
- Bounds the result limit to 1–50 (default 3).
- Returns public creative/target fields, not owner identity or private payment data.

This appears to be an intentional public ad-discovery contract. Do not revoke it without replacing the public ads experience and its documented contract.

## Authenticated SECURITY DEFINER inventory

- 69 functions are executable by `authenticated`.
- 48 of the 69 have a non-empty function `search_path`; these require prioritized review for object-shadowing risk and explicit schema qualification.
- 63 of the 69 definitions directly reference `auth.uid()` or `auth.jwt()`; six do not directly reference either and must be checked for safe delegation/actor binding.
- Three non-empty-search_path functions without direct Auth references were identified for targeted review: `mnty_can(...)`, `preview_commission_backend(...)`, and `upsert_catalog_item_and_price_backend(...)`. Their delegated routines were inspected: `mnty_active_membership` binds membership to `auth.uid()`; `assert_financial_membership` binds to `auth.uid()` and active tenant finance roles but does not itself bind business/branch scope; catalog item and price upserts independently bind actor identity and tenant/business/branch membership.
- `preview_commission_backend` remains a known branch-scope blocker; RC467 is the source-side candidate and is not certified deployed.

## RLS anonymous-session policy census

A second read-only catalog query counted **487 public-schema policies**:
- 485 target the `authenticated` role.
- 19 target `anon` or `public` (some policies overlap with authenticated).
- 285 authenticated policies contain an `is_anonymous` predicate in `qual` or `with_check`.
- 200 authenticated policies contain no direct `is_anonymous` predicate.

Table-level restrictive-guard reconciliation refined this count:
- 126 tables have authenticated-role policies.
- 72 tables have at least one restrictive policy that explicitly checks `is_anonymous`.
- 54 tables have authenticated-role policies but no table-level restrictive anonymous-session guard.
- Of the 200 policies without a direct predicate, 118 are covered by another restrictive policy on the same table; **82 policies across 54 tables are not covered by such a restrictive guard**.

This is a syntax census, not an exploit count. A policy may still be actor-bound through `auth.uid()`, active membership, owner identity, or a delegated registry helper. Conversely, anonymous Auth users receive an `auth.uid()`, so an owner/membership predicate alone is not a confirmed-user check. Public-read policies must remain intact where intentional.

The membership authority table `public.user_memberships` currently has only a `SELECT` policy for the caller's own row. Read-only ACL inspection confirms `authenticated` has SELECT but no INSERT/UPDATE/DELETE, and `anon` has no SELECT or INSERT. This reduces the likelihood that an anonymous Auth identity can self-provision an active membership through direct table access; membership-bound policies still require a separate RPC/invite-path review.

Targeted policy read-back found 54 tables without a restrictive confirmed-Auth guard. This includes mixed contracts: `digital_pages_public_read`, active public marketing/provider listings, and `smm_services_public_read` are intentionally public; `deny_direct_access_authenticated` policies are already deny-all; other rows are actor-bound owner/self reads or active-membership finance policies. Higher-priority review targets include `commission_rules`, `journal_entries`, `payment_events`, `payment_intents`, `medical_appointments`, `indrive_requests`, and `indrive_bids`. Platform root policies on `digital_pages`, `mantigo_financial_config`, and `mantigo_rate_limit_config` depend on the registry-backed `mnty_can_platform_admin()`; RC945/RC946 provide the strict wrapper source repair. Do not apply a blanket policy rewrite: preserve the separate public `digital_pages_public_read` policy and other intended public contracts.

## Trigger-only default-owner function

Read-only inspection of `public.assign_default_owner_to_unowned_business()` found:
- It is a SECURITY DEFINER trigger function attached to an enabled deferred AFTER INSERT trigger on `public.businesses`.
- Direct EXECUTE is currently denied to anon, authenticated, and service_role; `public.businesses` also denies direct INSERT to anon/authenticated. It is not an ordinary client-callable RPC.
- Its current `search_path` is `public, auth`, not empty. The exact RC463 source migration exists in the repository and sets an empty search_path plus revokes direct API-role EXECUTE while preserving the attached trigger. RC463 is absent from the live migration ledger and remains part of the forward-replay gap.
- The trigger intentionally assigns a configured default BUSINESS_OWNER only when the inserted business has no active OWNER/BUSINESS_OWNER membership; otherwise it leaves the transaction's owner link unchanged. The business-approval atomic RPC separately adds the requester as BUSINESS_OWNER when approving.
- The configured fallback account currently has four active BUSINESS_OWNER memberships across four businesses in one tenant and is not in `private.platform_admins`. Those rows do not match the trigger's generated `AUTO-BIZ-OWNER-` ID / permissions shape, and all four businesses predate the RC463 trigger migration date; they are not evidence that this trigger created those four memberships. All four memberships are in one tenant. No cross-tenant access was established.

Treat the fallback as an explicit product-governance decision, not as a proven privilege exploit. Preserve the trigger behavior until the owner-transfer/approval contract is reviewed. Apply RC463 only through the complete migration chain and its trigger regression test; do not replace the default owner or delete memberships ad hoc.

## Auth configuration

Supabase Security Advisor confirms leaked-password protection is disabled. Supabase's current Password Security guide places this control in the project's Auth settings under Authentication → Providers (Email). It is available on Pro plans and above. The connected Supabase action set available in this execution supports database, migration, Edge Function, project and branch operations, but does not expose the Auth password-security setting. No database workaround was attempted because this is an Auth project configuration, not a safe SQL substitute. See https://supabase.com/docs/guides/auth/password-security.

## Release implications

1. Review the 48 non-empty-search_path authenticated SECURITY DEFINER routines in risk order, prioritizing global/platform, finance, payment, inventory, and identity RPCs.
2. Reconcile and behavior-test the 92 anonymous-access findings; do not bulk revoke policies.
3. Enable leaked-password protection through an authorized Supabase Auth configuration channel before production certification.
4. Preserve the intentional public targeted-advertisements contract unless an equivalent public endpoint is shipped.
5. Keep Production unchanged until the full migration chain, restore rehearsal, and coordinated security release are complete.
