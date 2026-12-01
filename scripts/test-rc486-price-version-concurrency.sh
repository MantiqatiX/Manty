#!/usr/bin/env bash
set -euo pipefail

db_url="${1:-}"
if [[ -z "$db_url" ]]; then
  echo "Usage: $0 <disposable-local-postgres-url>" >&2
  exit 2
fi
db_host="$(python -c 'import sys; from urllib.parse import urlparse; print(urlparse(sys.argv[1]).hostname or "")' "$db_url")"
case "$db_host" in
  127.0.0.1|localhost|::1) ;;
  *) echo "Refusing RC486 test against a non-local database host: $db_host" >&2; exit 2 ;;
esac

tenant_id="MNTY-PLATFORM"
actor_id="10000000-0000-4000-8000-000000000486"
business_id="20000000-0000-4000-8000-000000000486"
item_id="30000000-0000-4000-8000-000000000486"
writer_a_log="$(mktemp)"
writer_b_log="$(mktemp)"
holder_log="$(mktemp)"
holder_pid=""

cleanup() {
  if [[ -n "$holder_pid" ]] && kill -0 "$holder_pid" 2>/dev/null; then
    kill "$holder_pid" 2>/dev/null || true
    wait "$holder_pid" 2>/dev/null || true
  fi
  rm -f "$writer_a_log" "$writer_b_log" "$holder_log"
}
trap cleanup EXIT

echo "RC486_TEST_DATABASE=LOCAL_DISPOSABLE"

# Seed only synthetic rows in the throwaway replay database.
psql "$db_url" -Xq -v ON_ERROR_STOP=1 <<SQL
INSERT INTO auth.users
  (id, aud, role, email, encrypted_password, email_confirmed_at,
   raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
   is_sso_user, is_anonymous)
VALUES
  ('$actor_id','authenticated','authenticated',
   'session3-rc486@example.invalid','',now(),
   '{"provider":"email","providers":["email"]}'::jsonb,
   '{"test_fixture":true,"source":"SESSION3_RC486_CONCURRENCY"}'::jsonb,
   now(),now(),false,false)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.businesses(id,tenant_id,name,code,status)
VALUES ('$business_id','$tenant_id','Session 3 RC486 Test Business','SESSION3-RC486','INACTIVE')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.catalog_items(
  id,tenant_id,business_id,branch_id,item_type,name_ar,status,tax_rate,metadata
) VALUES (
  '$item_id','$tenant_id','$business_id',NULL,'PRODUCT',
  'Session 3 RC486 Concurrency Fixture','ACTIVE',0,'{"test_fixture":true}'::jsonb
)
ON CONFLICT (id) DO NOTHING;

-- A real empty-string branch row lets the NULL-versus-empty unique-key
-- assertion reach the functional unique index rather than a missing FK.
INSERT INTO public.branches(id,tenant_id,business_id,name,code,status)
VALUES ('','$tenant_id','$business_id','Session 3 empty branch','SESSION3-RC486-EMPTY','ACTIVE')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.user_memberships(
  id,user_id,tenant_id,business_id,branch_id,role,status
) VALUES (
  'session3-rc486-owner','$actor_id','$tenant_id','$business_id',NULL,'OWNER','ACTIVE'
)
ON CONFLICT (id) DO NOTHING;
SQL

# Hold the exact item/NULL-branch advisory key so both RPC invocations queue
# behind the same lock before either can allocate MAX(version).
(
  PGAPPNAME=session3-rc486-lock-holder psql "$db_url" -Xq -v ON_ERROR_STOP=1 <<SQL
BEGIN;
SELECT pg_catalog.pg_advisory_xact_lock(
  pg_catalog.hashtext('$item_id:' || coalesce(NULL::character varying,''))::bigint
);
SELECT pg_catalog.pg_sleep(15);
COMMIT;
SQL
) >"$holder_log" 2>&1 &
holder_pid=$!

held=0
for _ in $(seq 1 100); do
  held="$(psql "$db_url" -XqAt -v ON_ERROR_STOP=1 -c \
    "SELECT count(*) FROM pg_catalog.pg_locks l JOIN pg_catalog.pg_stat_activity a USING(pid) WHERE a.application_name='session3-rc486-lock-holder' AND l.locktype='advisory' AND l.granted")"
  if [[ "$held" == "1" ]]; then break; fi
  sleep 0.1
done
if [[ "$held" != "1" ]]; then
  echo "RC486_LOCK_HOLDER_DID_NOT_ACQUIRE_KEY" >&2
  cat "$holder_log" >&2
  exit 1
