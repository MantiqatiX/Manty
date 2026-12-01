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
