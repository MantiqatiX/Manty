# P1 Commission authorization and scope — Production live recheck

**Checked:** 2026-12-03  
**Production project:** `MANTIQATIX FINAL` / `moyhiluyhjsujhwlyeuu`, PostgreSQL 17.6.1.155  
**Tracking issue:** [#884 — Apply RC467 exact business/branch finance preview scope](https://github.com/MantiqatiX/Manty/issues/884)  
**Scope:** read-only Production inspection; no RPC invocation or data mutation.

## Verified live function state

The live `public.mnty_can_platform_admin()` compatibility helper is now registry-backed through `public.mnty_is_registered_platform_admin()`; both functions are SECURITY DEFINER with an empty `search_path`. The commission implementation itself has not yet been updated by RC467.

| RPC | Live authorization model | SECURITY DEFINER | search_path | anon EXECUTE | authenticated EXECUTE |
|---|---|---:|---|---:|---:|
| `mnty_commission_rule_drafts(...)` | active SUPER_ADMIN + PLATFORM/full_control, plus tenant manager fallback | yes | empty | no | yes |
| `preview_commission_rule_draft(...)` | legacy membership-derived platform / tenant manager gate | yes | empty | no | yes |
| `preview_commission_rule_resolution(...)` | legacy membership-derived platform / tenant manager gate | yes | empty | no | yes |
| `preview_commission_backend(...)` | tenant-only `assert_financial_membership(p_tenant_id)`; no exact business binding or branch-membership rejection | yes | public | no | yes |

The live `commission_rules` aggregate count is currently **0**. No actual commission-rule disclosure was observed.

## Existing source repair

Main already contains:
- `supabase/migrations/20261115010000_rc467_commission_scope_hardening.sql`
- `supabase/tests/rc467_commission_scope_integration.sql`
- `scripts/validate-rc467-commission-scope.mjs`

RC467 requires the canonical registry-backed `mnty_can_platform_admin()`. It restricts commission rule draft management, draft preview and resolution to registered platform root. The operational preview remains available to tenant-wide and exact-business finance roles, rejects cross-business requests, and denies branch-scoped finance actors where the RPC has no branch parameter.

The live migration ledger has 328 rows through `20261203195847`; RC467 `20261115010000` is absent. Its earlier source/isolated PG17 tests are not evidence of Production application.

## Required release action

Keep #884 open. Include RC467 in the complete current-main chronological release after its canonical platform-helper prerequisite; validate the full chain on the current Production schema checkpoint; then re-read each live RPC body, ACL and search_path and run positive/negative tests for registered root, tenant owner/admin, exact-business finance, cross-business finance, branch finance, anonymous Auth and null identity.

**Disposition:** P1 latent authorization/scope gap. Source fix exists, Production still has the older RPC definitions. No Production RPC was called and no DDL/DML, Auth, RLS, GRANT, Storage, Edge, payment, wallet, settlement or user/business data was changed.
