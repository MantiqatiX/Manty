-- RC940 regression: anonymous base-table reads are revoked while curated backend reads remain.
-- Disposable PostgreSQL only; run after RC479 fixture.
DO $test$
BEGIN
  IF has_table_privilege('anon','public.marketing_provider_profiles','SELECT') THEN
    RAISE EXCEPTION 'RC940_ANON_SELECT_STILL_GRANTED';
  END IF;
  IF has_table_privilege('anon','public.marketing_provider_profiles','MAINTAIN') THEN
    RAISE EXCEPTION 'RC940_ANON_MAINTAIN_STILL_GRANTED';
  END IF;
  IF EXISTS (
    SELECT 1
    FROM information_schema.columns c
    WHERE c.table_schema='public'
      AND c.table_name='marketing_provider_profiles'
      AND (
        has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'SELECT')
        OR has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'INSERT')
        OR has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'UPDATE')
        OR has_column_privilege('anon','public.marketing_provider_profiles',c.column_name,'REFERENCES')
      )
  ) THEN
    RAISE EXCEPTION 'RC940_ANON_COLUMN_PRIVILEGE_STILL_GRANTED';
  END IF;
  IF NOT has_table_privilege('authenticated','public.marketing_provider_profiles','SELECT') THEN
    RAISE EXCEPTION 'RC940_AUTHENTICATED_SELECT_WAS_REMOVED';
  END IF;
  IF has_table_privilege('anon','public.marketing_provider_profiles','INSERT')
     OR has_table_privilege('anon','public.marketing_provider_profiles','UPDATE')
     OR has_table_privilege('anon','public.marketing_provider_profiles','DELETE') THEN
    RAISE EXCEPTION 'RC940_ANON_DML_STILL_GRANTED';
  END IF;
  IF NOT has_table_privilege('service_role','public.marketing_provider_profiles','SELECT') THEN
    RAISE EXCEPTION 'RC940_SERVICE_ROLE_SELECT_WAS_REMOVED';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname='public'
      AND tablename='marketing_provider_profiles'
      AND policyname='Public can view active marketing providers'
      AND 'anon'=ANY(roles)
  ) THEN
    RAISE EXCEPTION 'RC940_PUBLIC_DIRECTORY_RLS_POLICY_WAS_UNEXPECTEDLY_REMOVED';
  END IF;
END;
$test$;

SET ROLE anon;
DO $test$
DECLARE denied boolean := false;
BEGIN
  BEGIN
    PERFORM 1 FROM public.marketing_provider_profiles;
  EXCEPTION WHEN insufficient_privilege THEN
    denied := true;
  END;
  IF NOT denied THEN RAISE EXCEPTION 'RC940_ANON_DIRECT_READ_SUCCEEDED'; END IF;
END;
$test$;
RESET ROLE;

SET ROLE service_role;
DO $test$
DECLARE visible_count integer;
BEGIN
  SELECT count(*) INTO visible_count FROM public.marketing_provider_profiles;
  IF visible_count <> 2 THEN
    RAISE EXCEPTION 'RC940_SERVICE_ROLE_CURATED_READER_REGRESSED:%',visible_count;
  END IF;
END;
$test$;
RESET ROLE;

SELECT 'RC940 provider-profile anonymous base-table boundary: PASS' AS result;
