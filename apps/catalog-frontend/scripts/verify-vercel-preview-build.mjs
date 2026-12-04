import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { readdirSync, readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const projectRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const demoKey = `e30.${Buffer.from(JSON.stringify({ role: 'anon', ref: 'lkijdgqanbqjudiducjt' })).toString('base64url')}.test-signature`;
const env = {
  ...process.env,
  VERCEL_ENV: 'preview',
  VITE_BASE_PATH: '/',
  VITE_MANTIQATIX_RUNTIME: 'demo',
  VITE_SUPABASE_URL: 'https://lkijdgqanbqjudiducjt.supabase.co',
  VITE_SUPABASE_ANON_KEY: demoKey,
};

const npm = process.platform === 'win32' ? 'npm.cmd' : 'npm';
const build = spawnSync(npm, ['run', 'build'], {
  cwd: projectRoot,
  env,
  encoding: 'utf8',
  stdio: 'inherit',
});
if (build.error) throw build.error;
assert.equal(build.status, 0, 'Vercel Preview build must succeed with the DEMO-only environment');

const dist = path.join(projectRoot, 'dist');
const config = readFileSync(path.join(dist, 'config.js'), 'utf8');
const html = readFileSync(path.join(dist, 'index.html'), 'utf8');
const manifest = JSON.parse(readFileSync(path.join(dist, 'manifest.webmanifest'), 'utf8'));

assert.match(config, /https:\/\/lkijdgqanbqjudiducjt\.supabase\.co/);
assert.ok(config.includes(demoKey), 'Preview config must contain the project-bound DEMO anon JWT supplied to this build');
assert.match(config, /DEMO_SUPABASE/);
assert.doesNotMatch(config, /moyhiluyhjsujhwlyeuu/);
assert.match(html, /src=\"\/config\.js\"/);
assert.doesNotMatch(html, /src=\"\/MantiqatiX\/config\.js\"/);
assert.match(html, /name=\"robots\" content=\"noindex,nofollow\"/);
assert.match(html, /\/assets\//);

assert.equal(manifest.id, './');
assert.equal(manifest.start_url, './');
assert.equal(manifest.scope, './');
assert.ok(manifest.icons.every((icon) => icon.src.startsWith('./')));
assert.ok(!JSON.stringify([manifest.id, manifest.start_url, manifest.scope, ...manifest.icons.map((icon) => icon.src)]).includes('/MantiqatiX/'));

const assetsDirectory = path.join(dist, 'assets');
const jsAssets = readdirSync(assetsDirectory).filter((name) => name.endsWith('.js'));
assert.ok(jsAssets.length > 0, 'Vite must emit JavaScript assets');
for (const name of jsAssets) {
  const asset = readFileSync(path.join(assetsDirectory, name), 'utf8');
  assert.doesNotMatch(asset, /moyhiluyhjsujhwlyeuu/, `Production Supabase ref leaked into ${name}`);
}

console.log('VERCEL_PREVIEW_DEMO_ISOLATION=PASS');
