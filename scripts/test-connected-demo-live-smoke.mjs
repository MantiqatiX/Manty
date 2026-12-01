import fs from 'node:fs';
import assert from 'node:assert/strict';

const configSource = fs.readFileSync('web/demo/connected-config.js', 'utf8');
const url = configSource.match(/supabaseUrl:\s*["']([^"']+)["']/)?.[1];
const key = configSource.match(/supabaseKey:\s*["']([^"']+)["']/)?.[1];
assert.ok(url && key, 'connected DEMO must declare its isolated URL and publishable key');
assert.match(url, /^https:\/\/lkijdgqanbqjudiducjt\.supabase\.co$/, 'smoke test must target the isolated DEMO project');
assert.match(configSource, /environment:\s*["']DEMO["']/, 'connected config must explicitly declare DEMO');
assert.match(configSource, /paymentsEnabled:\s*false/, 'real payments must remain disabled');

const functions = [
  'demo-register-customer',
  'demo-business-create',
  'demo-catalog-write',
  'demo-order-create',
  'demo-order-status-update',
  'demo-appointment-create',
  'demo-membership-manage',
];
const allowedOrigins = [
  'https://islamnagy2022-eng.github.io',
  'https://mnti-demo-preview-check-islamnagy2022-6503.vercel.app'
];
const allowedOrigin = allowedOrigins[0];
const previewOrigin = allowedOrigins[1];
const deniedOrigin = 'https://not-an-approved-origin.example';

async function preflight(slug, origin) {
  const response = await fetch(`${url}/functions/v1/${slug}`, {
    method: 'OPTIONS',
    headers: { apikey: key, Origin: origin, 'Access-Control-Request-Method': 'POST', 'Access-Control-Request-Headers': 'authorization,apikey,content-type' },
  });
  return response;
}

for (const slug of functions) {
  for (const origin of allowedOrigins) {
    const allowed = await preflight(slug, origin);
    assert.equal(allowed.status, 200, `${slug}: allowed origin ${origin} should pass preflight (got ${allowed.status})`);
    assert.equal(allowed.headers.get('access-control-allow-origin'), origin, `${slug}: allowed origin must be reflected`);
  }

  const denied = await preflight(slug, deniedOrigin);
  assert.equal(denied.status, 403, `${slug}: unapproved origin should be rejected (got ${denied.status})`);

  // This is deliberately a non-mutating request: no Authorization header and no body.
  // verify_jwt=true must reject it before any handler logic runs.
  for (const origin of allowedOrigins) {
    const unauthenticated = await fetch(`${url}/functions/v1/${slug}`, {
      method: 'POST',
      headers: { apikey: key, 'content-type': 'application/json', Origin: origin },
    });
    assert.equal(unauthenticated.status, 401, `${slug}: unauthenticated call from ${origin} must be rejected (got ${unauthenticated.status})`);
  }
}


  // Non-mutating settings probe: this DEMO uses email/password, not Google OAuth.
  const settingsResponse = await fetch(url + '/auth/v1/settings', {
    headers: { apikey: key, Accept: 'application/json' },
  });
  assert.equal(settingsResponse.status, 200, 'Supabase Auth settings must be readable (got ' + settingsResponse.status + ')');
  const authSettings = await settingsResponse.json();
  assert.notEqual(authSettings?.external?.email, false, 'email/password provider must be enabled in DEMO Auth');
  console.log('DEMO Auth readiness: PASS (email provider enabled; no user created).');

  // Public catalog reads are intentionally anonymous but read-only and strictly scoped.
  const publicAllowed = await preflight('demo-public-catalog', previewOrigin);
  assert.equal(publicAllowed.status, 200, 'demo-public-catalog should allow the Vercel preview origin');
  assert.equal(publicAllowed.headers.get('access-control-allow-origin'), previewOrigin);
  const publicDenied = await preflight('demo-public-catalog', deniedOrigin);
  assert.equal(publicDenied.status, 403, 'demo-public-catalog should reject an unapproved origin');
  const invalidPublicRead = await fetch(url + '/functions/v1/demo-public-catalog', {
    method: 'POST',
    headers: { apikey: key, 'content-type': 'application/json', Origin: allowedOrigin },
    body: JSON.stringify({ businessId: 'not-a-uuid' }),
  });
  assert.equal(invalidPublicRead.status, 400, 'public catalog must reject an invalid business ID (got ' + invalidPublicRead.status + ')');
  const invalidPublicBody = await invalidPublicRead.json();
  assert.equal(invalidPublicBody?.error, 'INVALID_BUSINESS_ID', 'public catalog invalid-ID response must fail closed');

console.log(`Connected DEMO live smoke: PASS (${functions.length} functions; allowed/denied CORS; unauthenticated POST blocked; no data mutations).`);
