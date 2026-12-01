// Public browser configuration only. Never place Supabase service-role keys here.
// This static file contains Production configuration only. Vercel Preview selects DEMO
// inside the application runtime; unknown Vercel hosts fail closed before client creation.
(() => {
  const host = String(window.location?.hostname || '').toLowerCase();
  if (host.endsWith('.vercel.app')) {
    window.MNTY_RUNTIME_ENV = 'UNCONFIGURED';
    window.MNTY_DATA_SOURCE = 'UNCONFIGURED';
    return;
  }

  window.MANTIQATIX_CONFIG = {
    supabaseUrl: 'https://moyhiluyhjsujhwlyeuu.supabase.co',
    supabaseKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im1veWhpbHV5aGpzdWpod2x5ZXV1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODc0MTE2NzEsImV4cCI6MjEwMjk4NzY3MX0.NShoR3SRT8bnOdp8izsx0dCNGc8-GpLy057S9dgoszc',
    referralSharingEnabled: false,
    facebookAppId: '',
  };
  window.MNTY_CONFIG = window.MANTIQATIX_CONFIG;
  window.MNTY_RUNTIME_ENV = 'PRODUCTION';
  window.MNTY_DATA_SOURCE = 'WEBSITE_SUPABASE';
  window.MNTY_SUPPORT = { whatsapp: '' };
})();
