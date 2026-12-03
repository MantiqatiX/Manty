# Production read-only recheck — 2026-11-30

**Environment:** Supabase project `MANTIQATIX FINAL` (PostgreSQL 17.6.1.155), status `ACTIVE_HEALTHY`.  
**Method:** Supabase project inventory, migration inventory, table inventory, advisor snapshots and read-only PostgreSQL catalog queries. No application rows, secrets or customer records were selected.  
**Mutation boundary:** No Production DDL, DML, migration, grant, Auth, RLS, Storage, Edge Function, payment, wallet or settlement change was performed.  
**Release result:** `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`.

## Migration identity and live schema

- Production migration ledger: **315 rows**, latest version `20261128075604`.
- The mainline source contract at the start of this recheck contained 89 unique migration IDs. The coordinated RC115/RC116/RC931 security candidate now expands that forward-release contract to **92 unique, chronologically ordered IDs**.
- Exact canonical IDs found in the live ledger: **0/92**. All 92 remain absent by exact version identity; this is an identity gap, not proof all 92 effects are absent.
- Five catalog-media source migrations are separately confirmed as exact SQL statement aliases of existing live ledger rows under alternate version identifiers. They must not be replayed or inserted as duplicate ledger entries.
- Three older source aliases remain subject to their documented controlled migration-history repair procedure.
- This is an identity mismatch, **not proof that all 92 physical effects are absent**. Do not fabricate ledger rows, rewrite historical versions, blindly replay the candidate chain or run a production migration to make the count appear complete.
- The candidate chronological replay and isolated integration evidence are not a Production migration or a genuine Production restore.

## RLS and SECURITY DEFINER catalog

A read-only aggregate over `pg_class`, `pg_proc`, effective role privileges and function settings found:

| Check | Live result |
|---|---:|
| Public tables | 138 |
| Public tables with RLS enabled | 138 / 138 |
| Public tables with FORCE RLS | 113 / 138 |
| Public SECURITY DEFINER functions | 154 |
| SECURITY DEFINER functions with a configured search_path | 154 / 154 |
| SECURITY DEFINER functions with no function settings | 0 |
| SECURITY DEFINER functions executable by `anon` | 1 |
| SECURITY DEFINER functions executable by `authenticated` | 65 |

The one anonymous-executable SECURITY DEFINER function is `public.get_mnty_targeted_advertisements(...)`. Its live function configuration uses an empty `search_path`; its body selects only active, approved advertisements, scopes the result by location/ad-space and returns the public creative/target fields. This appears to be an intentional public ad-delivery RPC, not a reason for a blanket revoke. Preserve its public contract while keeping its body, output and ACL in the security review.

The 65 authenticated-executable SECURITY DEFINER functions are generic advisor findings. They must be reviewed against their exact function body, confirmed-identity checks, tenant/business/branch scope, effective grants and regression tests. Do not blanket-revoke them.

### Platform administrator authority

- `private.platform_admins` exists and has RLS enabled.
- FORCE RLS is **not** enabled on this registry table.
- Direct `SELECT` is not granted to `anon` or `authenticated`.
- Live `public.is_platform_admin()` is an invoker SQL function whose body derives authority from active `public.user_memberships` rows with `ADMIN` or `SUPER_ADMIN` roles.
- Live `public.mnty_can_platform_admin()` is SECURITY DEFINER with `search_path=public, pg_temp`; it delegates to `public.mnty_can('admin', NULL, NULL, NULL)`.

The live helper definitions therefore do not yet establish a registry-only global-admin authority contract. The required forward repair and dependent policy migration sequence must remain coordinated and isolated until its exact tests, complete chronological replay, rollback and explicit production release authorization are available.

## Live provider-profile privacy and CRM boundary

A direct read-only read-back of `public.marketing_provider_profiles` found:

| Check | Live result |
|---|---|
| RLS / FORCE RLS | ON / ON |
| Effective table SELECT for `anon` | TRUE |
| Effective table SELECT for `authenticated` | TRUE |
| Effective table SELECT for `service_role` | TRUE |
| Anonymous SELECT grant in the table ACL | Present |
| Public policy | `Public can view active marketing providers`, SELECT to `anon, authenticated`, predicate only `status = 'ACTIVE'` |
| CRM policy | `CRM managers view marketing providers`, accepts broad active membership roles without exact tenant/business join |
| Owner policy | `Owners manage their marketing provider profile`, permissive `FOR ALL` with owner identity predicate |

This means active provider-profile rows remain directly selectable by anonymous and authenticated roles under the current broad policy. RLS being enabled and forced does not compensate for a permissive public policy. The CRM predicate does not enforce the required profile-business-to-membership tenant/business relationship, and the owner `FOR ALL` policy is wider than branding-only self-service. The live policy list also did not contain the RC926 restrictive confirmed-Auth SELECT guard.

No provider profile rows were selected. The findings come from catalog ACL/policy metadata only.

Candidate RC931 removes the global active-provider policy, reconstitutes the CRM policy with exact tenant/business equality and registry-only platform-admin authority, preserves curated `service_role` Edge projections, and installs a trigger that limits owner profile settings edits to `branding.logo_path`. RC931 requires RC479, RC926, RC115 and RC116 plus the existing registry-root migration dependencies; it remains source-only and unapplied to Production. The candidate release contract has 92 IDs (mainline snapshot 89 plus RC115, RC116 and RC931), still **0/92** exact live-ledger matches.

## Live job RPCs versus the candidate feature migrations

The live Production definitions were read directly from `pg_proc` / `pg_get_functiondef`:

