-- RC116 write-boundary regression. Run after RC115 read-scope migration.
-- Disposable PostgreSQL 17 fixture only.

BEGIN;
SET ROLE authenticated;

DO $rc116$
DECLARE
  v_rows integer;
  v_rejected boolean;
  v_profile record;
BEGIN
  IF has_table_privilege('authenticated','public.marketing_provider_profiles','INSERT')
     OR has_table_privilege('authenticated','public.marketing_provider_profiles','DELETE')
     OR has_table_privilege('authenticated','public.marketing_provider_profiles','UPDATE') THEN
    RAISE EXCEPTION 'RC116_TABLE_WIDE_MUTATION_GRANT_REMAINS';
  END IF;

  IF NOT has_table_privilege('authenticated','public.marketing_provider_profiles','SELECT')
     OR NOT has_column_privilege('authenticated','public.marketing_provider_profiles','profile_image_path','UPDATE')
     OR NOT has_column_privilege('authenticated','public.marketing_provider_profiles','settings','UPDATE')
     OR NOT has_column_privilege('authenticated','public.marketing_provider_profiles','updated_at','UPDATE') THEN
    RAISE EXCEPTION 'RC116_OWNER_BRANDING_PRIVILEGES_MISSING';
  END IF;

  IF has_column_privilege('authenticated','public.marketing_provider_profiles','status','UPDATE')
     OR has_column_privilege('authenticated','public.marketing_provider_profiles','owner_user_id','UPDATE')
     OR has_column_privilege('authenticated','public.marketing_provider_profiles','business_id','UPDATE')
     OR has_column_privilege('authenticated','public.marketing_provider_profiles','is_verified','UPDATE')
     OR has_column_privilege('authenticated','public.marketing_provider_profiles','is_featured','UPDATE')
     OR has_column_privilege('authenticated','public.marketing_provider_profiles','ranking_weight','UPDATE') THEN
    RAISE EXCEPTION 'RC116_PROTECTED_PROFILE_COLUMN_UPDATE_GRANT_FOUND';
  END IF;

  PERFORM set_config('request.jwt.claim.sub','30000000-0000-4000-8000-000000000016',true);
  PERFORM set_config(
    'request.jwt.claims',
    '{"sub":"30000000-0000-4000-8000-000000000016","is_anonymous":false}',
    true
  );

  UPDATE public.marketing_provider_profiles
  SET profile_image_path='provider-a/brand/logo.webp',
      settings=jsonb_build_object('branding_test',true),
      updated_at=now()
  WHERE id='40000000-0000-4000-8000-000000000001';

  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows<>1 THEN
    RAISE EXCEPTION 'RC116_OWNER_BRANDING_UPDATE_DENIED';
  END IF;

  SELECT profile_image_path,settings INTO v_profile
  FROM public.marketing_provider_profiles
  WHERE id='40000000-0000-4000-8000-000000000001';
  IF v_profile.profile_image_path<>'provider-a/brand/logo.webp'
     OR v_profile.settings->>'branding_test'<>'true' THEN
    RAISE EXCEPTION 'RC116_OWNER_BRANDING_UPDATE_NOT_PERSISTED';
  END IF;

  v_rejected:=false;
  BEGIN
    UPDATE public.marketing_provider_profiles
    SET status='ACTIVE'
    WHERE id='40000000-0000-4000-8000-000000000001';
  EXCEPTION WHEN insufficient_privilege THEN
    v_rejected:=true;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC116_OWNER_CHANGED_APPROVAL_STATUS';
  END IF;

  v_rejected:=false;
  BEGIN
    UPDATE public.marketing_provider_profiles
    SET owner_user_id='30000000-0000-4000-8000-000000000011'
    WHERE id='40000000-0000-4000-8000-000000000001';
  EXCEPTION WHEN insufficient_privilege THEN
    v_rejected:=true;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC116_OWNER_CHANGED_PROFILE_OWNER';
  END IF;

  v_rejected:=false;
  BEGIN
    INSERT INTO public.marketing_provider_profiles(id,business_id,owner_user_id,name_ar,status)
    VALUES('40000000-0000-4000-8000-000000000099',
      '30000000-0000-4000-8000-000000000001',
      '30000000-0000-4000-8000-000000000016',
      'Unauthorized Insert','PENDING');
  EXCEPTION WHEN insufficient_privilege THEN
    v_rejected:=true;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC116_OWNER_CREATED_PROVIDER_PROFILE_DIRECTLY';
  END IF;

  v_rejected:=false;
  BEGIN
    DELETE FROM public.marketing_provider_profiles
    WHERE id='40000000-0000-4000-8000-000000000001';
  EXCEPTION WHEN insufficient_privilege THEN
    v_rejected:=true;
  END;
  IF NOT v_rejected THEN
    RAISE EXCEPTION 'RC116_OWNER_DELETED_PROVIDER_PROFILE';
  END IF;

  PERFORM set_config('request.jwt.claim.sub','30000000-0000-4000-8000-000000000011',true);
  PERFORM set_config(
    'request.jwt.claims',
    '{"sub":"30000000-0000-4000-8000-000000000011","is_anonymous":false}',
    true
  );
  UPDATE public.marketing_provider_profiles
  SET profile_image_path='manager-a/unauthorized.webp'
  WHERE id='40000000-0000-4000-8000-000000000001';
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows<>0 THEN
    RAISE EXCEPTION 'RC116_BUSINESS_MANAGER_CHANGED_OWNER_BRANDING';
  END IF;

  PERFORM set_config('request.jwt.claim.sub','30000000-0000-4000-8000-000000000016',true);
  PERFORM set_config(
    'request.jwt.claims',
    '{"sub":"30000000-0000-4000-8000-000000000016","is_anonymous":true}',
    true
  );
  UPDATE public.marketing_provider_profiles
  SET profile_image_path='anonymous/unauthorized.webp'
  WHERE id='40000000-0000-4000-8000-000000000001';
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows<>0 THEN
    RAISE EXCEPTION 'RC116_ANONYMOUS_AUTH_CHANGED_OWNER_BRANDING';
  END IF;
END;
$rc116$;

RESET ROLE;
ROLLBACK;
SELECT 'RC116 marketing provider scoped-write integration: PASS' AS result;
