import tailwindcss from '@tailwindcss/vite';
import react from '@vitejs/plugin-react';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { defineConfig } from 'vite';

const projectRoot = path.dirname(fileURLToPath(import.meta.url));

/**
 * GitHub Pages serves this app below /MantiqatiX/, while Vercel previews
 * serve the same app from the deployment origin root. Keep the base explicit
 * so JS, CSS, public config, icons, and the service worker resolve correctly.
 */
function resolveVercelPreviewRuntime(): string {
  const isVercelPreview = process.env.VERCEL === '1' && process.env.VERCEL_ENV === 'preview';
  return isVercelPreview ? '/' : (process.env.VITE_BASE_PATH || '/MantiqatiX/');
}

export default defineConfig(() => ({
  base: resolveVercelPreviewRuntime(),
  plugins: [react(), tailwindcss()],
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
}));
