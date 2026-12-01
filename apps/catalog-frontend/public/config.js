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
    supabaseKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdWJhYmFzZSIsInJlZiI6Im1veWhpbHV5aGpzdWpod2x5ZXV1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODc0MTE2NzEsImV4cCI6MjEwMjk4NzY3MX0.NShoR3SRT8bnOdp8izsx0dCNGc8-GpLy057S9dgoszc',
    referralSharingEnabled: false,
    facebookAppId: '',
  };
  window.MNTY_CONFIG = window.MANTIQATIX_CONFIG;
  window.MNTY_RUNTIME_ENV = 'PRODUCTION';
  window.MNTY_DATA_SOURCE = 'WEBSITE_SUPABASE';
  window.MNTY_SUPPORT = { whatsapp: '' };
})();
