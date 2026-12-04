import assert from 'node:assert/strict';
import {
  DEMO_SUPABASE_URL,
  resolveCatalogBasePath,
  resolveVercelPreviewRuntime,
  renderVercelPreviewConfig,
} from '../apps/catalog-frontend/scripts/vercel-preview-runtime.mjs';

const encode = (value) => Buffer.from(JSON.stringify(value)).toString('base64url');
const anonJwt = `eyJhbGciOiJub25lIn0.${encode({ role: 'anon', ref: 'lkijdgqanbqjudiducjt' })}.signature`;
const productionAnonJwt = `eyJhbGciOiJub25lIn0.${encode({ role: 'anon', ref: 'moyhiluyhjsujhwlyeuu' })}.signature`;
const serviceRoleJwt = `eyJhbGciOiJub25lIn0.${encode({ role: 'service_role', ref: 'lkijdgqanbqjudiducjt' })}.signature`;

assert.throws(() => resolveVercelPreviewRuntime({ VERCEL_ENV: 'production' }), /Vercel Production deployment is disabled/, 'The mnti-demo Vercel project must never publish with the committed Production config');
assert.throws(() => resolveCatalogBasePath({ VERCEL_ENV: 'production' }), /Vercel Production deployment is disabled/, 'The Vercel Production build must fail before emitting a root app bundle');
assert.equal(resolveVercelPreviewRuntime({ VERCEL_ENV: 'development' }), null, 'Non-preview builds do not rewrite browser config');
assert.equal(resolveCatalogBasePath({ VERCEL_ENV: 'preview' }), '/', 'Vercel Preview assets must resolve from the deployment root');
assert.equal(resolveCatalogBasePath({ VITE_BASE_PATH: '/MantiqatiX/' }), '/MantiqatiX/', 'GitHub Pages root must retain its repository base path');
assert.equal(resolveCatalogBasePath({ VITE_BASE_PATH: '/MantiqatiX/legacy/' }), '/MantiqatiX/legacy/', 'GitHub Pages rollback alias must retain its explicit base path');

const previewEnv = {
  VERCEL_ENV: 'preview',
  VITE_MANTIQATIX_RUNTIME: 'demo',
  VITE_SUPABASE_URL: DEMO_SUPABASE_URL,
  VITE_SUPABASE_ANON_KEY: anonJwt,
};
const preview = resolveVercelPreviewRuntime(previewEnv);
assert.equal(preview.supabaseUrl, DEMO_SUPABASE_URL);
assert.equal(preview.supabaseKey, anonJwt);
assert.equal(preview.referralSharingEnabled, false);

const rendered = renderVercelPreviewConfig(preview);
assert.match(rendered, /lkijdgqanbqjudiducjt/);
assert.match(rendered, /DEMO_SUPABASE/);
assert.doesNotMatch(rendered, /moyhiluyhjsujhwlyeuu/);
assert.doesNotMatch(rendered, /service_role/i);

assert.throws(
  () => resolveVercelPreviewRuntime({ ...previewEnv, VITE_MANTIQATIX_RUNTIME: '' }),
  /require VITE_MANTIQATIX_RUNTIME=demo/,
  'A Preview without an explicit DEMO selector must fail closed',
);
assert.throws(
  () => resolveVercelPreviewRuntime({ ...previewEnv, VITE_SUPABASE_URL: 'https://moyhiluyhjsujhwlyeuu.supabase.co' }),
  /pinned MantiqatiX-DEMO/,
  'A Production URL must never be accepted by Preview',
);
assert.throws(
  () => resolveVercelPreviewRuntime({ ...previewEnv, VITE_SUPABASE_ANON_KEY: productionAnonJwt }),
  /public DEMO publishable key or an anon JWT/,
  'A Production anon JWT must never be accepted by Preview',
);
assert.throws(
  () => resolveVercelPreviewRuntime({ ...previewEnv, VITE_SUPABASE_ANON_KEY: serviceRoleJwt }),
  /public DEMO publishable key or an anon JWT/,
  'A service-role key must never be accepted by Preview',
);
assert.throws(
  () => resolveVercelPreviewRuntime({ ...previewEnv, VITE_SUPABASE_ANON_KEY: '' }),
  /public DEMO publishable key or an anon JWT/,
  'A missing browser key must fail closed',
);
assert.throws(
  () => resolveVercelPreviewRuntime({ ...previewEnv, VERCEL_ENV: 'production' }),
  (error) => error instanceof Error && /Vercel Production deployment is disabled/.test(error.message),
  'Even a DEMO-selected Vercel Production build must remain disabled for this preview-only project',
);

const publishablePreview = resolveVercelPreviewRuntime({
  ...previewEnv,
  VITE_SUPABASE_ANON_KEY: '',
  VITE_SUPABASE_PUBLISHABLE_KEY: 'sb_publishable_demo_only_key',
});
assert.match(renderVercelPreviewConfig(publishablePreview), /sb_publishable_demo_only_key/);

console.log('Vercel Preview DEMO-only runtime isolation and deployment base paths: PASS (20 assertions).');
