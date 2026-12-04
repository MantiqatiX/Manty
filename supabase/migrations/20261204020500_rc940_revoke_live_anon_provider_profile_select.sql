-- RC940: forward repair for the public provider-profile base-table SELECT grant.
-- Live Production ACL inspection on 2026-12-04 confirmed anon still has SELECT.
-- Public provider discovery continues through curated service-role Edge projections.
-- This does not alter authenticated or service_role table privileges.
REVOKE ALL PRIVILEGES ON TABLE public.marketing_provider_profiles FROM PUBLIC, anon;


-- A table-level REVOKE does not remove independent column-level grants.
-- Retire any legacy anonymous column ACLs as well.
DO $column_acl$
DECLARE
  v_column record;
BEGIN
  FOR v_column IN
    SELECT a.attname
    FROM pg_catalog.pg_attribute a
    WHERE a.attrelid='public.marketing_provider_profiles'::regclass
      AND a.attnum>0
      AND NOT a.attisdropped
  LOOP
    EXECUTE pg_catalog.format(
      'REVOKE ALL PRIVILEGES (%I) ON TABLE public.marketing_provider_profiles FROM PUBLIC, anon',
      v_column.attname
    );
  END LOOP;
END;
$column_acl$;
