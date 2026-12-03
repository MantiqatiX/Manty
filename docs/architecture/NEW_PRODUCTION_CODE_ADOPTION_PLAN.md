# New-production-code Adoption Plan for MantiqatiX

**Status:** source review complete; implementation must remain incremental and contract-led.  
**Target:** `MantiqatiX/Manty` (official public brand: MantiqatiX).  
**Independent source library:** `MantiqatiX/New-production-code` — do not merge, rename, or modify that repository.

## Governing rules

1. MantiqatiX remains the deployed application and the only customer-facing product.
2. New-production-code remains an independent reusable foundation. Use selected source files as references and adapt only the pieces that fit MantiqatiX.
3. Never wholesale-replace the current catalog, authentication, Supabase schema, Edge Functions, workflows, or deployment topology.
4. Supabase Auth, server-verified membership, existing RLS/RBAC, and current production APIs remain authoritative. Browser storage is presentation state only.
5. No Production database writes, migration application, Auth/RLS/GRANT changes, Storage changes, Edge deployment, payment or finance mutations are authorized by this source-reuse task.
6. Preserve upstream license and attribution for any copied/derived code. Keep source provenance and the exact upstream commit with each adopted module.
7. A successful source copy is not evidence of a successful build, deployment, or production release.

## Reviewed source inventory

| Source snapshot | Pinned upstream revision | Declared license | Reuse decision |
|---|---|---|---|
| `external-vendor/mkdirs/` | `5ba423d494f82135b4177252b238e0a1f148618c` | Apache-2.0 | Reuse selected directory UX ideas only: search, category/tag discovery, listing submission flow and SEO patterns. Do not import Auth.js, Sanity, Stripe, or its data model as a replacement. |
| `external-vendor/supabase-saas-auth/` | `f92b8a894d237bc16d839f13b342e89b9a4a6dc7` | MIT | Reference only for server-side Supabase session verification, organization boundaries, invitation lifecycle and audit patterns. Do not copy its migrations or billing implementation. |
| `external-vendor/mercur/` | `4d643f4c278fb1f0e9828168a41eb0aa4a5c3987` | MIT (open-source core) | Reference only for marketplace domain concepts (vendor catalog, offers, commissions, order lifecycle). Do not add Medusa, Redis, Stripe Connect or a second commerce backend without a separately approved architecture and contract review. |

Source integrity was recorded by New-production-code as 7,802 upstream file entries, with zero missing paths and zero blob/mode/type mismatches. That verifies the snapshots, not their runtime readiness.

## Compatibility findings

### Mkdirs
- Uses Next.js 14, Auth.js, Sanity, Stripe and Resend.
- MantiqatiX has an existing public directory, Activity/Specialty taxonomy, geography, verified-first listing behavior, merchant dashboard and Supabase-backed public data contracts.
- Port presentation and discovery patterns only where they improve the existing directory without changing the canonical data source, identity provider, verification rules or geographic consent.

### Supabase SaaS Auth
- Uses Next.js 15, `@supabase/ssr`, organization roles, invitations, Stripe and Resend.
- The pinned snapshot has known unresolved contract issues: invitation acceptance RPC absent from its included migrations; notification API/schema column mismatch; API-key update policy broader than its stated intent; no declared test script or package lock.
- Its service-role client must remain server-only. No service-role key may enter browser bundles.
- MantiqatiX already has a project-specific Google OAuth and membership authorization flow. The starter's password/OTP/invitation/migration code is not a drop-in replacement.

### Mercur
- Is a separate Medusa/PostgreSQL/Redis marketplace monorepo.
- MantiqatiX already has product/catalog, order, payment, commission and finance contracts under Supabase.
- Importing Mercur wholesale would create a second commerce authority and conflicting payment/order state. Reuse domain ideas only after mapping to existing APIs and audited journal/payment boundaries.

## Implementation order

1. **Foundation and regression safety:** map existing build/test/Pages workflows and preserve all current routes, role gates, public catalog behavior, and rollback paths. Reuse only relevant generic policy/checklist material from New-production-code.
2. **Directory improvements:** compare Mkdirs discovery UX against the existing Activity → Specialty taxonomy, governorate/markaz filters, verified-first ranking, and 20-item progressive loading. Implement only additive frontend improvements backed by existing public APIs.
3. **Identity and tenant controls:** compare the Supabase starter's server-side `getUser()`, membership scoping, invitation and audit patterns against current MantiqatiX Edge/RPC/RLS contracts. Any change requires exact-head authorization tests and migration review.
4. **Marketplace operations:** map Mercur vendor/offer/commission concepts to existing MantiqatiX catalog/order/commission APIs. Do not create parallel tables, balances, payment providers or ledgers.
5. **Release:** exact-commit build, TypeScript, contract/security checks, isolated PostgreSQL tests, browser E2E at mobile/tablet/desktop, Pages deployed-origin verification, and separate production-readiness evidence. A frontend deploy does not certify backend or finance readiness.

## Explicit exclusions

- No git submodule, subtree, or wholesale merge of New-production-code.
- No changes to the independent source repository.
- No copying demo credentials, secrets, sample customer data or production database dumps.
- No unreviewed SQL migrations, Auth provider changes, RLS policies, grants, Edge Function deployments, payment flows, wallets or financial journals.
- No replacement of the GitHub Pages catalog root with a preview or imported starter.

## Current release boundary

The latest project continuity record reports `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`, with production kept read-only pending migration identity/physical-effect reconciliation, payment/journal parity, backup/restore and rollback evidence. This reuse plan does not change that status.

## Next implementation slice

Start with a source-to-target feature map for the public directory and merchant dashboard. Each candidate must name the exact current component/API, the upstream source file or pattern, the behavior to preserve, and its regression test before code is ported.
