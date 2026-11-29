#!/usr/bin/env bash
set -euo pipefail

pg_container="${1:?Usage: test-rc425-concurrent-replay.sh <postgres-container-id> [database]}"
database="${2:-mantiqatix_mantigo_paymob_test}"

psql_exec() {
  docker exec "$pg_container" psql -X -v ON_ERROR_STOP=1 -U postgres -d "$database" "$@"
}

# Keep the concurrency check isolated from the existing sequential integration.
# Session A pauses only after the processor has locked the target ledger row and
# inserted the provider event. Session B must wait, then observe the committed
# event and return an idempotent replay instead of duplicating any side effect.
psql_exec -c "
  INSERT INTO public.mantigo_financial_ledger
    (id,ride_id,customer_id,provider,metadata,gross_amount,currency,payment_status)
  VALUES
    ('ledger-concurrent','ride-concurrent',
     '10000000-0000-4000-8000-000000000001','PAYMOB',
     '{\"paymob_intention_order_id\":\"9011\"}',120,'EGP','PENDING');

  CREATE OR REPLACE FUNCTION public.rc425_test_delay_concurrent_payment()
  RETURNS trigger
  LANGUAGE plpgsql
  AS \$function\$
  BEGIN
    IF NEW.id = 'ledger-concurrent'
       AND NEW.payment_status = 'PAID'
       AND current_setting('mantiqatix_test.rc425_delay', true) = 'true' THEN
      PERFORM pg_catalog.pg_sleep(5);
    END IF;
    RETURN NEW;
  END;
  \$function\$;

  DROP TRIGGER IF EXISTS rc425_test_delay_concurrent_payment
    ON public.mantigo_financial_ledger;
  CREATE TRIGGER rc425_test_delay_concurrent_payment
    BEFORE UPDATE ON public.mantigo_financial_ledger
    FOR EACH ROW EXECUTE FUNCTION public.rc425_test_delay_concurrent_payment();
"

# First callback enters a controlled delay while holding the ledger row lock.
docker exec "$pg_container" env PGAPPNAME=rc425-concurrent-session-a \
  psql -X -Atq -v ON_ERROR_STOP=1 -U postgres -d "$database" -c "
    BEGIN;
    SET LOCAL mantiqatix_test.rc425_delay = 'true';
    SELECT public.process_verified_mantigo_payment_backend(
      'ledger-concurrent','paymob:TX-CONCURRENT','PAID',true,120,'EGP','TX-CONCURRENT',
      '{\"provider\":\"PAYMOB\",\"transaction_id\":\"TX-CONCURRENT\",\"merchant_order_id\":\"ledger-concurrent\",\"provider_order_id\":\"9011\",\"amount_cents\":\"12000\",\"currency\":\"EGP\",\"success\":true}'::jsonb
    );
    COMMIT;
  " > /tmp/rc425-concurrent-session-a.log &
pid_a=$!

# Wait for PostgreSQL to confirm that session A is inside pg_sleep. This avoids
# relying on a guessed startup delay before launching the competing callback.
ready=0
for attempt in $(seq 1 50); do
  ready="$(psql_exec -Atq -c "
    SELECT count(*)
    FROM pg_stat_activity
    WHERE application_name = 'rc425-concurrent-session-a'
      AND state = 'active'
      AND wait_event = 'PgSleep';
  ")"
  if [[ "$ready" = "1" ]]; then
    break
  fi
  sleep 0.1
done

if [[ "$ready" != "1" ]]; then
  echo "RC425 concurrent replay: session A did not enter the controlled delay" >&2
  wait "$pid_a" || true
  exit 1
fi

# The duplicate callback now blocks behind session A's locked ledger row.
docker exec "$pg_container" env PGAPPNAME=rc425-concurrent-session-b \
  psql -X -Atq -v ON_ERROR_STOP=1 -U postgres -d "$database" -c "
    SELECT public.process_verified_mantigo_payment_backend(
      'ledger-concurrent','paymob:TX-CONCURRENT','PAID',true,120,'EGP','TX-CONCURRENT',
      '{\"provider\":\"PAYMOB\",\"transaction_id\":\"TX-CONCURRENT\",\"merchant_order_id\":\"ledger-concurrent\",\"provider_order_id\":\"9011\",\"amount_cents\":\"12000\",\"currency\":\"EGP\",\"success\":true}'::jsonb
    );
  " > /tmp/rc425-concurrent-session-b.log &
pid_b=$!

# Require proof that session B is actively blocked on a PostgreSQL lock while
# session A is still inside its delayed update. Merely observing two successful
# calls in sequence would not prove the callbacks actually overlapped.
lock_wait=0
for attempt in $(seq 1 100); do
  lock_wait="$(psql_exec -Atq -c "
    SELECT count(*)
    FROM pg_stat_activity
    WHERE application_name = 'rc425-concurrent-session-b'
      AND state = 'active'
      AND wait_event_type = 'Lock';
  ")"
  if [[ "$lock_wait" = "1" ]]; then
    break
  fi
  sleep 0.05
done

if [[ "$lock_wait" != "1" ]]; then
  echo "RC425 concurrent replay: session B never waited on a PostgreSQL lock behind session A" >&2
  psql_exec -c "SELECT application_name,state,wait_event_type,wait_event FROM pg_stat_activity WHERE application_name LIKE 'rc425-concurrent-session-%';" >&2
  wait "$pid_a" || true
  wait "$pid_b" || true
  exit 1
fi

wait "$pid_a"
wait "$pid_b"

grep -Eq '"idempotent"[[:space:]]*:[[:space:]]*false' /tmp/rc425-concurrent-session-a.log
grep -Eq '"idempotent"[[:space:]]*:[[:space:]]*true' /tmp/rc425-concurrent-session-b.log

event_count="$(psql_exec -Atq -c "SELECT count(*) FROM public.mantigo_payment_provider_events WHERE provider='PAYMOB' AND external_event_id='paymob:TX-CONCURRENT';")"
notification_count="$(psql_exec -Atq -c "SELECT count(*) FROM public.notifications WHERE entity_id='ride-concurrent' AND type='MANTIGO_PAYMENT';")"
ledger_state="$(psql_exec -Atq -c "SELECT payment_status || ':' || coalesce(provider_transaction_id,'') FROM public.mantigo_financial_ledger WHERE id='ledger-concurrent';")"

test "$event_count" = "1"
test "$notification_count" = "1"
test "$ledger_state" = "PAID:TX-CONCURRENT"

psql_exec -c "
  DROP TRIGGER rc425_test_delay_concurrent_payment ON public.mantigo_financial_ledger;
  DROP FUNCTION public.rc425_test_delay_concurrent_payment();
"

echo "RC425 concurrent MantiGo Paymob replay: PASS (first=false, replay=true, event=1, notification=1, ledger=PAID)"
