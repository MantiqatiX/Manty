import assert from "node:assert/strict";
import { existsSync, readFileSync, readdirSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const sourceDir = path.join(root, "web", "demo");
const publicDir = path.join(root, "apps", "catalog-frontend", "public", "demo");
const distDir = path.join(root, "apps", "catalog-frontend", "dist", "demo");
const required = [
  "index.html",
  "demo.css",
  "demo.js",
  "connected.html",
  "connected-config.js",
  "connected.js",
  "connected.css",
  "activity.html",
  "activity.js",
  "activity.css",
];

const actualBuiltFiles = readdirSync(distDir).sort();
assert.deepEqual(actualBuiltFiles, [...required].sort(), "dist/demo must contain only the isolated DEMO preview files");

for (const name of required) {
  const src = path.join(sourceDir, name);
  const pub = path.join(publicDir, name);
  const built = path.join(distDir, name);
  assert.ok(existsSync(src), `Missing source asset: ${src}`);
  assert.ok(existsSync(pub), `Missing public asset: ${pub}`);
  assert.ok(existsSync(built), `Missing built DEMO asset: ${built}`);
  const srcBytes = readFileSync(src);
  assert.deepEqual(readFileSync(pub), srcBytes, `Public copy differs from source: ${name}`);
  assert.deepEqual(readFileSync(built), srcBytes, `Built copy differs from source: ${name}`);
}

const builtConfig = readFileSync(path.join(distDir, "connected-config.js"), "utf8");
assert.match(builtConfig, /https:\/\/lkijdgqanbqjudiducjt\.supabase\.co/);
assert.match(builtConfig, /sb_publishable_/);
assert.match(builtConfig, /environment:\s*"DEMO"/);
assert.match(builtConfig, /paymentsEnabled:\s*false/);
assert.doesNotMatch(builtConfig, /moyhiluyhjsujhwlyeuu|service_role|SUPABASE_SERVICE_ROLE_KEY/i);

console.log(`Built DEMO preview PASS (${required.length} exact source/public/dist assets). Artifact scope is dist/demo only.`);
