import fs from 'node:fs';
import tailwindcss from '@tailwindcss/vite';
import react from '@vitejs/plugin-react';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import {defineConfig} from 'vite';
import { renderVercelPreviewConfig, resolveCatalogBasePath, resolveVercelPreviewRuntime } from './scripts/vercel-preview-runtime.mjs';

const projectRoot = path.dirname(fileURLToPath(import.meta.url));
const canonicalBasePath = String(
  process.env.VITE_CANONICAL_BASE_PATH || resolveCatalogBasePath(process.env),
).trim();

const vercelPreviewRuntimePlugin = {
  name: 'mantiqatix-vercel-preview-demo-runtime',
  apply: 'build' as const,
  enforce: 'post' as const,
  transformIndexHtml(html: string) {
    const vercelEnvironment = String(process.env.VERCEL_ENV || '').trim().toLowerCase();
    let transformed = html.replaceAll('%VITE_CANONICAL_BASE_PATH%', canonicalBasePath);
    if (!vercelEnvironment) return transformed;
    transformed = transformed.replace('src="/MantiqatiX/config.js"', 'src="/config.js"');
    if (vercelEnvironment === 'preview') {
      transformed = transformed.replace(
        '<meta name="robots" content="index,follow" />',
        '<meta name="robots" content="noindex,nofollow" />',
      );
    }
    return transformed;
  },
  writeBundle(outputOptions: { dir?: string }) {
    const demoRuntime = resolveVercelPreviewRuntime(process.env);
    if (!demoRuntime) return;
    const outputDirectory = outputOptions.dir
      ? path.resolve(projectRoot, outputOptions.dir)
      : path.resolve(projectRoot, 'dist');
    fs.writeFileSync(
      path.join(outputDirectory, 'config.js'),
      renderVercelPreviewConfig(demoRuntime),
      'utf8',
    );
    console.info('VERCEL_PREVIEW_RUNTIME=DEMO_ONLY');
  },
};

export default defineConfig(() => {
  return {
    base: resolveCatalogBasePath(process.env),
    plugins: [react(), tailwindcss(), vercelPreviewRuntimePlugin],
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
