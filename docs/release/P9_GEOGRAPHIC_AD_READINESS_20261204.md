# P9 — Geographic Search, Advertisements & Marketing Readiness
**Checkpoint:** 2026-12-04  
**Implementation branch:** `feat/p9-consented-home-ad-targeting-20261203`  
**Pull request:** [#1248](https://github.com/MantiqatiX/Manty/pull/1248)  
**Release status:** `PARTIAL — NOT CERTIFIED`

## Verified existing platform contracts

- The catalog directory already provides Egypt-wide discovery by default, explicit visitor-controlled governorate/Markaz/village/area filters, an explicit GPS consent action, nearest-distance ordering when usable coordinates exist, and a 20-item initial activity view.
- Public classification remains Activity → Specialty. The directory does not introduce an intermediate groups layer.
- The public advertising path already uses `get_mnty_targeted_advertisements`, with `HOME_HERO` and `HOME_SPONSORED` placements and a sanitized public response.
- The documented targeting hierarchy is exact center, governorate, country, then eligible nearest configured target.
- Public delivery is documented as requiring ACTIVE, APPROVED and date-valid advertisements. Direct client table access to advertisement targeting records is not the public delivery path.

## P9 implementation added in PR #1248

1. Added an explicit homepage action before requesting GPS. No automatic first-visit location request was introduced by the homepage change.
2. Rejected coordinates outside the supported Egypt bounds before passing them to the ad RPC.
3. Passed accepted coordinates only as optional arguments to the existing sanitized public ad RPC. No raw GPS coordinate is written to localStorage.
4. Connected homepage ad delivery to the visitor's saved administrative selection. Only exact recognized Markaz records in the selected governorate are converted into a center code.
5. Updated directory preference persistence so the selected governorate/Markaz/village/area can be reused by the homepage. Stored data is administrative selection only; precise GPS remains transient.
6. Added Markaz targeting unit tests and a dedicated consent/privacy contract validator. The Pages workflow now invokes that validator.

## Marketing campaign boundary — RC453 / P9-AUTH-01

- The current Activity Module marketing section is a **browser-only planning preview**: its goal, estimated budget, duration, channel mix, content calendar, and sample KPIs are component state. Its own notice states that it does not publish ads, send messages, spend budgets, or report real performance. This is not a persisted campaign-management workflow.
- The repository contains the RC453 internal campaign/partner workflow source and PostgreSQL integration tests. It supports internal planning, business-scoped campaign records, partner invitations, review/status transitions, audit, notification, and idempotency. It is **not** a connector that publishes campaigns to Meta, TikTok, or Google.
- The Production read-only audit dated 2026-11-24 reports both RC453 tables, all four indexes, and all five exact RPC signatures absent. RC453 is therefore **BLOCKED / NOT APPLIED** in Production; a campaign UI must not be enabled against that missing schema.
- Source review also found RC453 treated a missing/null `is_anonymous` JWT claim as non-anonymous. PR #1248 adds forward-only P9-AUTH-01, which requires an explicit `is_anonymous=false` in the helper and all four campaign mutation/partner RPCs. It preserves the existing function identities, empty `search_path`, and execution ACLs, and fails preflight when RC453 prerequisites are missing.
- P9-AUTH-01's disposable PostgreSQL 17 regression covers missing, null, and true claims against campaign creation, partner invitation, invitation response, and campaign status changes; it also checks that a confirmed `is_anonymous=false` member remains authorized and rejected calls leave no campaign-state changes. This is source/CI work only; P9-AUTH-01 has not been applied to Production.
- The full Phase C marketing workspace port remains open. Do not port the retired legacy UI as the active catalog, expose campaign mutations, activate spend, or claim external channel publishing until RC453 + P9-AUTH-01 are reconciled and released through the controlled Production migration process. SMM remains a separate deferred workstream.

## Known blockers and limits

- Exact-head CI and browser validation for PR #1248 have not yet been verified green. The observed Vercel status previously failed with the Hobby daily deployment API limit; this is not a successful Preview.
- The last documented read-only production aggregate (2026-11-28) showed 1 active Egypt country row, 27 governorates and 165 center rows, but 0 normal advertisement rows, 0 advertisement target-location rows and 0 active/approved normal cover ads. Do not invent production campaigns or treat placeholder promotions as paid ads.
- The geographic data source is not yet certified as the authoritative CAPMAS administrative master; the existing data note explicitly requires reconciliation before making that claim.
- The production RPC had a documented fallback defect in which an unmatched normal regional ad could be labelled GLOBAL. PR #1248 now includes forward-only migration `20261204010000_p9_targeted_ad_no_global_fallback.sql`, which excludes unmatched rank-5 regional rows while preserving exact matches, country matches, consented-coordinate nearest matches and separately stored platform-global ads. A PostgreSQL 17 disposable fixture/regression job was added. This source migration has not been applied to Production.
- A live ad campaign has not been created, approved or run as part of P9. Campaign billing, budget controls, delivery reporting and conversion attribution must be verified against real backend contracts before certification.

## Validation to close P9

- [ ] Exact-head Pages/GitHub Actions pass, including TypeScript, build, geography privacy validator, targeted-ad unit tests, PostgreSQL 17 P9-GEO-01 regression, and PostgreSQL 17 RC453/P9-AUTH-01 campaign confirmed-auth regression.
- [ ] Browser E2E: explicit consent, allow, deny, timeout, unsupported browser, invalid/out-of-Egypt coordinates, selected governorate and exact Markaz.
- [ ] Verify no precise coordinate persistence, no continuous tracking, and no ad request with coordinates before explicit consent.
- [ ] Obtain exact-head green evidence for P9-GEO-01; only then include this SQL candidate in the coordinated release/migration reconciliation. Do not apply it to Production from this PR.
- [ ] Reconcile the administrative master source and production geo rows.
- [ ] Keep campaign create/edit/approve/pause/expiry, budget spend, external channel publishing, and reporting disabled until RC453 + P9-AUTH-01 are applied in a reviewed release and verified against live authorized contracts.
- [ ] Run a controlled, approved ad campaign in a non-production environment and verify impression/click reporting before considering a Production campaign.

**Boundary:** PR #1248 is frontend/source/test work. It does not alter Production SQL, RLS/GRANT, Auth, Edge deployments, campaign data, billing, payments or customer data.
