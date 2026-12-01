import assert from 'node:assert/strict';

const supabaseUrl = process.env.MANTIQUATIX_DEMO_SUPABASE_URL || 'https://lkijdgqanbqjudiducjt.supabase.co';
const previewOrigin = process.env.MANTIQUATIX_PREVIEW_ORIGIN ||
  'https://mnti-demo-git-fix-catalog-api-busines-5c6b08-islamnagy2022-6503.vercel.app';
const rejectedOrigin = 'https://unrelated-project.vercel.app';
const endpoints = [
  { slug: 'public-catalog-directory', method: 'GET' },
  { slug: 'public-catalog', method: 'GET' },
  { slug: 'catalog-admin', method: 'POST' },
  { slug: 'catalog-platform-admin', method: 'POST' },
];

async function preflight(slug, origin, method) {
  return fetch(new URL('/functions/v1/' + slug, supabaseUrl), {
    method: 'OPTIONS',
    headers: {
      Origin: origin,
      'Access-Control-Request-Method': method,
      'Access-Control-Request-Headers': 'authorization, apikey, content-type',
    },
  });
}

for (const endpoint of endpoints) {
  const response = await preflight(endpoint.slug, previewOrigin, endpoint.method);
  assert.ok(
    response.status === 200 || response.status === 204,
    endpoint.slug + ' must allow the trusted Vercel Preview preflight; got HTTP ' + response.status,
  );
  assert.equal(
    response.headers.get('access-control-allow-origin'),
    previewOrigin,
    endpoint.slug + ' must echo only the trusted Preview origin',
  );
  const methods = String(response.headers.get('access-control-allow-methods') || '').toUpperCase();
  assert.ok(methods.includes(endpoint.method), endpoint.slug + ' must allow ' + endpoint.method);
  const headers = String(response.headers.get('access-control-allow-headers') || '').toLowerCase();
  for (const required of ['authorization', 'apikey', 'content-type']) {
    assert.ok(headers.includes(required), endpoint.slug + ' must allow request header ' + required);
  }
  console.log('DEMO_CORS_PREVIEW_PASS ' + endpoint.slug + ' HTTP ' + response.status);
}

for (const endpoint of endpoints) {
  const response = await preflight(endpoint.slug, rejectedOrigin, endpoint.method);
  assert.equal(response.status, 403, endpoint.slug + ' must reject unrelated Vercel origins');
  assert.notEqual(
    response.headers.get('access-control-allow-origin'),
    rejectedOrigin,
    endpoint.slug + ' must never echo an untrusted origin',
  );
  console.log('DEMO_CORS_UNTRUSTED_REJECTED ' + endpoint.slug + ' HTTP ' + response.status);
}

console.log('DEMO_VERCEL_PREVIEW_CORS_PREFLIGHT=PASS');
