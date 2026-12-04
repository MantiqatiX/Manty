# Vercel Preview Production-config isolation recheck — 2026-12-04

## Finding

Read-only inspection of Vercel project `mnti-demo` found READY preview deployment `dpl_BeALqoyATKj63ViFukyGnfwmjPKt` from commit `f43cd502b4e7346504e1d65eb08b4aaaa35a4e84` on branch `security/p0-rc933-platform-admin-anon-guard-20261204`.

The deployed source at that commit:
- Included `public/config.js` with the Production Supabase project reference `moyhiluyhjsujhwlyeuu`.
- Did not include the Vercel Preview runtime guard/plugin.
- Kept the HTML config script path at `/MantiqatiX/config.js`, while the Vercel deployment is served from the root path.

The deployment had no Production target/alias and the project was SSO-protected, but it was still an unsafe Preview because a team user could load the app against Production.

## Environment evidence

Read-only Vercel environment inspection confirmed the Preview environment variables were already scoped to the isolated DEMO project:
- `VITE_MANTIQATIX_RUNTIME=demo`
- `VITE_SUPABASE_URL=https://lkijdgqanbqjudiducjt.supabase.co`
- Encrypted `VITE_SUPABASE_ANON_KEY` (not decrypted)
- `VITE_BASE_PATH=/`

The problem was the source's hard-coded static config, which ignored the correct Preview environment variables.

## Source remediation

Ported the Preview-only runtime guard into this branch:
- Vite Preview builds require `VERCEL_ENV=preview`, `VITE_MANTIQATIX_RUNTIME=demo`, exact DEMO Supabase URL, and a DEMO anon/publishable key.
- The build emits a DEMO-only `dist/config.js`, transforms the config script to `/config.js`, and adds `noindex,nofollow`.
- Browser runtime independently rejects any non-DEMO config and uses isolated `mantiqatix.demo.auth` storage.
- Added Node tests and a Vercel Preview build smoke test to the primary frontend workflow.

## Project-level fail-closed control

Updated the `mnti-demo` Vercel build command to fail Preview builds before `npm run build` unless `vite.config.ts` contains the DEMO-only `resolveVercelPreviewRuntime` plugin. Older branches without the guard can no longer create a new READY Preview.

Project readback confirms:
- `live=false`
- No custom domains
- SSO protection enabled for all deployment URLs except custom domains
- No Production target on the inspected deployments

## Deployment verification

A manual deployment request for the patched commit was rejected with HTTP 402 `api-deployments-free-per-day` and a 24-hour retry window. No CLI was available in the execution environment, and no alternate quota/billing path was attempted.

The old READY deployment remains SSO-protected but must not be used. The new Preview is not certified until GitHub's Preview build smoke test passes and Vercel creates a READY deployment from the patched branch head. No Production deployment or Supabase write was performed.
