# MantiqatiX-DEMO — Platform Admin Bootstrap

**Status:** Explicit operator action required. No administrator identity is created or promoted by this runbook.

## Scope and safety

This procedure applies only to the isolated Supabase project **MantiqatiX-DEMO** (`lkijdgqanbqjudiducjt`). It must not be run against Production.

Never copy a Production user ID, email, session, service-role key, or database credential into DEMO. Create or verify a separate Auth account inside the DEMO project.

The root-convergence migration makes `private.platform_admins` the only source of platform-root authority. A tenant `OWNER`, `ADMIN`, or `SUPER_ADMIN` membership does not grant platform-root access. No administrator is seeded by the migration.

## Preconditions

1. PR #1216 has been reviewed and intentionally applied to the DEMO project only.
2. The current DEMO ledger contains 12 entries, including `20261128112058`, `20261128112119`, `20261128112653`, and `20261128191705`. Version `20261128112652` is still missing from the ledger even though its ACL effect is already present. Complete the specific history repair in the next section before proceeding to bootstrap; do not assume all four administrative history entries are already recorded.
3. An authorized project owner has approved the exact DEMO account that should receive platform-root authority.
4. The chosen user is an Auth account in this DEMO project with a confirmed email.
5. The operator has verified the Auth UUID from the DEMO Auth Users view. Do not identify a target from a display name alone.

## DEMO migration-history alignment

The live DEMO database already has the ACL effect introduced by migration `20261128112652`: both `mnty_active_membership` and `mnty_can` deny EXECUTE to `PUBLIC`/`anon`, grant it to `authenticated`, and use an empty `search_path`. The source migration also passed chronological forward replay. Its timestamp is earlier than the already-applied `20261128112653`, so do not apply it out of order through a direct SQL migration call.

An authorized operator should first mark this already-present effect as applied in the DEMO migration history using the Supabase CLI. This changes the history record only; it does not re-run the SQL. The repository's forward migration test pins CLI `2.122.0`, so the matching commands are:

```bash
supabase --version
supabase link --project-ref lkijdgqanbqjudiducjt
supabase migration list --linked
supabase migration repair 20261128112652 --status applied --linked
supabase migration list --linked
```

For Supabase CLI v3 and newer, use the explicit project-ref form instead:

```bash
supabase link --project-ref lkijdgqanbqjudiducjt
supabase migration list --remote=lkijdgqanbqjudiducjt
supabase migration repair 20261128112652 --status applied --remote=lkijdgqanbqjudiducjt
supabase migration list --remote=lkijdgqanbqjudiducjt
```

For either form, verify the target is **MantiqatiX-DEMO** and the version is missing before repair. Review and accept the CLI's hosted-database confirmation prompt only after checking the target and version. Keep the repair interactive; do not add `--yes` to a manual run. Verify the remote list shows all four admin migration versions in timestamp order. Never perform this operation against Production, and never edit `supabase_migrations.schema_migrations` manually.

## Atomic activity-module settings — database and Edge deployed to DEMO

The current development branch includes a new migration:

- `20261128191705_activity_module_settings_atomic_audit.sql`

It creates `public.mnty_platform_admin_save_bizcatalog_settings(jsonb)` as a SECURITY DEFINER RPC with an empty search_path. The RPC checks the authenticated non-anonymous actor against `private.platform_admins`, serializes concurrent settings writes, merges the latest settings row, and inserts the activity-module audit event in the same PostgreSQL transaction. A failed audit insert rolls back the settings update. The live DEMO migration ledger records the deployed migration as version `20261128191705`.

The matching `catalog-platform-admin` Edge Function is deployed to DEMO as ACTIVE version 2. `SAVE_SETTINGS` calls the RPC through a Supabase client carrying the requesting user's JWT. Missing RPC/dependency errors return `503 PLATFORM_SETTINGS_BACKEND_NOT_READY`. The frontend kill switch remains `ACTIVITY_MODULE_ADMIN_WRITE_ENABLED = false`; the activity editor is still read-only until an explicitly approved DEMO Auth identity completes a live authenticated UI acceptance test.

**Live DEMO deployment and SQL verification completed on 2026-11-28.** The migration was applied as version `20261128191705`, then only `catalog-platform-admin` was deployed as version 2. No broad migration push was used.

### Source-to-ledger version comparison — 2026-11-28

A read-only comparison of the checked branch's `supabase/migrations` directory against the live DEMO ledger found:

