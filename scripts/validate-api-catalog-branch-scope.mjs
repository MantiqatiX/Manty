import fs from "node:fs";
import assert from "node:assert/strict";

const api = fs.readFileSync("supabase/functions/api/index.ts", "utf8");
const restaurant = fs.readFileSync("web/restaurant-module.js", "utf8");
const app = fs.readFileSync("web/app.js", "utf8");
const start = api.indexOf('if (req.method === "GET" && path === "/api/v1/catalog") {');
const end = api.indexOf('if (req.method === "POST" && path === "/api/v1/orders") {', start);
assert.ok(start >= 0 && end > start, "authenticated catalog route must exist");
const route = api.slice(start, end);

assert.match(route, /branchId && \(branchId\.length > 80[\s\S]*Invalid branchId/,
  "a supplied branch must be validated without blocking the public branch-picker request");
assert.match(route, /\.eq\("tenant_id", tenantId\)\.eq\("business_id", businessId\)\.eq\("status", "ACTIVE"\)/,
  "active branches must be loaded only for the target tenant and business");
assert.match(route, /\.eq\("user_id", user\.id\)\.eq\("tenant_id", tenantId\)[\s\S]*\.eq\("status", "ACTIVE"\)/,
  "membership lookup must bind the signed-in user to the active target tenant");
assert.match(route, /membershipBusiness !== businessId[\s\S]*role === "OWNER" && membershipBusiness === null && membershipBranch === null/,
  "business scope must be applied in the function, allowing only tenant-wide OWNER to cross businesses");
assert.match(route, /membershipBranch !== null && \(!branchId \|\| membershipBranch !== branchId\)/,
  "branch-specific staff memberships must match the selected branch; business-wide membership may access its branches");
assert.match(route, /membershipBusiness !== businessId[\s\S]*role === "OWNER" && membershipBusiness === null && membershipBranch === null/,
  "only a tenant-wide OWNER without business or branch scope may read across tenant businesses");
assert.match(route, /salesOrderOnlyAccess[\s\S]*itemColumns[\s\S]*"id,tenant_id,business_id,branch_id,item_type,name_ar,name_en,description,status"/,
  "SALES receives a minimal order-only item projection rather than private catalog metadata");
assert.match(route, /role === "SALES" && \(!branchId \|\| membershipBranch !== branchId\)/,
  "SALES catalog reads must be restricted to the exact branch authorized for order creation");
assert.match(route, /"SALES"/,
  "the SALES role may read the branch catalog for its authorized order-create action");
assert.match(route, /authorizedStaffMemberships = \(memberships \|\| \[\]\)\.filter\(canReadCatalog\)[\s\S]*staffCatalogAccess = Boolean\(selectedBranch\) && authorizedStaffMemberships\.length > 0/,
  "staff access requires a selected, owned branch and a catalog-read role");
assert.match(route, /const \{ data: tenantCustomerMembership[\s\S]*\.eq\("tenant_id", tenantId\)[\s\S]*\.eq\("role", "CUSTOMER"\)[\s\S]*customerMembership = tenantCustomerMembership/,
  "public catalog fallback must require an explicit active CUSTOMER membership in the target tenant");
assert.match(route, /\.eq\("role", "CUSTOMER"\)/,
  "public catalog fallback must not authorize arbitrary tenant roles");
assert.match(route, /role", "CUSTOMER"[\s\S]*Catalog not published/,
  "cross-tenant customer access must be a separate public-only path requiring an active CUSTOMER membership and published catalog");
assert.match(route, /business\.settings\?\.catalog_public_enabled !== true/,
  "customer access must not expose private/unpublished catalogues");
assert.match(route, /rawItems = rawItems\.filter\(\(item: any\) => item\.metadata\?\.catalog_public\?\.is_available === true\)/,
  "public customers must only see explicitly available items");
assert.match(route, /show_price === true[\s\S]*publicPriceItemIds/,
  "stored prices and option deltas must be disclosed only with explicit public price permission");
assert.match(route, /branches: responseBranches \?\? \[\]/,
  "public customers retain the active branch picker while staff receive their selected branch only");
assert.match(route, /branch_id\.is\.null[\s\S]*branch_id\.eq\." \+ branchId/,
  "selected branch reads may include shared items and the exact branch only");
assert.match(route, /query\.is\("branch_id", null\)/,
  "the initial customer branch-picker request must not leak sibling-branch item rows");
assert.match(route, /and\(branch_id\.is\.null,effective_to\.is\.null\)[\s\S]*branch_id\.eq\." \+ branchId/,
  "selected-branch price queries must include only shared/current or exact-branch/current rows");
assert.match(route, /query\.is\("branch_id", null\)\.or\("effective_to\.is\.null,effective_to\.gte\." \+ nowIso\)/,
  "initial branch-picker prices must be global and currently effective only");
assert.match(restaurant, /new URLSearchParams\(\{tenantId:m\.tenant_id,businessId:m\.business_id,branchId:m\.branch_id,limit:'100'\}\)/,
  "the restaurant workspace must pass its selected tenant, business and branch");
assert.match(restaurant, /return m\?\.tenant_id&&m\?\.business_id&&m\?\.branch_id/,
  "the restaurant workspace must require an explicit tenant, business and branch context");
assert.match(app, /loadBusinessCatalog\(businessId,null,providerTenantId\)/,
  "the public marketplace must perform its initial branch-picker request without a branch");
assert.match(app, /loadBusinessCatalog\(businessId,branchId,providerTenantId\)/,
  "the public marketplace must reload items and prices for the selected branch");
assert.match(app, /Number\(Boolean\(b\.branch_id\)\)-Number\(Boolean\(a\.branch_id\)\)/,
  "branch-specific prices must override shared prices to match server-authoritative order totals");
assert.match(app, /const catalog=await loadBusinessCatalog\(businessId,defaultBranch\.id,providerTenantId\)/,
  "the public marketplace must load the default selected branch before rendering branch-specific items and prices");
const orderCreate = fs.readFileSync("supabase/functions/order-create/index.ts", "utf8");
const legacyOrderStart = api.indexOf('if (req.method === "POST" && path === "/api/v1/orders") {');
const legacyOrderEnd = api.indexOf('if (req.method === "POST" && path === "/api/v1/', legacyOrderStart + 10);
assert.ok(legacyOrderStart >= 0 && legacyOrderEnd > legacyOrderStart,
  "legacy order route must exist");
const legacyOrder = api.slice(legacyOrderStart, legacyOrderEnd);
assert.match(legacyOrder, /\.in\("role", \["OWNER", "SALES"\]\)/,
  "legacy order staff writes must require an authorized staff role");
assert.match(legacyOrder, /\.eq\("business_id", businessId\)[\s\S]*\.eq\("branch_id", branchId\)[\s\S]*\.in\("role", \["OWNER", "SALES"\]\)/,
  "legacy order staff authorization must match exact business and branch");
assert.match(legacyOrder, /tenantCustomerMembership[\s\S]*\.eq\("tenant_id", tenantId\)[\s\S]*\.eq\("role", "CUSTOMER"\)/,
  "legacy order public fallback must require an active CUSTOMER role in the target tenant");
assert.match(legacyOrder, /\.eq\("role", "CUSTOMER"\)/,
  "legacy order public fallback must never treat arbitrary tenant membership as customer access");
assert.match(legacyOrder, /catalog_public\?\.is_available === true[\s\S]*catalog_public\?\.show_price === true/,
  "legacy public orders must require item availability and explicit public price permission");

assert.match(orderCreate, /\.in\("role", \["OWNER", "SALES"\]\)/,
  "canonical order staff writes must require an authorized staff role");
assert.match(orderCreate, /targetMembershipQuery\.eq\("branch_id", branchId\)/,
  "canonical order staff writes must be constrained to the selected branch");
assert.match(orderCreate, /tenantCustomerMembership[\s\S]*\.eq\("tenant_id", body\.tenantId\)[\s\S]*\.eq\("role", "CUSTOMER"\)/,
  "canonical order public fallback must require an active CUSTOMER role in the target tenant");
assert.match(orderCreate, /catalog_public\?\.is_available === true[\s\S]*catalog_public\?\.show_price === true/,
  "canonical public orders must require item availability and explicit public price permission");

console.log("API_CATALOG_BUSINESS_BRANCH_SCOPE=PASS (staff isolation + customer public branch picker)");
