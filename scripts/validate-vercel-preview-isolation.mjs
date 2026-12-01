import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import vm from 'node:vm';
import path from 'node:path';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const read = (relativePath) => readFileSync(path.join(root, relativePath), 'utf8');
const configSource = read('apps/catalog-frontend/public/config.js');
function evaluateForHost(hostname) {
  const window = { location: { hostname } };
  vm.runInNewContext(configSource, { window, console: { error() {} } });
  return window;
}
const dashboardBrowserE2E = read('apps/catalog-frontend/tests/professional-dashboard.browser.e2e.mjs');

// The static browser config must remain Production-only and must not expose
// DEMO project identifiers or publishable keys. Vercel host selection is tested here.
const demo = evaluateForHost('mnti-demo-git-fix-catalog-api-busines-5c6b08-islamnagy2022-6503.vercel.app');
assert.equal(demo.MNTY_RUNTIME_ENV, 'DEMO');
assert.equal(demo.MNTY_DATA_SOURCE, 'DEMO_SUPABASE');
assert.equal(demo.MANTIQATIX_CONFIG, undefined, 'static config must not expose Production credentials on Preview hosts');

for (const hostname of ['mnti-demo.vercel.app', 'mnti-demo-islamnagy2022-6503.vercel.app', 'mnti-demo-fbrkwlgay-islamnagy2022-6503.vercel.app']) {
  const preview = evaluateForHost(hostname);
  assert.equal(preview.MNTY_RUNTIME_ENV, 'DEMO');
  assert.equal(preview.MNTY_DATA_SOURCE, 'DEMO_SUPABASE');
}
for (const hostname of ['unrelated-project.vercel.app', 'mnti-demoevil.vercel.app', 'mnti-demo-attacker.vercel.app', 'mnti-demo-other-team.vercel.app']) {
  assert.throws(() => evaluateForHost(hostname), /unrecognized Vercel host/);
}

assert.ok(!configSource.includes('lkijdgqanbqjudiducjt.supabase.co'));
assert.ok(!configSource.includes('sb_publishable_mBXMQYGKc6_K4q1YkIUqMw_9vNYRZ2s'), 'static Production config must not expose the DEMO publishable key');
assert.ok(configSource.includes("host.endsWith('.vercel.app')"));

const runtimeSource = read('apps/catalog-frontend/src/lib/production.ts');
assert.ok(runtimeSource.includes("const demoPreviewHostPattern = /^mnti-demo-[a-z0-9-]+-islamnagy2022-6503[.]vercel[.]app$/"));
assert.ok(runtimeSource.includes("supabaseUrl: DEVELOPMENT_SUPABASE_URL"));
assert.ok(runtimeSource.includes("supabaseKey: 'sb_publishable_mBXMQYGKc6_K4q1YkIUqMw_9vNYRZ2s'"));
assert.ok(runtimeSource.includes("MNTY_RUNTIME_ENV = 'DEMO'"));
assert.ok(runtimeSource.includes("unrecognized Vercel host; Supabase access is disabled"));

const production = evaluateForHost('islamnagy2022-eng.github.io');
assert.equal(production.MNTY_RUNTIME_ENV, 'PRODUCTION');
assert.equal(new URL(production.MANTIQATIX_CONFIG.supabaseUrl).hostname, 'moyhiluyhjsujhwlyeuu.supabase.co');
assert.equal(production.MNTY_DATA_SOURCE, 'WEBSITE_SUPABASE');

// The live Production directory smoke test must evaluate the runtime config
// for the actual public website host instead of extracting the first literal,
// which is now the isolated DEMO config.
assert.ok(dashboardBrowserE2E.includes("hostname: 'islamnagy2022-eng.github.io'"));
assert.ok(dashboardBrowserE2E.includes("configWindow.MNTY_RUNTIME_ENV, 'PRODUCTION'"));
assert.ok(dashboardBrowserE2E.includes("configWindow.MNTY_DATA_SOURCE, 'WEBSITE_SUPABASE'"));
assert.ok(dashboardBrowserE2E.includes("vm.runInNewContext(config"));
assert.ok(!dashboardBrowserE2E.includes("config.match(/supabaseUrl:"), 'E2E must not parse the first config literal');

const html = read('apps/catalog-frontend/index.html');
assert.ok(html.includes('<script src="%BASE_URL%config.js"></script>'));
assert.ok(!html.includes('src="/MantiqatiX/config.js"'));

const vite = read('apps/catalog-frontend/vite.config.ts');
assert.ok(vite.includes("process.env.VERCEL === '1' ? '/'"));
assert.ok(vite.includes("process.env.VITE_BASE_PATH || '/MantiqatiX/'"));

console.log('VERCEL_PREVIEW_ROOT_PATH=PASS');
console.log('VERCEL_DEMO_SUPABASE_ISOLATION=PASS');
console.log('VERCEL_DEMO_HOST_ALLOWLIST=PASS');
console.log('UNKNOWN_VERCEL_HOST_FAIL_CLOSED=PASS');
console.log('GITHUB_PAGES_PRODUCTION_CONFIG_PRESERVED=PASS');
console.log('PUBLIC_DIRECTORY_E2E_SELECTS_PRODUCTION_CONFIG=PASS');
const { isAllowedMantiqatiXDemoVercelOrigin } = await import(
  new URL('../supabase/functions/_shared/mantiqatix-vercel-preview-origin.mjs', import.meta.url)
);
for (const origin of [
  'https://mnti-demo.vercel.app',
  'https://mnti-demo-islamnagy2022-6503.vercel.app',
  'https://mnti-demo-fbrkwlgay-islamnagy2022-6503.vercel.app',
  'https://mnti-demo-git-fix-catalog-api-busines-5c6b08-islamnagy2022-6503.vercel.app',
]) {
  assert.equal(isAllowedMantiqatiXDemoVercelOrigin(origin), true, origin + ' must be allowed');
}
for (const origin of [
  'https://mnti-demoevil.vercel.app',
  'https://mnti-demo.someone-else.vercel.app',
  'https://other-project.vercel.app',
  'http://mnti-demo.vercel.app',
  'https://mnti-demo.vercel.app:444',
  'https://user@mnti-demo.vercel.app',
  'https://mnti-demo.vercel.app.evil.test',
  'https://mnti-demo-attacker.vercel.app',
  'https://mnti-demo-other-team.vercel.app',
]) {
  assert.equal(isAllowedMantiqatiXDemoVercelOrigin(origin), false, origin + ' must be rejected');
}
for (const path of [
  'supabase/functions/public-catalog-directory/index.ts',
  'supabase/functions/public-catalog/index.ts',
  'supabase/functions/catalog-admin/index.ts',
  'supabase/functions/catalog-platform-admin/index.ts',
]) {
  const source = read(path);
  assert.ok(source.includes('isAllowedMantiqatiXDemoVercelOrigin'), path + ' must use the trusted Preview origin helper');
  assert.ok(source.includes('ORIGIN_NOT_ALLOWED'), path + ' must retain an origin rejection guard');
}
console.log('DEMO_VERCEL_CORS_ORIGIN_ALLOWLIST=PASS');

