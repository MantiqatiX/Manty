import fs from 'node:fs';
import assert from 'node:assert/strict';

const previewOrigin = 'https://mnti-demo-qdwhvvvk5-islamnagy2022-6503.vercel.app';
const productionOrigin = 'https://mantiqatix.github.io';
const targets = [
  'supabase/functions/catalog-platform-admin/index.ts',
  'supabase/functions/catalog-admin/index.ts',
  'supabase/functions/public-catalog-directory/index.ts',
];

for (const path of targets) {
  const source = fs.readFileSync(path, 'utf8');
  assert.ok(source.includes(productionOrigin), path + ': canonical lowercase production origin must remain allowed');
  assert.ok(source.includes(previewOrigin), path + ': exact MantiqatiX DEMO preview origin must be allowed');
  assert.match(source, /allowedOrigins/, path + ': CORS must use an explicit origin allowlist');
  assert.match(source, /origin && allowedOrigins\.has\(origin\)/, path + ': the response must reflect only an allowlisted request origin');
  assert.ok(!/Access-Control-Allow-Origin["']?\s*[:=]\s*["']\*/i.test(source), path + ': wildcard CORS is forbidden');
  assert.ok(!/\.endsWith\(\s*["'][^"']*vercel\.app["']\s*\)/i.test(source), path + ': suffix-based Vercel CORS is forbidden');

  const vercelHosts = [...source.matchAll(/https:\/\/[^"'\s]+\.vercel\.app/g)].map((match) => match[0]);
  assert.ok(vercelHosts.length > 0, path + ': explicit preview host must be present');
  assert.deepEqual([...new Set(vercelHosts)], [previewOrigin], path + ': only the single exact DEMO Preview host may be allowlisted');
}

console.log('P4_DEMO_PREVIEW_CORS_ALLOWLIST=PASS');
