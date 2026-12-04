# R7 UI Feature Gap Map — 2026-12-04

**Comparison scope:** uploaded AI Studio R7 archive versus the deployment-connected Vite app at `apps/catalog-frontend` on Manty `main`.  
**Important:** this is a file/component inventory, not proof that a feature is absent from every backend or external application. A named component not found in the current frontend may have a partial equivalent; verify behavior before implementation.

## 1. Current frontend surface

The current `apps/catalog-frontend/src` tree contains 50 TypeScript/TSX files and exposes these top-level views in `App.tsx`:

- Directory
- Admin dashboard
- Merchant dashboard
- Professional dashboard
- Account portal
- Contact
- Site map

It also has current components for catalogue management/pricing/quick actions, provider onboarding/profile/dashboard, business switching, directory filters/listing cards, Egypt map, promotional gallery, marketing services, QR code, install button, cart drawer, and login.

## 2. R7 capabilities with current counterparts

| R7 component / capability | Current frontend counterpart | Assessment |
|---|---|---|
| `DirectoryView` | `pages/DirectoryView.tsx` | Present; compare filtering and discovery behavior. |
| `AdminDashboard` | `pages/AdminDashboard.tsx` | Present; compare R7 operational actions and role gates. |
| `MerchantDashboard` | `pages/MerchantDashboard.tsx` | Present; compare analytics, inventory, and CRM depth. |
| `ProfessionalDashboard` | `pages/ProfessionalDashboard.tsx`, `components/providers/ProviderDashboard.tsx` | Present/partial; compare provider lifecycle. |
| `BusinessProfileHeader` | `pages/BusinessProfileHeader.tsx` | Present. |
| `CatalogSection` | `components/catalog/CatalogManager.tsx`, `CatalogPriceManager.tsx`, `CatalogQuickActions.tsx` | Present with explicit catalogue components. |
| `CartDrawer` | `pages/CartDrawer.tsx` | Present. |
| `LoginModal` | `pages/LoginModal.tsx` | Present; verify auth/session behavior against Supabase. |
| `SiteMapView` / `ContactUsView` | Same-named pages | Present. |
| `QRCodeModal` | `components/common/QRCodeModal.tsx` | Present. |
| `AdminCommissionRulesScreen` | `components/admin/CommissionRulesManager.tsx` | Likely equivalent; verify permission and audit behavior. |
| `InteractiveGovernoratesMap` | `components/directory/EgyptMap.tsx` | Partial counterpart; verify governorate-level interactions and accessible fallback. |
| `SmartMarketingModal` / growth tools | `components/merchant/MarketingServicesModal.tsx` | Partial counterpart; not a one-to-one replacement. |
| `ImageLibraryModal` | `components/merchant/PromotionalGallery.tsx` | Partial counterpart; verify upload/storage policy and moderation. |
| `InstallAppModal` | `components/common/FloatingAppInstallButton.tsx` | Partial counterpart; modal/onboarding behavior not confirmed. |
| `SmartPlatformSearchBar` | `components/directory/DirectoryFilters.tsx` and `Navbar.tsx` | Partial counterpart; global search behavior needs comparison. |

## 3. R7 components with no standalone counterpart found in the current Vite frontend

The following R7 component names were not found under `apps/catalog-frontend/src` during this inventory:

