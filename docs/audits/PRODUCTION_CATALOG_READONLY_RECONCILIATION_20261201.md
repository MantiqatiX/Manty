# Production Catalog Release — Read-only Reconciliation Addendum

**Checked:** 2026-12-01  
**Production project:** `moyhiluyhjsujhwlyeuu`  
**Scope:** Catalog RPC authorization, price-version serialization, migration identity, and public contact consent.  
**Method:** Read-only Supabase SQL inspection plus exact source-to-ledger statement comparisons. No Production data, schema, migration history, or Edge Function was changed.

## 1. Live migration ledger

The live Production ledger currently contains **317 rows**, latest version **`20261130214439`** (`rc929_orders_confirmed_auth_claim_guard`).

An exact ID intersection against the 89 immutable source-version IDs listed by the release manifest returned:

- Required source IDs: 89
- Exact IDs found: 0
- Exact IDs not found: 89

This is an **identity mismatch**, not evidence that all 89 corresponding SQL effects are absent. The following two in-scope source migrations have been independently verified as exact statement aliases of existing Production ledger rows:

| Source migration | Existing Production row | Verification |
|---|---|---|
| `20261126010000_rc928_catalog_profile_promotional_gallery_atomic_write.sql` | `20261130214332` — `rc928_catalog_profile_promotional_gallery_atomic_write` | Exact stored statement equals source file |
| `20261126030000_rc929_orders_confirmed_auth_claim_guard.sql` | `20261130214439` — `rc929_orders_confirmed_auth_claim_guard` | Exact stored statement equals source file |

Source blob SHAs: RC928 `d9ffde5d6dbc853fa80091b17aa5089972bb7769`; RC929 `50df33df80bfa168e45e722f7d8ad7f1207cece9`.

These aliases establish that the two SQL effects are present under different ledger identifiers. They do **not** repair the source-ID history. Do not replay either migration and do not fabricate version rows. The ledger/source identity gate remains blocked until a controlled history-reconciliation procedure is approved and completed.

The three previously documented aliases remain a separate, unresolved history-repair item.

## 2. Catalog RPC state in Production

Read-only inspection of the three direct catalog RPCs found:

| RPC | SECURITY DEFINER | Search path | Explicit confirmed-Auth claim | Anonymous EXECUTE |
|---|---:|---|---:|---:|
| `upsert_catalog_item_backend` | Yes | `public` | Missing | No |
| `upsert_catalog_price_backend` | Yes | `public` | Missing | No |
| `update_catalog_item_status_backend` | Yes | `public` | Missing | No |

All three preserve an authenticated EXECUTE grant and include tenant/business/branch membership checks. The missing condition is the strict confirmed-identity boundary:

`auth.uid() IS NOT NULL AND (auth.jwt()->>'is_anonymous') IS DISTINCT FROM 'false'`

The live price writer also reads `MAX(version)` without a preceding transaction-scoped advisory lock. The unique null-safe item/branch/version index required by RC486 is absent.

Current `catalog_item_prices` data:
- 30 rows
- 0 null versions
- 0 null prices
- 0 duplicate item/branch/version groups

The data currently has no observed duplicates; this does not replace the missing lock and unique index.

## 3. Platform-admin root and RC484 preflight

Production contains `private.platform_admins`. Its live posture is:

- RLS enabled; FORCE RLS is not yet enabled.
- `user_id` has UUID type.
- No direct SELECT/INSERT/UPDATE/DELETE table privileges for `anon` or `authenticated`.
- Table owner and `public.is_platform_admin()` function owner are both `postgres`; the owner role has BYPASSRLS.
- Existing helper is not SECURITY DEFINER, uses `search_path=public`, and does not reference `private.platform_admins`.
- 57 policies across 24 tables reference `public.is_platform_admin()`.

A read-only evaluation of **every RC484 source preflight predicate** returned PASS. This is only a preflight assessment; RC484 was not applied. Because RC484 changes the meaning of platform-root authority across those 57 policies, it still requires coordinated release review and regression checks before execution.

## 4. Correct catalog repair sequence

The current state does not satisfy the preconditions for running RC923 or RC925 directly. The source sequence is:

