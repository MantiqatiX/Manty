#!/usr/bin/env bash
set -euo pipefail

: "${DATABASE_URL:?DATABASE_URL is required}"
job_id="a0000000-0000-4000-8000-000000000001"
actor_id="c0000000-0000-4000-8000-000000000002"
tmp_dir="$(mktemp -d)"
log_a="$tmp_dir/duplicate-a.log"
log_b="$tmp_dir/duplicate-b.log"
pid_a=""
pid_b=""

cleanup() {
  if [[ -n "$pid_a" ]]; then kill "$pid_a" 2>/dev/null || true; wait "$pid_a" 2>/dev/null || true; fi
  if [[ -n "$pid_b" ]]; then kill "$pid_b" 2>/dev/null || true; wait "$pid_b" 2>/dev/null || true; fi
  psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -c "
    DROP TRIGGER IF EXISTS rc935_delay_duplicate_application ON public.job_applications;
    DROP FUNCTION IF EXISTS public.rc935_delay_duplicate_application();
  " >/dev/null 2>&1 || true
  rm -rf "$tmp_dir"
}
trap cleanup EXIT

# RC930's preceding deactivation test leaves the disposable job inactive.
# Restore it in this isolated RC935 test before racing two confirmed users' retries.
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 <<SQL
UPDATE public.jobs SET is_active = true WHERE id = '$job_id';
CREATE OR REPLACE FUNCTION public.rc935_delay_duplicate_application()
RETURNS trigger
LANGUAGE plpgsql
AS \$function\$
BEGIN
  IF NEW.job_id = '$job_id'::uuid
     AND NEW.applicant_user_id = '$actor_id'::uuid THEN
    PERFORM pg_catalog.pg_sleep(1.5);
  END IF;
  RETURN NEW;
END;
\$function\$;
DROP TRIGGER IF EXISTS rc935_delay_duplicate_application ON public.job_applications;
CREATE TRIGGER rc935_delay_duplicate_application
BEFORE INSERT ON public.job_applications
FOR EACH ROW EXECUTE FUNCTION public.rc935_delay_duplicate_application();
SQL

PGAPPNAME=rc935-duplicate-session-a psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -Atq <<SQL >"$log_a" 2>&1 &
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '$actor_id', false);
SELECT set_config('request.jwt.claims', jsonb_build_object('sub', '$actor_id', 'is_anonymous', false)::text, false);
SELECT public.submit_job_application_backend(
  '$actor_id', '$job_id', 'Race Applicant', '+201000000001', 'Experience', 'CV'
)->>'status';
SQL
pid_a=$!

PGAPPNAME=rc935-duplicate-session-b psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -Atq <<SQL >"$log_b" 2>&1 &
SET ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '$actor_id', false);
SELECT set_config('request.jwt.claims', jsonb_build_object('sub', '$actor_id', 'is_anonymous', false)::text, false);
SELECT public.submit_job_application_backend(
  '$actor_id', '$job_id', 'Race Applicant', '+201000000001', 'Experience', 'CV'
)->>'status';
SQL
pid_b=$!

# Prove both independent sessions overlap inside the RPC while the trigger is delayed.
overlap=0
for _ in $(seq 1 100); do
  count="$(psql "$DATABASE_URL" -Atq -c "
    SELECT count(*)
    FROM pg_catalog.pg_stat_activity
    WHERE application_name IN ('rc935-duplicate-session-a', 'rc935-duplicate-session-b')
      AND state = 'active'
      AND query ILIKE '%submit_job_application_backend%';
  ")"
  if [[ "$count" = "2" ]]; then overlap=1; break; fi
  sleep 0.05
done
if [[ "$overlap" -ne 1 ]]; then
  cat "$log_a" "$log_b" >&2
  echo "RC935_DUPLICATE_CONCURRENCY_FAIL: both RPC sessions did not overlap" >&2
  exit 1
fi

set +e
wait "$pid_a"; status_a=$?; pid_a=""
wait "$pid_b"; status_b=$?; pid_b=""
set -e
if [[ "$status_a" -ne 0 || "$status_b" -ne 0 ]]; then
  cat "$log_a" "$log_b" >&2
  echo "RC935_DUPLICATE_CONCURRENCY_FAIL: a simultaneous duplicate submission returned an error" >&2
  exit 1
fi

combined_statuses="$(cat "$log_a" "$log_b")"
submitted_count="$(grep -Fxc 'SUBMITTED' <<<"$combined_statuses" || true)"
already_count="$(grep -Fxc 'ALREADY_APPLIED' <<<"$combined_statuses" || true)"
if [[ "$submitted_count" != "1" || "$already_count" != "1" ]]; then
  cat "$log_a" "$log_b" >&2
  echo "RC935_DUPLICATE_CONCURRENCY_FAIL: expected one SUBMITTED and one ALREADY_APPLIED response" >&2
  exit 1
fi

persisted="$(psql "$DATABASE_URL" -Atq -c "
  SELECT count(*) FROM public.job_applications
  WHERE job_id = '$job_id' AND applicant_user_id = '$actor_id';
")"
if [[ "$persisted" != "1" ]]; then
  echo "RC935_DUPLICATE_CONCURRENCY_FAIL: duplicate submissions persisted more than one application" >&2
  exit 1
fi

psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -c "
  DROP TRIGGER rc935_delay_duplicate_application ON public.job_applications;
  DROP FUNCTION public.rc935_delay_duplicate_application();
" >/dev/null

echo "RC935_DUPLICATE_CONCURRENCY_PASS (first=SUBMITTED, retry=ALREADY_APPLIED, rows=1)"
