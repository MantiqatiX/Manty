import test from 'node:test';
import assert from 'node:assert/strict';
import {
  DEMO_SUPABASE_URL,
  DEMO_SUPABASE_REF,
  PRODUCTION_SUPABASE_URL,
  PRODUCTION_SUPABASE_REF,
  resolveSupabaseRuntime,
} from '../src/lib/runtimeConfig';

const jwt = (payload: Record<string, unknown>) =>
  `header.${Buffer.from(JSON.stringify(payload)).toString('base64url')}.signature`;

const validDemoAnonKey = () => jwt({
  role: 'anon',
  ref: DEMO_SUPABASE_REF,
  exp: Math.floor(Date.now() / 1000) + 60 * 60,
});

const validProductionAnonKey = () => jwt({
  role: 'anon',
  ref: PRODUCTION_SUPABASE_REF,
  exp: Math.floor(Date.now() / 1000) + 60 * 60,
});

const productionBrowserConfig = {
  supabaseUrl: PRODUCTION_SUPABASE_URL,
  supabaseKey: validProductionAnonKey(),
  referralSharingEnabled: false,
};

const demoPreviewInput = () => ({
  isDevelopment: false,
  isVercelPreviewHost: true,
  env: {
    VITE_MANTIQATIX_RUNTIME: 'demo',
    VITE_SUPABASE_URL: DEMO_SUPABASE_URL,
    VITE_SUPABASE_ANON_KEY: validDemoAnonKey(),
  },
  // Even if the static public/config.js is present, Preview must override it.
  browserConfig: productionBrowserConfig,
});

test('Vercel Preview build uses isolated DEMO config, not the static Production config', () => {
  const result = resolveSupabaseRuntime(demoPreviewInput());
  assert.equal(result.supabaseUrl, DEMO_SUPABASE_URL);
  assert.equal(result.dataSource, 'DEMO_SUPABASE');
  assert.equal(result.referralSharingEnabled, false);
  assert.notEqual(result.supabaseUrl, productionBrowserConfig.supabaseUrl);
});

test('Vercel Preview fails closed when the explicit DEMO selector is missing', () => {
  const input = demoPreviewInput();
  input.env.VITE_MANTIQATIX_RUNTIME = '';
  assert.throws(() => resolveSupabaseRuntime(input), /must explicitly select.*DEMO/i);
});

test('Vercel Preview cannot fall back to Production when DEMO URL is misconfigured', () => {
  const input = demoPreviewInput();
  input.env.VITE_SUPABASE_URL = PRODUCTION_SUPABASE_URL;
  assert.throws(() => resolveSupabaseRuntime(input), /exact isolated DEMO Supabase URL/i);
});

test('DEMO runtime rejects an anon JWT issued for another Supabase project', () => {
  const input = demoPreviewInput();
  input.env.VITE_SUPABASE_ANON_KEY = validProductionAnonKey();
  assert.throws(() => resolveSupabaseRuntime(input), /public anon\/publishable key for the DEMO project/i);
});

test('DEMO runtime rejects service-role JWTs', () => {
  const input = demoPreviewInput();
  input.env.VITE_SUPABASE_ANON_KEY = jwt({
    role: 'service_role',
    ref: DEMO_SUPABASE_REF,
    exp: Math.floor(Date.now() / 1000) + 60 * 60,
  });
  assert.throws(() => resolveSupabaseRuntime(input), /public anon\/publishable key for the DEMO project/i);
});

test('DEMO runtime rejects expired anon JWTs', () => {
  const input = demoPreviewInput();
  input.env.VITE_SUPABASE_ANON_KEY = jwt({
    role: 'anon',
    ref: DEMO_SUPABASE_REF,
    exp: Math.floor(Date.now() / 1000) - 60,
  });
  assert.throws(() => resolveSupabaseRuntime(input), /public anon\/publishable key for the DEMO project/i);
});

test('local development accepts a publishable key only for the exact DEMO project', () => {
  const result = resolveSupabaseRuntime({
    isDevelopment: true,
    isVercelPreviewHost: false,
    env: {
      VITE_SUPABASE_URL: DEMO_SUPABASE_URL,
      VITE_SUPABASE_PUBLISHABLE_KEY: 'sb_publishable_demo_key_123',
    },
    browserConfig: productionBrowserConfig,
  });
  assert.equal(result.dataSource, 'DEMO_SUPABASE');
  assert.equal(result.supabaseUrl, DEMO_SUPABASE_URL);
});

test('local development never falls back to the static Production config', () => {
  assert.throws(() => resolveSupabaseRuntime({
    isDevelopment: true,
    isVercelPreviewHost: false,
    env: {},
    browserConfig: productionBrowserConfig,
  }), /exact isolated DEMO Supabase URL/i);
});

test('non-Vercel production uses the validated Production browser config', () => {
  const result = resolveSupabaseRuntime({
    isDevelopment: false,
    isVercelPreviewHost: false,
    env: {},
    browserConfig: productionBrowserConfig,
  });
  assert.equal(result.dataSource, 'PRODUCTION');
  assert.equal(result.supabaseUrl, PRODUCTION_SUPABASE_URL);
  assert.equal(result.supabaseKey, productionBrowserConfig.supabaseKey);
});

test('production browser config rejects a DEMO URL or non-anon credential', () => {
  assert.throws(() => resolveSupabaseRuntime({
    isDevelopment: false,
    isVercelPreviewHost: false,
    env: {},
    browserConfig: {
      supabaseUrl: DEMO_SUPABASE_URL,
      supabaseKey: validDemoAnonKey(),
    },
  }), /MANTIQATIX FINAL Supabase project/i);

  assert.throws(() => resolveSupabaseRuntime({
    isDevelopment: false,
    isVercelPreviewHost: false,
    env: {},
    browserConfig: {
      supabaseUrl: PRODUCTION_SUPABASE_URL,
      supabaseKey: jwt({
        role: 'service_role',
        ref: PRODUCTION_SUPABASE_REF,
        exp: Math.floor(Date.now() / 1000) + 60 * 60,
      }),
    },
  }), /public anon\/publishable key for MANTIQATIX FINAL/i);
});

test('unknown runtime selectors are rejected', () => {
  assert.throws(() => resolveSupabaseRuntime({
    isDevelopment: false,
    isVercelPreviewHost: false,
    env: { VITE_MANTIQATIX_RUNTIME: 'staging-ish' },
    browserConfig: productionBrowserConfig,
  }), /must be either demo or production/i);
});