- `public.create_job_backend(...)` is currently owned by `postgres`, SECURITY DEFINER, with `search_path=public, pg_temp`, and is executable by `authenticated`. Its current body checks `auth.uid()` and an active membership, but does not explicitly reject an anonymous Auth claim and does not require `branch_id IS NULL` in the membership query.
- `public.submit_job_application_backend(...)` is currently owned by `postgres`, SECURITY DEFINER, with `search_path=public, pg_temp`, and is executable by `authenticated`. Its current body does not explicitly reject an anonymous Auth claim, does not take a `FOR SHARE` lock on the job row and does not use conflict-safe insertion for concurrent duplicate applications.

Candidate source migrations RC934 and RC935 contain the proposed server-side hardening (business-wide membership checks, confirmed-user guards, restricted owner roles, job-state locking and conflict-safe application idempotency). These candidate migrations are **not present in the live Production migration ledger and were not applied during this audit**. Their exact-head CI, full forward replay and release integration must complete before a coordinated deployment is considered.

The public jobs reader in candidate RC933 also remains source-only until the same gates close. No claim is made that the candidate feature is already live.

## Advisor snapshot

### Security

- 10 public tables have RLS enabled but no direct policies. This commonly means deny-by-default/backend-only access; verify the intended server-only contract before adding policies.
- 1 anonymous-executable SECURITY DEFINER function: `get_mnty_targeted_advertisements()`, reviewed above.
- 65 authenticated-executable SECURITY DEFINER functions: individual contract review required.
- Auth advisor warnings include anonymous sign-in availability and leaked-password protection. The connected Supabase tools used for this recheck did not expose the underlying Auth project settings for an independent settings readback; no Auth setting was changed.

### Performance

- 132 foreign keys without covering indexes.
- 375 RLS initplan findings (auth/current-setting expressions may be evaluated per row).
- 65 unused-index findings.
- 28 multiple-permissive-policy findings.

Treat these as a prioritized optimization and policy review backlog. Do not create or drop indexes or merge RLS policies based solely on advisor output; validate workload, query plans and policy semantics first.

### Health and Edge Functions

- Supabase Health advisor returned no lints in this snapshot. This is not a complete external uptime or application health certification.
- The Production project inventory returned **43 active Edge Functions**. Function status alone does not establish source parity, webhook authenticity, idempotency or business-level authorization.


## Platform-root policy dependency read-back

A second catalog-only query counted the exact RLS policy expressions referencing the two live legacy helpers:

| Helper | Policy references | Distinct tables |
|---|---:|---:|
| `public.is_platform_admin()` | 57 | 24 |
| `public.mnty_can_platform_admin()` | 5 | 3 |

The table sets overlap. The first helper appears in policy predicates for education, fashion, InDrive, jobs, MantiGO, matrimony, platform features, restaurants, schools, storage, teachers and used-item ads. The second appears in digital pages and MantiGO financial/rate-limit configuration. This is a broad authorization blast radius, not evidence that an unauthorized read or write has occurred.

A separate aggregate-only query of ACTIVE membership roles and the private registry found:
- Registered platform-admin rows: **1**.
- Active non-registry OWNER/ADMIN memberships: **0**.
- Active non-registry SUPER_ADMIN memberships: **0**.
- Active non-registry `permissions.admin=true` overrides: **0**.

The zero counts describe the observed current data only. They do not make the live predicate safe: the functions still permit a qualifying tenant membership to satisfy a global helper if such a membership is later created or changed.

The forward-only correction already exists on canonical `main`; no new migration ID or ad hoc repair was created for this report:
1. **RC464** — `20261113214500_rc464_platform_admin_live_registry_hardening.sql`.
2. **RC471** — `20261117190000_rc471_mantigo_platform_admin_forward_hardening.sql`.
3. **RC484** — `20261119040000_rc484_registry_backed_is_platform_admin.sql`.
4. **RC485** — `20261120200000_rc485_catalog_rpc_registry_root.sql`.

The ordered dependency slice also includes its RC464B / RC465–RC470 prerequisites, RC469 shared-caller empty-search-path hardening and the RC479 forward provider-profile repair where required. Keep the complete migration chain chronological. Do not cherry-pick any individual root helper migration or hot-patch Production. RC464/RC471/RC484/RC485 source and historical disposable CI evidence are not proof that the current Production database has been repaired.

## Release blockers retained

1. Reconcile the 92 canonical migration identities to their exact source SQL and physical effects; review the eight alias cases under the documented controlled procedure.
2. Complete the registry-only Platform Admin authority sequence, including FORCE RLS and every dependent policy/RPC test, in disposable PostgreSQL 17.
3. Complete RC933/RC934/RC935 integration, exact-head CI and the full ordered migration replay; compare their live contracts before any Production rollout.
4. Complete critical Edge Function source parity, payment/Paymob/finance sandbox E2E and webhook replay/idempotency tests.
5. Produce an actual encrypted off-site database/Storage backup, recover required Vault secrets and complete an independent PostgreSQL 17 restore/rollback rehearsal with measured RPO/RTO.
6. Verify protected Edge health monitoring and Auth security settings through an authorized owner-accessible readback.
7. Re-run the complete release gate against the exact release commit, then obtain the required explicit production release authorization.

**Conclusion:** Production is healthy at the project-service level but is **not certified for the full platform launch**. The public schema is RLS-enabled throughout, yet migration identity, provider-profile base-table privacy, global-admin authority, the live job RPCs and disaster-recovery evidence remain incomplete. No Production mutation was performed in this recheck.
