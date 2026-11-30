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


## 7. Follow-up verification — 2026-11-30

### RLS Advisor no-policy classification

The current Security Advisor's 10 RLS-enabled/no-policy INFO findings were checked against live table ACLs. For all ten below, effective direct table SELECT/INSERT/UPDATE/DELETE for `anon` and `authenticated` is false:

- `business_employees`
- `business_job_positions`
- `commission_rule_audit`
- `digital_page_payment_events`
- `directory_listing_claim_requests`
- `directory_source_permission_evidence`
- `mnty_catalog_media_retention_state`
- `platform_custom_roles`
- `platform_role_assignments`
- `public_directory_listings`

RLS is enabled on all ten; FORCE RLS is false on `digital_page_payment_events` and `mnty_catalog_media_retention_state`, and true on the other eight. Three tables have service-role SELECT/INSERT/UPDATE grants (`directory_listing_claim_requests`, `directory_source_permission_evidence`, `mnty_catalog_media_retention_state`); the remaining seven do not. These ten Advisor findings are informational/fail-closed for the browser API roles based on direct table ACLs. They are not the same as the confirmed `marketing_provider_profiles` direct-read issue. No grants, policies or table rows were changed/read.

### DEMO project and Vercel Preview isolation

- Live `MantiqatiX-DEMO` project state: `ACTIVE_HEALTHY`, PostgreSQL `17.11.0.003`.
- Live Demo Edge inventory now includes `catalog-platform-admin` v2 ACTIVE, `public-catalog` v1 ACTIVE, `public-catalog-directory` v1 ACTIVE, and the listed demo-only membership/order/catalog/appointment functions. `catalog-admin` and `ai-gemini-proxy` were not present in the current Edge inventory.
- Read-only schema presence check: `platform_custom_roles`, `platform_role_assignments` and `mnty_platform_has_permission` exist; `platform_role_permissions`, `platform_permission_definitions`, `activity_module_settings` and `activity_module_settings_audit` do not. An ACTIVE Edge version does not prove full Super Admin or merchant workflow readiness. No Demo rows or write actions were used for this inventory.
- PR branch `fix/rc931-provider-profile-boundary-main-20261130` now has Preview-only `VITE_BASE_PATH=/`, `VITE_MANTIQATIX_RUNTIME=demo`, `VITE_SUPABASE_URL` set to the Demo project URL, and an encrypted `VITE_SUPABASE_PUBLISHABLE_KEY`. The latter was compared to the active Publishable key returned by the Demo Supabase project and matched. The production application source now selects Demo only when the explicit flag is present, rejects wrong/missing URL/key, and uses `mantiqatix.demo.auth`; the published `public/config.js` and Production target remain unchanged.
- Vercel project SSO protection is enabled. The extant Preview deployment `dpl_u8KLeDtNW8T4tUsTjhs5Qaji48YN` was built on older commit `8d678d7` before the isolation changes. Its HTML returned 200 but referenced `/MantiqatiX/assets/*`, which returned 404; the corresponding root `/assets/*` files returned 200. **Do not use this older Preview for interactive tests.**
- Vercel deployment creation for the later code commit was blocked by the Hobby daily deployment quota (HTTP 402, `api-deployments-free-per-day`, 24-hour retry window). No newer Preview exists for the branch's isolation code yet. The branch-scoped environment variables are prepared for the next permitted Preview build; build-and-asset smoke must be repeated then.
- The existing Vercel Production deployment remains on `main`; no Production Vercel environment variable or alias was changed.

### Exact-head CI checkpoint

- Code-bearing commit `633afdda8ae05fa3f4fcf0fbfa47fbf6dc9cab5e`: **25/25 GitHub Actions workflow groups completed successfully**, including Primary Catalog Frontend Validation (TypeScript, DEMO runtime validator, catalog build, employee RBAC PostgreSQL and browser Playwright E2E), RC931 provider-profile privacy tests, and the full chronological 92-version PostgreSQL 17 disposable replay. The forward replay completed every source-contract check, restored the captured schema checkpoint, and applied every later migration in timestamp order to the isolated database.
- Subsequent branch commits `6c45bb5`, `4ca2ea3`, `9922dc9` and `b24bd7f` update runbooks/validators only. The fresh 25-workflow rerun for the latest documentation head `b24bd7f3e1056028251366fb1a0a872394ce3aad` has been queued but had not completed at this report's timestamp. Do not claim those follow-up runs passed until the current run set finishes.

**Production boundary:** No Production database, migration history, Auth setting, grant, RLS policy, Storage, Edge Function, payment, wallet, settlement or business/customer row was changed in these follow-up checks.


## 8. Preview CORS verification — 2026-11-30

Read-only deployed Edge source inspection of the isolated DEMO project found that `public-catalog-directory` v1, `public-catalog` v1 and `catalog-platform-admin` v2 only allow the GitHub Pages origin and listed localhost origins. All three currently omit the Vercel Preview host, so browser calls from the Vercel Preview origin will fail CORS even after static asset routing and DEMO runtime configuration are corrected.

