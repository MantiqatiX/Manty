import tailwindcss from '@tailwindcss/vite';
import react from '@vitejs/plugin-react';
import { writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import {defineConfig} from 'vite';

const projectRoot = path.dirname(fileURLToPath(import.meta.url));
const supabaseUrl = process.env.VITE_SUPABASE_URL;
const supabaseKey = process.env.VITE_SUPABASE_PUBLISHABLE_KEY;

if (process.env.VERCEL_ENV === 'preview' && (!supabaseUrl || !supabaseKey)) {
  throw new Error('Preview builds require VITE_SUPABASE_URL and VITE_SUPABASE_PUBLISHABLE_KEY; refusing to bundle the production browser config.');
}

const runtimeConfigPlugin = {
  name: 'mantiqatix-runtime-config',
  closeBundle() {
    if (!supabaseUrl || !supabaseKey) return;
    const config = {
      supabaseUrl,
      supabaseKey,
      referralSharingEnabled: false,
      facebookAppId: '',
    };
    const output = `window.MANTIQATIX_CONFIG = ${JSON.stringify(config)};\nwindow.MNTY_CONFIG = window.MANTIQATIX_CONFIG;\nwindow.MNTY_SUPPORT = { whatsapp: '' };\n`;
    writeFileSync(path.resolve(projectRoot, 'dist/config.js'), output, 'utf8');
  },
};

export default defineConfig(() => {
  return {
    // GitHub Pages retains its repository subpath; Vercel preview deployments serve from the domain root.
    base: process.env.VITE_BASE_PATH || (process.env.VERCEL_ENV === 'preview' ? '/' : '/MantiqatiX/'),
    plugins: [react(), tailwindcss(), runtimeConfigPlugin],
    resolve: {
      alias: {
        '@': path.resolve(projectRoot, '.'),
      },
    },
    server: {
      // HMR is disabled in AI Studio via DISABLE_HMR env var.
      // Do not modify—file watching is disabled to prevent flickering during agent edits.
      hmr: process.env.DISABLE_HMR !== 'true',
      // Disable file watching when DISABLE_HMR is true to save CPU during agent edits.
      watch: process.env.DISABLE_HMR === 'true' ? null : {},
    },
  };
});
