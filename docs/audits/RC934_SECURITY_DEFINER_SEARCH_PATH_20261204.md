# RC934 SECURITY DEFINER search_path forward hardening

**Checked:** 2026-12-04  
**Production project:** `MANTIQATIX FINAL` (`moyhiluyhjsujhwlyeuu`), PostgreSQL 17  
**Access:** read-only Production catalog review; migration/test prepared in PR branch only.

## Live catalog evidence

Supabase Security Advisor reports 156 SECURITY DEFINER functions in the public schema, of which 69 are executable by `authenticated` and one public anonymous-callable SECURITY DEFINER RPC.

The current 69 authenticated-callable functions are distributed as:
- 21 with `search_path=''`;
- 32 with `search_path=public`;
- 16 with `search_path=public, pg_temp`.

The public schema is not CREATE-writable by `anon`, `authenticated`, or `PUBLIC`. All 91 SECURITY DEFINER functions currently configured with `search_path=public` are owned by `postgres`, matching the registry owner. The current `is_platform_admin()` is an invoker function and is not included in that 91-function SECURITY DEFINER count; RC933 converts it to a SECURITY DEFINER function with an empty search_path, so it does not reduce the 91-function RC934 target. However, PostgreSQL temporary schemas can be searched ahead of ordinary schemas unless `pg_temp` is explicitly placed after the trusted schema. Therefore, `search_path=public` alone is not the desired hardened form for a SECURITY DEFINER function that relies on the path.

RC933 changes `public.is_platform_admin()` from `search_path=public` to an empty search_path. After RC933, the 91 existing public-only SECURITY DEFINER functions remain on `search_path=public`; the newly hardened `is_platform_admin()` is on an empty path and is not part of that set. Read-only inspection found no explicit `CREATE TEMP TABLE` or `pg_temp.` references in the 91 current public-only function bodies.

## RC934 prepared change

RC934 is a forward-only migration that:
- requires RC933 to have moved `public.is_platform_admin()` to an empty search_path;
- refuses to run if `public` is writable by client roles;
- preflights exactly 91 public-schema SECURITY DEFINER functions still configured with `search_path=public`;
- changes only their function configuration to `search_path=public, pg_temp`, without replacing function bodies, changing ACLs, or changing business logic;
- verifies that zero public-schema SECURITY DEFINER functions remain at `search_path=public`.

The PostgreSQL 17 regression fixture creates 91 public-schema SECURITY DEFINER functions, including a representative function with an unqualified table reference. The integration test creates an attacker-controlled temporary table with the same name and verifies that the function reads the trusted public table instead.

## Other SECURITY DEFINER review observations

- The 1 anon-executable RPC, `get_mnty_targeted_advertisements(...)`, has an empty search_path and returns only active/approved ad fields with a bounded result limit. It appears to be an intentional public ad-read endpoint; preserve it only with explicit output/abuse regression coverage.
- Several RPCs accept `p_user_id`; read-only source review found direct actor binding or an authorization-helper path in the sampled high-risk functions. This is not a substitute for per-function adversarial testing.
- SECURITY DEFINER Advisor warnings are inventory findings, not proof that any particular function is exploitable. Do not revoke EXECUTE globally; many are intentional authenticated RPCs with actor/scope checks.

## Release restriction

RC934 is not applied to Production by this PR. It depends on RC933 and must be included in the chronological forward-only migration release after a verified encrypted DB + Storage backup, tested restore/rollback, exact migration-source reconciliation, and Production release approval.
