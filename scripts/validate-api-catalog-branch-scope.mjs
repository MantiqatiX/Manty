import fs from "node:fs";
import assert from "node:assert/strict";

const api = fs.readFileSync("supabase/functions/api/index.ts", "utf8");
const orderCreate = fs.readFileSync("supabase/functions/order-create/index.ts", "utf8");
const authorization = fs.readFileSync("supabase/functions/_shared/catalog-authorization.mjs", "utf8");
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
assert.match(route, /\.select\("id,user_id,tenant_id,role,permissions,business_id,branch_id"\)/,
  "staff membership projection must include identity scope fields required by authorization checks");
assert.match(route, /filterAuthorizedCatalogStaffMemberships\(memberships, \{\s*userId: user\.id, tenantId, businessId, branchId,/,
  "the catalog endpoint must use the shared, behavior-tested staff scope predicate");
assert.match(authorization, /membershipBusiness !== requestedBusiness && !tenantWideOwner/,
  "only an entirely unscoped OWNER may cross business scope");
assert.match(authorization, /isActiveMembership\(membership, \{ userId, tenantId \}\)/,
  "private catalog staff membership must be ACTIVE and bound to the signed-in user and tenant");
assert.match(authorization, /membershipBranch !== requestedBranch/,
  "branch-specific staff memberships must match the exact selected branch");
assert.match(authorization, /role === "SALES" && \(!requestedBranch \|\| membershipBranch !== requestedBranch\)/,
  "SALES catalog reads must be restricted to the exact selected branch");
assert.match(authorization, /permissions\.account_restricted === true[\s\S]*catalog\.view === false/,
  "account and catalog view restrictions must be enforced by the shared staff predicate");
assert.match(route, /staffCatalogAccess = Boolean\(selectedBranch\) && authorizedStaffMemberships\.length > 0/,
  "staff access requires a selected branch and at least one authorized catalog membership");
assert.match(route, /isActive(?:Customer)?Membership\(/,
  "public catalog access must validate membership status and identity with the shared authorization helper");
assert.match(route, /isActiveCustomerMembership\(/,
  "cross-tenant public catalog fallback must require an explicit CUSTOMER membership");
assert.match(route, /\.eq\("role", "CUSTOMER"\)/,
  "same-tenant public catalog access must query an explicit CUSTOMER membership");
assert.match(route, /business\.settings\?\.catalog_public_enabled !== true/,
  "customer access must not expose private or unpublished catalogues");
assert.match(route, /rawItems = rawItems\.filter\(isPubliclyAvailableCatalogItem\)/,
  "public customers must only see explicitly available items");
assert.match(route, /filterPublicCatalogPriceAndOptionRows\(rawItems, priceRows, optionRows\)/,
  "public catalog price and option rows must use the shared consent filter");
assert.match(authorization, /filterPublicCatalogPriceAndOptionRows[\s\S]*filter\(hasExplicitPublicPricePermission\)[\s\S]*prices: filterRows\(priceRows\)[\s\S]*options: filterRows\(optionRows\)/,
  "stored prices and option deltas must both be behavior-tested against explicit item-level public-price consent");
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

const legacyStart = end;
const legacyEnd = api.indexOf("const orderMatch = path.match", legacyStart);
assert.ok(legacyEnd > legacyStart, "legacy order route boundary must exist");
const legacyOrder = api.slice(legacyStart, legacyEnd);
assert.match(legacyOrder, /\.eq\("business_id", businessId\)[\s\S]*?\.eq\("branch_id", branchId\)[\s\S]*?\.in\("role", \["OWNER", "SALES"\]\)/,
  "legacy order staff query must bind the exact business, branch and allowed roles");
assert.match(legacyOrder, /canCreateOrderAsStaff\(staffMembershipCandidate/,
  "legacy order staff authorization must use the shared scope predicate");
assert.match(legacyOrder, /isActive(?:Customer)?Membership\(/,
  "legacy order customer fallback must verify membership status and identity");
assert.match(legacyOrder, /isActiveCustomerMembership\(/,
  "legacy cross-tenant order fallback must require a CUSTOMER membership");
assert.match(legacyOrder, /\.eq\("role", "CUSTOMER"\)/,
  "same-tenant legacy order fallback must query an explicit CUSTOMER membership");
assert.match(legacyOrder, /isPubliclyAvailableCatalogItem\(item\)[\s\S]*hasExplicitPublicPricePermission\(item\)/,
  "legacy public orders must require available items and explicit public price permission");

assert.match(orderCreate, /\.in\("role", \["OWNER", "SALES"\]\)/,
  "canonical order staff writes must require an authorized staff role");
assert.match(orderCreate, /targetMembershipQuery\.eq\("branch_id", branchId\)/,
  "canonical order staff writes must be constrained to the selected branch");
assert.match(orderCreate, /selectAuthoritativeCatalogPrice\([\s\S]*priceRows/,
  "canonical order totals must resolve branch-specific prices using the shared tested selector");
assert.match(orderCreate, /canCreateOrderAsStaff\(targetMembershipCandidate/,
  "canonical order staff authorization must use the shared business/branch predicate");
assert.match(orderCreate, /isActive(?:Customer)?Membership\(/,
  "canonical customer fallback must verify active identity membership");
assert.match(orderCreate, /isActiveCustomerMembership\(/,
  "canonical cross-tenant order fallback must require a CUSTOMER membership");
assert.match(orderCreate, /\.eq\("role", "CUSTOMER"\)/,
  "same-tenant canonical order fallback must query an explicit CUSTOMER membership");
assert.match(orderCreate, /isPubliclyAvailableCatalogItem\(item\)[\s\S]*hasExplicitPublicPricePermission\(item\)/,
  "canonical public orders must require available items and explicit public price permission");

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

console.log("API_CATALOG_BUSINESS_BRANCH_SCOPE=PASS (authorization helper + customer and branch scope)");