fi

writer_sql() {
  local price="$1"
  cat <<SQL
SET ROLE authenticated;
SET request.jwt.claim.sub = '$actor_id';
SET request.jwt.claims = '{"sub":"$actor_id","role":"authenticated","is_anonymous":false}';
BEGIN;
SELECT (public.upsert_catalog_price_backend(
  '$tenant_id',
  '$business_id'::uuid,
  '$item_id'::uuid,
  NULL::character varying,
  'EGP',
  $price::numeric
)->>'version')::bigint;
COMMIT;
RESET ROLE;
SQL
}

(PGAPPNAME=session3-rc486-writer-a psql "$db_url" -XqAt -v ON_ERROR_STOP=1 <<<"$(writer_sql 10.00)") >"$writer_a_log" 2>&1 &
writer_a_pid=$!
(PGAPPNAME=session3-rc486-writer-b psql "$db_url" -XqAt -v ON_ERROR_STOP=1 <<<"$(writer_sql 11.00)") >"$writer_b_log" 2>&1 &
writer_b_pid=$!

# Prove both callers are actually waiting on the same advisory lock, rather than
# merely observing two fast sequential successful calls.
blocked=0
for _ in $(seq 1 100); do
  blocked="$(psql "$db_url" -XqAt -v ON_ERROR_STOP=1 -c \
    "SELECT count(*) FROM pg_catalog.pg_stat_activity WHERE application_name IN ('session3-rc486-writer-a','session3-rc486-writer-b') AND wait_event_type='Lock' AND wait_event='advisory'")"
  if [[ "$blocked" == "2" ]]; then break; fi
  sleep 0.1
done
if [[ "$blocked" != "2" ]]; then
  echo "RC486_BOTH_WRITERS_DID_NOT_QUEUE_ON_ADVISORY_LOCK: $blocked" >&2
  cat "$writer_a_log" "$writer_b_log" >&2
  exit 1
fi

wait "$holder_pid"
holder_pid=""
wait "$writer_a_pid"
wait "$writer_b_pid"

version_a="$(grep -E '^[0-9]+$' "$writer_a_log" | tail -n 1)"
version_b="$(grep -E '^[0-9]+$' "$writer_b_log" | tail -n 1)"
if [[ -z "$version_a" || -z "$version_b" ]]; then
  echo "RC486_WRITER_VERSION_MISSING" >&2
  cat "$writer_a_log" "$writer_b_log" >&2
  exit 1
fi
if [[ "$version_a" == "$version_b" ]]; then
  echo "RC486_CONCURRENT_WRITERS_ALLOCATED_DUPLICATE_VERSION: $version_a" >&2
  exit 1
fi

# The functional index intentionally maps NULL and empty branch IDs to one key.
# A duplicate under empty branch after a NULL-branch version-1 row must fail
# with unique_violation (23505), proving the expression is null/empty-safe.
psql "$db_url" -Xq -v ON_ERROR_STOP=1 <<SQL
DO \\$rc486_null_empty\\$
DECLARE
  v_rejected boolean := false;
BEGIN
  BEGIN
    INSERT INTO public.catalog_item_prices(
      tenant_id,catalog_item_id,branch_id,currency,unit_price,version
    ) VALUES (
      '$tenant_id','$item_id'::uuid,''::character varying,'EGP',12.00,1
    );
  EXCEPTION WHEN unique_violation THEN
    v_rejected := true;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC486_NULL_AND_EMPTY_BRANCH_KEYS_WERE_NOT_COLLAPSED';
  END IF;
END;
\\$rc486_null_empty\\$;
SQL

summary="$(psql "$db_url" -XqAt -v ON_ERROR_STOP=1 -c \
  "SELECT count(*)||'|'||count(DISTINCT version)||'|'||min(version)||'|'||max(version) FROM public.catalog_item_prices WHERE catalog_item_id='$item_id'::uuid AND branch_id IS NULL")"
if [[ "$summary" != "2|2|1|2" ]]; then
  echo "RC486_FINAL_VERSION_SET_UNEXPECTED: $summary" >&2
  exit 1
fi

echo "RC486_CONCURRENT_VERSIONS=$version_a,$version_b"
echo "RC486_NULL_EMPTY_BRANCH_UNIQUENESS=PASS"
echo "RC486_TWO_WRITERS_QUEUED_ON_SAME_ADVISORY_KEY=PASS"
echo "RC486_PRICE_VERSION_CONCURRENCY=PASS"
