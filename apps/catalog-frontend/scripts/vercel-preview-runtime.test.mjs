import assert from 'node:assert/strict';
import test from 'node:test';
import { readFileSync } from 'node:fs';
import {
  DEMO_SUPABASE_REF,
  DEMO_SUPABASE_URL,
  isSafeDemoPublicKey,
  renderVercelPreviewConfig,
  resolveCatalogBasePath,
  resolveVercelPreviewRuntime,
} from './vercel-preview-runtime.mjs';

const demoJwt = `e30.${Buffer.from(JSON.stringify({ role: 'anon', ref: DEMO_SUPABASE_REF })).toString('base64url')}.test-signature`;
const demoEnv = {
  VERCEL_ENV: 'preview',
  VITE_MANTIQATIX_RUNTIME: 'demo',
  VITE_SUPABASE_URL: DEMO_SUPABASE_URL,
  VITE_SUPABASE_ANON_KEY: demoJwt,
};

test('Vercel Preview resolves to deployment root while Pages retains its configured subpath', () => {
  assert.equal(resolveCatalogBasePath({ VERCEL_ENV: 'preview' }), '/');
  assert.equal(resolveCatalogBasePath({ VITE_BASE_PATH: '/MantiqatiX/' }), '/MantiqatiX/');
  assert.throws(() => resolveCatalogBasePath({ VERCEL_ENV: 'production' }), /Only isolated Vercel Preview deployments are allowed/);
  assert.throws(() => resolveCatalogBasePath({ VERCEL: '1' }), /Only isolated Vercel Preview deployments are allowed/);
});

test('only exact DEMO project and anon/publishable key are accepted for Preview', () => {
  const runtime = resolveVercelPreviewRuntime(demoEnv);
  assert.equal(runtime.supabaseUrl, DEMO_SUPABASE_URL);
  assert.equal(runtime.supabaseKey, demoJwt);
  assert.equal(runtime.referralSharingEnabled, false);

  assert.throws(() => resolveVercelPreviewRuntime({ ...demoEnv, VITE_MANTIQATIX_RUNTIME: '' }), /require VITE_MANTIQATIX_RUNTIME=demo/);
  assert.throws(() => resolveVercelPreviewRuntime({ ...demoEnv, VITE_SUPABASE_URL: 'https://moyhiluyhjsujhwlyeuu.supabase.co' }), /pinned MantiqatiX-DEMO/);
  assert.throws(() => resolveVercelPreviewRuntime({
    ...demoEnv,
    VITE_SUPABASE_ANON_KEY: `e30.${Buffer.from(JSON.stringify({ role: 'service_role', ref: DEMO_SUPABASE_REF })).toString('base64url')}.test-signature`,
  }), /public DEMO publishable key or an anon JWT/);
  assert.throws(() => resolveVercelPreviewRuntime({
    ...demoEnv,
    VITE_SUPABASE_ANON_KEY: `e30.${Buffer.from(JSON.stringify({ role: 'anon', ref: 'moyhiluyhjsujhwlyeuu' })).toString('base64url')}.test-signature`,
  }), /public DEMO publishable key or an anon JWT/);
});

test('Vercel Production and unknown runtime do not silently fall back', () => {
  assert.throws(() => resolveVercelPreviewRuntime({ ...demoEnv, VERCEL_ENV: 'production' }), /Only isolated Vercel Preview deployments are allowed/);
  assert.throws(() => resolveVercelPreviewRuntime({ VERCEL: '1' }), /Only isolated Vercel Preview deployments are allowed/);
  assert.equal(resolveVercelPreviewRuntime({ ...demoEnv, VERCEL_ENV: 'development' }), null);
});

test('public preview config can only be rendered for the DEMO project', () => {
  const runtime = resolveVercelPreviewRuntime(demoEnv);
  const config = renderVercelPreviewConfig(runtime);
  assert.match(config, /lkijdgqanbqjudiducjt/);
  assert.match(config, /DEMO_SUPABASE/);
  assert.doesNotMatch(config, /moyhiluyhjsujhwlyeuu/);
  assert.throws(() => renderVercelPreviewConfig({
    supabaseUrl: 'https://moyhiluyhjsujhwlyeuu.supabase.co',
    supabaseKey: demoJwt,
  }), /Refusing to render a non-DEMO/);
});

test('only exact DEMO anon JWTs are accepted; opaque publishable and privileged keys are rejected', () => {
  assert.equal(isSafeDemoPublicKey('sb_publishable_demo_test_key'), false);
  assert.equal(isSafeDemoPublicKey(demoJwt), true);
  const serviceRoleJwt = `e30.${Buffer.from(JSON.stringify({ role: 'service_role', ref: DEMO_SUPABASE_REF })).toString('base64url')}.sig`;
  assert.equal(isSafeDemoPublicKey(serviceRoleJwt), false);
});

test('browser client independently enforces the DEMO Preview runtime and isolated auth storage', () => {
  const source = readFileSync(new URL('../src/lib/production.ts', import.meta.url), 'utf8');
  assert.match(source, /VITE_MANTIQATIX_RUNTIME[\s\S]{0,100}demo/);
  assert.match(source, /browserRuntime\.supabaseUrl !== DEVELOPMENT_SUPABASE_URL/);
  assert.match(source, /isSafeDemoBrowserKey\(browserRuntime\.supabaseKey\)/);
  assert.match(source, /MNTY_DATA_SOURCE = 'DEMO_SUPABASE'/);
  assert.match(source, /storageKey: isDemoRuntime \?/);
});
