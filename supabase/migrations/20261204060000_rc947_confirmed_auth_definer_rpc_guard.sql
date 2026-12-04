-- RC947: close the missing is_anonymous-claim fail-open in nine authenticated SECURITY DEFINER RPCs.
-- Preserve function signatures, owners, ACLs, and all existing authorization/business logic.
-- Also set the two InDrive RPC search_path values to empty; their bodies use schema-qualified objects.
BEGIN;

DO $repair$
DECLARE
  r record;
  v_oid oid;
  v_definition text;
  v_old_predicate constant text := $old$coalesce((auth.jwt()->>'is_anonymous')::boolean,false)$old$;
  v_new_predicate constant text := $new$(auth.jwt()->>'is_anonymous') IS DISTINCT FROM 'false'$new$;
  v_old_path constant text := $oldpath$SET search_path TO 'public', 'pg_temp'$oldpath$;
  v_new_path constant text := $newpath$SET search_path TO ''$newpath$;
  v_owner oid;
  v_acl aclitem[];
  v_config text[];
  v_old_count integer;
  v_after_owner oid;
  v_after_acl aclitem[];
  v_after_config text[];
BEGIN
  FOR r IN
    SELECT signature
    FROM (VALUES
      ('public.create_indrive_bid_backend(uuid,uuid,text,text,numeric,text,text)'),
      ('public.create_indrive_request_backend(uuid,text,text,text,text,numeric,text,text,text)'),
      ('public.mnty_business_employee_list_scoped(character varying,uuid,character varying)'),
      ('public.mnty_business_employee_position_upsert(character varying,uuid,text,text,text,text,jsonb,boolean,boolean,character varying,uuid)'),
      ('public.mnty_platform_admin_list_audit(text)'),
      ('public.mnty_platform_admin_list_businesses(text)'),
      ('public.mnty_platform_admin_list_people(text)'),
      ('public.mnty_platform_admin_list_role_assignments()'),
      ('public.mnty_platform_admin_manage_business(uuid,text,jsonb,text)')
    ) AS required(signature)
  LOOP
    v_oid := pg_catalog.to_regprocedure(r.signature);
    IF v_oid IS NULL THEN
      RAISE EXCEPTION 'RC947_REQUIRED_FUNCTION_MISSING: %',r.signature;
    END IF;

    SELECT p.proowner,p.proacl,p.proconfig
      INTO v_owner,v_acl,v_config
    FROM pg_catalog.pg_proc p
    WHERE p.oid=v_oid AND p.prosecdef;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'RC947_FUNCTION_MUST_REMAIN_SECURITY_DEFINER: %',r.signature;
    END IF;

    IF NOT pg_catalog.has_function_privilege('authenticated',v_oid,'EXECUTE')
       OR pg_catalog.has_function_privilege('anon',v_oid,'EXECUTE')
       OR pg_catalog.has_function_privilege('service_role',v_oid,'EXECUTE') THEN
      RAISE EXCEPTION 'RC947_FUNCTION_ACL_CONTRACT_MISMATCH: %',r.signature;
    END IF;

    IF v_config IS NULL OR pg_catalog.cardinality(v_config) <> 1
       OR v_config[1] NOT IN ('search_path=""','search_path=public, pg_temp') THEN
      RAISE EXCEPTION 'RC947_UNEXPECTED_FUNCTION_CONFIGURATION: % config=%',r.signature,v_config;
    END IF;

    v_definition := pg_catalog.pg_get_functiondef(v_oid);
    v_old_count := (
      pg_catalog.length(v_definition)
      - pg_catalog.length(pg_catalog.replace(v_definition,v_old_predicate,''))
    ) / pg_catalog.length(v_old_predicate);

    IF v_old_count <> 1 THEN
      RAISE EXCEPTION 'RC947_EXPECTED_ONE_LEGACY_ANONYMOUS_PREDICATE: % count=%',r.signature,v_old_count;
    END IF;

    v_definition := pg_catalog.replace(v_definition,v_old_predicate,v_new_predicate);
    v_definition := pg_catalog.replace(v_definition,v_old_path,v_new_path);

    EXECUTE v_definition;

    SELECT p.proowner,p.proacl,p.proconfig
      INTO v_after_owner,v_after_acl,v_after_config
    FROM pg_catalog.pg_proc p
    WHERE p.oid=v_oid;

    IF v_after_owner IS DISTINCT FROM v_owner THEN
      RAISE EXCEPTION 'RC947_FUNCTION_OWNER_CHANGED: %',r.signature;
    END IF;
    IF v_after_acl IS DISTINCT FROM v_acl THEN
      RAISE EXCEPTION 'RC947_FUNCTION_ACL_CHANGED: %',r.signature;
    END IF;
    IF v_after_config IS DISTINCT FROM ARRAY['search_path=""'] THEN
      RAISE EXCEPTION 'RC947_FUNCTION_SEARCH_PATH_NOT_EMPTY: % config=%',r.signature,v_after_config;
    END IF;

    IF NOT EXISTS (
      SELECT 1 FROM pg_catalog.pg_proc p
      WHERE p.oid=v_oid AND p.prosecdef
        AND p.proconfig @> ARRAY['search_path=""']
        AND pg_catalog.pg_get_functiondef(p.oid) LIKE '%' || v_new_predicate || '%'
        AND pg_catalog.pg_get_functiondef(p.oid) NOT LIKE '%' || v_old_predicate || '%'
    ) THEN
      RAISE EXCEPTION 'RC947_STRICT_AUTH_OR_EMPTY_SEARCH_PATH_POSTCONDITION_FAILED: %',r.signature;
    END IF;

    IF NOT pg_catalog.has_function_privilege('authenticated',v_oid,'EXECUTE')
       OR pg_catalog.has_function_privilege('anon',v_oid,'EXECUTE')
       OR pg_catalog.has_function_privilege('service_role',v_oid,'EXECUTE') THEN
      RAISE EXCEPTION 'RC947_FUNCTION_ACL_CHANGED: %',r.signature;
    END IF;
  END LOOP;
END;
$repair$;

COMMIT;
