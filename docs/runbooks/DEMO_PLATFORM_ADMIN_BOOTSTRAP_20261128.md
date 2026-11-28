# MantiqatiX-DEMO — Platform Admin Bootstrap

**Status:** Explicit operator action required. No administrator identity is created or promoted by this runbook.

## Scope and safety

This procedure applies only to the isolated Supabase project **MantiqatiX-DEMO** (`lkijdgqanbqjudiducjt`). It must not be run against Production.

Never copy a Production user ID, email, session, service-role key, or database credential into DEMO. Create or verify a separate Auth account inside the DEMO project.

The root-convergence migration makes `private.platform_admins` the only source of platform-root authority. A tenant `OWNER`, `ADMIN`, or `SUPER_ADMIN` membership does not grant platform-root access. No administrator is seeded by the migration.

## Preconditions

1. PR #1216 has been reviewed and intentionally applied to the DEMO project only.
2. The DEMO migration ledger shows all four versions, in timestamp order:
   - `20261128112058_demo_platform_root_authority_convergence`
   - `20261128112119_demo_admin_control_center_compatibility`
   - `20261128112652_demo_permission_helper_execute_acl`
   - `20261128112653_demo_mnty_permission_helper_empty_search_path`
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

## Atomic activity-module settings — source ready, DEMO deployment pending

The current development branch includes a new migration:

- `20261128175538_activity_module_settings_atomic_audit.sql`

It creates `public.mnty_platform_admin_save_bizcatalog_settings(jsonb)` as a SECURITY DEFINER RPC with an empty search_path. The RPC checks the authenticated non-anonymous actor against `private.platform_admins`, serializes concurrent settings writes, merges the latest settings row, and inserts the activity-module audit event in the same PostgreSQL transaction. A failed audit insert rolls back the settings update.

The matching `catalog-platform-admin` branch source calls this RPC through a Supabase client carrying the requesting user's JWT. Missing RPC/dependency errors return `503 PLATFORM_SETTINGS_BACKEND_NOT_READY`. The frontend kill switch remains `ACTIVITY_MODULE_ADMIN_WRITE_ENABLED = false`; the activity editor is read-only until the migration and Edge Function have both been deployed and live-verified.

**This migration has not been applied to live DEMO.** The currently deployed DEMO `catalog-platform-admin` is still version 1 and does not include this new atomic RPC call. Do not deploy the Edge Function before the database migration exists.

### Source-to-ledger version comparison — 2026-11-28

A read-only comparison of the checked branch's `supabase/migrations` directory against the live DEMO ledger found:

- 264 migration SQL files, representing 258 distinct 14-digit version identifiers.
- 11 versions recorded in the live DEMO ledger.
- Only 3 exact version identifiers overlap between source and the remote ledger.
- 255 source version identifiers are not recorded in DEMO: 120 are at or before the isolated Production-schema replay checkpoint `20261008222845`, and 135 are newer than that checkpoint.
- The repository has five documented legacy duplicate-version groups. These are explicitly allowlisted by the repository's migration-version validator; new migration filenames must remain unique.

The CI forward-replay count of 138 is specifically the number of repository migration files newer than the isolated checkpoint, replayed against the disposable PostgreSQL 17 baseline. It is **not** evidence that the live DEMO ledger is aligned with those 138 files, and it is not a DEMO migration count.

A full dry-run may therefore expose a large historical migration set. The only safe action is to inspect and reconcile each difference; do not run a broad push, do not use `--include-all`, and do not manufacture migration-history rows for unverified physical effects. A broad push is not an acceptable way to "catch up" this DEMO database.

### Latest live ledger read — 2026-11-28

A read-only Supabase migration listing returned 11 live DEMO ledger rows:

`20261026033808`, `20261026034100`, `20261026034449`, `20261026034707`, `20261026034833`, `20261026043029`, `20261026044701`, `20261026063616`, `20261128112058`, `20261128112119`, and `20261128112653`.

The ledger still omits both `20261128112652` and the new `20261128175538`. The isolated source replay applies 138 repository migrations, so the live ledger is not aligned with the full source migration history. Treat the dry-run as a mandatory inspection, not as an expected one-migration preview. **Do not run a broad push unless its full preview contains exactly the new migration and nothing else.** If the preview includes other source versions, stop; no migration has been applied to live DEMO from this follow-on.

### Controlled DEMO deployment sequence

After the missing `20261128112652` history entry has been repaired and the remote migration list has been re-read:

1. Keep the CLI linked only to `lkijdgqanbqjudiducjt`. Re-run `supabase migration list` and inspect every local/remote difference.
2. Preview the complete migration deployment:
   - CLI v2: `supabase db push --dry-run --linked`
   - CLI v3+: `supabase db push --dry-run --remote=lkijdgqanbqjudiducjt`
3. Proceed only if the preview contains **exactly one pending migration**: `20261128175538_activity_module_settings_atomic_audit.sql`, with no other historical migrations, custom-role changes, seed operations, or Vault changes. If anything else is listed, stop; do not run `db push`, `migration up`, or `--include-all` until the additional drift has its own reviewed reconciliation plan.
4. If and only if the preview is exact and the operator has approved applying this PR to DEMO, execute the same `db push` command interactively and review the CLI's target and change summary before confirming. Do not use `--yes`.
5. Re-run `supabase migration list` and verify `20261128175538` is recorded as applied.
6. Only then deploy this one Edge Function from the reviewed branch. Use CLI v2: `supabase functions deploy catalog-platform-admin --project-ref lkijdgqanbqjudiducjt`. Use CLI v3+: `supabase functions deploy catalog-platform-admin --remote=lkijdgqanbqjudiducjt`. Do not deploy all functions.
7. Read back the function version/source and verify the SQL RPC has `prosecdef=true`, `search_path=""`, no EXECUTE for `anon`, and EXECUTE for `authenticated`.

Official CLI references: [database migration deployment](https://supabase.com/docs/guides/deployment/database-migrations), [CLI db push](https://supabase.com/docs/reference/cli/supabase-db-push), and [Supabase CLI v3 migration guide](https://supabase.com/docs/guides/local-development/cli/migrating-to-v3).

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

The three administrative migrations (`112058`, `112119`, and `112653`) are applied to MantiqatiX-DEMO, and `catalog-platform-admin` is deployed there as ACTIVE version 1. The new source migration `20261128175538_activity_module_settings_atomic_audit` is **not applied** to live DEMO; follow the controlled preview/deploy sequence above only after the migration-history repair and exact dry-run review. The ACL effect of source migration `112652` is already present and its chronological replay passed; its single migration-history record still requires the explicit CLI repair above. The registry currently contains **zero** platform-admin identities; this runbook has not been executed and no user has been promoted. The direct DEMO HTTP smoke test passed for allowed-origin preflight, anonymous 401 rejection, and disallowed-origin 403 rejection; no authenticated admin action was attempted. Production and GitHub Pages production have not been changed.
