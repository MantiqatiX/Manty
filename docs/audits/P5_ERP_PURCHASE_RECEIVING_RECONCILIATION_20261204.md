# P5 — ERP purchase receiving reconciliation

Date: 2026-12-04  
Scope: read-only Production audit and source-only hardening on `fix/p5-erp-receiving-origin-and-contract-20261204`.

## Production findings

- The active Production `erp-purchase-receive` Edge Function is version 4. Its deployed source performs separate stock-balance, receipt and inventory-transaction writes rather than one database transaction.
- The current repository source has already moved to a fail-closed atomic RPC contract: `receive_purchase_stock_with_order_line_backend(..., p_actor_user_id)`.
- The expected line-aware RPC is absent from the live Production catalog. The legacy `receive_purchase_stock_backend(...)` exists, but EXECUTE is revoked from anon, authenticated and service_role.
- Production RLS denies direct client access to `erp_purchase_orders`, `erp_purchase_receipts` and `erp_stock_transfers`. Direct table grants are not an acceptable workaround.
- Source CORS used the mixed-case Pages host while the canonical host is lowercase.

## Source change

- Align the ERP receiving Edge CORS allowlist to the canonical host.
- Replace post-buffer size checks with a 64 KiB streaming reader that counts chunked bodies, validates Content-Length, and rejects invalid UTF-8/JSON.
- Add regression checks requiring bounded streaming input, the verified user actor, the line-aware atomic RPC and fail-closed behavior when the database dependency is absent.
- Explicitly reject reintroduction of multi-request direct writes to stock balances, receipts or inventory ledger rows.

## Release boundary

The atomic receiving source cannot be deployed by itself. The database dependency is absent in Production, and the historical RC434/RC437/RC438 migrations must be reconciled against the full live migration ledger, aliases, physical schema, constraints, grants and restore evidence first.

No Production migration, grants, RLS/Auth setting, Edge deployment, inventory balance, purchase order, receipt, journal, payment or financial record was changed.
