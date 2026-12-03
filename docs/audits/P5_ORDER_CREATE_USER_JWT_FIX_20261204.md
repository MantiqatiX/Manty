# P5 — Order creation user-JWT boundary repair

Date: 2026-12-04  
Scope: source-only repair on `fix/p5-order-create-user-jwt-rpc-20261204`.

## Verified findings

- Production `public.create_order_backend(...)` is a SECURITY DEFINER function that checks `auth.uid() = p_customer_id`.
- The live ACL snapshot allows `authenticated EXECUTE` on this function.
- The current-main `order-create` Edge Function verified the bearer token with `admin.auth.getUser(token)`, but then called `create_order_backend` through the service-role client. That call does not carry the customer's JWT, so the database-side `auth.uid()` check cannot be satisfied.
- The function's configured CORS origin used mixed-case `https://MantiqatiX.github.io`, while the current canonical Pages host is lowercase `https://mantiqatix.github.io`.

## Change

- Keep the service-role client for privileged catalog/price reads after user authentication.
- Create a second Supabase client with the public anon/publishable key and forward the verified bearer token.
- Execute only the customer-bound `create_order_backend` RPC through the user-scoped client.
- Continue deriving `p_customer_id` from the verified Auth user; do not accept a customer ID from the request.
- Align the CORS allowlist with the canonical Pages hostname.
- Add static regression tests and a dedicated CI workflow for these invariants.

## Safety and limits

This is a source and CI change only. No Production migration, RLS/GRANT/Auth setting, Edge deployment, order, payment, inventory, wallet, journal, commission, or settlement was changed.

The static contract tests do not replace disposable PostgreSQL integration tests or an authenticated end-to-end order-creation test. The change must not be deployed until exact-head CI and the coordinated release dependencies are reviewed.
