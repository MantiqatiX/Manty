# AI Studio R7 Source Reconciliation — 2026-12-04

## Executive decision

The attached `bizcatalog-manager (11).zip` is retained as an **historical R7 feature/design source**, not as the active production release or the current source of truth. No R7 files have been copied over the active catalog app, and no R7 migration or backend has been applied to either connected Supabase project.

The active application and authorization/data authority remain the current GitHub repository plus the connected Supabase Production project. The P4 branch remains a Draft candidate and must pass exact-head CI before merge.

## Source inventory

| Source | Version / observed identity | Current classification |
|---|---|---|
| AI Studio archive | `R7-v7.0.0`, built `2026-11-10T19:20:00Z`, tag `MantiqaTix-R7-Production-Release-v19` | Historical feature inventory; not independently release-certified |
| GitHub repository | `MantiqatiX/Manty`, current `main` baseline | Active application source |
| P4 implementation | `feat/p4-operational-reports-20261203`, PR #1246 | Unmerged release candidate |
| Supabase Production | `MANTIQATIX FINAL`, ref `moyhiluyhjsujhwlyeuu` | Current live database/authorization authority |
| Supabase DEMO | `MantiqatiX-DEMO`, ref `lkijdgqanbqjudiducjt` | Isolated development/verification project |

## R7 archive findings

### Project reference mismatch

The R7 `RELEASE_MANIFEST_R7.json` specifies:

- Ref: `moyhiluyhjsujhwlyweuu`
- URL: `https://moyhiluyhjsujhwlyweuu.supabase.co`

That ref is **not** one of the projects currently connected to the Supabase workspace. The actual Production ref is `moyhiluyhjsujhwlyeuu` (without the extra `w`); the separate DEMO ref is `lkijdgqanbqjudiducjt`.

This is a blocking configuration mismatch for any deployment or data migration based on the R7 manifest. Do not use the manifest URL, keys, or schema target as a deployment destination.

### Persistence architecture conflict

The R7 manifest describes its architecture as:

`Dual-Engine (Local Authoritative JSON + Supabase PostgreSQL)`

The archived `server.ts` implements `writeProductionDb()` which writes `.data/production-live-db.json`; `ensureProductionDb()` reads this local JSON first and creates a default database when the file is absent or invalid. The same file also exposes separate manual `/api/supabase/sync` and `/api/supabase/pull` routes.

That is not equivalent to the current source-of-truth requirement that Supabase remains authoritative for identity, authorization, and persisted application data. The archive's `.data` folder is not included in this ZIP; the default initialization path constructs a local seed payload with 26 business records. This source must not be deployed as-is or treated as a production data restore.

### Security claims require independent verification

The R7 `SECURITY_REPORT.md`, `DATABASE_SECURITY_REPORT.md`, `TEST_REPORT.md`, and `RELEASE_REPORT.md` label the implementation hardened/verified and report 99/99 unit tests and 16 quality categories passing. These are archive-authored reports dated around 2026-11-10; the ZIP does not contain a current CI run tied to the connected Production project or proof that its referenced Supabase project exists.

Specific differences requiring review before any selective reuse:

- The sample RLS policies in `DATABASE_SECURITY_REPORT.md` use `auth.role()` and JWT role claims directly. Those examples have not been reconciled against the current Production schema, current authorization helpers, or present Supabase guidance.
- `server.ts` has a global security-header/rate-limit middleware; authorization therefore depends on each route's local checks. The report's broad “default deny” claim has not been independently established route by route.
- The sample local seed and backup/restore behavior must be separated from real tenant data and current server-side authorization before reuse.
- Secret variable names appear in `.env.example` and server code, but the archive does not include an authoritative live secret inventory. Never copy or publish secret values from local developer environments.

These observations identify reconciliation work; they are not, by themselves, proof that every archived route or policy is exploitable.

## Reusable feature candidates

The archive contains valuable feature/UI material including:

- Unified enterprise/admin dashboard and commission rules screen.
- Supabase schema/backup inspection UI.
- Marketing, CRM, analytics, booking and merchant tools.
- MantyGo bidding/progression UI and an Android WebView wrapper.
- A 15-sector seed taxonomy and several utility/test modules.

Some of these capabilities already have active equivalents in the current repository. Before adopting an archived component, map its dependencies to the active equivalent and verify that all writes go through current Supabase Edge/RPC authorization, tenant/business/branch scope, and audit contracts. Do not duplicate a system merely because the archived file has a different name.

## Reconciliation map

| Concern | R7 archive | Current authoritative path | Required action |
|---|---|---|---|
| Identity / roles | Express token/session implementation | Supabase Auth plus protected registry/RPC/Edge authorization | Reuse only reviewed UX; never transplant archived role authority |
| Data persistence | Local JSON primary with manual cloud sync | Supabase Production | No JSON-primary runtime; migrate data only through an explicit audited migration plan |
| Admin settings/audit | R7 local/API paths | `catalog-platform-admin` Edge + service-role-only transaction-atomic RPC | Current P4 path is being verified on DEMO |
| Activity taxonomy | R7 15-sector seed data | Current canonical Activity → Specialty taxonomy | Reconcile IDs and labels; never create parallel taxonomies |
| Finance/payments | R7 Express wallet/Paymob logic | Current database-backed financial RPCs and provider webhooks | Reuse business rules only after contract and idempotency parity tests |
| Backup/restore | Local JSON export/import | Current Supabase backup/PITR and documented restore process | Treat R7 backup code as a reference, not as a replacement for database recovery |
| Android | R7 WebView wrapper | Current Android/mobile delivery inventory | Preserve archive; verify URL, auth/deep links, storage, notification and release signing before reuse |

## Verification evidence and limitations

- The connected Supabase project list confirms the Production and DEMO refs stated above; the R7 manifest ref does not match either.
- The R7 archive's own release/test documents claim a successful build and 99/99 tests, but they are not current-head CI evidence.
- No R7 server, SQL migration, or database seed has been deployed to Production.
- No R7 ZIP files have overwritten current repository files.
- Current P4 CI and Preview verification remain separate release gates; an older READY Preview is not evidence for a newer commit.

## Operating decision

1. Preserve the original AI Studio ZIP unchanged as a source artifact.
2. Keep the active GitHub repository and connected Production Supabase project as the implementation authority.
3. Use R7 only for feature discovery and design comparisons.
4. Reimplement selected capabilities through current Supabase schemas, Edge Functions, RPCs, scoped authorization, audit, and tests.
5. Never use the archive's mismatched Supabase reference or local JSON as a Production deployment/restore target.
