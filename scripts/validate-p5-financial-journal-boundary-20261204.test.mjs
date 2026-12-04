import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";
import { validateFinancialJournalBoundary } from "./validate-p5-financial-journal-boundary-20261204.mjs";

const source = await readFile("supabase/functions/financial-journal/index.ts", "utf8");

test("financial journal streams and bounds request bodies before parsing", () => {
  assert.deepEqual(validateFinancialJournalBoundary(source), []);
  assert.ok(source.includes("req.body?.getReader()"));
  assert.ok(source.includes("totalBytes += value.byteLength"));
  assert.ok(source.includes("readBoundedBody(req, 65536)"));
});

test("rejects unbounded req.json parsing", () => {
  const candidate = source.replace("JSON.parse(boundedBody.text)", "req.json()");
  assert.ok(validateFinancialJournalBoundary(candidate).some((error) => error.includes("unbounded request body")));
});

test("journal endpoint uses canonical origin and verified actor-bound backend RPC", () => {
  assert.deepEqual(validateFinancialJournalBoundary(source), []);
});

test("rejects wildcard CORS", () => {
  const candidate = source.replace(
    '"Access-Control-Allow-Origin": allowedOrigin',
    '"Access-Control-Allow-Origin": "*"',
  );
  assert.ok(validateFinancialJournalBoundary(candidate).some((error) => error.includes("wildcard CORS")));
});

test("rejects legacy journal RPC", () => {
  const candidate = source.replace(
    'admin.rpc("post_financial_journal_backend"',
    'admin.rpc("post_financial_journal"',
  );
  assert.ok(validateFinancialJournalBoundary(candidate).some((error) => error.includes("legacy")));
});

test("rejects a client-supplied actor identity", () => {
  const candidate = source.replace("p_user_id: user.id", "p_user_id: body.userId");
  assert.ok(validateFinancialJournalBoundary(candidate).some((error) => error.includes("verified Auth user")));
});

test("rejects non-canonical CORS origin", () => {
  const candidate = source.replace(
    'const allowedOrigin = "https://mantiqatix.github.io";',
    'const allowedOrigin = "https://MantiqatiX.github.io";',
  );
  assert.ok(validateFinancialJournalBoundary(candidate).some((error) => error.includes("canonical GitHub Pages host")));
});
