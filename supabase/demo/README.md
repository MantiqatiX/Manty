# Supabase DEMO-only assets

This directory contains SQL and Edge Function sources intended only for the isolated
`MantiqatiX-DEMO` Supabase project (`lkijdgqanbqjudiducjt`).

## Non-negotiable boundary

- Do **not** copy these files into `supabase/migrations/`.
- Do **not** run `supabase db push` or the production migration chain to deploy these assets.
- Apply DEMO SQL deliberately to the DEMO project only, then verify the recorded migration
  version in that project's migration inventory.
- Deploy DEMO Edge Functions to the DEMO project only. Set gateway JWT behavior explicitly
  for each function; a public-read handler may use `verify_jwt=false` only when the handler
  enforces its own publication and data-projection gates.
- Never deploy these functions or SQL to `MANTIQATIX FINAL` as part of a generic release.
- Keep synthetic DEMO rows marked with `environment=DEMO` and `synthetic_only=true`.
  Do not create Auth users or memberships by direct SQL as a substitute for authenticated
  provisioning endpoints.

## December 1, 2026 corrections

- `20261201031247_demo_business_create_activation_order.sql` fixes the bootstrap order:
  create the business as INACTIVE, create its branch and OWNER membership, then activate it
  so the existing legal activation trigger remains authoritative.
- `20261201031339_demo_business_create_trim_runtime_fix.sql` replaces the invalid
  schema-qualified `pg_catalog.trim(text)` call with `pg_catalog.btrim(text)`.
- `functions/demo-public-catalog/index.ts` (under this DEMO-only directory, not the shared `supabase/functions/` tree) requires
  `business.settings.catalog_public_enabled === true` before reading branches or catalog
  items. An unpublished DEMO business returns `CATALOG_NOT_PUBLISHED` with HTTP 404.

The CI contract in `.github/workflows/demo-catalog-safety.yml` validates these source
boundaries and guards against moving DEMO SQL into the production migration folder.


## Connected DEMO application and Vercel preview

- The connected four-sector UI source of truth is under `web/demo/`.
- The Vercel project uses `apps/catalog-frontend` as its root; matching static copies are therefore stored in `apps/catalog-frontend/public/demo/` and served under `/demo/`.
- GitHub Actions runs `scripts/validate-demo-connected-preview.mjs` to require byte-for-byte parity between the source and Vercel public copies.
- Open `/demo/connected.html` on the Vercel preview to use real Supabase DEMO Auth. The local simulator remains at `/demo/index.html`.
- The browser config contains only the DEMO project URL and publishable key. It must never contain a service-role key or the LIVE project reference.
- The DEMO Edge Functions allow the GitHub Pages origin, the documented localhost test origins, the stable `mnti-demo.vercel.app` host, and preview hosts matching this Vercel project/account only. Write/admin endpoints retain JWT verification; the public catalog endpoint still requires explicit business publication and synthetic DEMO records.
- Email/password login is supported for existing confirmed DEMO accounts. Google OAuth is separate and is not required for password-based sign-in; do not enable or change OAuth providers without a separate configuration review.
- After sign-in, the owner account creates the business through `demo-business-create`. It then adds the employee through `demo-membership-manage` as `STAFF`. The customer account must sign in and self-register through `demo-register-customer`.
- No rows should be created by direct SQL in `user_memberships` or `auth.users`. Do not copy accounts, sessions, keys, or data from LIVE.


## Explicit role provisioning — December 1, 2026

- Signing in only loads existing memberships. Login must never call the customer-provisioning function automatically.
- The agreed account mapping is:
  - `islam.nagy2022@gmail.com`: create a DEMO business through the owner onboarding path; business creation grants OWNER on that business/branch.
  - `islam.nagy3033@gmail.com`: wait for the owner to invite this existing account as STAFF on the same branch; do not self-create a business or CUSTOMER membership.
  - `islam.nagy4044@gmail.com`: explicitly press the customer activation action; it calls `demo-register-customer` to create CUSTOMER membership.
- The UI gives each listed account only its matching onboarding path. The Edge Functions independently enforce that `demo-business-create` accepts the selected owner account and `demo-register-customer` accepts the selected customer account. The UI/email checks are not authorization boundaries; server-side identity checks are.
- The employee account becomes operational only after an active STAFF membership is granted by the OWNER. A refresh reloads memberships after the owner invitation.


## Downloadable DEMO preview artifact

The DEMO Catalog Safety Contract builds the Vite application with the Vercel root/base configuration, then validates the exact `dist/demo/` output. GitHub Actions uploads only `apps/catalog-frontend/dist/demo/` as `mantiqatix-demo-connected-preview` for seven days. The artifact excludes the application-root `config.js` and the rest of the frontend. Download and extract it, start a static HTTP server in the extracted `demo` directory, and open `connected.html`. This route uses the isolated DEMO project URL and publishable key only.
