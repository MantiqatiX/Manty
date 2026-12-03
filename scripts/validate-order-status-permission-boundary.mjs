import assert from "node:assert/strict";
import fs from "node:fs";

const migrationPath = "supabase/migrations/20261203210000_order_status_update_permission_enforcement.sql";
const fixturePath = "supabase/tests/order_status_permission_boundary_fixture.sql";
const integrationPath = "supabase/tests/order_status_permission_boundary_integration.sql";
const workflowPath = ".github/workflows/order-status-permission-boundary.yml";
const edgePath = "supabase/functions/order-status-update/index.ts";
const orderCreateEdgePath = "supabase/functions/order-create/index.ts";
const migration = fs.readFileSync(migrationPath, "utf8");
const fixture = fs.readFileSync(fixturePath, "utf8");
const integration = fs.readFileSync(integrationPath, "utf8");
const workflow = fs.readFileSync(workflowPath, "utf8");
const edge = fs.readFileSync(edgePath, "utf8");
const orderCreateEdge = fs.readFileSync(orderCreateEdgePath, "utf8");

assert.match(migration, /CREATE OR REPLACE FUNCTION public\.update_order_status_backend\(/);
assert.match(migration, /SECURITY DEFINER\s+SET search_path TO ''/i);
assert.match(migration, /p_user_id IS DISTINCT FROM v_uid/);
assert.match(migration, /\(v_claims ->> 'is_anonymous'\) IS DISTINCT FROM 'false'/);
assert.match(migration, /orders_update/);
assert.match(migration, /orders_read_only/);
assert.match(migration, /modules,ORDERS/);
assert.match(migration, /jsonb_array_elements_text/);
assert.match(migration, /CASE\s+WHEN pg_catalog\.jsonb_typeof\(m\.permissions #> '\{modules,ORDERS\}'\) = 'array'[\s\S]+?ELSE '\[\]'::jsonb/);
assert.match(migration, /jsonb_typeof\(m\.permissions #> '\{modules,ORDERS\}'\) IN \('boolean', 'array', 'object', 'null'\)/);
assert.match(migration, /m\.permissions #> '\{modules,ORDERS,update\}'\) = 'true'::jsonb/);
assert.match(migration, /FOR SHARE OF m/);
assert.match(migration, /m\.business_id IS NULL\s+AND m\.branch_id IS NULL/);
assert.match(migration, /m\.branch_id IS NOT DISTINCT FROM v_order\.branch_id/);
assert.match(migration, /m\.business_id IS NULL\s+AND m\.branch_id IS NULL/);
assert.match(migration, /v_order\.status IN \('PENDING', 'CREATED'\)[\s\S]*?CANCELLED/);
assert.match(migration, /ORDER_PAID_REQUIRES_REFUND_BEFORE_CANCELLATION/);
assert.match(migration, /REASON_TOO_LONG/);
assert.match(migration, /INSERT INTO public\.order_status_history/);
assert.match(migration, /REVOKE ALL ON FUNCTION public\.update_order_status_backend[\s\S]*?FROM PUBLIC, anon/);
assert.match(migration, /GRANT EXECUTE ON FUNCTION public\.update_order_status_backend[\s\S]*?TO authenticated, service_role/);
assert.match(migration, /COMMENT ON FUNCTION public\.update_order_status_backend/);

for (const marker of [
  "TEST_FAILED: missing anonymous claim accepted",
  "TEST_FAILED: anonymous Auth session accepted",
  "TEST_FAILED: caller identity mismatch accepted",
  "TEST_FAILED: other-business ADMIN changed order",
  "TEST_FAILED: partially scoped OWNER crossed business boundary",
  "TEST_FAILED: malformed ORDERS permission shape was accepted",
  "TEST_FAILED: exact business-and-branch OWNER membership was denied",
  "TEST_FAILED: cross-branch write was not denied safely",
  "TEST_FAILED: orders_update=false was ignored",
  "TEST_FAILED: read-only membership changed order",
  "TEST_FAILED: modules.ORDERS=false was ignored",
  "TEST_FAILED: array view-only permission was ignored",
  "TEST_FAILED: object view-only permission was ignored",
  "TEST_FAILED: array update grant was not honored",
  "TEST_FAILED: array manage grant was not honored",
  "TEST_FAILED: object write grant was not honored",
  "TEST_FAILED: tenant-wide OWNER scope was lost",
  "TEST_FAILED: object update grant was not honored",
  "TEST_FAILED: own pending customer cancellation denied",
  "TEST_FAILED: customer cancelled a confirmed order",
  "TEST_FAILED: paid order cancelled without refund",
  "TEST_FAILED: oversized status reason accepted",
  "TEST_FAILED: invalid order transition accepted",
  "TEST_FAILED: service role impersonated an end user",
  "status history not recorded atomically"
]) assert.ok(integration.includes(marker), "missing behavioral assertion: "+marker);

for (const marker of [
  "permissions jsonb",
  "partially-scoped-owner",
  "scoped-owner-a",
  "malformed-module",
  "orders_read_only",
  'modules":{"ORDERS":["view"]}',
  'modules":{"ORDERS":{"view":true}}',
  "'CONFIRMED'",
  "'SUCCEEDED'"
]) assert.ok(fixture.includes(marker), "missing fixture contract: "+marker);

assert.match(edge, /admin\.auth\.getUser\(token\)/);
assert.match(edge, /SUPABASE_ANON_KEY.*SUPABASE_PUBLISHABLE_KEY/);
assert.match(edge, /userClient\.rpc\(["']update_order_status_backend["']/);
assert.doesNotMatch(edge, /admin\.rpc\(["']update_order_status_backend["']/);
assert.match(edge, /contentLength>16_000/);
assert.match(edge, /INVALID_ORDER_ID/);
assert.match(edge, /INVALID_TENANT_SCOPE/);
assert.match(edge, /allowedStatuses/);
assert.match(edge, /REASON_TOO_LONG/);
assert.match(orderCreateEdge, /admin\.auth\.getUser\(token\)/);
assert.match(orderCreateEdge, /SUPABASE_ANON_KEY.*SUPABASE_PUBLISHABLE_KEY/);
assert.match(orderCreateEdge, /userClient\.rpc\(["']create_order_backend["']/);
assert.doesNotMatch(orderCreateEdge, /admin\.rpc\(["']create_order_backend["']/);
assert.ok(orderCreateEdge.includes('Authorization: `Bearer ${token}`'), "order-create must forward the verified user's Bearer JWT");
assert.match(orderCreateEdge, /SERVER_AUTH_CONFIGURATION_MISSING/);
assert.match(orderCreateEdge, /admin\.auth\.getUser\(token\)/);
assert.match(orderCreateEdge, /SUPABASE_ANON_KEY.*SUPABASE_PUBLISHABLE_KEY/);
assert.match(orderCreateEdge, /userClient\.rpc\(["']create_order_backend["']/);
assert.doesNotMatch(orderCreateEdge, /admin\.rpc\(["']create_order_backend["']/);
assert.ok(orderCreateEdge.includes('Authorization: `Bearer ${token}`'), "order-create must forward the verified user's Bearer JWT");
assert.match(orderCreateEdge, /SERVER_AUTH_CONFIGURATION_MISSING/);
assert.match(workflow, /postgres:17/);
assert.ok(workflow.includes("supabase/functions/order-status-update/index.ts"), "workflow must rerun when the Edge caller contract changes");
assert.match(workflow, /node scripts\/validate-order-status-permission-boundary\.mjs/);
assert.match(workflow, /order_status_permission_boundary_fixture\.sql/);
assert.match(workflow, /order_status_permission_boundary_integration\.sql/);
console.log("Order status permission boundary static contract: PASS");
