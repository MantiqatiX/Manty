# New-production-code → MantiqatiX Component Compatibility Map

**Reviewed:** 2026-12-03  
**Target:** `MantiqatiX/Manty`  
**Source library:** `MantiqatiX/New-production-code`  
**Related plan:** `docs/architecture/NEW_PRODUCTION_CODE_ADOPTION_PLAN.md`

## 1. Directory discovery — do not rebuild existing capabilities

### Existing target implementation (verified on main)

- `apps/catalog-frontend/src/components/DirectoryView.tsx`
  - National directory state and cursor pagination.
  - 20-item initial progressive display.
  - Governorate / markaz / village / area preferences.
  - Optional GPS flow with explicit consent; precise coordinates remain in memory and only administrative choices are persisted.
  - Server-filtered directory listing requests and pagination state.
- `apps/catalog-frontend/src/lib/directoryListings.ts`
  - Typed `fetchPublicDirectoryListingPage` client.
  - Cursor, page-size, taxonomy, geography, and search filters.
  - Session access token is forwarded only when present; public anon key is used for the request.
- `apps/catalog-frontend/src/components/DirectoryListingsView.tsx`
  - Activity/medical listing presentation, Arabic normalization, specialty filters, claim flow, and contact-consent controls.
- `scripts/validate-production-catalog-real-state.mjs`
  - Existing source contract verifies server-filtered first-page loading and cursor helpers.

### Important production gate

The current project integration record says the deployed `directory-listings` Edge Function is intentionally fail-closed (v18 at the recorded checkpoint): GET returns an empty disabled response and POST returns 503. The source-to-production record also says public unclaimed directory publication stays disabled pending the coordinated consent registry, RC472/RC473 and complete matching Edge bundle.

**Therefore:** do not enable unclaimed listings, publish records, or deploy a single directory Edge Function as part of frontend reuse. Treat the national listing UI as source-ready but live-data availability as blocked until the coordinated release passes.

### What to borrow from Mkdirs

Mkdirs is a directory starter, but MantiqatiX already has the core directory behaviors. No wholesale search page or Sanity model is needed. Potentially useful future UX patterns are saved searches, discoverable category landing pages, SEO metadata, and user submission guidance. Each must use MantiqatiX taxonomy and existing public APIs; do not import Auth.js, Sanity, Stripe or Mkdirs listing records.

## 2. Merchant dashboard — retain MantiqatiX ownership and media contracts

### Existing target implementation (verified on main)

- `apps/catalog-frontend/src/components/merchant/MerchantDashboard.tsx`
  - Existing Supabase-backed merchant dashboard.
  - Catalog media upload/list operations through `uploadCatalogImage` and `listCatalogImages`.
  - Existing employee management, catalog import, QR code and social-link workflows.
  - Existing business image fallback behavior.
- The dashboard uses `useApp()`, current selected-business context and the project's existing production library. Do not introduce a second organization context or a second media store.

### Mercur concepts that may map later

| Mercur concept | Existing MantiqatiX target boundary | Safe adoption rule |
|---|---|---|
| Vendor onboarding | Existing business registration and membership flow | Keep the current Supabase Auth identity and server-side membership verification. |
| Vendor catalog / offers | Existing business products, catalog items, branch scope and public catalog projections | Map only to current catalog APIs; no parallel product/offer authority. |
| Commission rules | Existing commission and finance contracts | Domain/UI ideas only until coordinated finance release and journal tests pass. |
| Seller dashboard | Existing merchant dashboard and employee manager | Reuse interaction patterns, not Mercur/Medusa runtime or its role database. |
| Order lifecycle | Existing MantiqatiX orders/payment contracts | No second order ledger or payment processor. |

### Employee invitation lifecycle — concrete compatibility finding

- Target `BusinessEmployeeManager.tsx` writes employee records through the existing `mnty_business_employee_upsert` RPC and reads through `mnty_business_employee_list_scoped`.
- The current UI's `INVITED` state is a local business-employee record state. It does **not** send an email or create a Supabase Auth invitation.
- Activation requires an already confirmed Supabase Auth user whose email matches the employee record. This is intentional and consistent with the existing Google OAuth identity contract.
- The SaaS starter's invitation route uses a different Next.js organization-membership model, Resend delivery, and an `accept_invitation` RPC that is absent from the starter's included migrations. Copying it would introduce a second identity/invitation authority and an unverified acceptance path.
- A target-native email invitation requires a separately designed, authenticated server-side flow and verified Supabase email/redirect configuration. It is not implemented here.
- **Implemented safe UX improvement:** the employee manager now explicitly tells operators that `INVITED` only saves a pending employee record, does not send email, and requires the employee to sign in with Google using the same email and confirm their Supabase account before activation. The success message repeats this boundary.
- Added source-contract assertions in `scripts/validate-professional-dashboard.mjs` for the disclosure text. This is static validation only; the exact-head CI result is still required.

## 3. Supabase SaaS Auth — reference patterns, not migrations

- The starter's `lib/supabase/server.ts` creates an SSR client with the anon key and uses RLS; its admin client uses service-role and explicitly bypasses RLS.
- This is a useful separation principle, but the starter is Next.js App Router while the target frontend is Vite/React and backend is Supabase Edge/RPC/RLS.
- The starter snapshot has documented unresolved defects (missing invitation acceptance RPC in its included migrations; notification schema/API mismatch; broader-than-described API-key update policy; no declared test script/lockfile).
- No starter SQL migration, middleware, password/OTP flow, invitation endpoint or billing webhook is to be copied into MantiqatiX.

## 4. Next code-level slice

1. Inspect current-main merchant employee management and its exact Edge/RPC authorization contract.
2. Compare that contract with the starter's organization invitation/audit patterns.
3. If a concrete gap is found, implement only a target-native UI or helper against the existing endpoint; do not add a new database contract.
4. Add a focused source validator or browser E2E for the exact behavior.
5. Run exact-head workflows. Merge only when checks pass and the branch is current with main.
6. Keep Production read-only and the overall platform gate unchanged.

## 5. Preview deployment boundary

- The connected Vercel project `mnti-demo` currently fails its preview build with `vite: command not found` / `vite build` exit 127. Its build installs the repository-root package (which does not contain Vite), while the actual Vite app is under `apps/catalog-frontend`.
- The nested app's public `config.js` currently points to the Production Supabase project. Therefore, simply correcting the Vercel root/build command could make a preview URL run against Production data.
- Do **not** repair or enable this Vercel preview until a dedicated DEMO-only runtime configuration is guaranteed and verified. The canonical customer-facing release remains GitHub Pages, with its main-only deployment workflow.
- The observed Vercel failure is a preview configuration issue, not proof that the GitHub Pages build is failing. No Vercel deployment or Production runtime change was made.

## 6. Validation state

- Target file paths above were fetched from the current target repository.
- Existing cursor/pagination and 20-item display behaviors were confirmed in source.
- Existing production disablement was confirmed in the project's own integration/release notes.
- No frontend build, browser test, database migration, Edge deployment or Production data change is claimed by this document.
