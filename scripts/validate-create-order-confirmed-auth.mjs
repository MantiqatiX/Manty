import assert from "node:assert/strict";
import fs from "node:fs";

const migrationPath = "supabase/migrations/20261203211000_require_confirmed_auth_for_create_order_backend.sql";
const fixturePath = "supabase/tests/create_order_confirmed_auth_fixture.sql";
const integrationPath = "supabase/tests/create_order_confirmed_auth_integration.sql";
const workflowPath = ".github/workflows/create-order-confirmed-auth-boundary.yml";
const edgePath = "supabase/functions/order-create/index.ts";
const migration = fs.readFileSync(migrationPath, "utf8");
const fixture = fs.readFileSync(fixturePath, "utf8");
const integration = fs.readFileSync(integrationPath, "utf8");
const workflow = fs.readFileSync(workflowPath, "utf8");
const edge = fs.readFileSync(edgePath, "utf8");

assert.match(migration, /CREATE OR REPLACE FUNCTION public\.create_order_backend\(/);
assert.match(migration, /SECURITY DEFINER\s+SET search_path TO ''/i);
assert.match(migration, /auth\.uid\(\) <> p_customer_id/);
assert.match(migration, /auth\.jwt\(\) ->> 'is_anonymous'/);
assert.match(migration, /IS DISTINCT FROM 'false'/);
assert.match(migration, /extensions\.digest\(/);
assert.match(migration, /REVOKE ALL ON FUNCTION public\.create_order_backend[\s\S]*?FROM PUBLIC, anon/);
assert.match(migration, /GRANT EXECUTE ON FUNCTION public\.create_order_backend[\s\S]*?TO authenticated, service_role/);

for (const marker of [
  "TEST_FAILED: missing anonymous claim accepted by create-order RPC",
  "TEST_FAILED: anonymous Auth session accepted by create-order RPC",
  "TEST_FAILED: confirmed user did not reach request validation",
  "TEST_FAILED: create-order actor mismatch accepted",
  "TEST_FAILED: service role impersonated an end user",
  "TEST_FAILED: create-order RPC ACL boundary mismatch",
]) assert.ok(integration.includes(marker), "missing behavioral assertion: " + marker);

assert.match(fixture, /CREATE SCHEMA auth/);
assert.match(fixture, /CREATE FUNCTION extensions\.digest/);
assert.match(workflow, /postgres:17/);
assert.match(workflow, /node scripts\/validate-create-order-confirmed-auth\.mjs/);
assert.match(workflow, /create_order_confirmed_auth_fixture\.sql/);
assert.match(workflow, /create_order_confirmed_auth_integration\.sql/);
assert.ok(edge.includes('const allowedOrigin = "https://mantiqatix.github.io";'), "Edge caller uses the canonical lowercase GitHub Pages origin");
assert.ok(edge.includes('Authorization: `Bearer ${token}`'), "Edge RPC client forwards the verified user JWT");
assert.ok(edge.includes('userClient.rpc("create_order_backend"'), "create-order RPC uses the user JWT client");
assert.ok(!edge.includes('serviceClient.rpc("create_order_backend"'), "service role must not call the user-bound create-order RPC");
assert.ok(workflow.includes("supabase/functions/order-create/index.ts"), "workflow must rerun when the Edge caller changes");
console.log("Create-order confirmed-auth boundary static contract: PASS");
