# P5 — Financial journal source contract

Date: 2026-12-04  
Scope: read-only Production check and source-only correction on `fix/p5-financial-journal-origin-contract-20261204`.

## Findings

- Production `financial-journal` is active at version 4 and still uses wildcard CORS in its deployed bundle.
- Current-main source already verifies a non-anonymous bearer user and calls the actor-bound `post_financial_journal_backend` RPC with `p_user_id=user.id`.
- Current-main CORS allowlist used the mixed-case Pages hostname; the canonical Pages host is lowercase.
- Production RPC and schema dependencies remain blocked by the ordered RC449A → RC450 release contract. The live function/RPC must not be deployed independently.

## Source change

- Align the source CORS allowlist with the canonical lowercase host.
- Add a 64 KiB streaming request-body limit with strict UTF-8/JSON handling before parsing.
- Add static tests requiring bounded streaming input, verified actor identity, the actor-bound backend RPC, no legacy RPC, and no wildcard CORS.

## Safety

No Production migration, grants, RLS/Auth setting, Edge deployment, journal entry, ledger row, commission, wallet, payment or settlement was changed. RC449A/RC450 replay, service-role ACL/actor scope, exact Edge parity and backup/restore evidence remain prerequisites.
