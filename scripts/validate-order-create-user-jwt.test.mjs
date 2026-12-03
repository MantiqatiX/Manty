import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";
import { validateOrderCreateUserJwt } from "./validate-order-create-user-jwt.mjs";

const source = await readFile("supabase/functions/order-create/index.ts", "utf8");

test("order creation uses the verified customer JWT and canonical origin", () => {
  assert.deepEqual(validateOrderCreateUserJwt(source), []);
});

test("rejects service-role execution of the customer-bound order RPC", () => {
  const candidate = source.replace(
    'await userClient.rpc("create_order_backend"',
    'await admin.rpc("create_order_backend"',
  );
  assert.ok(validateOrderCreateUserJwt(candidate).some((error) => error.includes("service-role client")));
});

test("rejects removing the verified user's bearer token from the RPC client", () => {
  const candidate = source.replace(
    'Authorization: `Bearer ${token}`',
    'Authorization: "Bearer service-role"',
  );
  assert.ok(validateOrderCreateUserJwt(candidate).some((error) => error.includes("verified bearer JWT")));
});

test("rejects a non-canonical origin that blocks the deployed Pages host", () => {
  const candidate = source.replace(
    'const allowedOrigin = "https://mantiqatix.github.io";',
    'const allowedOrigin = "https://MantiqatiX.github.io";',
  );
  assert.ok(validateOrderCreateUserJwt(candidate).some((error) => error.includes("canonical GitHub Pages host")));
});

test("rejects a customer identity not bound to the verified Auth user", () => {
  const candidate = source.replace("p_customer_id: user.id", "p_customer_id: body.customerId");
  assert.ok(validateOrderCreateUserJwt(candidate).some((error) => error.includes("verified Auth user")));
});
