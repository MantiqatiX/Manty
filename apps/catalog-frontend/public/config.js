// Public browser configuration only. Never place Supabase service-role keys here.
// This static file contains Production configuration only. Vercel Preview selects DEMO
// in the app runtime; this guard intentionally contains no DEMO URL or publishable key.
(() => {
  const host = String(window.location?.hostname || '').toLowerCase();
  if (host.endsWith('.vercel.app')) {
    const stableDemoHosts = new Set([
      'mnti-demo.vercel.app',
      'mnti-demo-islamnagy2022-6503.vercel.app',
    ]);
    const demoPreviewHostPattern = /^mnti-demo-[a-z0-9-]+-islamnagy2022-6503[.]vercel[.]app$/;
    const isMantiqatiXDemoHost =
      stableDemoHosts.has(host) || demoPreviewHostPattern.test(host);
    if (!isMantiqatiXDemoHost) {
      window.MNTY_RUNTIME_ENV = 'UNCONFIGURED';
      window.MNTY_DATA_SOURCE = 'UNCONFIGURED';
      throw new Error('MantiqatiX: unrecognized Vercel host; Supabase access is disabled.');
    }
    window.MNTY_RUNTIME_ENV = 'DEMO';
    window.MNTY_DATA_SOURCE = 'DEMO_SUPABASE';
    return;
  }

  window.MANTIQATIX_CONFIG = {
    supabaseUrl: 'https://moyhiluyhjsujhwlyeuu.supabase.co',
    supabaseKey: 'sb_publishable_uHibkJqWmePR8IHF7EFPYA_JJaXpFQM',
    referralSharingEnabled: false,
    facebookAppId: '',
  };
  window.MNTY_CONFIG = window.MANTIQATIX_CONFIG;
  window.MNTY_RUNTIME_ENV = 'PRODUCTION';
  window.MNTY_DATA_SOURCE = 'WEBSITE_SUPABASE';
  window.MNTY_SUPPORT = { whatsapp: '' };
})();
