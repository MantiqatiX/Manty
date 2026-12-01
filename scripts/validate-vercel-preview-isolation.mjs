import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import vm from 'node:vm';
import path from 'node:path';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const read = (relativePath) => readFileSync(path.join(root, relativePath), 'utf8');
const configSource = read('apps/catalog-frontend/public/config.js');
const dashboardBrowserE2E = read('apps/catalog-frontend/tests/professional-dashboard.browser.e2e.mjs');

function evaluateForHost(hostname) {
  const window = { location: { hostname } };
  vm.runInNewContext(configSource, { window, console: { error() {} } });
  return window;
}

const demo = evaluateForHost('mnti-demo-git-fix-catalog-api-busines-5c6b08-islamnagy2022-6503.vercel.app');
assert.equal(demo.MNTY_RUNTIME_ENV, 'DEMO');
assert.equal(demo.MNTY_CONFIG, demo.MANTIQATIX_CONFIG);
assert.equal(new URL(demo.MANTIQATIX_CONFIG.supabaseUrl).hostname, 'lkijdgqanbqjudiducjt.supabase.co');
assert.match(demo.MANTIQATIX_CONFIG.supabaseKey, /^sb_publishable_/);
assert.equal(demo.MNTY_DATA_SOURCE, 'DEMO_SUPABASE');

const stableDemo = evaluateForHost('mnti-demo.vercel.app');
assert.equal(stableDemo.MNTY_RUNTIME_ENV, 'DEMO');

const deploymentDemo = evaluateForHost('mnti-demo-fbrkwlgay-islamnagy2022-6503.vercel.app');
assert.equal(deploymentDemo.MNTY_RUNTIME_ENV, 'DEMO');

for (const hostname of [
  'unrelated-project.vercel.app',
  'mnti-demoevil.vercel.app',
  'mnti-demo-attacker.vercel.app',
  'mnti-demo-other-team.vercel.app',
]) {
  assert.throws(
    () => evaluateForHost(hostname),
    /unrecognized Vercel host/,
    'Unknown or lookalike Vercel projects must fail closed: ' + hostname,
  );
}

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

