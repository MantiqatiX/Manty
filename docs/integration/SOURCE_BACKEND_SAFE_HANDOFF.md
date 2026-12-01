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