A source-only repair was added on the PR branch:
- Shared helper: `supabase/functions/_shared/mantiqatix-preview-origin.mjs`.
- Only accepts HTTPS origins on the project-specific host pattern `mnti-demo-*-islamnagy2022-6503.vercel.app`; rejects other Vercel projects/workspaces, HTTP, non-default ports, credentials and non-origin URLs.
- Wired into `public-catalog-directory`, `public-catalog` and `catalog-platform-admin` response headers without changing the existing GitHub Pages/localhost allowlist.
- Added `mantiqatix-preview-origin.test.mjs`, extended `validate-public-contact-visibility.mjs`, and added Node test + Deno type-check coverage for all three Edge entrypoints to the Public Catalog Contact Privacy workflow.

**Deployment state:** this fix is source-only. It has not been deployed to the DEMO Edge Functions, and no Production Edge Function was deployed. The current public Edge bundles remain unchanged and will still reject the Vercel Preview origin until the isolated DEMO deployment is explicitly reviewed and updated. Exact bundle parity must be resolved before replacing the deployed functions. The Vercel build quota remains a separate blocker.


### Exact CORS source validation result — 2026-11-30

The updated `Public Catalog Contact Privacy` GitHub Actions run **46346651358** completed successfully on code commit `fc49bfb348acf6d8a637b49df8ff55188ffb7eee`. All steps passed:
- explicit public-contact projection tests;
- MantiqatiX Vercel Preview CORS allowlist Node tests;
- public-contact source contract validator, including all three CORS entrypoint bindings;
- Deno type-check of `public-catalog-directory`, `public-catalog`, `catalog-admin` and `catalog-platform-admin`.

A separate local execution of the 14 origin acceptance/rejection cases also passed. This validates the **source** helper only. The deployed DEMO Edge functions still have their old CORS allowlists and have not been redeployed. No Production Edge deployment occurred.

For the same code commit, the latest broad 26-run workflow snapshot had 17 success, 3 cancelled, 3 in progress, 3 queued, and zero failures. The three cancellations include Primary Catalog Frontend Validation and deployment workflows superseded by rapid branch pushes; the earlier complete code checkpoint `633afdd` remains 25/25 passed. Do not describe the entire later 26-run set as all green.


### DEMO Edge bundle parity check — 2026-11-30

A read-only comparison of deployed DEMO Edge files against the current PR source shows why a whole-function redeploy is not safe:

- `public-catalog-directory` v1: deployed entrypoint is 400 lines; current source is 401. The deployed code lacks `logo_image_source` and `cover_image_source` in the public profile projection, uses its deployment package's `./_shared` import paths, and has no Vercel-origin matcher.
- `public-catalog` v1: deployed entrypoint is 270 lines; current source is 273. It lacks the new image provenance fields, uses package-local `./_shared` imports, and has no Vercel-origin matcher.
- `catalog-platform-admin` v2: deployed entrypoint is 1,036 lines; current source is 1,049. Beyond the package import path and CORS difference, the deployed `SAVE_SETTINGS` path performs a direct read/merge/upsert and separate audit write, while current source delegates to `mnty_platform_admin_save_bizcatalog_settings(jsonb)` for atomic settings + audit. These are materially different behavior, not a formatting-only drift.

A separate read-only DEMO catalog check verified:
- `public.bizcatalog_platform_settings` exists.
- `public.mnty_platform_admin_save_bizcatalog_settings(jsonb)` exists, owner `postgres`, SECURITY DEFINER, empty `search_path`, EXECUTE denied to `anon` and granted to `authenticated`/ `service_role`.
- `activity_module_settings` and `activity_module_settings_audit` are still absent.

**Decision:** do not upload the current GitHub source over any deployed DEMO Edge function yet. Keep the narrowly tested CORS fix source-only. If a DEMO-only hotfix becomes necessary, preserve the deployed business logic and make a focused, reviewed CORS-only patch to each deployed bundle, then exercise preflight and GET/POST paths from the actual Preview origin. No Demo or Production Edge deployment was performed during this comparison.


### CORS guard correction — 2026-11-30

Review of the full request path found an early `ORIGIN_NOT_ALLOWED` guard before `OPTIONS` handling. The initial source pass adjusted response headers but did not yet allow the Vercel origin through this guard. The current branch source now applies the same project-scoped matcher to both:
1. the `Access-Control-Allow-Origin` response header; and
2. the early request-origin rejection condition before `OPTIONS`/GET/POST.

The static source validator now asserts this guard for all three entrypoints. This correction is included in code head `6075286a254b7ffe4403f9b95fd11b0ee89cdb16`. Its fresh Public Catalog Contact Privacy workflow is queued; the earlier run passing the header-only step must not be treated as validation of this guard correction.
