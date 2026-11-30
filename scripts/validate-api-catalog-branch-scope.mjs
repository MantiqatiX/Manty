import fs from "node:fs";
import assert from "node:assert/strict";

const api = fs.readFileSync("supabase/functions/api/index.ts", "utf8");
const restaurant = fs.readFileSync("web/restaurant-module.js", "utf8");
const start = api.indexOf('if (req.method === "GET" && path === "/api/v1/catalog") {');
const end = api.indexOf('if (req.method === "POST" && path === "/api/v1/orders") {', start);
assert.ok(start >= 0 && end > start, "authenticated catalog route must exist");
const route = api.slice(start, end);

assert.match(route, /branchId = \(url\.searchParams\.get\("branchId"\)[\s\S]*A valid branchId is required/,
  "the route must require a validated branch");
assert.match(route, /\.eq\("id", branchId\)\.eq\("tenant_id", tenantId\)\.eq\("business_id", businessId\)[\s\S]*\.eq\("status", "ACTIVE"\)/,
  "the branch must be active and belong to the exact business and tenant");
assert.match(route, /\.eq\("user_id", user\.id\)\.eq\("tenant_id", tenantId\)\.eq\("business_id", businessId\)[\s\S]*\.eq\("status", "ACTIVE"\)/,
  "membership authorization must bind the signed-in user to the exact business");
assert.match(route, /\.or\("branch_id\.is\.null,branch_id\.eq\." \+ branchId\)/,
  "branch-wide users and the exact branch may read; sibling branch memberships may not");
assert.match(route, /catalogReadRoles[\s\S]*"OWNER"[\s\S]*"BRANCH_MANAGER"/,
  "only catalog-capable business roles may read");
assert.match(route, /permissions\.account_restricted[\s\S]*permissions\.catalog === false[\s\S]*catalog\.view === false/,
  "explicit catalog restrictions must be enforced server-side");
assert.doesNotMatch(route, /customerMembership|\.eq\("tenant_id", tenantId\)\.eq\("status", "ACTIVE"\)\.limit\(1\)/,
  "tenant-only and unrelated CUSTOMER membership fallbacks must be absent");
assert.match(route, /branches: \[branch\]/,
  "the endpoint must return only the authorized selected branch");
const priceBlock = route.slice(route.indexOf('from("catalog_item_prices")'), route.indexOf('from("catalog_item_options")'));
assert.equal((priceBlock.match(/\.or\(/g) || []).length, 1,
  "branch and effective-date predicates must be combined into one PostgREST OR expression");
assert.match(priceBlock, /and\(branch_id\.is\.null,effective_to\.is\.null\)[\s\S]*branch_id\.eq\." \+ branchId/,
  "branch-specific prices must not be returned to sibling branches or outside their effective window");
assert.match(restaurant, /new URLSearchParams\(\{tenantId:m\.tenant_id,businessId:m\.business_id,branchId:m\.branch_id,limit:'100'\}\)/,
  "the restaurant module must pass its selected tenant, business and branch");
assert.match(restaurant, /return m\?\.tenant_id&&m\?\.business_id&&m\?\.branch_id/,
  "the restaurant module must require an explicit tenant, business and branch context");
console.log("API_CATALOG_BUSINESS_BRANCH_SCOPE=PASS");
