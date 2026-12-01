import fs from "node:fs";
import assert from "node:assert/strict";

const read = (path) => fs.readFileSync(path, "utf8");
const bootstrapPath = "supabase/demo/20261201031247_demo_business_create_activation_order.sql";
const trimFixPath = "supabase/demo/20261201031339_demo_business_create_trim_runtime_fix.sql";
const publicPath = "supabase/demo/functions/demo-public-catalog/index.ts";
const configPath = "supabase/config.toml";

const bootstrap = read(bootstrapPath);
const trimFix = read(trimFixPath);
const publicFn = read(publicPath);
const config = read(configPath);
const readme = read("supabase/demo/README.md");

const checks = [];
const check = (name, fn) => {
  fn();
  checks.push(name);
};

check("DEMO SQL sources are not production migrations", () => {
  assert.equal(fs.existsSync("supabase/migrations/20261201031247_demo_business_create_activation_order.sql"), false);
  assert.equal(fs.existsSync("supabase/migrations/20261201031339_demo_business_create_trim_runtime_fix.sql"), false);
  assert.equal(fs.existsSync("supabase/functions/demo-public-catalog/index.ts"), false, "DEMO handler must not live under shared function sources");
  assert.match(readme, /Do \*\*not\*\* copy these files into `supabase\/migrations\//);
});

check("business starts inactive before an owner exists", () => {
  const businessInsert = bootstrap.indexOf("INSERT INTO public.businesses");
  const ownerInsert = bootstrap.indexOf("INSERT INTO public.user_memberships");
  assert.ok(businessInsert >= 0 && ownerInsert > businessInsert);
  const insertion = bootstrap.slice(businessInsert, ownerInsert);
  assert.match(insertion, /v_name,v_code,'INACTIVE'/);
});

check("branch and owner are inserted before activation", () => {
  const businessInsert = bootstrap.indexOf("INSERT INTO public.businesses");
  const branchInsert = bootstrap.indexOf("INSERT INTO public.branches");
  const ownerInsert = bootstrap.indexOf("INSERT INTO public.user_memberships");
  const providerInsert = bootstrap.indexOf("INSERT INTO public.marketing_provider_profiles");
  const settingsInsert = bootstrap.indexOf("INSERT INTO public.catalog_business_settings");
  const activation = bootstrap.indexOf("SET status='ACTIVE'");
  assert.ok(businessInsert >= 0);
  assert.ok(branchInsert > businessInsert);
  assert.ok(ownerInsert > branchInsert);
  assert.ok(providerInsert > ownerInsert);
  assert.ok(settingsInsert > providerInsert);
  assert.ok(activation > ownerInsert);
  assert.match(bootstrap, /trg_legal_business_activation|existing legal trigger/i);
});

check("trim runtime patch uses a valid builtin", () => {
  assert.match(trimFix, /pg_catalog\.replace\(/);
  assert.match(trimFix, /'pg_catalog\.trim\('/);
  assert.match(trimFix, /'pg_catalog\.btrim\('/);
  assert.match(trimFix, /EXECUTE v_definition/);
});

check("sensitive bootstrap RPC remains service-role-only", () => {
  assert.match(bootstrap, /REVOKE ALL ON FUNCTION public\.demo_create_business_atomic/);
  assert.match(bootstrap, /FROM PUBLIC, anon, authenticated/);
  assert.match(bootstrap, /TO service_role/);
});

check("public function blocks unpublished DEMO businesses before reading catalog data", () => {
  const gate = publicFn.indexOf("business.settings?.catalog_public_enabled !== true");
  const branchRead = publicFn.indexOf("let branchQuery");
  const itemsRead = publicFn.indexOf("const { data: rawItems");
  assert.ok(gate >= 0 && branchRead > gate && itemsRead > branchRead);
  assert.match(publicFn, /CATALOG_NOT_PUBLISHED/);
  assert.match(publicFn, /}, 404, origin\)/);
});

check("public function only reads synthetic DEMO catalog records", () => {
  assert.match(publicFn, /business\.settings\?\.environment !== "DEMO"/);
  assert.match(publicFn, /row\.settings\?\.environment === "DEMO"/);
  assert.match(publicFn, /item\.metadata\?\.environment === "DEMO"/);
  assert.match(publicFn, /item\.metadata\?\.synthetic_only === true/);
  assert.match(publicFn, /paymentsEnabled: false/);
});

check("shared project config does not turn on the DEMO endpoint globally", () => {
  assert.doesNotMatch(config, /\[functions\.demo-public-catalog\]/);
});

console.log(`DEMO catalog safety validation PASS (${checks.length} assertions).`);
for (const name of checks) console.log(`PASS: ${name}`);