1. Reconcile and apply the registry-backed platform-admin root (RC484) under a coordinated release plan.
2. Apply the registry-root catalog RPC definitions (RC485).
3. Apply price serialization and the unique index (RC486).
4. Apply the initial direct-RPC anonymous-auth boundary (RC923).
5. Apply the strict explicit-confirmed-identity guard across the seven catalog RPCs (RC925).

The order matters. RC923/RC925 preflights intentionally reject a database that has not first met the registry-root, empty-search-path, and RC486 serialization contracts. Do not apply them individually or skip prerequisites.

## 5. Public catalog contact-consent gate

The live Production read returned:
- Published businesses: 10
- Businesses with audited public-contact consent: 0
- Published businesses without public-contact consent: 10

Therefore public business WhatsApp/phone contact remains hidden until each owner records explicit consent. This is the expected fail-closed behavior, not a catalog rendering failure.

The public WhatsApp checkout path remains read-only and does not invoke order/payment/Paymob endpoints. This does not disable payment modules elsewhere in the platform.

## 6. Release disposition

**Status: BLOCKED — no Production mutation performed.**

The frontend PR checks and browser E2E passed on PR head `0505f841ec96e514dca40ce44442d1b025f4a740`. The Pages workflow's validation completed, but its actual deployment job was skipped for the pull request. The Vercel check separately reported the account's daily deployment limit; it did not report an application build error.

This addendum does not certify Production readiness, does not replace the formal 89-version migration reconciliation, and does not authorize Production DDL or Edge Function deployment.


## 7. Expanded 89-file source-to-ledger comparison

A read-only comparison fetched all 89 SQL files named in the release validator and tested whether each complete source file was byte-for-byte equal to any single stored SQL statement in any Production `schema_migrations.statements` entry.

- Source files checked: **89**
- Exact full-file statement matches: **2** (RC928 and RC929, already documented above)
- No exact full-file statement match found: **87**

This comparison is intentionally narrow. Supabase can store a migration as multiple statements, and earlier migrations may have been edited, renamed, replayed as forward repairs, or represented by aliases. Therefore, **87 unmatched full-file comparisons do not prove 87 missing database effects**. Each unmatched migration still requires object/policy/function/ACL evidence or an approved source-to-ledger alias before any replay decision.

## 8. Current prerequisite read-back matrix

A fresh read-only Production query evaluated the live contracts directly:

| Required contract | Current result | Evidence |
|---|---|---|
| RC464 registry-backed `mnty_can_platform_admin()` | Not present | Helper still delegates to `public.mnty_can('admin',...)`; not registry-backed |
| RC464 preflight | PASS | Registry RLS/owner, 4 global RPCs, 4 helper callers, 3 policy preconditions, and client-privilege checks pass |
| RC484 registry-backed `is_platform_admin()` | Not present | Current helper still checks tenant `user_memberships`, uses `search_path=public`, and is not SECURITY DEFINER |
| RC484 preflight | PASS | Registry UUID/RLS, matching BYPASSRLS owner, no client privileges, and 57 policies across 24 tables pass |
| RC485 prerequisite | FAIL | `is_platform_admin()` does not yet reference `private.platform_admins` as a SECURITY DEFINER with empty search path |
| RC486 price serialization | FAIL | No advisory xact lock, no lock-before-MAX, no empty search path, no required unique index |
| RC923 direct RPC gate | FAIL | 0 of 3 current direct catalog RPCs meet the registry-root, empty-search-path, Auth-claim source contract |
| RC925 strict seven-RPC gate | FAIL | The seven-RPC migration remains dependent on RC485/RC486/RC923 and has not been shown safe to apply directly |

The price table currently has 30 rows, zero NULL versions, zero NULL prices, and zero duplicate `(catalog_item_id, coalesce(branch_id,''), version)` groups. Thus RC486's data preflight appears clean, but its missing index and function replacement are still required.

## 9. Revised release decision

The Production authorization repair is **not ready for direct execution**. RC464 and RC484 static/database preflights pass, but these are not migration approvals and do not establish that the earlier chronological release chain is reconciled. RC485, RC486, RC923, and RC925 fail their live prerequisites today.

Next safe engineering action: complete a full source/effect reconciliation for the 87 unmatched migrations, preserve every existing ledger row, run the complete chronological replay against a disposable schema matching the Production checkpoint, and assemble backup/restore plus rollback evidence. Only after those proofs and explicit release authorization should any migration be applied to Production.