| R7 component | Product area | Integration risk / dependency |
|---|---|---|
| `MemberMessagesView` | Member messaging | Requires authenticated conversation model, participant/tenant RLS, moderation, and notifications. |
| `MantyGoBiddingView` | Ride bidding | Requires current MantiGO ride/bid APIs, verified captain status, and realtime authorization. |
| `MantyGoProgressionWorkflow` | Ride lifecycle | Requires server-authoritative state transitions and settlement controls. |
| `WalletModal` | Wallet/balance | Requires ledger-backed balances; never trust browser-calculated balances. |
| `UnifiedBookingPaymentModal` | Booking/checkout | Requires idempotent payment intents, verified webhooks, and order/booking transaction boundaries. |
| `AutomatedBillingPaymobPanel` | Subscription/payment operations | Requires server-side Paymob signing, webhook verification, and audited admin permissions. |
| `LiveOperationsAndOrdersModal` | Live operations | Requires tenant/branch-scoped realtime subscriptions and event authorization. |
| `EnterpriseBusinessToolsSuite` | Enterprise operations | Requires explicit module permissions and business/branch scope. |
| `MerchantGrowthEngineModal` | Merchant CRM/growth | Requires consent, lead ownership, tenant isolation, and audited actions. |
| `MerchantIndispensableHubModal` | Merchant workspace | Requires a product decision on scope and module entitlements. |
| `MerchantAnalyticsCharts` | Merchant analytics | Requires verified aggregation RPCs and tenant-safe reporting. |
| `AIAutonomousOperationsModal` | AI operations | Requires bounded tool permissions, audit logs, and human approval for external side effects. |
| `ProductionPhasesControlPanel` | Platform operations | Requires platform-admin registry authorization and audit trail. |
| `SectorDevelopmentModal` | Sector/module management | Requires platform-only controls and versioned configuration. |
| `AdminSupabaseBackupScreen` | Backup operations | Must be backed by a privileged server-side workflow; never expose service-role credentials to the browser. |
| `AdminTargetLeadsNotifier` | CRM notifications | Requires consent-aware messaging, provider limits, and delivery audit. |
| `MobileAppBottomNav` | Mobile navigation | Current responsive `Navbar` may cover part of this; device-level UX comparison required. |
| `MobileSponsoredStoriesBar` | Sponsored content | Requires ad disclosure, consent, campaign eligibility, and non-competing placement rules. |
| `PromotionalSignageShowcase` | Promotion/ads | Requires moderated media and advertiser/campaign authorization. |
| `GentleAdCornerPopup` | Sponsored ads | Requires frequency caps, consent, dismissal persistence, and clear ad labeling. |
| `NonCompetingSponsoredAdsStrip` | Sponsored ads | Requires campaign exclusion rules and verified impression accounting. |
| `DedicatedSearchExploreView` | Discovery | Current directory filters are only a partial counterpart. |
| `AdminQuickActionModal` | Admin workflow | Requires platform/tenant role separation and audit logging. |
| `MerchantToastContainer` | UI feedback | Can be replaced by an accessible shared notification system; not a release blocker by itself. |

## 4. Recommended porting order

Do not port these components as-is. The R7 UI calls into an older `AppContext` and an Express/local-JSON server. Port presentation and interaction patterns only, then bind them to the current Supabase/Edge Function contracts.

1. **P0 — identity and tenant isolation:** business switch, admin/merchant/provider route guards, branch scope, safe error/loading states. Keep current Supabase authorization authoritative.
2. **P1 — catalogue and provider completion:** finish catalogue CRUD/pricing/inventory, provider onboarding/approval, and branch-specific manager workflows.
3. **P1 — transactions:** booking/checkout, Paymob payment intents/webhooks, wallet ledger views, and MantiGO bidding/lifecycle. These require server-side idempotency and finance-approved accounting rules.
4. **P2 — operations and CRM:** messaging, live order operations, merchant analytics, growth tools, and target-lead notifications.
5. **P2 — discovery and promotion:** governorate map enhancements, sponsored stories/strips, promotional signage, search-explore, and install onboarding.

## 5. Acceptance criteria for every reused feature

- The component is adapted to the current `AppContext` and typed domain models; no R7 local JSON API is called.
- Data access uses the current authenticated Supabase client or approved Edge Function/RPC; no browser service-role key.
- Positive and negative RLS tests cover tenant, business, branch, role, anonymous, and disabled-account cases.
- Mutations are idempotent where appropriate, audited, and fail closed on missing permissions.
- Payment, wallet, ride settlement, or balance changes have finance-approved server-side invariants and webhook verification.
- Arabic/RTL, mobile viewport, keyboard access, and loading/error/empty states are tested.
- The feature is included in the release acceptance matrix and exact-head CI.

**Conclusion:** the current Vite frontend is a catalogue/business workspace, not a file-for-file port of the broader R7 UI. A complete MantiqatiX launch requires an explicit accepted feature scope and staged integration of the missing R7 capabilities; do not claim full R7 parity based only on the current seven top-level views.
