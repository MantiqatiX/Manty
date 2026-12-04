import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";
import { validateErpPurchaseReceiveContract } from "./validate-erp-purchase-receive-contract.mjs";

const source = await readFile("supabase/functions/erp-purchase-receive/index.ts", "utf8");

test("ERP purchase receiving uses a streaming byte-limited body reader", () => {
  assert.deepEqual(validateErpPurchaseReceiveContract(source), []);
  assert.ok(source.includes("req.body?.getReader()"));
  assert.ok(source.includes("totalBytes += value.byteLength"));
  assert.ok(source.includes("readBoundedBody(req, 65536)"));
});

test("rejects unbounded request.text body buffering", () => {
  const candidate = source.replace("readBoundedBody(req, 65536)", "req.text()");
  assert.ok(validateErpPurchaseReceiveContract(candidate).some((error) => error.includes("unbounded request body")));
});

test("ERP purchase receiving uses the verified actor and atomic order-line RPC", () => {
  assert.deepEqual(validateErpPurchaseReceiveContract(source), []);
});

test("rejects direct non-atomic stock balance updates", () => {
  const candidate = source.replace(
    "// All receipt, stock, ledger, and purchase-line mutations must happen in one DB transaction.",
    'await serviceClient.from("stock_balances").update({ quantity_on_hand: 999 });',
  );
  assert.ok(validateErpPurchaseReceiveContract(candidate).some((error) => error.includes("multi-request direct")));
});

test("rejects client-independent or missing actor binding", () => {
  const candidate = source.replace("p_actor_user_id: user.id", "p_actor_user_id: body.actorUserId");
  assert.ok(validateErpPurchaseReceiveContract(candidate).some((error) => error.includes("verified Auth user")));
});

test("rejects missing-RPC fallback that could report partial success", () => {
  const candidate = source.replace("ATOMIC_RECEIVING_UNAVAILABLE", "RECEIVING_FALLBACK_ENABLED");
  assert.ok(validateErpPurchaseReceiveContract(candidate).some((error) => error.includes("fail closed")));
});

test("rejects a non-canonical Pages origin", () => {
  const candidate = source.replace(
    'const allowedOrigin = "https://mantiqatix.github.io";',
    'const allowedOrigin = "https://MantiqatiX.github.io";',
  );
  assert.ok(validateErpPurchaseReceiveContract(candidate).some((error) => error.includes("canonical GitHub Pages host")));
});
