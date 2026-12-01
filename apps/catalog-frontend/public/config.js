// Public browser configuration only. Never place Supabase service-role or secret keys here.
// Vercel deployments for the mnti-demo project are isolated from Production by hostname.
// Unrecognized Vercel projects intentionally fail closed rather than falling back to Production.
(() => {
  const host = String(window.location?.hostname || '').toLowerCase();
  const isVercelHost = host.endsWith('.vercel.app');
  const demoStableHosts = new Set([
    'mnti-demo.vercel.app',
    'mnti-demo-islamnagy2022-6503.vercel.app',
  ]);
  const demoPreviewHostPattern = /^mnti-demo-[a-z0-9-]+-islamnagy2022-6503\.vercel\.app$/;
  const isMantiqatiXDemoHost =
    isVercelHost && (demoStableHosts.has(host) || demoPreviewHostPattern.test(host));

  if (isVercelHost && !isMantiqatiXDemoHost) {
    window.MNTY_RUNTIME_ENV = 'UNCONFIGURED';
    console.error('[MantiqatiX] Supabase config blocked for an unrecognized Vercel hostname:', host);
    throw new Error('MantiqatiX: unrecognized Vercel host; Supabase access is disabled.');
  }

  const demoConfig = {
    supabaseUrl: 'https://lkijdgqanbqjudiducjt.supabase.co',
    supabaseKey: 'sb_publishable_mBXMQYGKc6_K4q1YkIUqMw_9vNYRZ2s',
    referralSharingEnabled: false,
    facebookAppId: '',
  };
  const productionConfig = {
    supabaseUrl: 'https://moyhiluyhjsujhwlyeuu.supabase.co',
    supabaseKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im1veWhpbHV5aGpzdWpod2x5ZXV1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODc0MTE2NzEsImV4cCI6MjEwMjk4NzY3MX0.NShoR3SRT8bnOdp8izsx0dCNGc8-GpLy057S9dgoszc',
    referralSharingEnabled: false,
    facebookAppId: '',
  };
  const useDemo = isMantiqatiXDemoHost;
  const selectedConfig = Object.freeze(useDemo ? demoConfig : productionConfig);

  window.MANTIQATIX_CONFIG = selectedConfig;
  window.MNTY_CONFIG = selectedConfig;
  window.MNTY_RUNTIME_ENV = useDemo ? 'DEMO' : 'PRODUCTION';
  window.MNTY_DATA_SOURCE = useDemo ? 'DEMO_SUPABASE' : 'WEBSITE_SUPABASE';
  window.MNTY_SUPPORT = { whatsapp: '' };
})();
