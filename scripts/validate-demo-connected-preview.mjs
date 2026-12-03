import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const sourceDir = path.join(root, "web", "demo");
const publicDir = path.join(root, "apps", "catalog-frontend", "public", "demo");
const requiredAssets = [
  "index.html",
  "demo.css",
  "demo.js",
  "connected.html",
  "connected-config.js",
  "connected.js",
  "connected.css",
  "activity.html",
  "activity.js",
  "activity.css",
];

const read = (file) => {
  const fullPath = path.join(root, file);
  assert.ok(existsSync(fullPath), `Missing required file: ${file}`);
  return readFileSync(fullPath, "utf8");
};

for (const name of requiredAssets) {
  const sourcePath = path.join(sourceDir, name);
  const publicPath = path.join(publicDir, name);
  assert.ok(existsSync(sourcePath), `Missing source asset: web/demo/${name}`);
  assert.ok(existsSync(publicPath), `Missing Vercel public asset: apps/catalog-frontend/public/demo/${name}`);
  assert.equal(
    readFileSync(publicPath, "utf8"),
    readFileSync(sourcePath, "utf8"),
    `Vercel /demo asset differs from source: ${name}`,
  );
}

const config = read("web/demo/connected-config.js");
assert.match(config, /https:\/\/lkijdgqanbqjudiducjt\.supabase\.co/);
assert.match(config, /sb_publishable_[A-Za-z0-9_-]+/);
assert.match(config, /environment:\s*"DEMO"/);
assert.match(config, /paymentsEnabled:\s*false/);
assert.doesNotMatch(config, /moyhiluyhjsujhwlyeuu|MANTIQATIX FINAL|service_role|SUPABASE_SERVICE_ROLE_KEY/i);

const connectedHtml = read("web/demo/connected.html");
const connectedJs = read("web/demo/connected.js");
const activityHtml = read("web/demo/activity.html");
const activityJs = read("web/demo/activity.js");
assert.match(connectedHtml, /connected-config\.js/);
assert.match(connectedHtml, /connected\.js/);
assert.match(activityHtml, /connected-config\.js/);
assert.match(connectedJs, /signInWithPassword/);
assert.match(connectedJs, /signUp\(/);
const bootstrapStart = connectedJs.indexOf("async function bootstrap(session)");
const bootstrapEnd = connectedJs.indexOf("async function createBusiness(form)", bootstrapStart);
assert.ok(bootstrapStart >= 0 && bootstrapEnd > bootstrapStart, "bootstrap block must be present");
const bootstrapSource = connectedJs.slice(bootstrapStart, bootstrapEnd);
assert.doesNotMatch(bootstrapSource, /provisionCustomer\(/, "login must not auto-create CUSTOMER membership");
assert.match(connectedJs, /async function registerCustomerAccount\(/);
assert.match(connectedJs, /button\.dataset\.action === 'register-customer'/);
assert.match(connectedJs, /data\.onboardingChoice === 'OWNER'/);
assert.match(connectedJs, /islam\.nagy2022@gmail\.com/);
assert.match(connectedJs, /islam\.nagy3033@gmail\.com/);
assert.match(connectedJs, /islam\.nagy4044@gmail\.com/);
for (const endpoint of [
  "demo-business-create",
  "demo-membership-manage",
  "demo-register-customer",
  "demo-catalog-write",
  "demo-order-create",
  "demo-order-status-update",
  "demo-appointment-create",
]) {
  assert.ok(connectedJs.includes(endpoint), `Connected UI does not invoke ${endpoint}`);
}
assert.match(connectedJs, /value="STAFF"/);
assert.match(connectedJs, /value="MANAGER"/);
assert.doesNotMatch(connectedJs, /SUPABASE_SERVICE_ROLE_KEY|moyhiluyhjsujhwlyeuu/);
assert.match(activityJs, /demo-public-catalog/);

const fnNames = [
  "demo-appointment-create",
  "demo-business-create",
  "demo-catalog-write",
  "demo-membership-manage",
  "demo-order-create",
  "demo-order-status-update",
  "demo-register-customer",
  "demo-public-catalog",
];
for (const name of fnNames) {
  const source = read(`supabase/demo/functions/${name}/index.ts`);
  assert.match(source, /isAllowedOrigin\(origin\)/, `${name} must use the origin allowlist helper`);
  assert.ok(source.includes("mnti-demo-[a-z0-9-]+-islamnagy2022-6503"), `${name} preview host allowlist must be scoped to this project`);
  assert.match(source, /ORIGIN_NOT_ALLOWED/);
}
const ownerCreateFn = read("supabase/demo/functions/demo-business-create/index.ts");
assert.ok(ownerCreateFn.includes("DEMO_OWNER_ACCOUNT_REQUIRED"));
assert.ok(ownerCreateFn.includes("islam.nagy2022@gmail.com"));
const customerRegisterFn = read("supabase/demo/functions/demo-register-customer/index.ts");
assert.ok(customerRegisterFn.includes("DEMO_CUSTOMER_ACCOUNT_REQUIRED"));
assert.ok(customerRegisterFn.includes("islam.nagy4044@gmail.com"));

const publicFn = read("supabase/demo/functions/demo-public-catalog/index.ts");
const publishGate = publicFn.indexOf("business.settings?.catalog_public_enabled !== true");
const branchRead = publicFn.indexOf("let branchQuery");
const itemsRead = publicFn.indexOf("const { data: rawItems");
assert.ok(publishGate >= 0 && branchRead > publishGate && itemsRead > branchRead);
assert.match(publicFn, /item\.metadata\?\.synthetic_only === true/);
assert.match(publicFn, /paymentsEnabled: false/);

console.log(`DEMO connected preview validation PASS (${requiredAssets.length} mirrored assets, ${fnNames.length} endpoint contracts).`);