- 264 migration SQL files, representing 258 distinct 14-digit version identifiers.
- 12 versions recorded in the live DEMO ledger.
- Only 4 exact version identifiers overlap between source and the remote ledger.
- 254 source version identifiers are not recorded in DEMO: 120 are at or before the isolated Production-schema replay checkpoint `20261008222845`, and 134 are newer than that checkpoint.
- The repository has five documented legacy duplicate-version groups. These are explicitly allowlisted by the repository's migration-version validator; new migration filenames must remain unique.

The CI forward-replay count of 138 is specifically the number of repository migration files newer than the isolated checkpoint, replayed against the disposable PostgreSQL 17 baseline. It is **not** evidence that the live DEMO ledger is aligned with those 138 files, and it is not a DEMO migration count.

A full dry-run may therefore expose a large historical migration set. The only safe action is to inspect and reconcile each difference; do not run a broad push, do not use `--include-all`, and do not manufacture migration-history rows for unverified physical effects. A broad push is not an acceptable way to "catch up" this DEMO database.

### Latest live ledger read — 2026-11-28

A read-only Supabase migration listing currently returns **12** live DEMO ledger rows:

`20261026033808`, `20261026034100`, `20261026034449`, `20261026034707`, `20261026034833`, `20261026043029`, `20261026044701`, `20261026063616`, `20261128112058`, `20261128112119`, `20261128112653`, and `20261128191705`.

The ledger still omits `20261128112652`. Its ACL effect is present in DEMO, but the history row still requires the separate interactive CLI repair described earlier. The atomic settings migration is recorded as `20261128191705`. The isolated source replay count of 138 still describes disposable PostgreSQL 17 only; it does not make the remote ledger globally aligned. The branch contains 264 migration files / 258 distinct versions, with 12 live ledger rows and only 4 exact version intersections. **Do not run a broad push or migration up to reconcile historical drift.**

### Deployment and verification evidence

- The atomic settings migration is applied in live DEMO as ledger version `20261128191705`; the migration SQL is source-controlled under the same filename.
- The only Edge Function deployed for this change is `catalog-platform-admin`, now ACTIVE version 2. Its gateway `verify_jwt=false` setting is unchanged so CORS preflight can reach the handler; the handler still validates the Bearer token with Supabase Auth and checks `mnty_can_platform_admin()` before any platform action.
- Live SQL read-back confirms `mnty_platform_admin_save_bizcatalog_settings(jsonb)` is SECURITY DEFINER, has `search_path=""`, denies EXECUTE to `anon`, and grants EXECUTE to `authenticated`. The function itself checks `auth.uid()`, rejects anonymous sessions, and checks the protected `private.platform_admins` registry.
- A live DEMO transaction test succeeded for atomic settings + audit persistence, rejected a non-root synthetic user, deliberately failed the audit insert and confirmed the settings update rolled back, then rolled back the entire test transaction. A follow-up read confirmed no test Auth users, registry rows, audit rows, or settings remained.
- GitHub Actions also passed the chronological PostgreSQL 17 replay with the migration and its behavior test. This is isolated replay evidence, not the live DEMO acceptance test.
- The older history item `20261128112652` remains absent from the live ledger even though its ACL effect is already present. An authorized operator must still run the interactive, DEMO-only CLI history repair documented above. Do not use a broad `db push`, `migration up`, or `--include-all` to reconcile the 254 other source/ledger differences.
- The live authenticated browser acceptance test remains outstanding because the platform-admin registry has zero real identities. Do not add a user merely for testing; first obtain approval for the exact confirmed DEMO Auth account.


The activity editor must remain disabled until an explicitly approved, confirmed DEMO Auth identity has been added to the protected registry and the authenticated save path has passed a live test confirming both the setting row and audit row. Do not create or promote an identity merely to complete this test.

## Bootstrap

Open the SQL Editor while connected to **MantiqatiX-DEMO** as an authorized database operator. Replace the all-zero UUID below with the exact UUID verified in the DEMO Auth Users view. Do not run the statement while the placeholder remains.

```sql
BEGIN;

DO $demo_platform_admin_bootstrap$
DECLARE
  v_user_id uuid := '00000000-0000-0000-0000-000000000000';
BEGIN
  IF v_user_id = '00000000-0000-0000-0000-000000000000' THEN
    RAISE EXCEPTION 'REPLACE_WITH_VERIFIED_DEMO_AUTH_USER_UUID';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM auth.users u
    WHERE u.id = v_user_id
      AND u.email_confirmed_at IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'DEMO_AUTH_USER_MISSING_OR_EMAIL_UNCONFIRMED';
  END IF;

  INSERT INTO private.platform_admins(user_id)
  VALUES (v_user_id)
  ON CONFLICT (user_id) DO NOTHING;
END;
$demo_platform_admin_bootstrap$;

COMMIT;
```

