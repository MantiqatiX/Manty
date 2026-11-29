#!/usr/bin/env bash
set -euo pipefail

: "${DATABASE_URL:?DATABASE_URL is required}"
job_id="a0000000-0000-4000-8000-000000000001"
actor_id="c0000000-0000-4000-8000-000000000002"
tmp_dir="$(mktemp -d)"
lock_log="$tmp_dir/deactivation.log"
application_log="$tmp_dir/application.log"
lock_pid=""
application_pid=""
duplicate_pid_a=""
duplicate_pid_b=""

cleanup() {
  if [[ -n "$application_pid" ]]; then kill "$application_pid" 2>/dev/null || true; fi
  if [[ -n "$duplicate_pid_a" ]]; then kill "$duplicate_pid_a" 2>/dev/null || true; fi
  if [[ -n "$duplicate_pid_b" ]]; then kill "$duplicate_pid_b" 2>/dev/null || true; fi
  if [[ -n "$lock_pid" ]]; then kill "$lock_pid" 2>/dev/null || true; fi
  rm -rf "$tmp_dir"
}
trap cleanup EXIT

# Session A holds a row-level UPDATE lock while the separate statements run.
(
  psql "$DATABASE_URL" -v ON_ERROR_STOP=1 <<SQL
begin;
select id from public.jobs where id = '$job_id' for update;
select pg_sleep(10);
update public.jobs set is_active = false where id = '$job_id';
commit;
SQL
) >"$lock_log" 2>&1 &
lock_pid=$!

# Wait until Session A is demonstrably in pg_sleep with the job lock held.
ready=0
for _ in $(seq 1 200); do
  count="$(psql "$DATABASE_URL" -Atq -c "select count(*) from pg_stat_activity where state='active' and query like 'select pg_sleep(10)%';")"
  if [[ "$count" -ge 1 ]]; then ready=1; break; fi
  sleep 0.05
done
if [[ "$ready" -ne 1 ]]; then
  echo "RC930_CONCURRENCY_FAIL: deactivation transaction did not acquire its lock" >&2
  exit 1
fi

# Session B calls the RPC and must block on the row lock until deactivation commits.
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 <<SQL >"$application_log" 2>&1 &
set role authenticated;
select set_config('request.jwt.claim.sub', '$actor_id', false);
select set_config('request.jwt.claims', jsonb_build_object('sub', '$actor_id', 'is_anonymous', false)::text, false);
select public.submit_job_application_backend(
  '$actor_id', '$job_id', 'Race Applicant', '+201000000001', 'Experience', 'CV'
);
SQL
application_pid=$!

waiting=0
for _ in $(seq 1 200); do
  count="$(psql "$DATABASE_URL" -Atq -c "select count(*) from pg_stat_activity where state='active' and wait_event_type='Lock' and query like '%submit_job_application_backend%';")"
  if [[ "$count" -ge 1 ]]; then waiting=1; break; fi
  if ! kill -0 "$application_pid" 2>/dev/null; then break; fi
  sleep 0.05
done
if [[ "$waiting" -ne 1 ]]; then
  echo "RC930_CONCURRENCY_FAIL: application RPC did not wait on the job row lock" >&2
  cat "$application_log" >&2
  exit 1
fi

wait "$lock_pid"
lock_pid=""
set +e
wait "$application_pid"
application_status=$?
set -e
application_pid=""

if [[ "$application_status" -eq 0 ]] || ! grep -q "JOB_NOT_ACTIVE" "$application_log"; then
  cat "$application_log" >&2
  echo "RC930_CONCURRENCY_FAIL: application was not rejected after serialized deactivation" >&2
  exit 1
fi

persisted="$(psql "$DATABASE_URL" -Atq -c "select count(*) from public.job_applications where job_id='$job_id' and applicant_user_id='$actor_id';")"
if [[ "$persisted" != "0" ]]; then
  echo "RC930_CONCURRENCY_FAIL: rejected application was persisted" >&2
  exit 1
fi

echo "RC930_CONCURRENCY_PASS"

