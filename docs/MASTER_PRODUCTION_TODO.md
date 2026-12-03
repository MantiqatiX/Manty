

---

## Pass 2026-12-03 — P1 backend live recheck

- [x] Read-only inventory of active Production and isolated DEMO Supabase projects.
- [x] Confirmed live migration ledgers: Production 328 rows through `20261203195847`; DEMO 17 rows through `20261203193922`. The prior Production snapshot in this TODO was 315 rows; refresh the 89-version source/alias/physical-effect crosswalk before any release decision.
- [x] Verified registry-backed `mnty_can_platform_admin` and `mnty_is_registered_platform_admin` definitions in both environments: SECURITY DEFINER, empty search_path, explicit non-anonymous identity and private registry membership.
- [x] Confirmed Production and DEMO `create_order_backend` signatures match but their authorization/validation bodies differ; preserve the Production contract and test DEMO separately.
- [x] Compared four deployed catalog Edge entrypoints with current main: `catalog-admin`, `catalog-platform-admin`, `public-catalog`, `public-catalog-directory`; all differ byte-for-byte. DEMO `catalog-admin` includes `ITEM_DETAILS_UPDATE`, absent from current main. Semantic diff remains required; no Edge deployment performed.
- [x] Confirmed five Realtime publication tables in both environments: `approval_requests`, `mantigo_bids`, `mantigo_rides`, `notifications`, `order_status_history`.
- [x] Found `sync_logs` in both environments but no dedicated offline/outbox/replay RPC or outbox table in the inspected public schema/function inventory. Offline sync remains NOT VERIFIED.
- [x] Captured Security Advisor findings: Production has 10 RLS-enabled/no-policy INFO findings, 1 anon-executable SECURITY DEFINER warning, 69 authenticated-executable SECURITY DEFINER warnings and leaked-password protection disabled; DEMO has 6, 1, 39 and 1 respectively. Findings require function-by-function ACL/body review; no blanket grants/policies changed.
- [x] DEMO private bootstrap ledger RLS-disabled finding reviewed against direct privileges: anon has no private schema USAGE; anon/authenticated have no table SELECT/INSERT; no automatic remediation applied.
- [ ] Refresh the exact 89-version source/alias/effect crosswalk against the 328-row Production ledger.
- [ ] Complete semantic diffs and call-site-to-RPC signature mapping for the four catalog Edge bundles.
- [ ] Add isolated PostgreSQL 17 Production/DEMO order-contract tests and finish function-by-function SECURITY DEFINER ACL review.
- [ ] Design and test durable offline outbox, idempotency, retry and conflict replay.

Evidence: `docs/audits/P1_BACKEND_LIVE_RECHECK_20261203.md`.

**Safety:** read-only live database inspection and documentation-only branch changes. No Production DDL/DML, migration, GRANT/RLS, Auth, Storage, Edge deployment, payment, wallet, settlement, or application-data mutation. **Production remains BLOCKED / NOT CERTIFIED.**
