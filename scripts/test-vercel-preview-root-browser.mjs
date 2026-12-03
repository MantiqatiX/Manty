import assert from 'node:assert/strict';

const playwrightSpecifier = process.env.PLAYWRIGHT_MODULE || 'playwright';
const { chromium } = await import(playwrightSpecifier);
const baseUrl = process.env.VERCEL_PREVIEW_ROOT_URL || 'http://127.0.0.1:4174/';
const base = new URL(baseUrl);
assert.equal(base.pathname, '/', 'Vercel Preview smoke must start at the deployment root');

const configResponse = await fetch(new URL('/config.js', base));
assert.equal(configResponse.status, 200, 'DEMO config.js must be reachable at the Vercel root');
const configSource = await configResponse.text();
assert.match(configSource, /lkijdgqanbqjudiducjt/, 'root config must target the isolated DEMO project');
assert.match(configSource, /DEMO_SUPABASE/, 'root config must declare the DEMO data source');
assert.doesNotMatch(configSource, /moyhiluyhjsujhwlyeuu/, 'root config must not contain the Production project');
assert.doesNotMatch(configSource, /service_role/i, 'root config must never contain a service-role key');

const browser = await chromium.launch({ headless: true });
try {
  for (const viewport of [
    { name: 'desktop', width: 1365, height: 900 },
    { name: 'mobile', width: 390, height: 844 },
  ]) {
    const context = await browser.newContext({ viewport: { width: viewport.width, height: viewport.height } });
    const page = await context.newPage();
    const pageErrors = [];
    const failedAssets = [];
    page.on('pageerror', (error) => pageErrors.push(error.message));
    page.on('response', (response) => {
      const url = response.url();
      const pathname = new URL(url).pathname;
      const isBuildAsset = pathname.includes('/assets/') &&
        (pathname.endsWith('.js') || pathname.endsWith('.css'));
      if (url.startsWith(base.origin) && (isBuildAsset || pathname === '/config.js') && response.status() >= 400) {
        failedAssets.push({ url, status: response.status() });
      }
    });

    await page.route('https://lkijdgqanbqjudiducjt.supabase.co/**', async (route) => {
      const pathname = new URL(route.request().url()).pathname;
      let body = {};
      if (pathname.endsWith('/functions/v1/public-catalog-directory')) {
        body = {
          accessMode: 'PUBLIC_DIRECTORY_READ_ONLY',
          businesses: [],
          pagination: { pageSize: 20, hasMore: false, nextCursor: null },
        };
      } else if (pathname.endsWith('/functions/v1/directory-listings')) {
        body = { listings: [], pageSize: 0, hasMore: false, nextCursor: null, directoryDisabled: true };
      } else if (pathname.includes('/rest/v1/')) {
        body = [];
      }
      await route.fulfill({
        status: 200,
        contentType: 'application/json',
        headers: { 'access-control-allow-origin': '*', 'access-control-allow-headers': 'authorization, apikey, content-type' },
        body: JSON.stringify(body),
      });
    });

    const response = await page.goto(baseUrl, { waitUntil: 'networkidle', timeout: 30000 });
    assert.equal(response?.status(), 200, viewport.name + ': root HTML must return HTTP 200');
    await page.waitForSelector('#root', { state: 'attached' });
    await page.waitForFunction(() => {
      const root = document.querySelector('#root');
      return Boolean(root && root.children.length > 0 && !root.querySelector('[aria-busy="true"]'));
    }, null, { timeout: 20000 });
    const runtime = await page.evaluate(() => ({
      path: window.location.pathname,
      language: document.documentElement.lang,
      direction: document.documentElement.dir,
      dataSource: window.MNTY_DATA_SOURCE,
      configUrl: document.querySelector('script[src="/config.js"]')?.getAttribute('src') || null,
      supabaseUrl: window.MANTIQATIX_CONFIG?.supabaseUrl || null,
      noindex: document.querySelector('meta[name="robots"]')?.getAttribute('content') || null,
      rootChildren: document.querySelector('#root')?.children.length || 0,
    }));
    assert.equal(runtime.path, '/', viewport.name + ': the app must not redirect to the GitHub Pages subpath');
    assert.equal(runtime.language, 'ar', viewport.name + ': app must render Arabic');
    assert.equal(runtime.direction, 'rtl', viewport.name + ': app must render RTL');
    assert.equal(runtime.dataSource, 'DEMO_SUPABASE', viewport.name + ': browser must use the DEMO runtime');
    assert.equal(runtime.configUrl, '/config.js', viewport.name + ': config path must be root-relative');
    assert.equal(runtime.supabaseUrl, 'https://lkijdgqanbqjudiducjt.supabase.co', viewport.name + ': runtime must point to DEMO only');
    assert.equal(runtime.noindex, 'noindex,nofollow', viewport.name + ': Preview must not be indexed');
    assert.ok(runtime.rootChildren > 0, viewport.name + ': React app must mount into #root');
    assert.deepEqual(failedAssets, [], viewport.name + ': root JavaScript, CSS and config assets must all load');
    assert.deepEqual(pageErrors, [], viewport.name + ': app must not raise uncaught browser errors');
    console.log('VERCEL_PREVIEW_ROOT_BROWSER=PASS viewport=' + viewport.name + ' assets=loaded config=DEMO_ONLY app=mounted');
    await context.close();
  }
} finally {
  await browser.close();
}
