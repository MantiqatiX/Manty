#!/usr/bin/env node
import fs from "node:fs";
import assert from "node:assert/strict";

const read = (path) => fs.readFileSync(path, "utf8");
const checks = [];
const check = (name, fn) => {
  try { fn(); checks.push({ name, status: "PASS" }); }
  catch (error) {
    checks.push({ name, status: "FAIL", error: String(error?.message || error) });
  }
};
const includes = (source, text, message = `missing required contract: ${text}`) =>
  assert.ok(source.includes(text), message);
const excludes = (source, regex, message) =>
  assert.ok(!regex.test(source), message || `forbidden content found: ${regex}`);

const page = read("web/catalog/index.html");
const publicJs = read("web/catalog/catalog.js");
const publicCss = read("web/catalog/catalog.css");
const moduleJs = read("web/catalog-module.js");
const app = read("web/app.js");
const rbac = read("web/rbac.js");
const reactApp = read("apps/catalog-frontend/src/App.tsx");
const directoryView = read("apps/catalog-frontend/src/components/DirectoryView.tsx");
const appContext = read("apps/catalog-frontend/src/context/AppContext.tsx");
const adminFn = read("supabase/functions/catalog-admin/index.ts");
const publicFn = read("supabase/functions/public-catalog/index.ts");
const migration = read("supabase/migrations/20261026092940_rc107_catalog_manager_business_branch_scope.sql");
const supabaseConfig = read("supabase/config.toml");
const workflow = read(".github/workflows/pages.yml");

