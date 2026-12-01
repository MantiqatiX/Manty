# Source Backend Integration — Safe Handoff

## Repository direction
- Destination / canonical repository: `MantiqatiX/MantiqatiX`
- Source candidate: `MantiqatiX/MANTIQATI-X`
- This branch is a review-only staging branch. It does not replace the destination's production root or change deployment settings.

## Initial verified observations
- The destination README identifies the existing GitHub Pages catalog as the current production root and says the V6 preview is not production.
- The destination's current release ledger says `FULL_PLATFORM_GATE=BLOCKED / NOT CERTIFIED`; its progress notes identify unresolved migration, authorization, Edge parity, payment, and backup/restore gates.
- The source candidate contains a Vite/React frontend and an Express `server.ts`, with Supabase JS dependency and a separate app/package setup.
- These are different application layouts. A blind repository overwrite or direct merge would risk replacing the active catalog and mixing incompatible deployment assumptions.

## Safe integration sequence
1. Inventory source backend routes, auth/session handling, middleware, database access, and environment-variable names. Never copy secret values.
2. Map each source route to the destination's existing Supabase Edge Functions / API contracts and identify duplicates, incompatible schemas, and production dependencies.
3. Port only reviewed backend modules into a dedicated integration branch, preserving the destination's production catalog and rollback paths.
4. Add automated tests for authentication, authorization/tenant isolation, input validation, rate limits, error handling, and migration compatibility.
5. Run build, lint, unit/integration tests, and isolated database replay. Keep production deployment blocked until all required gates pass.
6. Move required credentials by creating/replacing them directly in the hosting provider's secret manager and Supabase Edge Function secrets; rotate exposed credentials. Do not commit `.env`, passwords, service-role keys, payment secrets, or bearer tokens.

## Current status
- Branch created for safe staging.
- No source code or credentials copied yet.
- No production settings, database, deployment, or default branch changed.
- Next work is route-by-route backend inventory and compatibility mapping; credentials require owner-controlled secret-manager access.
