# Source Backend Integration — Safe Handoff

## Repository direction
- Destination / canonical repository: `MantiqatiX/MantiqatiX`
- Source candidate: `MantiqatiX/MANTIQATI-X`
- Integration work stays on `integration/source-mantiqati-x-backend-review`; production `main` and deployment settings remain untouched until explicit release approval.

## Credential preservation rule
- Preserve the destination's existing production passwords, API credentials, and secret-manager values as authoritative.
- Do not overwrite, rotate, or replace destination credentials with values from the source repository.
- Never copy source credential values. If a required secret is missing in the destination, document its name and provision it directly through the owner-controlled secret manager.
- Never commit passwords, tokens, service-role keys, payment secrets, or `.env` files to Git; never print secret values in logs or reports.

## Initial verified observations
- The destination README identifies the existing GitHub Pages catalog as the current production root and says the V6 preview is not production.
- The destination release ledger says `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`, with unresolved migration, authorization, Edge parity, payment, and backup/restore gates.
- The source is a Vite/React frontend plus Express `server.ts`; the destination has a separate catalog frontend and Supabase Edge Functions backend. A wholesale overwrite or direct Express import is not a safe fast path.

## Source findings that block direct reuse
- Source `server.ts` has fallback literals for session signing, backup encryption, and payment webhook secrets. Do not reuse these defaults.
- Source server initializes local `.data/production-live-db.json` and seed records. Treat these as local/demo data, not production customer data.
- Source realtime WebSocket accepts connections and lets clients join arbitrary rooms without visible authentication/authorization in the inspected handler. The SSE fallback broadcasts events to all SSE clients regardless of room membership. Do not port this behavior to production as-is; require authenticated identity, tenant-scoped room authorization, and per-room SSE filtering.
- Source rate limiting is in-memory and uses raw `X-Forwarded-For` as a key; this is not a trusted distributed production limiter and can be spoofed unless the proxy chain is configured and normalized.
- Source environment template names provider credentials (Supabase service role, Gemini, WhatsApp, Meta, Paymob). Names/configuration may be mapped; values must never be copied or used to overwrite destination secrets.
- Findings are from static code inspection only; no secret values were copied or tested and no live credentials were accessed.

## Fastest safe implementation order
1. Prefer existing destination Supabase functions/contracts over new Express infrastructure; inventory exact source route and target function matches before writing code.
2. Port isolated, non-secret, non-financial pure logic first, with tests and no database/schema side effects.
3. Port business mutations only through the destination's existing authenticated Edge/RPC contracts, with tenant authorization, idempotency, and audit logging.
4. Rebuild realtime only after authenticated tenant-room authorization and room-filtered SSE/WebSocket delivery are covered by tests.
5. Run build, lint, unit/integration tests, and isolated migration replay. Keep production deployment blocked until all release gates pass.

## Current status
- Review branch and PR #1243 are open.
- No source code or credentials have been copied; no production settings, database, deployment, or default branch have changed.
- This document is an integration/security inventory, not a claim that backend features have been implemented or deployed.


## Expanded source-to-target route and feature mapping — 2026-12-01

### Current source backend inventory
- A static scan of the current source repository's `server.ts` found **137 unique Express method/path declarations**, including business, catalog, product, subscriber, order, wallet, payment/billing, auth/session, backup/restore, CRM, media, AI, security, and MantiGO routes. This is a route-declaration count, not a claim that every route is safe, complete, or independently deployable.
- The implementation repeatedly reads/writes `.data/production-live-db.json` via `ensureProductionDb()` and `writeProductionDb()`. Routes that mutate businesses, products, orders, wallets, subscribers, finance, settings, or backups must not be copied as Express handlers or treated as production data services.
- Auth routes include legacy password/session-token flows and cannot replace the destination's Supabase Auth + membership authorization. Backup/restore and finance APIs must remain in restricted owner/operator workflows.

### Feature-level compatibility decisions
| Source capability | Source dependency | Target finding | Decision |
|---|---|---|---|
| Public catalog / product search | Local JSON Express catalog endpoints | Target already has canonical catalog frontend, public-catalog and directory Edge contracts, keyset pagination and current pricing/privacy rules | Do not duplicate; fix current target defects in place |
| AI catalog image operations | Source image helpers / provider credentials | Target already has the server-authorized `ai-gemini-proxy` action and media library | Reuse target contract; never port a provider key or direct browser provider call |
| Location and map discovery | Source React Google Maps / local geo utilities | Target already has central location adapter and geographic discovery | Reuse the target location service; do not add a second GPS/geocoder implementation |
| MantiGO bidding UI | 153 KB component calls `/api/mantygo`, stores seeded requests/custom channels in localStorage, and subscribes to legacy WS rooms | Target has separate `indrive_requests` / `indrive_bids` backend and legacy `web/reverse-bidding-module.js`; the current UI-to-RPC contract is not equivalent. Existing audits identify unresolved service/provider-scope and live-contract gaps | Do not port the component wholesale. First close the exact backend contract, provider eligibility/service linkage, RLS/ACL and two-user E2E gaps; then build a new UI against target RPCs |
| Member-to-member messaging | Source local-state messaging model and server routes | Target does not expose a verified equivalent public UI/backend contract in the current catalog frontend | Defer until persisted message schema, recipient identity, tenant scope, abuse controls and privacy tests are verified |
| Realtime/WebSocket/SSE | Source guest WS; arbitrary room joins; SSE room filtering absent | Target has no approved parity contract for this source server's realtime protocol | Do not port. Rebuild only after authenticated identity, tenant-room authorization and room-filtered SSE delivery are tested |

### MantiGO evidence boundary
- The source component `src/components/MantyGoBiddingView.tsx` is 153,413 characters and calls the source Express API (`/api/mantygo` and `/api/mantygo/requests/*)); it is not a UI adapter for the target's `indrive_requests` schema.
- Target migration `20261007021500_reverse_bidding_server_authority_v1.sql` exposes only the reviewed `create_indrive_request_backend` and `create_indrive_bid_backend` creation contracts in that migration. The target's separate MantiGO ride/bid functions are another domain and must not be conflated with reverse bidding.
- Target audit `docs/audits/PASS_681_700_REVERSE_BIDDING_LIVE_CONTRACT_20261118.md` records backend prerequisites including an explicit service link, server-derived provider identity/profile, active provider-service linkage, and normalized service-area matching. These are backend prerequisites, not UI-only work.
- The 137-route inventory and component observations are static source findings. They do not establish production runtime status or permission to migrate/deploy any route.

### Fast implementation decision
- The customer-facing initial directory-load error/retry fix is a safe code-only target improvement and is being handled separately in PR #1242.
- For source-to-target feature work, the next viable implementation is a contract-first vertical slice only after a target RPC and read contract are proven end-to-end. Do not add seeded/fallback records, localStorage as authority, direct Express routes, or UI that implies unsupported live capabilities.
