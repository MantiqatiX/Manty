import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";
import { readBoundedJson } from "./http.ts";

test("parses a valid JSON body within the byte limit", async () => {
  const req = new Request("https://local.test", {
    method: "POST",
    body: JSON.stringify({ event: "paid" }),
  });
  const result = await readBoundedJson(req, 128);
  assert.equal(result.ok, true);
  if (result.ok) assert.deepEqual(result.value, { event: "paid" });
});

test("rejects malformed Content-Length", async () => {
  const req = new Request("https://local.test", {
    method: "POST",
    body: "x",
    headers: { "content-length": "1.5" },
  });
  const result = await readBoundedJson(req, 8);
  assert.deepEqual(result, { ok: false, status: 400, code: "INVALID_CONTENT_LENGTH" });
});

test("rejects declared bodies above the byte limit before parsing", async () => {
  const req = new Request("https://local.test", {
    method: "POST",
    body: "123456",
    headers: { "content-length": "6" },
  });
  const result = await readBoundedJson(req, 5);
  assert.deepEqual(result, { ok: false, status: 413, code: "REQUEST_TOO_LARGE" });
});

test("rejects chunked bodies that exceed the byte limit while streaming", async () => {
  const stream = new ReadableStream<Uint8Array>({
    start(controller) {
      controller.enqueue(new TextEncoder().encode('{"a":'));
      controller.enqueue(new TextEncoder().encode('"long-value"}'));
    },
  });
  const req = new Request("https://local.test", {
    method: "POST",
    body: stream,
    duplex: "half",
  } as RequestInit & { duplex: "half" });
  const result = await readBoundedJson(req, 8);
  assert.deepEqual(result, { ok: false, status: 413, code: "REQUEST_TOO_LARGE" });
});

test("rejects invalid UTF-8", async () => {
  const req = new Request("https://local.test", {
    method: "POST",
    body: new Uint8Array([0xc3, 0x28]),
  });
  const result = await readBoundedJson(req, 8);
  assert.deepEqual(result, { ok: false, status: 400, code: "INVALID_UTF8" });
});

test("rejects malformed JSON", async () => {
  const req = new Request("https://local.test", { method: "POST", body: "{" });
  const result = await readBoundedJson(req, 8);
  assert.deepEqual(result, { ok: false, status: 400, code: "INVALID_JSON" });
});

test("Paymob webhook uses bounded parsing and preserves HMAC/raw payload contracts", async () => {
  const source = await readFile("supabase/functions/paymob-webhook/index.ts", "utf8");
  assert.match(source, /readBoundedJson\(req,65536\)/);
  assert.doesNotMatch(source, /req\.json\(\)/);
  assert.match(source, /const plain=\[obj\.amount_cents,[\s\S]*?obj\.success\]\.map\(value\)\.join\(" "\)/);
  assert.match(source, /p_raw_payload:raw/);
});