check("production_entry_loads_catalog_module", () => {
  includes(read("web/index.html"), "catalog-module.js?v=rc108-whatsapp-only-catalog");
  includes(read("web/index.html"), "config.js");
});
check("existing_google_oauth_unchanged", () => {
  includes(app, "signInWithGoogle");
  includes(app, "id=\"google-auth\"");
  excludes(app, /signInWithPassword|signInWithOtp|verifyOtp/, "the production app must not be changed to DEMO password auth");
  includes(app, "MNTYCatalogModule");
});
check("module_is_separate_and_role_gated", () => {
  includes(app, "['📦','كتالوج النشاط','إدارة الكتالوج العام للمنتجات والخدمات والأسعار']");
  includes(app, "window.MNTYCatalogModule.render");
  includes(app, "window.MNTYCatalogModule?.bind()");
  includes(app, "m[1]!=='كتالوج النشاط'||['SUPER_ADMIN','OWNER','BUSINESS_OWNER','ADMIN','MANAGER']");
  includes(app, "'كتالوج النشاط':['CATALOG']");
  includes(rbac, "'كتالوج النشاط':'CATALOG'");
  for (const role of ["OWNER", "BUSINESS_OWNER", "ADMIN", "MANAGER", "SUPER_ADMIN"]) includes(rbac, role);
});
check("module_writes_only_through_authenticated_edge_function", () => {
  includes(moduleJs, "/functions/v1/catalog-admin");
  includes(moduleJs, '"Authorization": "Bearer " + session.access_token');
  includes(moduleJs, 'action: "ITEM_UPSERT"');
  includes(moduleJs, 'action: "ITEM_PRICE_UPSERT"');
  includes(moduleJs, 'action: "BUSINESS_PROFILE_UPSERT"');
  includes(moduleJs, 'action: "ITEM_STATUS_UPDATE"');
  excludes(moduleJs, /localStorage|sessionStorage|signInWithPassword|signInWithOAuth|password/,
    "catalog module must reuse the current auth session and must not implement another login");
});
check("public_catalog_is_read_only_and_opt_in", () => {
  includes(publicFn, 'business.settings?.catalog_public_enabled !== true');
  includes(publicFn, '"PUBLIC_READ_ONLY"');
  includes(publicFn, "paymentsEnabled: false");
  assert.ok(publicFn.indexOf("const stockAvailability = new Map<string, boolean>()") < publicFn.indexOf("const items = (rawItems || []).map"), "stock availability must be resolved before public item mapping");
  includes(publicFn, '.eq("business_id", businessId)');
  includes(publicFn, '.eq("status", "ACTIVE")');
  includes(publicFn, '.is("branch_id", null)');
  includes(publicFn, '.eq("branch_id", branchId)');
  excludes(publicFn, /from\("user_memberships"\)|from\("orders"\)|from\("medical_appointments"\)/,
    "public catalog must not read memberships, orders, or appointments");
});
check("public_page_escapes_content_and_uses_whatsapp_only", () => {
  includes(page, "catalog-order-dialog");
  includes(publicJs, "escapeHtml");
  includes(publicJs, "https://wa.me/");
  includes(publicJs, "لا يوجد دفع إلكتروني");
  includes(publicJs, "navigator.share");
  const whatsappSubmitStart = publicJs.indexOf("function submitWhatsappOrder(event)");
  const whatsappSubmitEnd = publicJs.indexOf('branchSelect.addEventListener("change"', whatsappSubmitStart);
  assert.ok(whatsappSubmitStart >= 0 && whatsappSubmitEnd > whatsappSubmitStart,
    "public order form must have a dedicated WhatsApp submit handler");
  const whatsappSubmit = publicJs.slice(whatsappSubmitStart, whatsappSubmitEnd);
  for (const marker of [
    "catalog-customer-name", "catalog-customer-phone", "catalog-customer-address",
    "العناصر المطلوبة:", "الإجمالي التقديري:", "السعر عند الاستفسار",
    "يرجى تأكيد التوافر والإجمالي النهائي قبل التنفيذ.",
    "لا يوجد دفع إلكتروني من صفحة الكتالوج.",
    "new URL(currentWhatsappUrl)", 'url.searchParams.set("text", message)', 'window.open(url.toString(), "_blank"',
  ]) includes(whatsappSubmit, marker);
  excludes(whatsappSubmit, /\b(?:fetch|rpc)\s*\(|paymob|create_order|order-create|checkout/i,
    "public WhatsApp submission must not call an order API, payment gateway, or online checkout");
  includes(publicJs, '$("catalog-order-form").addEventListener("submit", submitWhatsappOrder);');
  includes(publicJs, "const normalizePublicWhatsappUrl = (value) =>");
  includes(publicJs, '["wa.me", "api.whatsapp.com", "web.whatsapp.com"].includes(host)');
  includes(publicJs, 'currentWhatsappUrl = currentWhatsapp');
  includes(publicJs, 'normalizePublicWhatsappUrl(currentCatalog?.profile?.whatsappUrl)');
  includes(whatsappSubmit, "new URL(currentWhatsappUrl)");
  includes(whatsappSubmit, 'url.searchParams.set("text", message)');
  includes(publicJs, 'if (!currentWhatsappUrl) {');
  const publicOpenOrderStart = publicJs.indexOf("function openOrderDialog()");
  const publicOpenOrderEnd = publicJs.indexOf("function submitWhatsappOrder(event)", publicOpenOrderStart);
  assert.ok(publicOpenOrderStart >= 0 && publicOpenOrderEnd > publicOpenOrderStart,
    "public cart checkout must have a dedicated WhatsApp-availability guard");
  const noWhatsappBranch = publicJs.slice(
    publicJs.indexOf("if (!currentWhatsappUrl) {", publicOpenOrderStart),
    publicJs.indexOf("    const review =", publicOpenOrderStart),
  );
  includes(noWhatsappBranch, "state.hidden = false;");
  includes(noWhatsappBranch, "يمكنك مواصلة تصفح الكتالوج.");
  assert.ok(!noWhatsappBranch.includes("setState("),
    "missing WhatsApp consent must not hide the catalog item list");
  excludes(publicJs, /functions\/v1\/(?:order-create|api\/v1\/orders)|paymob|payment-intent/i,
    "public catalogue must remain independent of online payment/order endpoints");
  excludes(publicJs, /from\(['"](?:catalog_items|catalog_item_prices|businesses)['"]\)\.(?:insert|update|delete)/,
    "public page must not mutate catalog tables directly");
  includes(publicCss, ".catalog-cart-bar");
});
check("database_writes_enforce_business_branch_and_limits", () => {
  includes(migration, "CATALOG_WRITE_FORBIDDEN");
  includes(migration, "BRANCH_BUSINESS_MISMATCH");
  includes(migration, "CATALOG_ITEM_NOT_FOUND");
  includes(migration, "CATALOG_ITEM_LIMIT_REACHED");
  includes(migration, "pg_advisory_xact_lock");
  includes(migration, "upsert_catalog_item_and_price_backend");
  includes(migration, "update_catalog_item_status_backend");
  const statusFunctionStart = migration.indexOf("CREATE OR REPLACE FUNCTION public.update_catalog_item_status_backend(");
  const statusFunctionEnd = migration.indexOf("CREATE OR REPLACE FUNCTION public.upsert_catalog_business_profile_backend(", statusFunctionStart);
  const statusFunction = migration.slice(statusFunctionStart, statusFunctionEnd);
  includes(statusFunction, "IF v_status = 'ACTIVE'");
  includes(statusFunction, "CATALOG_ITEM_LIMIT_REACHED");
  includes(statusFunction, "pg_advisory_xact_lock");
  includes(migration, "upsert_catalog_business_profile_backend");
  includes(migration, "REVOKE ALL ON FUNCTION");
  includes(migration, "FROM PUBLIC, anon");
  includes(migration, "upper(m.role::text) = 'OWNER' AND m.business_id IS NULL");
});
check("react_privileged_views_require_authorized_session", () => {
  includes(reactApp, "import { canAccessMerchantDashboard, canAccessProfessionalDashboard } from './utils/dashboardAccess';");
  includes(reactApp, "currentView === 'super_admin' && authSession.role !== 'admin'");
  includes(reactApp, "(!canAccessMerchantDashboard(authSession) || !currentBusiness)");
  includes(reactApp, "!canAccessProfessionalDashboard(authSession)");
  includes(reactApp, "currentView === 'public_storefront' &&");
  includes(reactApp, "authSession.role === 'guest' && !hasDirectPublicCatalogLink");
  includes(reactApp, "import { DirectoryView } from './components/DirectoryView';");
  includes(reactApp, "const MarketplaceHome = lazy(() => import('./components/MarketplaceHome').then((module) => ({ default: module.MarketplaceHome })))");
  includes(reactApp, "const BusinessProfileHeader = lazy(() => import('./components/storefront/BusinessProfileHeader')");
  includes(reactApp, "const CatalogSection = lazy(() => import('./components/storefront/CatalogSection')");
  includes(reactApp, "const MerchantDashboard = lazy(() => import('./components/merchant/MerchantDashboard')");
  includes(reactApp, "const AdminDashboard = lazy(() => import('./components/admin/AdminDashboard')");
  includes(reactApp, "const ProfessionalDashboard = lazy(() => import('./modules/dashboard/ProfessionalDashboard')");
  excludes(reactApp, /MedicalDirectoryView|medical_directory/, "The standalone medical directory must be absent from the retained legacy catalog.");
  includes(reactApp, "const CartDrawer = lazy(() => import('./components/cart/CartDrawer')");
  includes(reactApp, "const LoginModal = lazy(() => import('./components/auth/LoginModal')");
  includes(reactApp, "<Suspense fallback={<ScreenFallback />}><MerchantDashboard /></Suspense>");
  includes(reactApp, "<Suspense fallback={<ScreenFallback />}><AdminDashboard /></Suspense>");
  includes(reactApp, "<Suspense fallback={<ScreenFallback />}><ProfessionalDashboard /></Suspense>");
  includes(reactApp, "isCartOpen && (");
  includes(reactApp, "isLoginModalOpen && (");
  excludes(reactApp, /import \{ (?:MerchantDashboard|AdminDashboard|ProfessionalDashboard|CartDrawer|LoginModal) \} from/,
    "large secondary screens must not be eagerly imported");
  includes(appContext, "return businesses.find((b) => b.id === authSession.businessId);");
});
check("directory_subviews_are_loaded_on_demand", () => {
  includes(directoryView, "const DirectoryListingsView = lazy(() => import('./DirectoryListingsView')");
  includes(directoryView, "const ActivityModuleView = lazy(() => import('../modules/activities/ActivityModuleView')");
  includes(directoryView, "<Suspense fallback={<DirectorySubViewFallback />}>");
  includes(directoryView, "جارٍ تحميل القسم…");
  excludes(directoryView, /import \\{ (?:DirectoryListingsView|ActivityModuleView) \\} from/,
    "directory detail and activity modules must not be eagerly imported");
});
check("guest_catalog_navigation_is_not_an_owner_entrypoint", () => {
  const navbar = read("apps/catalog-frontend/src/components/Navbar.tsx");
  includes(navbar, "authSession.role !== 'guest' && (");
  includes(navbar, "Guests still access a public catalog through its direct shared link.");
});
check("catalog_price_writes_fail_closed_until_rc486_is_verified", () => {
  const actionParse = adminFn.indexOf('const action = String(body.action || "").toUpperCase();');
  const guard = adminFn.indexOf('CATALOG_PRICE_WRITES_TEMPORARILY_DISABLED');
  const membershipRead = adminFn.indexOf('.from("user_memberships")');
  const priceRpc = adminFn.indexOf('userClient.rpc("upsert_catalog_price_backend"');
  const combinedRpc = adminFn.indexOf('userClient.rpc("upsert_catalog_item_and_price_backend"');
  assert.ok(actionParse >= 0 && guard > actionParse, "price-write guard must follow action parsing");
  assert.ok(membershipRead > guard, "price-write guard must run before membership/database reads");
  assert.ok(priceRpc > guard && combinedRpc > guard, "guard must precede both price RPC paths");
  assert.ok(adminFn.includes('action === "ITEM_PRICE_UPSERT" || action === "PRICE_UPSERT"'),
    "both item+price creation and standalone price updates must be blocked");
  assert.ok(adminFn.includes('RC486_PRODUCTION_VERIFICATION_REQUIRED'));
  assert.ok(adminFn.includes('}, 503);'), "price writes must return HTTP 503 while RC486 is unverified");
});
check("catalog_price_pause_has_clear_arabic_feedback", () => {
  const productionMapper = read("apps/catalog-frontend/src/lib/production.ts");
  const legacyMessageMapper = read("web/catalog-module.js");
  const code = "CATALOG_PRICE_WRITES_TEMPORARILY_DISABLED";
  const message = "إضافة أو تعديل منتج أو خدمة بسعر متوقف مؤقتًا لحماية سجل الأسعار من التعارض.";
  includes(productionMapper, "adminFunctionErrorMessage");
  includes(productionMapper, code);
  includes(productionMapper, message);
  includes(legacyMessageMapper, code);
  includes(legacyMessageMapper, message);
});
check("whatsapp_only_catalog_items_can_be_saved_without_online_payment", () => {
  includes(moduleJs, 'id="mx-cat-item-price"');
  includes(moduleJs, 'const unitPriceText = content.querySelector("#mx-cat-item-price").value.trim();');
  includes(moduleJs, 'const unitPrice = unitPriceText === "" ? null : Number(unitPriceText);');
  assert.ok(!/id="mx-cat-item-price"[^>]*required/.test(moduleJs), "catalog item price must be optional");
  includes(moduleJs, 'if (unitPrice === null) {');
  includes(moduleJs, 'action: "ITEM_UPSERT"');
  includes(adminFn, 'if (action === "ITEM_UPSERT")');
  includes(publicJs, "السعر عند الاستفسار");
  includes(publicJs, "https://wa.me/");
  includes(publicJs, 'window.open(url.toString(), "_blank"');
  includes(publicFn, "paymentsEnabled: false");
});
check("public_catalog_whatsapp_number_requires_explicit_audited_consent", () => {
  includes(moduleJs, 'id="mx-cat-profile-contact-public"');
  includes(moduleJs, 'publicContactEnabled,');
  includes(moduleJs, 'profile.public_contact_consent_audit_verified === true');
  includes(adminFn, 'if (consentSubmitted)');
  includes(adminFn, 'PUBLIC_CONTACT_CONSENT_GRANTED');
  includes(adminFn, 'PUBLIC_CONTACT_CONSENT_AUDIT_FAILED');
  includes(publicFn, "getExplicitPublicContact(profile, selectedBranch)");
  includes(publicFn, "paymentsEnabled: false");
});
check("edge_function_auth_and_tenant_selection", () => {
  includes(adminFn, 'auth.getUser(token)');
  includes(adminFn, "BUSINESS_LIST");
  includes(adminFn, "CATALOG_READ");
  includes(adminFn, "ITEM_PRICE_UPSERT");
  includes(adminFn, "ITEM_STATUS_UPDATE");
  includes(adminFn, "BUSINESS_PROFILE_UPSERT");
  includes(adminFn, "tenantOwnerScope");
  includes(adminFn, "BRANCH_SCOPE_FORBIDDEN");
  excludes(adminFn, /SUPABASE_SERVICE_ROLE_KEY.{0,120}return out\(origin,\s*\{[^}]*serviceRole/i,
    "the service-role secret must never be returned to the browser");
});
check("public_endpoint_jwt_exception_is_explicit", () => {
  includes(supabaseConfig, "[functions.public-catalog]");
  includes(supabaseConfig, "verify_jwt = false");
  includes(workflow, "node --check web/catalog-module.js");
  includes(workflow, "node --check web/catalog/catalog.js");
  includes(workflow, "validate-catalog-production-module.mjs");
});

const failed = checks.filter((x) => x.status === "FAIL");
for (const item of checks) {
  console.log((item.status === "PASS" ? "PASS" : "FAIL") + " " + item.name + (item.error ? ": " + item.error : ""));
}
console.log(`Catalog module contract: ${checks.length - failed.length}/${checks.length} passed`);
if (failed.length) process.exitCode = 1;
