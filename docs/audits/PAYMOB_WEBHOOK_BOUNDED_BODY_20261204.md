# Paymob webhook bounded request-body hardening

Date: 2026-12-04

## Scope

Source-only hardening for the active Paymob webhook source. The deployed Production function remains unchanged.

## Change

- Replace unbounded `req.json()` with a shared streaming JSON reader capped at 64 KiB.
- Validate Content-Length syntax and safe integer range before reading.
- Enforce the byte limit while consuming chunked bodies and cancel an oversized stream.
- Reject invalid UTF-8 and malformed JSON with stable error codes.
- Preserve the parsed raw provider payload and the exact Paymob HMAC field ordering.

## Verification

A dedicated Node 22 test suite covers valid JSON, malformed Content-Length, declared oversize, streamed/chunked oversize, invalid UTF-8, malformed JSON, and the webhook HMAC/raw-payload source contract.

## Explicitly unresolved release blockers

This patch does not repair the separate non-atomic failure callback paths or Mantigo event/ledger writes. Those require a reviewed transactional RPC and replay/concurrency tests. It must not be deployed to Production independently.

No Production database, Edge Function, payment, subscription, ledger, or customer data was changed.
