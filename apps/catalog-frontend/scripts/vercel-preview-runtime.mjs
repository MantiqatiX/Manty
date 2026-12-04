export const DEMO_SUPABASE_URL = 'https://lkijdgqanbqjudiducjt.supabase.co';
export const DEMO_SUPABASE_REF = 'lkijdgqanbqjudiducjt';
const PRODUCTION_SUPABASE_URL = 'https://moyhiluyhjsujhwlyeuu.supabase.co';

export function resolveCatalogBasePath(env = process.env) {
  const vercelEnvironment = String(env.VERCEL_ENV || '').trim().toLowerCase();
  if (vercelEnvironment === 'production' || (env.VERCEL && vercelEnvironment !== 'preview')) {
    throw new Error('Only isolated Vercel Preview deployments are allowed for mnti-demo. The approved Production publisher is GitHub Pages.');
  }
  if (vercelEnvironment === 'preview') return '/';
  return String(env.VITE_BASE_PATH || '/MantiqatiX/');
}

function decodeJwtPayload(token) {
  const parts = String(token || '').split('.');
  if (parts.length !== 3 || !parts[1]) return null;
  try {
    const normalized = parts[1].replace(/-/g, '+').replace(/_/g, '/');
    const padded = normalized.padEnd(Math.ceil(normalized.length / 4) * 4, '=');
    return JSON.parse(Buffer.from(padded, 'base64').toString('utf8'));
  } catch {
    return null;
  }
}

export function isSafeDemoPublicKey(value) {
  // Opaque sb_publishable_* keys do not expose a verifiable project ref.
  // Until an exact DEMO key fingerprint is configured, accept only a legacy anon JWT
  // whose claims identify this exact project. Fail closed rather than trust the URL alone.
  const payload = decodeJwtPayload(String(value || '').trim());
  return payload?.role === 'anon' && payload?.ref === DEMO_SUPABASE_REF;
}

export function resolveVercelPreviewRuntime(env = process.env) {
  const vercelEnvironment = String(env.VERCEL_ENV || '').trim().toLowerCase();
  const selectedRuntime = String(env.VITE_MANTIQATIX_RUNTIME || '').trim().toLowerCase();

  if (vercelEnvironment === 'production' || (env.VERCEL && vercelEnvironment !== 'preview')) {
    throw new Error('Only isolated Vercel Preview deployments are allowed for mnti-demo. The approved Production publisher is GitHub Pages.');
  }
  if (vercelEnvironment !== 'preview') return null;
  if (selectedRuntime !== 'demo') {
    throw new Error('Vercel Preview builds require VITE_MANTIQATIX_RUNTIME=demo. Production fallback is disabled.');
  }

  const supabaseUrl = String(env.VITE_SUPABASE_URL || '').trim();
  if (supabaseUrl !== DEMO_SUPABASE_URL || supabaseUrl === PRODUCTION_SUPABASE_URL) {
    throw new Error('Vercel Preview must use the pinned MantiqatiX-DEMO Supabase URL.');
  }

  const supabaseKey = String(env.VITE_SUPABASE_PUBLISHABLE_KEY || env.VITE_SUPABASE_ANON_KEY || '').trim();
  if (!isSafeDemoPublicKey(supabaseKey)) {
    throw new Error('Vercel Preview requires a public DEMO publishable key or an anon JWT for the exact DEMO project. Privileged keys are rejected.');
  }

  return Object.freeze({
    supabaseUrl: DEMO_SUPABASE_URL,
    supabaseKey,
    referralSharingEnabled: false,
    facebookAppId: '',
  });
}

export function renderVercelPreviewConfig(config) {
  if (!config || config.supabaseUrl !== DEMO_SUPABASE_URL || !isSafeDemoPublicKey(config.supabaseKey)) {
    throw new Error('Refusing to render a non-DEMO browser configuration.');
  }
  const serialized = JSON.stringify(config, null, 2);
  return [
    '// Generated for isolated Vercel Preview builds only. Do not commit this output.',
    `window.MANTIQATIX_CONFIG = ${serialized};`,
    'window.MNTY_CONFIG = window.MANTIQATIX_CONFIG;',
    "window.MNTY_SUPPORT = { whatsapp: '' };",
    "window.MNTY_DATA_SOURCE = 'DEMO_SUPABASE';",
    '',
  ].join('\n');
}
