export const DEMO_SUPABASE_URL = 'https://lkijdgqanbqjudiducjt.supabase.co';
export const DEMO_SUPABASE_REF = 'lkijdgqanbqjudiducjt';
export const PRODUCTION_SUPABASE_URL = 'https://moyhiluyhjsujhwlyeuu.supabase.co';
export const PRODUCTION_SUPABASE_REF = 'moyhiluyhjsujhwlyeuu';

export interface RuntimeEnvironment {
  VITE_MANTIQATIX_RUNTIME?: string;
  VITE_SUPABASE_URL?: string;
  VITE_SUPABASE_PUBLISHABLE_KEY?: string;
  VITE_SUPABASE_ANON_KEY?: string;
}

export interface BrowserSupabaseConfig {
  supabaseUrl?: string;
  supabaseKey?: string;
  referralSharingEnabled?: boolean;
}

export interface ResolvedSupabaseRuntime {
  supabaseUrl: string;
  supabaseKey: string;
  referralSharingEnabled: boolean;
  dataSource: 'DEMO_SUPABASE' | 'PRODUCTION';
}

const decodeJwtPayload = (token: string): Record<string, unknown> | null => {
  const parts = token.split('.');
  if (parts.length !== 3 || !parts[1]) return null;
  try {
    const normalized = parts[1].replace(/-/g, '+').replace(/_/g, '/');
    const padded = normalized.padEnd(Math.ceil(normalized.length / 4) * 4, '=');
    const payload = JSON.parse(atob(padded));
    return payload && typeof payload === 'object' && !Array.isArray(payload) ? payload : null;
  } catch {
    return null;
  }
};

const isPublishableKey = (key: string): boolean =>
  /^sb_publishable_[A-Za-z0-9_-]+$/.test(key);

const isAnonJwtForProject = (key: string, projectRef: string): boolean => {
  const payload = decodeJwtPayload(key);
  return payload?.role === 'anon'
    && payload?.ref === projectRef
    && Number(payload?.exp) > Math.floor(Date.now() / 1000);
};

const isPublicKeyForProject = (key: string, projectRef: string): boolean =>
  isPublishableKey(key) || isAnonJwtForProject(key, projectRef);

export function resolveSupabaseRuntime(input: {
  isDevelopment: boolean;
  isVercelPreviewHost: boolean;
  env: RuntimeEnvironment;
  browserConfig?: BrowserSupabaseConfig | null;
}): ResolvedSupabaseRuntime {
  const selector = String(input.env.VITE_MANTIQATIX_RUNTIME || '').trim().toLowerCase();
  if (selector && selector !== 'demo' && selector !== 'production') {
    throw new Error('VITE_MANTIQATIX_RUNTIME must be either demo or production.');
  }
  if (input.isDevelopment && selector === 'production') {
    throw new Error('Local development must use the isolated MantiqatiX-DEMO project.');
  }
  if (input.isVercelPreviewHost && selector !== 'demo') {
    throw new Error('Vercel Preview must explicitly select the isolated MantiqatiX-DEMO runtime.');
  }

  const useDemo = input.isDevelopment || selector === 'demo';
  if (useDemo) {
    const configuredUrl = String(input.env.VITE_SUPABASE_URL || '').trim();
    const configuredKey = String(
      input.env.VITE_SUPABASE_PUBLISHABLE_KEY || input.env.VITE_SUPABASE_ANON_KEY || '',
    ).trim();

    if (configuredUrl !== DEMO_SUPABASE_URL) {
      throw new Error('MantiqatiX-DEMO runtime requires the exact isolated DEMO Supabase URL.');
    }
    if (!isPublicKeyForProject(configuredKey, DEMO_SUPABASE_REF)) {
      throw new Error('MantiqatiX-DEMO runtime requires a public anon/publishable key for the DEMO project.');
    }

    return {
      supabaseUrl: DEMO_SUPABASE_URL,
      supabaseKey: configuredKey,
      referralSharingEnabled: false,
      dataSource: 'DEMO_SUPABASE',
    };
  }

  const browserConfig = input.browserConfig;
  if (String(browserConfig?.supabaseUrl || '').trim() !== PRODUCTION_SUPABASE_URL) {
    throw new Error('Production runtime requires the configured MANTIQATIX FINAL Supabase project.');
  }
  const productionKey = String(browserConfig?.supabaseKey || '').trim();
  if (!isPublicKeyForProject(productionKey, PRODUCTION_SUPABASE_REF)) {
    throw new Error('Production runtime requires a public anon/publishable key for MANTIQATIX FINAL.');
  }

  return {
    supabaseUrl: PRODUCTION_SUPABASE_URL,
    supabaseKey: productionKey,
    referralSharingEnabled: browserConfig?.referralSharingEnabled === true,
    dataSource: 'PRODUCTION',
  };
}