# Verify that simultaneous duplicate submissions are idempotent as well.
# Both sessions pause after the function's pre-insert checks, forcing the unique-key race.
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 <<SQL
update public.jobs set is_active = true where id = '$job_id';
create or replace function public.rc930_delay_duplicate_application()
returns trigger
language plpgsql
as \$function\$
begin
  if new.job_id = '$job_id'::uuid
     and new.applicant_user_id = '$actor_id'::uuid then
    perform pg_sleep(1.5);
  end if;
  return new;
end;
\$function\$;
drop trigger if exists rc930_delay_duplicate_application on public.job_applications;
create trigger rc930_delay_duplicate_application
before insert on public.job_applications
for each row execute function public.rc930_delay_duplicate_application();
SQL

duplicate_log_a="$tmp_dir/duplicate-a.log"
duplicate_log_b="$tmp_dir/duplicate-b.log"
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -Atq <<SQL >"$duplicate_log_a" 2>&1 &
set role authenticated;
select set_config('request.jwt.claim.sub', '$actor_id', false);
select set_config('request.jwt.claims', jsonb_build_object('sub', '$actor_id', 'is_anonymous', false)::text, false);
select public.submit_job_application_backend(
  '$actor_id', '$job_id', 'Race Applicant', '+201000000001', 'Experience', 'CV'
)->>'status';
SQL
duplicate_pid_a=$!

psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -Atq <<SQL >"$duplicate_log_b" 2>&1 &
set role authenticated;
select set_config('request.jwt.claim.sub', '$actor_id', false);
select set_config('request.jwt.claims', jsonb_build_object('sub', '$actor_id', 'is_anonymous', false)::text, false);
select public.submit_job_application_backend(
  '$actor_id', '$job_id', 'Race Applicant', '+201000000001', 'Experience', 'CV'
)->>'status';
SQL
duplicate_pid_b=$!

# Confirm both RPC calls overlap inside the function before allowing the trigger
# delay to expire; this makes the unique-key race deterministic in CI.
both_active=0
for _ in $(seq 1 200); do
  count="$(psql "$DATABASE_URL" -Atq -c "select count(*) from pg_stat_activity where state='active' and query like '%submit_job_application_backend%' and pid <> pg_backend_pid();")"
  if [[ "$count" -ge 2 ]]; then both_active=1; break; fi
  sleep 0.05
done
if [[ "$both_active" -ne 1 ]]; then
  cat "$duplicate_log_a" "$duplicate_log_b" >&2
  echo "RC930_CONCURRENCY_FAIL: duplicate RPC calls did not overlap" >&2
  exit 1
fi

set +e
wait "$duplicate_pid_a"
duplicate_status_a=$?
duplicate_pid_a=""
wait "$duplicate_pid_b"
duplicate_status_b=$?
duplicate_pid_b=""
set -e

if [[ "$duplicate_status_a" -ne 0 || "$duplicate_status_b" -ne 0 ]]; then
  cat "$duplicate_log_a" "$duplicate_log_b" >&2
  echo "RC930_CONCURRENCY_FAIL: a simultaneous duplicate submission returned an error" >&2
  exit 1
fi

combined_statuses="$(cat "$duplicate_log_a" "$duplicate_log_b")"
submitted_count="$(grep -c '^SUBMITTED <<<"$combined_statuses" || true)"
already_count="$(grep -c '^ALREADY_APPLIED <<<"$combined_statuses" || true)"
if [[ "$submitted_count" != "1" || "$already_count" != "1" ]]; then
  cat "$duplicate_log_a" "$duplicate_log_b" >&2
  echo "RC930_CONCURRENCY_FAIL: expected one SUBMITTED and one ALREADY_APPLIED response" >&2
  exit 1
fi

persisted_duplicates="$(psql "$DATABASE_URL" -Atq -c "select count(*) from public.job_applications where job_id='$job_id' and applicant_user_id='$actor_id';")"
if [[ "$persisted_duplicates" != "1" ]]; then
  echo "RC930_CONCURRENCY_FAIL: duplicate submissions persisted more than one application" >&2
  exit 1
fi

psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -c "drop trigger if exists rc930_delay_duplicate_application on public.job_applications; drop function if exists public.rc930_delay_duplicate_application();" >/dev/null
echo "RC930_DUPLICATE_IDEMPOTENCY_PASS"
