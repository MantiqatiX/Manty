# Repository agent operating rules

**MANDATORY:** For every MantiqatiX request, before analysis, coding, tests, GitHub writes, deployment work, or status conclusions, read `SITE_WORKFLOW.md` first and follow its entry gate, priority order, safety boundaries, execution, and record-update rules.

Then read the current dated checkpoints in:
- `docs/PROJECT_CONTINUITY.md`
- `docs/SESSION_LOG.md`
- `AUTONOMOUS_PROGRESS.md`
- `docs/MASTER_PRODUCTION_TODO.md`
- `README.md`

Read relevant owner specifications, audit records, contracts, and code/tests. Read `TODO_PRODUCTION.md` only as the historical catalog supplement described in `SITE_WORKFLOW.md`.

Do not implement a site request before reviewing and mapping the active TODO. Complete the requested safe work, run and inspect relevant tests, update the trackers, then continue with the highest-priority independent safe TODO without asking the user to repeat the continuation request. Pause only for owner-controlled or destructive production actions, missing essential decisions/credentials, or other explicit blockers; record the blocker and continue independent safe work.

The standing autonomous-work request does not authorize Production writes, migrations, deployments, merges, payment or customer-data changes. Apply every safety boundary in `SITE_WORKFLOW.md`. Never report unverified checks or readiness as passed.
