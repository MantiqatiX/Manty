-- Correct schema-qualified trim calls in the DEMO bootstrap RPC.
-- TRIM is SQL syntax and is not callable as pg_catalog.trim(text); btrim is the
-- corresponding schema-qualified builtin. Preserve the function body and ACLs
-- established by the preceding DEMO-only migration.

BEGIN;

DO $migration$
DECLARE
  v_definition text;
BEGIN
  SELECT pg_catalog.pg_get_functiondef(
    'public.demo_create_business_atomic(uuid,text,text,text,text,text)'::regprocedure
  ) INTO v_definition;

  IF v_definition IS NULL THEN
    RAISE EXCEPTION 'DEMO_BUSINESS_CREATE_FUNCTION_NOT_FOUND';
  END IF;

  IF pg_catalog.position('pg_catalog.trim(' IN v_definition) = 0 THEN
    RAISE EXCEPTION 'EXPECTED_SCHEMA_QUALIFIED_TRIM_CALL_NOT_FOUND';
  END IF;

  v_definition := pg_catalog.replace(
    v_definition,
    'pg_catalog.trim(',
    'pg_catalog.btrim('
  );

  EXECUTE v_definition;
END;
$migration$;

COMMIT;
