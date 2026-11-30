# Production Read-Only Recheck — 2026-11-30

**Canonical Supabase project:** `MANTIQATIX FINAL` (`moyhiluyhjsujhwlyeuu`)  
**Project state:** `ACTIVE_HEALTHY`  
**PostgreSQL:** 17.6.1.155  
**Evidence mode:** read-only Supabase project inventory, migration inventory, PostgreSQL catalog/ACL/policy queries, Security Advisor, GitHub Actions and Vercel metadata.  
**Production mutations:** NONE.

## 1. Migration ledger and release contract

- Live Supabase migration inventory: **315 rows**, latest `20261128075604` (`resume_catalog_media_cleanup_after_safe_retention`).
- PR #1228 candidate release contract: **92 unique, chronologically ordered required source versions**.
- Direct exact-version intersection: **0/92**; all 92 source identifiers are absent as exact ledger version IDs.
- This is an **identity gap**, not proof that every corresponding physical effect is absent. Known exact SQL aliases and physical effects must be evaluated separately.
- The PR's PostgreSQL 17 chronological replay passed on a disposable database. It does not apply migrations to Production and is not a Production backup/restore rehearsal.

Evidence:
- [Production PostgreSQL 17 forward migration replay — run 46326529216](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46326529216)
- [PR #1228](https://github.com/islamnagy2022-eng/MantiqatiX/pull/1228)

## 2. Provider-profile direct Data API exposure

Read-only catalog checks against `public.marketing_provider_profiles` returned:

| Check | Live result |
|---|---:|
| RLS enabled | true |
| FORCE RLS | true |
| Effective table SELECT for `anon` | true |
| Effective table SELECT for `authenticated` | true |
| Effective table SELECT for `service_role` | true |
| `anon` column SELECT on `owner_user_id` | true |
| `anon` column SELECT on `settings` | true |
| `authenticated` column SELECT on `settings` | true |

The live policy inventory contains exactly these three policies:

1. `Public can view active marketing providers` — permissive SELECT for `anon` and `authenticated`, predicate `status = 'ACTIVE'`.
2. `CRM managers view marketing providers` — permissive SELECT for `authenticated`; the live predicate checks active membership and broad roles (`SUPER_ADMIN`, `ADMIN`, `OWNER`, `MANAGER`, `BUSINESS_OWNER`) but does not scope the row to the member's tenant/business.
3. `Owners manage their marketing provider profile` — permissive ALL for `authenticated`, bound to `auth.uid() = owner_user_id` and a non-anonymous claim.

**Interpretation:** the public active-row policy plus effective table/column privileges allows direct anonymous PostgREST reads of active provider-profile rows, including the `owner_user_id` and `settings` columns. The broad CRM policy is also not tenant/business-scoped. This is a live privacy exposure, not merely a frontend display issue. The audit selected catalog metadata and policy definitions only; it did **not** read provider-profile records or values and does not claim that data was exfiltrated.

PR #1228 contains the source-only RC115/RC116/RC931 correction and adversarial PostgreSQL tests. Those migrations have not been applied to Production. The current PR branch must remain Draft until the complete ordered release prerequisites and owner-controlled backup/restore gate are satisfied.

Exact-head tests on PR #1228:
- [RC931 provider-profile public-read retirement — run 46326529251](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46326529251): success.
- [Forward Migration Chain Replay — run 46326529216](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46326529216): success.
- [Primary Catalog Frontend Validation — run 46326529241](https://github.com/islamnagy2022-eng/MantiqatiX/actions/runs/46326529241): success.

These are exact-head/disposable validation results, not live deployment or Production migration evidence.

## 3. Security Advisor disposition

Fresh Security Advisor results included:

- **10** RLS-enabled tables with no policies (INFO). This is not automatically a vulnerability: these surfaces may be intentionally fail-closed. Verify effective client grants and the intended service/RPC access path before changing them.
- **1** anonymous-callable SECURITY DEFINER function: `get_mnty_targeted_advertisements`. Repository security evidence classifies it as the intentional public ad-serving RPC. Its live definition has an empty `search_path`, schema-qualified relations, active/approved/date-window filters, a seven-column output contract, and a limit clamped to 1–50. Do not revoke it merely to silence the Advisor.
- **65** authenticated-callable SECURITY DEFINER functions. This is a review population, not 65 confirmed vulnerabilities; review each function's body, delegated authorization, signature and caller contract. Do not blanket-revoke.
- Anonymous-Auth policy warnings remain across multiple tables. The Advisor is not sufficient to decide whether each policy is unsafe; inspect the actual predicate and anonymous-JWT behavior before changing it.
- **Leaked Password Protection is disabled** in Supabase Auth. This requires an authorized owner to enable the managed Auth setting and validate password flows. No Auth setting was changed.

Remediation reference: [Supabase leaked-password protection](https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection).

## 4. Targeted-advertisement scope note

The public ad RPC is intentionally anonymous-readable. A separate read-only review documented a server-side geographic fallback defect: an unmatched ordinary center/governorate-targeted ad can be assigned `match_level='GLOBAL'`. The current frontend source has a fail-closed identity-prefix check and regression test: only IDs prefixed `GLOBAL-` are accepted with `GLOBAL`, and the inverse mismatch is rejected. This is a **client-side mitigation** only; the Production SQL function still needs a separate forward repair and isolated PostgreSQL regression before that server-side issue can be marked closed. No ad rows or campaigns were read or created in this recheck.

## 5. Deployment and backup state

- Vercel project `mnti-demo` latest Production deployment was `READY` on `main`, commit `d037b103e5d0ce30caa6f8393f6301f6a48265c6`, created 2026-11-29 15:32 UTC.
- No Vercel Preview deployment was found for PR #1228 head `a124c7d6863bd9a141a528f3f12877de2948322d`. The PR has not been preview-deployed.
- The Vercel demo root returned HTTP 200; the last-hour runtime error query returned no errors. The returned HTML's canonical URL points to GitHub Pages and the response carries `X-Robots-Tag: noindex`; treat this as the `mnti-demo` project environment, not independent proof of the canonical public-site SEO state.
- An actual encrypted Production database/Storage export, off-site retrieval/integrity verification, Vault/Auth recovery, independent PostgreSQL 17 restore, rollback rehearsal and measured RPO/RTO remain **NOT VERIFIED**.

## 6. Release decision and safety boundary

`FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`.

Do not apply RC931 independently, repair migration history by fabricating rows, replay the 92 migrations blindly, deploy critical Edge functions individually, or perform direct Production policy/ACL changes. Resolve exact migration aliases and physical effects, run the approved full chronological release, and complete owner-controlled backup/restore and rollback evidence before a coordinated Production window.

**No Production migration, SQL write, Auth-setting mutation, GRANT/REVOKE, RLS/policy change, Storage mutation, Edge Function deployment, payment, wallet, settlement, or business/customer-row mutation was performed for this recheck.**