The live DEMO registry currently has only the `user_id` and `created_at` columns. This script therefore does not invent `granted_by` or other audit fields. Record the approval and the operator action in the team's access/change log without publishing the user's email or UUID.

## Verify

After the insert, verify as the authorized operator that the exact approved UUID is present and its Auth account remains confirmed. Then sign in to the DEMO site using that account and verify the server-backed root guard through the application.

Run this read-back query in the DEMO SQL Editor, replacing the UUID with the same verified DEMO Auth UUID. It deliberately does not return the user's email address.

```sql
SELECT
  pa.user_id,
  (u.email_confirmed_at IS NOT NULL) AS email_confirmed,
  c.relrowsecurity AS registry_rls_enabled,
  c.relforcerowsecurity AS registry_force_rls,
  pg_catalog.has_table_privilege('anon','private.platform_admins','SELECT')
    AS anon_can_read_registry,
  pg_catalog.has_table_privilege('authenticated','private.platform_admins','SELECT')
    AS authenticated_can_read_registry,
  pg_catalog.has_function_privilege('authenticated','public.mnty_can_platform_admin()','EXECUTE')
    AS authenticated_can_call_root_guard,
  pg_catalog.has_function_privilege('authenticated','public.is_platform_admin()','EXECUTE')
    AS authenticated_can_call_shared_guard
FROM private.platform_admins pa
JOIN auth.users u ON u.id=pa.user_id
JOIN pg_catalog.pg_class c ON c.oid='private.platform_admins'::regclass
WHERE pa.user_id='REPLACE_WITH_THE_EXACT_DEMO_AUTH_USER_UUID';
```

Expected: exactly one row, `email_confirmed`, `registry_rls_enabled`, `registry_force_rls`, and both authenticated guard-execute values are `true`; both direct registry-read values are `false`. If the query returns no row or any other values, stop and do not weaken the RLS or grants.

The automated PostgreSQL contract already checks that:
- a tenant-level `ADMIN` / `SUPER_ADMIN` cannot pass `mnty_can_platform_admin()` or `is_platform_admin()`;
- a user present in `private.platform_admins` can pass both guards;
- the registry is forced under RLS and has no direct `SELECT` privilege for `anon` or `authenticated`.

Do not grant direct registry access to browser roles as a troubleshooting shortcut.

## Revoke

When access must be removed, obtain the same explicit authorization and delete only the exact DEMO UUID:

```sql
DELETE FROM private.platform_admins
WHERE user_id = 'REPLACE_WITH_THE_EXACT_DEMO_AUTH_USER_UUID';
```

Do not disable RLS, widen grants, or add a tenant membership as a substitute for the protected registry.

## Current state

The three administrative migrations (`112058`, `112119`, and `112653`) and the atomic activity-settings migration (`191705`) are applied to MantiqatiX-DEMO. `catalog-platform-admin` is ACTIVE version 2. The atomic save/audit path passed a live DEMO SQL transaction test, including a forced audit failure and rollback; no test rows remained afterward. The older ACL migration `112652` is still missing from the ledger even though its ACL effect is present and requires the separate interactive CLI history repair. The protected platform-admin registry still contains **zero** identities, so no real user has been promoted and the live authenticated UI acceptance test has not been performed. The activity editor remains read-only. Production and GitHub Pages production have not been changed.


## Corrected live-state note — 2026-11-28

- DEMO migration ledger count is **12**, not 11. The four version IDs relevant to the earlier admin compatibility chain have three rows present (`112058`, `112119`, `112653`) and one history row missing (`112652`); the atomic activity-settings migration is separately recorded as `191705`.
- Do not proceed to user bootstrap until the version `112652` history-only repair has been completed and verified via the interactive CLI sequence above. The repair must target only `lkijdgqanbqjudiducjt`.
- The current public Pages validation has passed its live DEMO HTTP smoke: CORS preflight passed, anonymous platform-admin POST was denied with 401, disallowed-origin POST was denied with 403, and the sanitized public activity-module projection passed with private settings excluded.
- The editor remains read-only until an owner-approved, confirmed DEMO Auth user is explicitly selected and completes a live authenticated acceptance test.
