import fs from "node:fs";
import assert from "node:assert/strict";

const read = (path) => fs.readFileSync(path, "utf8");
const migrationPath = "supabase/migrations/20261130010000_independent_catalog_business_image_save.sql";
const migration = read(migrationPath);
const edge = read("supabase/functions/catalog-admin/index.ts");
const context = read("apps/catalog-frontend/src/context/AppContext.tsx");
const dashboard = read("apps/catalog-frontend/src/components/merchant/MerchantDashboard.tsx");
const integration = read("supabase/tests/owner_profile_persistence_integration.sql");

assert.match(migration, /CREATE OR REPLACE FUNCTION public\.update_catalog_business_image_backend\(/);
assert.match(migration, /SECURITY DEFINER[\s\S]*?SET search_path TO ''/);
assert.match(migration, /auth\.uid\(\)/);
assert.match(migration, /\(auth\.jwt\(\)->>'is_anonymous'\) IS DISTINCT FROM 'false'/);
assert.match(migration, /public\.is_platform_admin\(\)/);
assert.match(migration, /position\('pa\.user_id=selectauth\.uid' in v_helper_definition_normalized\) = 0/,
  "image RPC preflight must bind platform authority to the current authenticated user");
assert.match(migration, /catalog_read_only/);
assert.match(migration, /account_restricted/);
assert.match(migration, /RAISE EXCEPTION 'CATALOG_READ_ONLY'/);
assert.match(migration, /SUBSCRIPTION_FROZEN/);
assert.match(migration, /upper\(m\.role::text\) IN \('OWNER', 'BUSINESS_OWNER', 'ADMIN'\)/);
assert.match(migration, /m\.branch_id IS NULL/);
assert.match(migration, /BRANCH_BUSINESS_MISMATCH/);
assert.match(migration, /ACTIVE_PROVIDER_PROFILE_REQUIRED/);
assert.match(migration, /FOR UPDATE/);
assert.match(migration, /jsonb_set\(v_profile, ARRAY\[v_image_key\]/);
assert.match(migration, /jsonb_set\(v_profile, ARRAY\[v_source_key\]/);
assert.match(migration, /REVOKE ALL ON FUNCTION public\.update_catalog_business_image_backend[\s\S]*FROM PUBLIC, anon/);
assert.match(migration, /GRANT EXECUTE ON FUNCTION public\.update_catalog_business_image_backend[\s\S]*TO authenticated/);
assert.doesNotMatch(migration, /GRANT (?:ALL|INSERT|UPDATE|DELETE)[\s\S]*TO anon/);

assert.match(edge, /"BUSINESS_IMAGE_UPDATE"/);
const imageActionStart = edge.indexOf('if (action === "BUSINESS_IMAGE_UPDATE")');
const imageActionEnd = edge.indexOf('if (action === "BUSINESS_PROFILE_UPSERT")', imageActionStart);
assert.ok(imageActionStart >= 0 && imageActionEnd > imageActionStart, "dedicated Edge image action must exist before profile upsert");
const imageAction = edge.slice(imageActionStart, imageActionEnd);
assert.match(imageAction, /\["OWNER", "BUSINESS_OWNER", "ADMIN"\]/);
assert.match(imageAction, /&& !m\.branch_id/, "branch-scoped administrator memberships must not pass the Edge owner check");
assert.match(imageAction, /imageKind !== "logo" && imageKind !== "cover"/);
assert.match(imageAction, /parsedUrl\.protocol !== "https:"/);
assert.match(imageAction, /userClient\.rpc\("update_catalog_business_image_backend"/);
assert.match(imageAction, /p_image_kind: imageKind/);
assert.match(imageAction, /p_image_url: imageUrl/);
assert.match(imageAction, /\/\\s\//);
assert.match(edge.slice(edge.indexOf("const mutationActions"), edge.indexOf("]);", edge.indexOf("const mutationActions"))), /"BUSINESS_IMAGE_UPDATE"/);

assert.match(context, /updateBusinessImage: \(businessId: string, imageKind: 'logo' \| 'cover', imageUrl: string\) => Promise<void>/);
const updateImageStart = context.indexOf("const updateBusinessImage = async");
const updateImageEnd = context.indexOf("const addBusiness = async", updateImageStart);
assert.ok(updateImageStart >= 0 && updateImageEnd > updateImageStart, "AppContext image-only method must exist");
const updateImage = context.slice(updateImageStart, updateImageEnd);
assert.match(updateImage, /action: 'BUSINESS_IMAGE_UPDATE'/);
assert.doesNotMatch(updateImage, /BUSINESS_PROFILE_UPSERT/);
assert.match(context, /adminSettings, updateBusiness, updateBusinessImage, addBusiness/);

const imageHandlerStart = dashboard.indexOf("const handleSaveBusinessImage");
const imageHandlerEnd = dashboard.indexOf("const handleBusinessImageUpload", imageHandlerStart);
assert.ok(imageHandlerStart >= 0 && imageHandlerEnd > imageHandlerStart, "merchant branding image handler must exist");
const imageHandler = dashboard.slice(imageHandlerStart, imageHandlerEnd);
assert.match(imageHandler, /await updateBusinessImage\(currentBusiness\.id, kind, imageUrl\)/);
assert.doesNotMatch(imageHandler, /await updateBusiness\(/);

for (const marker of [
  "CATALOG_IMAGE_LOGO_RPC_DID_NOT_SUCCEED",
  "CATALOG_IMAGE_LOGO_WRITE_CHANGED_UNRELATED_PROFILE_FIELDS",
  "CATALOG_IMAGE_COVER_WRITE_CHANGED_UNRELATED_PROFILE_FIELDS",
  "CATALOG_IMAGE_INVALID_URL_WAS_ALLOWED",
  "CATALOG_IMAGE_MISSING_KIND_WAS_ALLOWED",
  "CATALOG_IMAGE_MISSING_IDENTITY_CLAIM_WAS_ALLOWED",
  "CATALOG_IMAGE_ANONYMOUS_AUTH_WRITE_WAS_ALLOWED",
  "CATALOG_IMAGE_BRANCH_MANAGER_WRITE_WAS_ALLOWED",
  "CATALOG_IMAGE_BRANCH_ADMIN_WRITE_WAS_ALLOWED",
  "CATALOG_IMAGE_CATALOG_READ_ONLY_WAS_BYPASSED",
  "CATALOG_IMAGE_SUBSCRIPTION_FREEZE_WAS_BYPASSED",
  "CATALOG_IMAGE_PAYMENT_STATUS_FREEZE_WAS_BYPASSED",
]) assert.ok(integration.includes(marker), "PostgreSQL integration missing marker: " + marker);

console.log("INDEPENDENT_CATALOG_BUSINESS_IMAGE_SAVE=PASS");
