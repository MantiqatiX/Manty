-- Repair DEMO business bootstrap ordering.
-- The legal activation trigger requires an ACTIVE OWNER membership before a business
-- can become ACTIVE. Insert an INACTIVE business first, create the branch and owner,
-- then transition to ACTIVE so the existing legal gate remains authoritative.

BEGIN;

CREATE OR REPLACE FUNCTION public.demo_create_business_atomic(
  p_user_id uuid,
  p_name text,
  p_sector_code text,
  p_description text DEFAULT NULL::text,
  p_phone text DEFAULT NULL::text,
  p_city text DEFAULT NULL::text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_business_id uuid;
  v_branch_id text;
  v_tenant_id varchar := 'MNTY-PLATFORM';
  v_org_id varchar := 'MNTY-MAIN';
  v_front_sector text := upper(pg_catalog.trim(coalesce(p_sector_code,'')));
  v_backend_sector text;
  v_code varchar;
  v_branch_code varchar;
  v_provider_id uuid;
  v_slug varchar;
  v_name text := pg_catalog.trim(coalesce(p_name,''));
  v_city text := nullif(pg_catalog.trim(coalesce(p_city,'')),'');
BEGIN
  IF p_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM auth.users u WHERE u.id=p_user_id) THEN
    RAISE EXCEPTION 'DEMO_AUTH_USER_REQUIRED';
  END IF;
  IF pg_catalog.length(v_name)<2 OR pg_catalog.length(v_name)>100 THEN
    RAISE EXCEPTION 'DEMO_INVALID_BUSINESS_NAME';
  END IF;
  IF v_front_sector NOT IN ('FOOD','PHARMACY','DOCTOR','STORE') THEN
    RAISE EXCEPTION 'DEMO_SECTOR_NOT_ALLOWED';
  END IF;

  v_backend_sector := CASE v_front_sector
    WHEN 'DOCTOR' THEN 'HEALTH'
    WHEN 'STORE' THEN 'GROCERY'
    ELSE v_front_sector
  END;

  IF NOT EXISTS (
    SELECT 1 FROM public.business_sectors s
    WHERE s.code=v_backend_sector AND s.status='ACTIVE'
  ) THEN
    RAISE EXCEPTION 'DEMO_SECTOR_NOT_SEEDED';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id=v_tenant_id AND t.status='ACTIVE')
     OR NOT EXISTS (
       SELECT 1 FROM public.organizations o
       WHERE o.id=v_org_id AND o.tenant_id=v_tenant_id AND o.status='ACTIVE'
     ) THEN
    RAISE EXCEPTION 'DEMO_BASE_TENANT_NOT_READY';
  END IF;

  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_user_id::text, 90226));

  v_business_id := pg_catalog.gen_random_uuid();
  v_branch_id := pg_catalog.gen_random_uuid()::text;
  v_code := 'DEMO-' || pg_catalog.upper(pg_catalog.substr(pg_catalog.replace(pg_catalog.gen_random_uuid()::text,'-',''),1,14));
  v_branch_code := 'DMB-' || pg_catalog.upper(pg_catalog.substr(pg_catalog.replace(pg_catalog.gen_random_uuid()::text,'-',''),1,12));
  v_slug := 'demo-' || pg_catalog.substr(pg_catalog.replace(pg_catalog.gen_random_uuid()::text,'-',''),1,22);

  -- Do not trip trg_legal_business_activation before the owner row exists.
  -- The allowed business status set contains INACTIVE (not PENDING).
  INSERT INTO public.businesses(id,tenant_id,organization_id,name,code,status,settings)
  VALUES(
    v_business_id,v_tenant_id,v_org_id,v_name,v_code,'INACTIVE',
    pg_catalog.jsonb_build_object(
      'environment','DEMO','demo',true,'sector_code',v_front_sector,
      'backend_sector_code',v_backend_sector,'description',pg_catalog.left(coalesce(p_description,''),400),
      'phone',pg_catalog.left(coalesce(p_phone,''),30),'city',coalesce(v_city,''),
      'payments_enabled',false,'external_notifications_enabled',false
    )
  );

  INSERT INTO public.branches(id,tenant_id,organization_id,business_id,name,code,status,phone,address,settings)
  VALUES(
    v_branch_id,v_tenant_id,v_org_id,v_business_id,v_name || ' - الفرع الرئيسي',v_branch_code,'ACTIVE',
    nullif(pg_catalog.left(pg_catalog.trim(coalesce(p_phone,'')),30),''),
    v_city,pg_catalog.jsonb_build_object('environment','DEMO','demo',true,'payments_enabled',false)
  );

  INSERT INTO public.user_memberships(id,user_id,tenant_id,organization_id,business_id,branch_id,role,permissions,status)
  VALUES(
    pg_catalog.gen_random_uuid()::text,p_user_id,v_tenant_id,v_org_id,v_business_id,v_branch_id,'OWNER',
    '{"scope":"BUSINESS","demo":true}'::jsonb,'ACTIVE'
  );

  INSERT INTO public.marketing_provider_profiles(
    provider_kind,business_id,owner_user_id,name_ar,name_en,slug,description,
    specialties,service_areas,portfolio,status,is_verified,is_featured,ranking_weight,settings
  )
  VALUES(
    'PARTNER_COMPANY',v_business_id,p_user_id,v_name,v_name,v_slug,
    nullif(pg_catalog.left(pg_catalog.trim(coalesce(p_description,'')),400),''),
    pg_catalog.jsonb_build_array(v_front_sector),
    CASE WHEN v_city IS NULL THEN '[]'::jsonb ELSE pg_catalog.jsonb_build_array(v_city) END,
    '[]'::jsonb,'ACTIVE',false,false,0,
    pg_catalog.jsonb_build_object('environment','DEMO','demo',true,'sector_code',v_front_sector,'payments_enabled',false)
  )
  RETURNING id INTO v_provider_id;

  UPDATE public.businesses
  SET settings = coalesce(settings,'{}'::jsonb)
    || pg_catalog.jsonb_build_object('demo_provider_id',v_provider_id,'payments_enabled',false)
  WHERE id=v_business_id AND tenant_id=v_tenant_id AND status='INACTIVE';

  INSERT INTO public.catalog_business_settings(business_id,tenant_id,currency,delivery_fee,tax_inclusive,allow_discounts)
  VALUES(v_business_id,v_tenant_id,'EGP',0,false,false);

  -- The owner is now present. This transition deliberately executes the
  -- existing legal trigger; any future required consent must be accepted first.
  UPDATE public.businesses
  SET status='ACTIVE'
  WHERE id=v_business_id AND tenant_id=v_tenant_id AND status='INACTIVE';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'DEMO_BUSINESS_ACTIVATION_FAILED';
  END IF;

  RETURN pg_catalog.jsonb_build_object(
    'ok',true,'business_id',v_business_id,'branch_id',v_branch_id,'tenant_id',v_tenant_id,
    'organization_id',v_org_id,'provider_id',v_provider_id,'sector_code',v_front_sector,
    'backend_sector_code',v_backend_sector,'payments_enabled',false
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.demo_create_business_atomic(uuid,text,text,text,text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.demo_create_business_atomic(uuid,text,text,text,text,text) TO service_role;

COMMIT;
