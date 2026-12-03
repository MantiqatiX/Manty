-- RC935: require confirmed Auth identity for MantiGO RPCs and role assignment targets.
-- Depends on RC933 (registry-only platform root) and RC934 (pg_temp-last definer search paths).
BEGIN;

DO $preflight$
DECLARE
  v_required text[] := ARRAY[
    'public.accept_mantigo_bid_backend(uuid,text,text)',
    'public.confirm_mantigo_cash_payment_backend(uuid,text)',
    'public.create_mantigo_bid_backend(uuid,text,text,text,numeric,text,text,text,numeric,integer,text)',
    'public.create_mantigo_ride_backend(uuid,text,text,text,text,text,text,numeric,text)',
    'public.create_mantigo_ride_backend_v2(uuid,text,text,text,text,text,text,numeric,text,text,double precision,double precision,double precision,double precision)',
    'public.expire_stale_mantigo_rides_backend(uuid,integer)',
    'public.get_mantigo_admin_dashboard_backend(uuid)',
    'public.get_mantigo_admin_financial_report_backend(uuid,timestamp with time zone,timestamp with time zone)',
    'public.get_mantigo_captain_earnings_backend(uuid)',
    'public.list_mantigo_captain_rides_backend(uuid)',
    'public.list_mantigo_customer_rides_backend(uuid,text)',
    'public.list_open_mantigo_rides_backend(uuid)',
    'public.lock_mantigo_fare_backend(uuid,text)',
    'public.mantigo_rate_ride(text,integer,text)',
    'public.match_mantigo_ride_backend(uuid,text,integer)',
    'public.mnty_business_employee_upsert(character varying,uuid,uuid,text,text,text,uuid,text,jsonb,character varying,uuid)',
    'public.mnty_platform_admin_assign_custom_role(uuid,uuid,character varying,uuid,character varying,boolean,uuid)',
    'public.review_mantigo_captain_application(uuid,uuid,text,text,text,text,jsonb)',
    'public.set_mantigo_financial_config_backend(uuid,numeric,text)',
    'public.settle_mantigo_captain_backend(uuid,text,text)',
    'public.submit_mantigo_captain_application(uuid,text,text,text,jsonb)',
    'public.update_mantigo_captain_presence_backend(uuid,text,double precision,double precision)',
    'public.update_mantigo_trip_status_backend(uuid,text,text,text)',
    'public.claim_digital_page_payment_intent_backend(uuid,uuid,text,text)',
    'public.finalize_digital_page_payment_intent_backend(uuid,uuid,text,text)',
    'public.release_digital_page_payment_intent_claim_backend(uuid,uuid,text)',
    'public.submit_job_application_backend(uuid,uuid,text,text,text,text)',
    'public.upsert_catalog_item_backend(character varying,uuid,character varying,character varying,character varying,text,text,text,character varying,numeric,jsonb,uuid)',
    'public.upsert_catalog_price_backend(character varying,uuid,uuid,character varying,character varying,numeric,timestamp with time zone,timestamp with time zone)',
    'public.mnty_platform_admin_manage_membership(uuid,text,text)'
  ];
  v_found integer;
  v_owner oid;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p
    WHERE p.oid='public.is_platform_admin()'::pg_catalog.regprocedure
      AND p.prosecdef AND p.proconfig @> ARRAY['search_path=""']
  ) THEN
    RAISE EXCEPTION 'RC935_REQUIRES_RC933';
  END IF;

  IF EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p
    JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
    WHERE n.nspname='public' AND p.prosecdef
      AND p.proconfig @> ARRAY['search_path=public']
  ) THEN
    RAISE EXCEPTION 'RC935_REQUIRES_RC934';
  END IF;

  IF (
    SELECT count(*) FROM pg_catalog.pg_proc p
    JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
    WHERE n.nspname='public'
      AND p.prosecdef
      AND p.proname = ANY(ARRAY['accept_mantigo_bid_backend','confirm_mantigo_cash_payment_backend','create_mantigo_bid_backend','create_mantigo_ride_backend','create_mantigo_ride_backend_v2','expire_stale_mantigo_rides_backend','get_mantigo_admin_dashboard_backend','get_mantigo_admin_financial_report_backend','get_mantigo_captain_earnings_backend','list_mantigo_captain_rides_backend','list_mantigo_customer_rides_backend','list_open_mantigo_rides_backend','lock_mantigo_fare_backend','mantigo_rate_ride','match_mantigo_ride_backend','review_mantigo_captain_application','set_mantigo_financial_config_backend','settle_mantigo_captain_backend','submit_mantigo_captain_application','update_mantigo_captain_presence_backend','update_mantigo_trip_status_backend','claim_digital_page_payment_intent_backend','finalize_digital_page_payment_intent_backend','release_digital_page_payment_intent_claim_backend','submit_job_application_backend','assert_financial_membership','upsert_catalog_item_backend','upsert_catalog_price_backend'])
      AND p.proconfig @> ARRAY['search_path=public, pg_temp']
  )<>28 THEN
    RAISE EXCEPTION 'RC935_REQUIRES_RC934_CONFIRMED_AUTH_PATHS';
  END IF;

  SELECT p.proowner INTO v_owner
  FROM pg_catalog.pg_proc p
  WHERE p.oid='public.is_platform_admin()'::pg_catalog.regprocedure;

  SELECT count(*) INTO v_found
  FROM unnest(v_required) AS required(signature)
  JOIN pg_catalog.pg_proc p ON p.oid=pg_catalog.to_regprocedure(required.signature)
  WHERE p.prosecdef
    AND p.proowner=v_owner
    AND pg_catalog.has_function_privilege('authenticated',p.oid,'EXECUTE')
    AND NOT pg_catalog.has_function_privilege('anon',p.oid,'EXECUTE');

  IF v_found<>30 THEN
    RAISE EXCEPTION 'RC935_RPC_INVENTORY_OR_ACL_DRIFT: expected 30 confirmed-auth RPC targets, found %',v_found;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p
    WHERE p.oid='public.mnty_business_employee_upsert(character varying,uuid,uuid,text,text,text,uuid,text,jsonb,character varying,uuid)'::pg_catalog.regprocedure
      AND p.proconfig @> ARRAY['search_path=""']
  ) OR NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p
    WHERE p.oid='public.mnty_platform_admin_assign_custom_role(uuid,uuid,character varying,uuid,character varying,boolean,uuid)'::pg_catalog.regprocedure
      AND p.proconfig @> ARRAY['search_path=""']
  ) OR NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p
    WHERE p.oid='public.mnty_platform_admin_manage_membership(uuid,text,text)'::pg_catalog.regprocedure
      AND p.proconfig @> ARRAY['search_path=""']
  ) THEN
    RAISE EXCEPTION 'RC935_REQUIRES_EMPTY_SEARCH_PATH_ROLE_RPCS';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p
    WHERE p.oid='public.assert_financial_membership(character varying)'::pg_catalog.regprocedure
      AND p.prosecdef
      AND p.proowner=v_owner
      AND p.proconfig @> ARRAY['search_path=public, pg_temp']
      AND NOT pg_catalog.has_function_privilege('anon',p.oid,'EXECUTE')
  ) THEN
    RAISE EXCEPTION 'RC935_REQUIRES_HARDENED_FINANCIAL_MEMBERSHIP_HELPER';
  END IF;

  IF pg_catalog.to_regprocedure('public.mnty_require_confirmed_auth()') IS NOT NULL THEN
    RAISE EXCEPTION 'RC935_HELPER_ALREADY_EXISTS_OR_PARTIAL_APPLY';
  END IF;
END;
$preflight$;

CREATE OR REPLACE FUNCTION public.mnty_require_confirmed_auth()
RETURNS void
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path TO ''
AS $function$
BEGIN
  IF auth.uid() IS NULL
     OR (auth.jwt() ->> 'is_anonymous') IS DISTINCT FROM 'false' THEN
    RAISE EXCEPTION 'CONFIRMED_AUTH_REQUIRED';
  END IF;
END;
$function$;

REVOKE ALL ON FUNCTION public.mnty_require_confirmed_auth() FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.mnty_require_confirmed_auth() TO authenticated;

COMMENT ON FUNCTION public.mnty_require_confirmed_auth() IS
  'RC935: fail closed unless the request has a non-null Auth UID and an explicit is_anonymous=false JWT claim.';

CREATE OR REPLACE FUNCTION public.accept_mantigo_bid_backend(p_user_id uuid, p_ride_id text, p_bid_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_status text; v_customer uuid; v_captain uuid; v_price numeric; v_fin jsonb;
begin
  perform public.mnty_require_confirmed_auth();
 if p_user_id is null or p_user_id<>auth.uid() then raise exception 'USER_CONTEXT_MISMATCH'; end if;
 select r.status,r.customer_id,b.captain_id,b.offered_price into v_status,v_customer,v_captain,v_price
 from public.mantigo_rides r join public.mantigo_bids b on b.ride_id=r.id and b.id=p_bid_id
 where r.id=p_ride_id for update of r;
 if v_status is null then raise exception 'RIDE_OR_BID_NOT_FOUND'; end if;
 if v_customer<>p_user_id then raise exception 'CUSTOMER_REQUIRED'; end if;
 if v_status not in ('OPEN','OPEN_FOR_BIDS','MATCHING') then raise exception 'RIDE_NOT_OPEN'; end if;

 update public.mantigo_bids set status='REJECTED' where ride_id=p_ride_id and status='OFFERED' and id<>p_bid_id;
 update public.mantigo_bids set status='ACCEPTED' where id=p_bid_id and ride_id=p_ride_id;
 update public.mantigo_rides set accepted_bid_id=p_bid_id,status='ACCEPTED',updated_at=now() where id=p_ride_id;

 v_fin:=public.lock_mantigo_fare_backend(p_user_id,p_ride_id);

 insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
 values('AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_user_id,'MANTIGO_BID_ACCEPTED','MANTIGO_RIDE',p_ride_id,
   jsonb_build_object('status',v_status),jsonb_build_object('status','ACCEPTED','accepted_bid_id',p_bid_id,'captain_id',v_captain,'fare',v_fin),'SUCCESS');

 begin
   insert into public.notifications(id,tenant_id,user_id,type,title,body,entity_type,entity_id)
   values('NTF-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',v_captain,'MANTIGO_ACCEPTED',
     'تم قبول عرضك في MantiGO','تم قبول عرضك للرحلة بقيمة '||to_char(v_price,'FM999999990D00')||' ج.م','MANTIGO_RIDE',p_ride_id);
 exception when others then
   insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
   values('AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_user_id,'MANTIGO_NOTIFICATION_FAILED','MANTIGO_RIDE',p_ride_id,'{}'::jsonb,
     jsonb_build_object('notification_type','MANTIGO_ACCEPTED','error',sqlerrm),'PARTIAL');
 end;
 return jsonb_build_object('id',p_ride_id,'accepted_bid_id',p_bid_id,'status','ACCEPTED','financial',v_fin);
end
$function$;

CREATE OR REPLACE FUNCTION public.confirm_mantigo_cash_payment_backend(p_user_id uuid, p_ride_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_f public.mantigo_financial_ledger%rowtype; v_rate numeric; v_commission numeric; v_net numeric;
begin
  perform public.mnty_require_confirmed_auth();
  if p_user_id is null or p_user_id<>auth.uid() then raise exception 'USER_CONTEXT_MISMATCH'; end if;
  select * into v_f from public.mantigo_financial_ledger where ride_id=p_ride_id for update;
  if not found then raise exception 'FINANCIAL_RECORD_NOT_FOUND'; end if;
  if v_f.customer_id<>p_user_id then raise exception 'CUSTOMER_REQUIRED'; end if;
  if v_f.payment_status in ('PAID','CASH_CONFIRMED') then
    return jsonb_build_object('ride_id',p_ride_id,'payment_status',v_f.payment_status,'commission_rate',v_f.commission_rate,'commission_amount',v_f.commission_amount,'captain_net_amount',v_f.captain_net_amount,'idempotent',true);
  end if;
  if v_f.payment_status<>'REQUIRED' then raise exception 'INVALID_PAYMENT_STATE'; end if;
  select commission_rate into v_rate from public.mantigo_financial_config where id=true;
  if v_rate is null then raise exception 'MANTIGO_COMMISSION_NOT_CONFIGURED'; end if;
  v_commission:=round(v_f.gross_amount*v_rate/100,2); v_net:=round(v_f.gross_amount-v_commission,2);
  update public.mantigo_financial_ledger set payment_method='CASH',payment_status='CASH_CONFIRMED',commission_rate=v_rate,commission_amount=v_commission,captain_net_amount=v_net,settlement_status='READY',payment_reference='CASH-'||p_ride_id,payment_confirmed_at=now(),updated_at=now() where ride_id=p_ride_id;
  insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
  values('AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_user_id,'MANTIGO_CASH_PAYMENT_CONFIRMED','MANTIGO_FINANCIAL',v_f.id,jsonb_build_object('payment_status','REQUIRED'),jsonb_build_object('payment_status','CASH_CONFIRMED','commission_rate',v_rate,'commission_amount',v_commission,'captain_net_amount',v_net,'settlement_status','READY'),'SUCCESS');
  begin
    insert into public.notifications(id,tenant_id,user_id,type,title,body,entity_type,entity_id)
    values('NTF-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',v_f.captain_id,'MANTIGO_PAYMENT','تم تأكيد الدفع','تم تأكيد الدفع النقدي للرحلة ويمكن متابعة التنفيذ.','MANTIGO_RIDE',p_ride_id);
  exception when others then
    insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
    values('AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_user_id,'MANTIGO_NOTIFICATION_FAILED','MANTIGO_RIDE',p_ride_id,'{}'::jsonb,jsonb_build_object('notification_type','MANTIGO_PAYMENT','error',sqlerrm),'PARTIAL');
  end;
  return jsonb_build_object('ride_id',p_ride_id,'payment_status','CASH_CONFIRMED','commission_rate',v_rate,'commission_amount',v_commission,'captain_net_amount',v_net,'settlement_status','READY','idempotent',false);
end $function$;

CREATE OR REPLACE FUNCTION public.create_mantigo_bid_backend(p_user_id uuid, p_ride_id text, p_captain_name text, p_captain_phone text, p_captain_rating numeric, p_vehicle_category text, p_vehicle_model text, p_vehicle_plate text, p_offered_price numeric, p_eta_minutes integer, p_captain_message text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_id text:='BID-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,12));
  v_customer uuid; v_profile public.mantigo_captain_profiles%rowtype;
begin
  perform public.mnty_require_confirmed_auth();
  if p_user_id is null or p_user_id<>auth.uid() then raise exception 'USER_CONTEXT_MISMATCH'; end if;
  if p_offered_price is null or p_offered_price<=0 then raise exception 'PRICE_REQUIRED'; end if;
  if coalesce(p_eta_minutes,0)<0 then raise exception 'INVALID_ETA'; end if;

  select * into v_profile
  from public.mantigo_captain_profiles
  where captain_id=p_user_id
  for update;

  if not found then raise exception 'CAPTAIN_PROFILE_NOT_FOUND'; end if;
  if v_profile.status <> 'ACTIVE' then raise exception 'CAPTAIN_NOT_ACTIVE'; end if;
  if v_profile.verification_status <> 'VERIFIED' then raise exception 'CAPTAIN_NOT_VERIFIED'; end if;
  if v_profile.availability_status <> 'AVAILABLE' then raise exception 'CAPTAIN_NOT_AVAILABLE'; end if;
  if v_profile.vehicle_category is null or trim(v_profile.vehicle_category)='' then raise exception 'CAPTAIN_VEHICLE_NOT_CONFIGURED'; end if;

  select customer_id into v_customer
  from public.mantigo_rides
  where id=p_ride_id and status in ('OPEN','OPEN_FOR_BIDS')
    and vehicle_category = v_profile.vehicle_category
  for update;
  if v_customer is null then raise exception 'RIDE_NOT_OPEN_OR_VEHICLE_MISMATCH'; end if;
  if v_customer=p_user_id then raise exception 'CAPTAIN_CANNOT_BID_OWN_RIDE'; end if;

  insert into public.mantigo_bids(
    id,ride_id,captain_id,captain_name,captain_phone,captain_rating,
    vehicle_category,vehicle_model,vehicle_plate,offered_price,eta_minutes,captain_message,status
  ) values(
    v_id,p_ride_id,p_user_id,
    coalesce(nullif(trim(p_captain_name),''),'كابتن MantiGO'),
    coalesce(trim(p_captain_phone),''),
    greatest(0,coalesce(v_profile.rating,0)),
    v_profile.vehicle_category,
    coalesce(v_profile.vehicle_model,''),
    coalesce(v_profile.vehicle_plate,''),
    p_offered_price,greatest(0,coalesce(p_eta_minutes,0)),
    coalesce(trim(p_captain_message),''),'OFFERED'
  )
  on conflict (ride_id,captain_id) do update set
    captain_name=excluded.captain_name,captain_phone=excluded.captain_phone,
    captain_rating=excluded.captain_rating,vehicle_category=excluded.vehicle_category,
    vehicle_model=excluded.vehicle_model,vehicle_plate=excluded.vehicle_plate,
    offered_price=excluded.offered_price,eta_minutes=excluded.eta_minutes,
    captain_message=excluded.captain_message,status='OFFERED',created_at=now()
  returning id into v_id;

  update public.mantigo_rides set status=case when status='OPEN' then 'OPEN_FOR_BIDS' else status end,updated_at=now()
  where id=p_ride_id;

  insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
  values('AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_user_id,'MANTIGO_BID_CREATED','MANTIGO_BID',v_id,'{}'::jsonb,
    jsonb_build_object('ride_id',p_ride_id,'status','OFFERED','offered_price',p_offered_price,'vehicle_category',v_profile.vehicle_category),'SUCCESS');

  begin
    insert into public.notifications(id,tenant_id,user_id,type,title,body,entity_type,entity_id)
    values('NTF-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',v_customer,'MANTIGO_BID','عرض جديد على رحلتك MantiGO',
      'تم استلام عرض جديد بقيمة '||to_char(p_offered_price,'FM999999990D00')||' ج.م','MANTIGO_RIDE',p_ride_id);
  exception when others then
    insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
    values('AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_user_id,'MANTIGO_NOTIFICATION_FAILED','MANTIGO_RIDE',p_ride_id,'{}'::jsonb,
      jsonb_build_object('notification_type','MANTIGO_BID','error',sqlerrm),'PARTIAL');
  end;
  return jsonb_build_object('id',v_id,'status','OFFERED');
end
$function$;

CREATE OR REPLACE FUNCTION public.create_mantigo_ride_backend(p_user_id uuid, p_customer_name text, p_customer_phone text, p_vehicle_category text, p_ride_type text, p_pickup_location text, p_destination_location text, p_proposed_price numeric, p_note text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_id text:='RIDE-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,12));
begin
  perform public.mnty_require_confirmed_auth();
 if p_user_id is null or p_user_id<>auth.uid() then raise exception 'USER_CONTEXT_MISMATCH'; end if;
 if coalesce(trim(p_pickup_location),'')='' or coalesce(trim(p_destination_location),'')='' then raise exception 'ROUTE_REQUIRED'; end if;
 if p_proposed_price is null or p_proposed_price<=0 then raise exception 'PRICE_REQUIRED'; end if;
 insert into public.mantigo_rides(id,customer_id,customer_name,customer_phone,vehicle_category,ride_type,pickup_location,destination_location,proposed_price,note,status)
 values(v_id,p_user_id,coalesce(nullif(trim(p_customer_name),''),'عميل MantiGO'),coalesce(trim(p_customer_phone),''),trim(p_vehicle_category),trim(p_ride_type),trim(p_pickup_location),trim(p_destination_location),p_proposed_price,coalesce(p_note,''),'OPEN');
 insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
 values('AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_user_id,'MANTIGO_RIDE_CREATED','MANTIGO_RIDE',v_id,'{}'::jsonb,jsonb_build_object('status','OPEN','proposed_price',p_proposed_price),'SUCCESS');
 begin
   insert into public.notifications(id,tenant_id,user_id,type,title,body,entity_type,entity_id)
   values('NTF-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_user_id,'MANTIGO_CREATED','تم إنشاء طلب الرحلة','تم إنشاء طلب رحلتك بنجاح.','MANTIGO_RIDE',v_id);
 exception when others then
   insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
   values('AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_user_id,'MANTIGO_NOTIFICATION_FAILED','MANTIGO_RIDE',v_id,'{}'::jsonb,jsonb_build_object('notification_type','MANTIGO_CREATED','error',sqlerrm),'PARTIAL');
 end;
 return jsonb_build_object('id',v_id,'status','OPEN');
end $function$;

CREATE OR REPLACE FUNCTION public.create_mantigo_ride_backend_v2(p_user_id uuid, p_customer_name text, p_customer_phone text, p_vehicle_category text, p_ride_type text, p_pickup_location text, p_destination_location text, p_proposed_price numeric, p_note text, p_idempotency_key text, p_pickup_lat double precision DEFAULT NULL::double precision, p_pickup_lon double precision DEFAULT NULL::double precision, p_destination_lat double precision DEFAULT NULL::double precision, p_destination_lon double precision DEFAULT NULL::double precision)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_existing public.mantigo_rides%rowtype;
  v_id text:='RIDE-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,12));
begin
  perform public.mnty_require_confirmed_auth();
  if p_user_id is null or p_user_id<>auth.uid() then raise exception 'USER_CONTEXT_MISMATCH'; end if;
  if coalesce(trim(p_idempotency_key),'')='' then raise exception 'IDEMPOTENCY_KEY_REQUIRED'; end if;
  if coalesce(trim(p_pickup_location),'')='' or coalesce(trim(p_destination_location),'')='' then raise exception 'ROUTE_REQUIRED'; end if;
  if p_proposed_price is null or p_proposed_price<=0 then raise exception 'PRICE_REQUIRED'; end if;
  if (p_pickup_lat is not null and (p_pickup_lat < -90 or p_pickup_lat > 90))
     or (p_pickup_lon is not null and (p_pickup_lon < -180 or p_pickup_lon > 180))
     or (p_destination_lat is not null and (p_destination_lat < -90 or p_destination_lat > 90))
     or (p_destination_lon is not null and (p_destination_lon < -180 or p_destination_lon > 180))
  then raise exception 'INVALID_COORDINATES'; end if;

  select * into v_existing
  from public.mantigo_rides
  where customer_id=p_user_id and idempotency_key=trim(p_idempotency_key)
  limit 1;

  if found then
    return jsonb_build_object('id',v_existing.id,'status',v_existing.status,'idempotent_replay',true);
  end if;

  insert into public.mantigo_rides(
    id,customer_id,customer_name,customer_phone,vehicle_category,ride_type,
    pickup_location,destination_location,proposed_price,note,status,
    idempotency_key,pickup_lat,pickup_lon,destination_lat,destination_lon
  ) values (
    v_id,p_user_id,coalesce(nullif(trim(p_customer_name),''),'عميل MantiGO'),
    coalesce(trim(p_customer_phone),''),trim(p_vehicle_category),trim(p_ride_type),
    trim(p_pickup_location),trim(p_destination_location),p_proposed_price,coalesce(p_note,''),
    'OPEN',trim(p_idempotency_key),p_pickup_lat,p_pickup_lon,p_destination_lat,p_destination_lon
  )
  on conflict (customer_id,idempotency_key) where idempotency_key is not null do nothing;

  select * into v_existing from public.mantigo_rides
  where customer_id=p_user_id and idempotency_key=trim(p_idempotency_key)
  limit 1;

  if v_existing.id<>v_id then
    return jsonb_build_object('id',v_existing.id,'status',v_existing.status,'idempotent_replay',true);
  end if;

  insert into public.audit_logs(
    id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result
  ) values(
    'AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_user_id,
    'MANTIGO_RIDE_CREATED','MANTIGO_RIDE',v_id,'{}'::jsonb,
    jsonb_build_object('status','OPEN','proposed_price',p_proposed_price,'idempotency_key',trim(p_idempotency_key)),
    'SUCCESS'
  );

  return jsonb_build_object('id',v_id,'status','OPEN','idempotent_replay',false);
end $function$;

CREATE OR REPLACE FUNCTION public.expire_stale_mantigo_rides_backend(p_admin_user_id uuid, p_age_minutes integer DEFAULT 30)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_count integer:=0; v_ride record;
begin
  perform public.mnty_require_confirmed_auth();
 if p_admin_user_id is null or p_admin_user_id<>auth.uid() then raise exception 'USER_CONTEXT_MISMATCH'; end if;
 if not exists(select 1 from public.user_memberships where user_id=p_admin_user_id and status='ACTIVE' and upper(role) in ('ADMIN','SUPER_ADMIN','OWNER','BUSINESS_OWNER','MANAGER','OPERATIONS','OPERATIONS_MANAGER')) then raise exception 'OPERATIONS_ROLE_REQUIRED'; end if;
 if p_age_minutes is null or p_age_minutes<1 or p_age_minutes>10080 then raise exception 'INVALID_EXPIRATION_WINDOW'; end if;
 for v_ride in
   select id,customer_id,status,updated_at from public.mantigo_rides
   where status in ('OPEN','OPEN_FOR_BIDS') and updated_at < now() - make_interval(mins=>p_age_minutes)
   for update skip locked
 loop
   update public.mantigo_rides set status='EXPIRED',updated_at=now() where id=v_ride.id and status=v_ride.status;
   if found then
     v_count:=v_count+1;
     insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
     values('AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_admin_user_id,'MANTIGO_RIDE_EXPIRED','MANTIGO_RIDE',v_ride.id,jsonb_build_object('status',v_ride.status,'updated_at',v_ride.updated_at),jsonb_build_object('status','EXPIRED','reason','STALE_REQUEST'), 'SUCCESS');
     begin
       insert into public.notifications(id,tenant_id,user_id,type,title,body,entity_type,entity_id)
       values('NTF-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',v_ride.customer_id,'MANTIGO_EXPIRED','انتهى طلب الرحلة','انتهت مدة طلب الرحلة لعدم اكتمال المطابقة. يمكنك إنشاء طلب جديد.','MANTIGO_RIDE',v_ride.id);
     exception when others then
       insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
       values('AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_admin_user_id,'MANTIGO_NOTIFICATION_FAILED','MANTIGO_RIDE',v_ride.id,'{}'::jsonb,jsonb_build_object('notification_type','MANTIGO_EXPIRED','error',sqlerrm),'PARTIAL');
     end;
   end if;
 end loop;
 return jsonb_build_object('expired_count',v_count,'age_minutes',p_age_minutes);
end $function$;

CREATE OR REPLACE FUNCTION public.get_mantigo_admin_dashboard_backend(p_admin_user_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_user uuid:=auth.uid(); v_result jsonb;
begin
  perform public.mnty_require_confirmed_auth();
 if v_user is null or p_admin_user_id is null or v_user<>p_admin_user_id then raise exception 'USER_CONTEXT_MISMATCH'; end if;
 if not exists(select 1 from public.user_memberships where user_id=v_user and status='ACTIVE' and upper(role) in ('ADMIN','SUPER_ADMIN','OWNER','BUSINESS_OWNER','MANAGER','OPERATIONS','OPERATIONS_MANAGER')) then raise exception 'OPERATIONS_ROLE_REQUIRED'; end if;
 select jsonb_build_object(
  'rides_total',count(*),
  'open_requests',count(*) filter(where status in('OPEN','OPEN_FOR_BIDS','MATCHING')),
  'accepted',count(*) filter(where status='ACCEPTED'),
  'arrived',count(*) filter(where status='ARRIVED'),
  'started',count(*) filter(where status='STARTED'),
  'in_progress',count(*) filter(where status='IN_PROGRESS'),
  'completed',count(*) filter(where status='COMPLETED'),
  'cancelled',count(*) filter(where status='CANCELLED'),
  'failed',count(*) filter(where status='FAILED'),
  'show_no',count(*) filter(where status='SHOW_NO'),
  'expired',count(*) filter(where status='EXPIRED'),
  'revenue',coalesce((select sum(gross_amount) from public.mantigo_financial_ledger),0),
  'commission',coalesce((select sum(commission_amount) from public.mantigo_financial_ledger),0),
  'captain_earnings',coalesce((select sum(captain_net_amount) from public.mantigo_financial_ledger),0),
  'paid',coalesce((select sum(gross_amount) from public.mantigo_financial_ledger where payment_status in('PAID','CASH_CONFIRMED')),0),
  'unsettled',coalesce((select sum(captain_net_amount) from public.mantigo_financial_ledger where settlement_status in('READY','HELD')),0)
 ) into v_result from public.mantigo_rides;
 return v_result;
end $function$;

CREATE OR REPLACE FUNCTION public.get_mantigo_admin_financial_report_backend(p_admin_user_id uuid, p_from timestamp with time zone DEFAULT NULL::timestamp with time zone, p_to timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_auth uuid:=auth.uid();
  v_from timestamptz:=coalesce(p_from,'epoch'::timestamptz);
  v_to timestamptz:=coalesce(p_to,'infinity'::timestamptz);
  v_role text;
  v_ledger jsonb;
begin
  perform public.mnty_require_confirmed_auth();
  if v_auth is null or v_auth<>p_admin_user_id then raise exception 'AUTH_REQUIRED'; end if;
  select upper(role) into v_role from public.user_memberships
   where user_id=v_auth and status='ACTIVE'
   order by case when upper(role) in ('SUPER_ADMIN','OWNER','BUSINESS_OWNER','ADMIN','OPERATIONS','OPERATIONS_MANAGER') then 0 else 1 end, id
   limit 1;
  if v_role is null or v_role not in ('SUPER_ADMIN','OWNER','BUSINESS_OWNER','ADMIN','OPERATIONS','OPERATIONS_MANAGER') then
    raise exception 'ADMIN_ROLE_REQUIRED';
  end if;

  select jsonb_build_object(
    'ledger_count',count(*),
    'gross',coalesce(sum(l.amount),0),
    'commission',coalesce(sum(l.commission_amount),0),
    'captain_amount',coalesce(sum(l.captain_amount),0),
    'paid_count',count(*) filter(where l.payment_status in ('PAID','CASH_CONFIRMED')),
    'paid_amount',coalesce(sum(l.amount) filter(where l.payment_status in ('PAID','CASH_CONFIRMED')),0),
    'settled_count',count(*) filter(where l.settlement_status='SETTLED'),
    'settled_amount',coalesce(sum(l.captain_amount) filter(where l.settlement_status='SETTLED'),0),
    'unsettled_count',count(*) filter(where l.settlement_status is distinct from 'SETTLED'),
    'unsettled_amount',coalesce(sum(l.captain_amount) filter(where l.settlement_status is distinct from 'SETTLED'),0),
    'from',v_from,'to',v_to
  ) into v_ledger
  from public.mantigo_financial_ledger l
  where l.created_at>=v_from and l.created_at<v_to;

  return v_ledger;
end;
$function$;

CREATE OR REPLACE FUNCTION public.get_mantigo_captain_earnings_backend(p_user_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_auth uuid := auth.uid();
  v_total bigint;
  v_completed bigint;
  v_cancelled bigint;
  v_failed bigint;
  v_gross numeric := 0;
  v_commission numeric := 0;
  v_net numeric := 0;
  v_settled numeric := 0;
  v_unsettled numeric := 0;
  v_paid bigint := 0;
begin
  perform public.mnty_require_confirmed_auth();
  if v_auth is null or v_auth <> p_user_id then
    raise exception 'AUTH_REQUIRED';
  end if;
  if not exists (
    select 1 from public.mantigo_captain_profiles
    where captain_id=p_user_id
  ) then
    raise exception 'CAPTAIN_PROFILE_REQUIRED';
  end if;

  select count(*) into v_total
  from public.mantigo_rides r
  where exists (
    select 1 from public.mantigo_bids b
    where b.ride_id=r.id and b.captain_id=p_user_id and b.status='ACCEPTED'
  );

  select count(*) into v_completed
  from public.mantigo_rides r
  where r.status='COMPLETED' and exists (
    select 1 from public.mantigo_bids b
    where b.ride_id=r.id and b.captain_id=p_user_id and b.status='ACCEPTED'
  );

  select count(*) into v_cancelled
  from public.mantigo_rides r
  where r.status='CANCELLED' and exists (
    select 1 from public.mantigo_bids b
    where b.ride_id=r.id and b.captain_id=p_user_id and b.status='ACCEPTED'
  );

  select count(*) into v_failed
  from public.mantigo_rides r
  where r.status in ('FAILED','SHOW_NO') and exists (
    select 1 from public.mantigo_bids b
    where b.ride_id=r.id and b.captain_id=p_user_id and b.status='ACCEPTED'
  );

  select coalesce(sum(l.amount),0),
         coalesce(sum(l.commission_amount),0),
         coalesce(sum(l.captain_amount),0),
         coalesce(sum(case when l.settlement_status='SETTLED' then l.captain_amount else 0 end),0),
         coalesce(sum(case when l.settlement_status is distinct from 'SETTLED' then l.captain_amount else 0 end),0),
         count(*) filter (where l.payment_status in ('PAID','CASH_CONFIRMED'))
  into v_gross,v_commission,v_net,v_settled,v_unsettled,v_paid
  from public.mantigo_financial_ledger l
  where l.captain_id=p_user_id;

  return jsonb_build_object(
    'rides_total',v_total,'completed',v_completed,'cancelled',v_cancelled,'failed',v_failed,
    'gross',v_gross,'commission',v_commission,'net',v_net,'settled',v_settled,
    'unsettled',v_unsettled,'paid_rides',v_paid
  );
end;
$function$;

CREATE OR REPLACE FUNCTION public.list_mantigo_captain_rides_backend(p_user_id uuid)
 RETURNS TABLE(id text, customer_name text, vehicle_category text, ride_type text, pickup_location text, destination_location text, proposed_price numeric, accepted_bid_id text, status text, updated_at timestamp with time zone)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  perform public.mnty_require_confirmed_auth();
 if p_user_id is null or p_user_id<>auth.uid() then raise exception 'USER_CONTEXT_MISMATCH'; end if;
 return query
 select r.id,r.customer_name,r.vehicle_category,r.ride_type,
        r.pickup_location,r.destination_location,r.proposed_price,r.accepted_bid_id,r.status,r.updated_at
 from public.mantigo_rides r
 join public.mantigo_bids b on b.ride_id=r.id and b.captain_id=p_user_id and b.status='ACCEPTED'
 order by r.updated_at desc
 limit 100;
end $function$;

CREATE OR REPLACE FUNCTION public.list_mantigo_customer_rides_backend(p_user_id uuid, p_ride_id text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_user uuid := auth.uid();
  v_result jsonb;
begin
  perform public.mnty_require_confirmed_auth();
  if v_user is null or p_user_id is null or v_user <> p_user_id then
    raise exception 'UNAUTHORIZED';
  end if;

  select coalesce(jsonb_agg(
    jsonb_build_object(
      'ride', to_jsonb(r),
      'bids', coalesce((
        select jsonb_agg(to_jsonb(b) order by b.created_at asc)
        from public.mantigo_bids b
        where b.ride_id = r.id
      ), '[]'::jsonb),
      'financial', (
        select to_jsonb(f)
        from public.mantigo_financial_ledger f
        where f.ride_id = r.id
      ),
      'rating', (
        select to_jsonb(rt)
        from public.mantigo_ride_ratings rt
        where rt.ride_id = r.id and rt.customer_id = v_user
        limit 1
      )
    )
    order by r.created_at desc
  ), '[]'::jsonb)
  into v_result
  from public.mantigo_rides r
  where r.customer_id = v_user
    and (p_ride_id is null or r.id = p_ride_id);

  return v_result;
end;
$function$;

CREATE OR REPLACE FUNCTION public.list_open_mantigo_rides_backend(p_user_id uuid)
 RETURNS TABLE(id text, customer_name text, vehicle_category text, ride_type text, pickup_location text, destination_location text, proposed_price numeric, note text, status text, created_at timestamp with time zone, bid_count bigint)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  perform public.mnty_require_confirmed_auth();
 if p_user_id is null or p_user_id<>auth.uid() then raise exception 'USER_CONTEXT_MISMATCH'; end if;
 return query
 select r.id,r.customer_name,r.vehicle_category,r.ride_type,
        r.pickup_location,r.destination_location,r.proposed_price,r.note,r.status,r.created_at,
        count(b.id)::bigint
 from public.mantigo_rides r
 left join public.mantigo_bids b on b.ride_id=r.id and b.status='OFFERED'
 where r.status in ('OPEN','OPEN_FOR_BIDS') and r.customer_id<>p_user_id
 group by r.id
 order by r.created_at desc
 limit 100;
end $function$;

CREATE OR REPLACE FUNCTION public.lock_mantigo_fare_backend(p_user_id uuid, p_ride_id text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_customer uuid; v_captain uuid; v_amount numeric; v_status text; v_bid text;
  v_id text; v_key text;
  v_existing public.mantigo_financial_ledger%rowtype;
begin
  perform public.mnty_require_confirmed_auth();
  if p_user_id is null or p_user_id<>auth.uid() then raise exception 'USER_CONTEXT_MISMATCH'; end if;

  select r.customer_id,r.status,r.accepted_bid_id,b.captain_id,b.offered_price
    into v_customer,v_status,v_bid,v_captain,v_amount
  from public.mantigo_rides r
  join public.mantigo_bids b on b.id=r.accepted_bid_id
  where r.id=p_ride_id
  for update of r;

  if v_customer is null then raise exception 'RIDE_OR_ACCEPTED_BID_NOT_FOUND'; end if;
  if p_user_id<>v_customer then raise exception 'CUSTOMER_REQUIRED'; end if;
  if v_status<>'ACCEPTED' then raise exception 'RIDE_MUST_BE_ACCEPTED'; end if;
  if v_amount is null or v_amount<=0 then raise exception 'INVALID_FARE'; end if;

  select * into v_existing from public.mantigo_financial_ledger where ride_id=p_ride_id for update;
  if found then
    return jsonb_build_object('id',v_existing.id,'ride_id',p_ride_id,'gross_amount',v_existing.gross_amount,
      'payment_status',v_existing.payment_status,'settlement_status',v_existing.settlement_status,'idempotent',true);
  end if;

  v_id:='MGO-FIN-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,16));
  v_key:='MGO-FARE-'||p_ride_id;

  insert into public.mantigo_financial_ledger(
    id,ride_id,customer_id,captain_id,gross_amount,commission_amount,captain_net_amount,
    payment_status,settlement_status,idempotency_key,metadata
  ) values (
    v_id,p_ride_id,v_customer,v_captain,v_amount,0,v_amount,
    'REQUIRED','NOT_READY',v_key,
    jsonb_build_object('fare_locked',true,'accepted_bid_id',v_bid,'source','MANTIGO_ACCEPT')
  );

  insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
  values('AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_user_id,
    'MANTIGO_FARE_LOCKED','MANTIGO_FINANCIAL',v_id,'{}'::jsonb,
    jsonb_build_object('ride_id',p_ride_id,'gross_amount',v_amount,'payment_status','REQUIRED'),'SUCCESS');

  return jsonb_build_object('id',v_id,'ride_id',p_ride_id,'gross_amount',v_amount,
    'payment_status','REQUIRED','settlement_status','NOT_READY','idempotent',false);
end
$function$;

CREATE OR REPLACE FUNCTION public.mantigo_rate_ride(p_ride_id text, p_rating integer, p_comment text DEFAULT ''::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_uid uuid:=auth.uid(); v_captain uuid; v_rating_id uuid;
begin
  perform public.mnty_require_confirmed_auth();
  if v_uid is null then raise exception 'UNAUTHENTICATED'; end if;
  if p_rating not between 1 and 5 then raise exception 'INVALID_RATING'; end if;
  select b.captain_id into v_captain from public.mantigo_rides r join public.mantigo_bids b on b.id=r.accepted_bid_id where r.id=p_ride_id and r.customer_id=v_uid and r.status='COMPLETED';
  if v_captain is null then raise exception 'RIDE_NOT_COMPLETED_OR_NOT_OWNER'; end if;
  insert into public.mantigo_ride_ratings(ride_id,customer_id,captain_id,rating,comment)
  values(p_ride_id,v_uid,v_captain,p_rating,coalesce(p_comment,''))
  on conflict (ride_id,customer_id) do update set rating=excluded.rating,comment=excluded.comment
  returning id into v_rating_id;
  insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
  values('AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',v_uid,'MANTIGO_RIDE_RATED','MANTIGO_RIDE',p_ride_id,'{}'::jsonb,jsonb_build_object('rating',p_rating,'comment',coalesce(p_comment,'')),'SUCCESS');
  begin
    insert into public.notifications(id,tenant_id,user_id,type,title,body,entity_type,entity_id)
    values('NTF-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',v_captain,'MANTIGO_RATING','تقييم جديد','تم استلام تقييم جديد لرحلتك على MantiGO.','MANTIGO_RIDE',p_ride_id);
  exception when others then
    insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
    values('AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',v_uid,'MANTIGO_NOTIFICATION_FAILED','MANTIGO_RIDE',p_ride_id,'{}'::jsonb,jsonb_build_object('notification_type','MANTIGO_RATING','error',sqlerrm),'PARTIAL');
  end;
  return v_rating_id;
end $function$;

CREATE OR REPLACE FUNCTION public.match_mantigo_ride_backend(p_user_id uuid, p_ride_id text, p_limit integer DEFAULT 10)
 RETURNS TABLE(captain_id uuid, vehicle_category text, vehicle_model text, rating numeric, completed_rides integer, distance_km numeric, match_score numeric)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_customer uuid;
  v_category text;
  v_lat double precision;
  v_lon double precision;
  v_status text;
begin
  perform public.mnty_require_confirmed_auth();
  if p_user_id is null or p_user_id<>auth.uid() then raise exception 'USER_CONTEXT_MISMATCH'; end if;
  if p_limit is null or p_limit<1 or p_limit>50 then raise exception 'INVALID_LIMIT'; end if;

  select r.customer_id,r.vehicle_category,r.pickup_lat,r.pickup_lon,r.status
    into v_customer,v_category,v_lat,v_lon,v_status
  from public.mantigo_rides r
  where r.id=p_ride_id
  for update;

  if v_customer is null then raise exception 'RIDE_NOT_FOUND'; end if;
  if v_customer<>p_user_id then raise exception 'RIDE_OWNER_REQUIRED'; end if;
  if v_status not in ('OPEN','OPEN_FOR_BIDS','MATCHING') then raise exception 'RIDE_NOT_MATCHABLE'; end if;

  return query
  with candidates as (
    select
      c.captain_id,c.vehicle_category,c.vehicle_model,c.rating,c.completed_rides,
      case when v_lat is not null and v_lon is not null and c.current_lat is not null and c.current_lon is not null
        then 6371.0 * 2 * asin(sqrt(
          power(sin(radians(c.current_lat-v_lat)/2),2) +
          cos(radians(v_lat))*cos(radians(c.current_lat))*power(sin(radians(c.current_lon-v_lon)/2),2)
        ))
        else null end as distance_km,
      c.acceptance_rate,c.cancellation_rate,c.last_seen_at
    from public.mantigo_captain_profiles c
    where c.status='ACTIVE'
      and c.verification_status='VERIFIED'
      and c.availability_status='AVAILABLE'
      and c.vehicle_category=v_category
      and c.captain_id<>v_customer
  )
  select
    captain_id,vehicle_category,vehicle_model,rating,completed_rides,
    round(distance_km::numeric,2),
    round((
      least(rating/5.0,1)*35
      + least(completed_rides/100.0,1)*20
      + least(acceptance_rate/100.0,1)*15
      + greatest(0,1-least(cancellation_rate/100.0,1))*15
      + case
          when distance_km is null then 5
          when distance_km<=2 then 15
          when distance_km<=5 then 10
          when distance_km<=10 then 5
          else 0
        end
    )::numeric,2) as match_score
  from candidates
  where distance_km is null or distance_km<=50
  order by match_score desc, distance_km nulls last, last_seen_at desc nulls last
  limit p_limit;
end $function$;

CREATE OR REPLACE FUNCTION public.mnty_business_employee_upsert(p_tenant_id character varying, p_business_id uuid, p_job_position_id uuid, p_full_name text, p_email text, p_phone text DEFAULT ''::text, p_user_id uuid DEFAULT NULL::uuid, p_status text DEFAULT 'INVITED'::text, p_permission_overrides jsonb DEFAULT '{}'::jsonb, p_branch_id character varying DEFAULT NULL::character varying, p_employee_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_actor uuid := auth.uid();
  v_employee public.business_employees%rowtype;
  v_position public.business_job_positions%rowtype;
  v_old jsonb := '{}'::jsonb;
  v_user_id uuid;
  v_previous_user_id uuid;
  v_org_id public.businesses.organization_id%type;
  v_membership_id text;
  v_effective_permissions jsonb;
  v_permission text := case when p_employee_id is null then 'EMPLOYEES.CREATE' else 'EMPLOYEES.UPDATE' end;
begin
  if v_actor is null or coalesce((auth.jwt()->>'is_anonymous')::boolean,false) then raise exception 'AUTH_REQUIRED'; end if;
  if not exists (
    select 1 from public.user_memberships m
    where m.user_id=v_actor and m.tenant_id=p_tenant_id and m.status='ACTIVE'
       and (
         (m.business_id=p_business_id and upper(m.role) in ('OWNER','BUSINESS_OWNER','ADMIN')
           and (m.branch_id is null or m.branch_id=p_branch_id))
         or (m.business_id is null and m.branch_id is null and upper(m.role) in ('OWNER','ADMIN'))
       )
  ) and not public.mnty_platform_has_permission(v_permission,p_tenant_id,p_business_id,p_branch_id)
    and not public.mnty_platform_has_permission('EMPLOYEES.MANAGE',p_tenant_id,p_business_id,p_branch_id) then
    raise exception 'BUSINESS_HR_FORBIDDEN';
  end if;
  if not exists(select 1 from public.businesses b where b.id=p_business_id and b.tenant_id=p_tenant_id) then raise exception 'BUSINESS_TENANT_MISMATCH'; end if;
  select * into v_position from public.business_job_positions p
    where p.id=p_job_position_id and p.tenant_id=p_tenant_id and p.business_id=p_business_id and p.is_active and (p_branch_id is null or p.branch_id=p_branch_id);
  if not found then raise exception 'ACTIVE_POSITION_REQUIRED'; end if;
  if not public.mnty_business_employee_permissions_subset(coalesce(p_permission_overrides,'{}'::jsonb),coalesce(v_position.permission_template,'{}'::jsonb)) then
    raise exception 'EMPLOYEE_PERMISSION_ESCALATION';
  end if;
  if p_branch_id is not null and not exists(select 1 from public.branches br where br.id=p_branch_id and br.tenant_id=p_tenant_id and br.business_id=p_business_id) then raise exception 'BRANCH_BUSINESS_MISMATCH'; end if;
  if nullif(trim(p_full_name),'') is null or position('@' in coalesce(p_email,''))<2
    or jsonb_typeof(coalesce(p_permission_overrides,'{}'::jsonb))<>'object'
    or p_status not in ('INVITED','ACTIVE','SUSPENDED','ENDED') then raise exception 'INVALID_EMPLOYEE'; end if;

  select u.id into v_user_id from auth.users u where lower(u.email)=lower(trim(p_email)) and u.is_anonymous is false and u.email_confirmed_at is not null limit 1;
  if p_user_id is not null then
    if not exists(select 1 from auth.users u where u.id=p_user_id and lower(u.email)=lower(trim(p_email)) and u.is_anonymous is false and u.email_confirmed_at is not null) then raise exception 'AUTH_USER_EMAIL_MISMATCH_OR_UNCONFIRMED'; end if;
    v_user_id:=p_user_id;
  end if;
  if p_status='ACTIVE' and v_user_id is null then raise exception 'ACTIVE_EMPLOYEE_REQUIRES_CONFIRMED_AUTH_USER'; end if;
  if p_employee_id is null then
    insert into public.business_employees
      (tenant_id,business_id,branch_id,user_id,job_position_id,full_name,email,phone,status,permission_overrides,hired_at,created_by,updated_by)
    values
      (p_tenant_id,p_business_id,p_branch_id,v_user_id,p_job_position_id,trim(p_full_name),lower(trim(p_email)),coalesce(p_phone,''),p_status,coalesce(p_permission_overrides,'{}'::jsonb),case when p_status='ACTIVE' then current_date else null end,v_actor,v_actor)
    returning * into v_employee;
  else
    select * into v_employee from public.business_employees where id=p_employee_id and tenant_id=p_tenant_id and business_id=p_business_id and (p_branch_id is null or branch_id=p_branch_id) for update;
    if not found then raise exception 'EMPLOYEE_NOT_FOUND'; end if;
    v_old:=jsonb_build_object('user_id',v_employee.user_id,'job_position_id',v_employee.job_position_id,'status',v_employee.status,'permission_overrides',v_employee.permission_overrides);
    v_previous_user_id:=v_employee.user_id;
    update public.business_employees set branch_id=p_branch_id,user_id=v_user_id,job_position_id=p_job_position_id,full_name=trim(p_full_name),email=lower(trim(p_email)),phone=coalesce(p_phone,''),status=p_status,permission_overrides=coalesce(p_permission_overrides,'{}'::jsonb),
      hired_at=case when p_status='ACTIVE' then coalesce(hired_at,current_date) else hired_at end,
      ended_at=case when p_status='ENDED' then coalesce(ended_at,current_date) else null end,
      updated_by=v_actor,updated_at=now()
    where id=p_employee_id returning * into v_employee;
  end if;

  -- Revoke the old employee membership before linking a changed email/identity.
  if v_previous_user_id is not null and v_previous_user_id is distinct from v_employee.user_id then
    update public.user_memberships
      set status='INACTIVE'
      where id='MNTY-EMPLOYEE-'||replace(v_employee.id::text,'-','')
        and user_id=v_previous_user_id and tenant_id=p_tenant_id and business_id=p_business_id
        and upper(role)='EMPLOYEE';
  end if;

  if v_employee.user_id is not null then
    select b.organization_id into v_org_id from public.businesses b where b.id=p_business_id and b.tenant_id=p_tenant_id;
    v_membership_id:='MNTY-EMPLOYEE-'||replace(v_employee.id::text,'-','');
    v_effective_permissions:=coalesce(v_position.permission_template,'{}'::jsonb)||coalesce(v_employee.permission_overrides,'{}'::jsonb);
    if v_employee.status='ACTIVE' then
      insert into public.user_memberships(id,user_id,tenant_id,organization_id,business_id,branch_id,role,permissions,status)
      values(v_membership_id,v_employee.user_id,p_tenant_id,v_org_id,p_business_id,v_employee.branch_id,'EMPLOYEE',v_effective_permissions,'ACTIVE')
      on conflict(id) do update set user_id=excluded.user_id,tenant_id=excluded.tenant_id,organization_id=excluded.organization_id,business_id=excluded.business_id,branch_id=excluded.branch_id,role='EMPLOYEE',permissions=excluded.permissions,status='ACTIVE';
    else
      update public.user_memberships set status=case when v_employee.status='SUSPENDED' then 'SUSPENDED' else 'INACTIVE' end
      where id=v_membership_id and user_id=v_employee.user_id and business_id=p_business_id;
    end if;
  end if;

  insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
  values(gen_random_uuid()::text,p_tenant_id,v_actor,case when p_status in ('SUSPENDED','ENDED') then 'BUSINESS_EMPLOYEE_STATUS_CHANGED' else 'BUSINESS_EMPLOYEE_UPSERTED' end,'business_employee',v_employee.id::text,v_old,
    jsonb_build_object('business_id',p_business_id,'branch_id',v_employee.branch_id,'user_id',v_employee.user_id,'job_position_id',v_employee.job_position_id,'full_name',v_employee.full_name,'email',v_employee.email,'status',v_employee.status,'permission_overrides',v_employee.permission_overrides),'SUCCESS');
  return jsonb_build_object('id',v_employee.id,'business_id',v_employee.business_id,'user_id',v_employee.user_id,'job_position_id',v_employee.job_position_id,'status',v_employee.status);
end;
$function$;

CREATE OR REPLACE FUNCTION public.mnty_platform_admin_assign_custom_role(p_user_id uuid, p_role_id uuid, p_tenant_id character varying DEFAULT NULL::character varying, p_business_id uuid DEFAULT NULL::uuid, p_branch_id character varying DEFAULT NULL::character varying, p_is_active boolean DEFAULT true, p_assignment_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_actor uuid := auth.uid();
  v_role public.platform_custom_roles%rowtype;
  v_assignment public.platform_role_assignments%rowtype;
  v_old jsonb := '{}'::jsonb;
begin
  if v_actor is null or coalesce((auth.jwt()->>'is_anonymous')::boolean, false) then
    raise exception 'AUTH_REQUIRED';
  end if;
  if not exists (select 1 from private.platform_admins pa where pa.user_id = v_actor) then
    raise exception 'PLATFORM_ADMIN_REQUIRED';
  end if;
  if p_user_id is null or p_role_id is null then raise exception 'USER_AND_ROLE_REQUIRED'; end if;
  if not exists (
    select 1 from auth.users u
    where u.id=p_user_id and u.is_anonymous is false
  ) then
    raise exception 'TARGET_CONFIRMED_AUTH_USER_REQUIRED';
  end if;
  select * into v_role from public.platform_custom_roles where id=p_role_id and (is_active or (p_assignment_id is not null and coalesce(p_is_active,true)=false));
  if not found then raise exception 'ACTIVE_ROLE_REQUIRED'; end if;
  if v_role.scope='TENANT' and (p_tenant_id is null or p_business_id is not null or p_branch_id is not null) then
    raise exception 'INVALID_TENANT_SCOPE';
  elsif v_role.scope='BUSINESS' and (p_tenant_id is null or p_business_id is null or p_branch_id is not null) then
    raise exception 'INVALID_BUSINESS_SCOPE';
  elsif v_role.scope='BRANCH' and (p_tenant_id is null or p_business_id is null or p_branch_id is null) then
    raise exception 'INVALID_BRANCH_SCOPE';
  elsif v_role.scope='PROVIDER' and p_tenant_id is null then
    raise exception 'INVALID_PROVIDER_SCOPE';
  end if;
  if p_tenant_id is not null and not exists(select 1 from public.tenants t where t.id=p_tenant_id and t.status='ACTIVE') then
    raise exception 'ACTIVE_TENANT_REQUIRED';
  end if;
  if p_business_id is not null and not exists(select 1 from public.businesses b where b.id=p_business_id and b.tenant_id=p_tenant_id) then
    raise exception 'BUSINESS_TENANT_MISMATCH';
  end if;
  if p_branch_id is not null and (p_business_id is null or not exists(
    select 1 from public.branches br where br.id=p_branch_id and br.tenant_id=p_tenant_id and br.business_id=p_business_id
  )) then
    raise exception 'BRANCH_BUSINESS_MISMATCH';
  end if;

  if p_assignment_id is null then
    insert into public.platform_role_assignments
      (user_id,role_id,tenant_id,business_id,branch_id,is_active,created_by,updated_by)
    values
      (p_user_id,p_role_id,p_tenant_id,p_business_id,p_branch_id,coalesce(p_is_active,true),v_actor,v_actor)
    on conflict do nothing
    returning * into v_assignment;
    if v_assignment.id is null then
      select * into v_assignment from public.platform_role_assignments
      where user_id=p_user_id and role_id=p_role_id
        and coalesce(tenant_id,'')=coalesce(p_tenant_id,'')
        and coalesce(business_id,'00000000-0000-0000-0000-000000000000'::uuid)=coalesce(p_business_id,'00000000-0000-0000-0000-000000000000'::uuid)
        and coalesce(branch_id,'')=coalesce(p_branch_id,'') and is_active
      limit 1;
      if not found then raise exception 'ASSIGNMENT_CONFLICT'; end if;
    end if;
    v_old := '{}'::jsonb;
  else
    select * into v_assignment from public.platform_role_assignments where id=p_assignment_id for update;
    if not found then raise exception 'ASSIGNMENT_NOT_FOUND'; end if;
    v_old := jsonb_build_object('user_id',v_assignment.user_id,'role_id',v_assignment.role_id,
      'tenant_id',v_assignment.tenant_id,'business_id',v_assignment.business_id,
      'branch_id',v_assignment.branch_id,'is_active',v_assignment.is_active);
    update public.platform_role_assignments set
      user_id=p_user_id, role_id=p_role_id, tenant_id=p_tenant_id, business_id=p_business_id,
      branch_id=p_branch_id, is_active=coalesce(p_is_active,true), updated_by=v_actor, updated_at=now()
    where id=p_assignment_id returning * into v_assignment;
  end if;

  insert into public.audit_logs
    (id, tenant_id, actor_user_id, action, entity_type, entity_id, old_values, new_values, result)
  values
    (gen_random_uuid()::text, coalesce(p_tenant_id,'MNTY-PLATFORM'), v_actor,
     case when p_is_active then 'PLATFORM_ROLE_ASSIGNED' else 'PLATFORM_ROLE_REVOKED' end,
     'platform_role_assignment', v_assignment.id::text, v_old,
     jsonb_build_object('user_id',v_assignment.user_id,'role_id',v_assignment.role_id,
       'tenant_id',v_assignment.tenant_id,'business_id',v_assignment.business_id,
       'branch_id',v_assignment.branch_id,'is_active',v_assignment.is_active),
     'SUCCESS');

  return jsonb_build_object('id',v_assignment.id,'user_id',v_assignment.user_id,
    'role_id',v_assignment.role_id,'is_active',v_assignment.is_active);
end;
$function$;

CREATE OR REPLACE FUNCTION public.review_mantigo_captain_application(p_admin_user_id uuid, p_captain_id uuid, p_decision text, p_vehicle_category text DEFAULT NULL::text, p_vehicle_model text DEFAULT NULL::text, p_vehicle_plate text DEFAULT NULL::text, p_service_areas jsonb DEFAULT NULL::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_status text; v_verification text;
begin
  perform public.mnty_require_confirmed_auth();
  if p_admin_user_id is null or p_admin_user_id <> auth.uid() then raise exception 'USER_CONTEXT_MISMATCH'; end if;
  if not public.mnty_can_platform_admin() then raise exception 'PLATFORM_ADMIN_REQUIRED'; end if;
  if p_captain_id is null then raise exception 'CAPTAIN_REQUIRED'; end if;
  if upper(p_decision) not in ('APPROVE','REJECT','SUSPEND') then raise exception 'INVALID_REVIEW_DECISION'; end if;
  if p_service_areas is not null and jsonb_typeof(p_service_areas) <> 'array' then raise exception 'INVALID_SERVICE_AREAS'; end if;

  if upper(p_decision)='APPROVE' then
    v_status:='ACTIVE'; v_verification:='VERIFIED';
  elsif upper(p_decision)='SUSPEND' then
    v_status:='SUSPENDED'; v_verification:='VERIFIED';
  else
    v_status:='REJECTED'; v_verification:='REJECTED';
  end if;

  update public.mantigo_captain_profiles
     set status=v_status,
         verification_status=v_verification,
         availability_status='OFFLINE',
         vehicle_category=coalesce(nullif(trim(p_vehicle_category),''),vehicle_category),
         vehicle_model=coalesce(nullif(trim(p_vehicle_model),''),vehicle_model),
         vehicle_plate=coalesce(nullif(trim(p_vehicle_plate),''),vehicle_plate),
         service_areas=coalesce(p_service_areas,service_areas),
         updated_at=now()
   where captain_id=p_captain_id;

  if not found then raise exception 'CAPTAIN_PROFILE_NOT_FOUND'; end if;

  insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
  values(
    'AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_admin_user_id,
    'MANTIGO_CAPTAIN_APPLICATION_REVIEWED','MANTIGO_CAPTAIN',p_captain_id::text,
    '{}'::jsonb,jsonb_build_object('decision',upper(p_decision),'status',v_status,'verification_status',v_verification),'SUCCESS'
  );

  return jsonb_build_object('captain_id',p_captain_id,'status',v_status,'verification_status',v_verification);
end
$function$;

CREATE OR REPLACE FUNCTION public.set_mantigo_financial_config_backend(p_admin_user_id uuid, p_commission_rate numeric, p_currency text DEFAULT 'EGP'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
begin
  perform public.mnty_require_confirmed_auth();
  if p_admin_user_id is null or p_admin_user_id<>auth.uid() then raise exception 'USER_CONTEXT_MISMATCH'; end if;
  if not public.mnty_can_platform_admin() then raise exception 'PLATFORM_ADMIN_REQUIRED'; end if;
  if p_commission_rate is null or p_commission_rate<0 or p_commission_rate>100 then raise exception 'INVALID_COMMISSION_RATE'; end if;
  insert into public.mantigo_financial_config(id,commission_rate,currency,updated_by,updated_at)
  values(true,p_commission_rate,upper(coalesce(nullif(trim(p_currency),''),'EGP')),p_admin_user_id,now())
  on conflict(id) do update set commission_rate=excluded.commission_rate,currency=excluded.currency,updated_by=excluded.updated_by,updated_at=now();
  insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
  values('AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_admin_user_id,
    'MANTIGO_FINANCIAL_CONFIG_UPDATED','MANTIGO_FINANCIAL','GLOBAL','{}'::jsonb,
    jsonb_build_object('commission_rate',p_commission_rate,'currency',upper(coalesce(nullif(trim(p_currency),''),'EGP'))),'SUCCESS');
  return jsonb_build_object('commission_rate',p_commission_rate,'currency',upper(coalesce(nullif(trim(p_currency),''),'EGP')));
end
$function$;

CREATE OR REPLACE FUNCTION public.settle_mantigo_captain_backend(p_admin_user_id uuid, p_ride_id text, p_channel text DEFAULT 'BANK_TRANSFER'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_f public.mantigo_financial_ledger%rowtype; v_ride_status text; v_result jsonb;
begin
  perform public.mnty_require_confirmed_auth();
  if p_admin_user_id is null or p_admin_user_id<>auth.uid() then raise exception 'USER_CONTEXT_MISMATCH'; end if;
  if not exists (select 1 from public.user_memberships where user_id=p_admin_user_id and status='ACTIVE' and upper(role) in ('ADMIN','SUPER_ADMIN','OWNER','BUSINESS_OWNER','ACCOUNTANT','FINANCE_MANAGER','FINANCE')) then raise exception 'FINANCE_ROLE_REQUIRED'; end if;
  select status into v_ride_status from public.mantigo_rides where id=p_ride_id;
  if v_ride_status is null then raise exception 'RIDE_NOT_FOUND'; end if;
  if v_ride_status<>'COMPLETED' then raise exception 'RIDE_NOT_COMPLETED'; end if;
  select * into v_f from public.mantigo_financial_ledger where ride_id=p_ride_id for update;
  if not found then raise exception 'FINANCIAL_RECORD_NOT_FOUND'; end if;
  if v_f.payment_status not in ('PAID','CASH_CONFIRMED') then raise exception 'PAYMENT_NOT_CONFIRMED'; end if;
  if v_f.settlement_status='SETTLED' then return jsonb_build_object('ride_id',p_ride_id,'settlement_status','SETTLED','settlement_reference',v_f.settlement_reference,'idempotent',true); end if;
  if v_f.commission_rate is null then raise exception 'COMMISSION_NOT_LOCKED'; end if;
  v_result:=public.create_settlement_and_post_journal('MGO-SET-'||p_ride_id,'MNTY-PLATFORM','PARTNER',v_f.captain_id::text,v_f.gross_amount,v_f.commission_amount,v_f.captain_net_amount,0,coalesce(nullif(trim(p_channel),''),'BANK_TRANSFER'),p_ride_id,null,'MantiGO captain settlement for ride '||p_ride_id,p_admin_user_id);
  update public.mantigo_financial_ledger set settlement_status='SETTLED',settlement_reference='MGO-SET-'||p_ride_id,updated_at=now() where ride_id=p_ride_id;
  insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
  values('AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_admin_user_id,'MANTIGO_CAPTAIN_SETTLED','MANTIGO_FINANCIAL',v_f.id,jsonb_build_object('settlement_status',v_f.settlement_status),jsonb_build_object('settlement_status','SETTLED','settlement_reference','MGO-SET-'||p_ride_id,'provider_result',v_result),'SUCCESS');
  begin
    insert into public.notifications(id,tenant_id,user_id,type,title,body,entity_type,entity_id)
    values('NTF-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',v_f.captain_id,'MANTIGO_SETTLEMENT','تمت التسوية','تمت تسوية مستحقاتك عن رحلة MantiGO بنجاح.','MANTIGO_RIDE',p_ride_id);
  exception when others then
    insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
    values('AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_admin_user_id,'MANTIGO_NOTIFICATION_FAILED','MANTIGO_RIDE',p_ride_id,'{}'::jsonb,jsonb_build_object('notification_type','MANTIGO_SETTLEMENT','error',sqlerrm),'PARTIAL');
  end;
  return jsonb_build_object('ride_id',p_ride_id,'settlement_status','SETTLED','settlement_reference','MGO-SET-'||p_ride_id,'provider_result',v_result,'idempotent',false);
end $function$;

CREATE OR REPLACE FUNCTION public.submit_mantigo_captain_application(p_user_id uuid, p_vehicle_category text, p_vehicle_model text, p_vehicle_plate text, p_service_areas jsonb DEFAULT '[]'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_existing public.mantigo_captain_profiles%rowtype;
begin
  perform public.mnty_require_confirmed_auth();
  if p_user_id is null or p_user_id <> auth.uid() then raise exception 'USER_CONTEXT_MISMATCH'; end if;
  if coalesce(trim(p_vehicle_category),'')='' then raise exception 'VEHICLE_CATEGORY_REQUIRED'; end if;
  if coalesce(trim(p_vehicle_model),'')='' then raise exception 'VEHICLE_MODEL_REQUIRED'; end if;
  if coalesce(trim(p_vehicle_plate),'')='' then raise exception 'VEHICLE_PLATE_REQUIRED'; end if;
  if p_service_areas is null or jsonb_typeof(p_service_areas) <> 'array' then raise exception 'INVALID_SERVICE_AREAS'; end if;

  select * into v_existing from public.mantigo_captain_profiles where captain_id=p_user_id;
  if found then
    if v_existing.status='REJECTED' then
      raise exception 'CAPTAIN_APPLICATION_REQUIRES_ADMIN_REVIEW';
    end if;
    return jsonb_build_object(
      'captain_id',p_user_id,'status',v_existing.status,
      'verification_status',v_existing.verification_status,'idempotent',true
    );
  end if;

  insert into public.mantigo_captain_profiles(
    captain_id,status,verification_status,availability_status,
    vehicle_category,vehicle_model,vehicle_plate,service_areas,
    rating,completed_rides,acceptance_rate,cancellation_rate,last_seen_at
  ) values(
    p_user_id,'PENDING','PENDING','OFFLINE',
    trim(p_vehicle_category),trim(p_vehicle_model),trim(p_vehicle_plate),p_service_areas,
    0,0,0,0,null
  );

  insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
  values(
    'AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_user_id,
    'MANTIGO_CAPTAIN_APPLICATION_SUBMITTED','MANTIGO_CAPTAIN',p_user_id::text,
    '{}'::jsonb,jsonb_build_object('status','PENDING','verification_status','PENDING'),'SUCCESS'
  );

  return jsonb_build_object('captain_id',p_user_id,'status','PENDING','verification_status','PENDING','idempotent',false);
end
$function$;

CREATE OR REPLACE FUNCTION public.update_mantigo_captain_presence_backend(p_user_id uuid, p_availability_status text, p_current_lat double precision DEFAULT NULL::double precision, p_current_lon double precision DEFAULT NULL::double precision)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare v_category text; v_status text; v_verification text;
begin
  perform public.mnty_require_confirmed_auth();
  if p_user_id is null or p_user_id <> auth.uid() then raise exception 'USER_CONTEXT_MISMATCH'; end if;
  if p_availability_status not in ('OFFLINE','AVAILABLE','BUSY') then raise exception 'INVALID_AVAILABILITY_STATUS'; end if;
  if p_current_lat is not null and (p_current_lat < -90 or p_current_lat > 90) then raise exception 'INVALID_LATITUDE'; end if;
  if p_current_lon is not null and (p_current_lon < -180 or p_current_lon > 180) then raise exception 'INVALID_LONGITUDE'; end if;

  update public.mantigo_captain_profiles
     set availability_status=p_availability_status,
         current_lat=coalesce(p_current_lat,current_lat),
         current_lon=coalesce(p_current_lon,current_lon),
         last_seen_at=now(),
         updated_at=now()
   where captain_id=p_user_id
   returning vehicle_category,status,verification_status into v_category,v_status,v_verification;

  if not found then raise exception 'CAPTAIN_PROFILE_NOT_FOUND'; end if;

  insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
  values(
    'AUD-MG-'||replace(gen_random_uuid()::text,'-',''),
    'MNTY-PLATFORM',p_user_id,'MANTIGO_CAPTAIN_PRESENCE_UPDATED','MANTIGO_CAPTAIN',
    p_user_id::text,'{}'::jsonb,
    jsonb_build_object('availability_status',p_availability_status,'has_coordinates',p_current_lat is not null and p_current_lon is not null),
    'SUCCESS'
  );
  return jsonb_build_object('captain_id',p_user_id,'availability_status',p_availability_status,'vehicle_category',v_category,'status',v_status,'verification_status',v_verification);
end
$function$;

CREATE OR REPLACE FUNCTION public.update_mantigo_trip_status_backend(p_user_id uuid, p_ride_id text, p_target_status text, p_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
 v_status text; v_customer uuid; v_driver uuid; v_target text:=upper(trim(p_target_status));
 v_ok boolean:=false; v_payment_status text; v_financial_exists boolean:=false;
 v_other uuid; v_title text; v_body text;
begin
  perform public.mnty_require_confirmed_auth();
 if p_user_id is null or p_user_id<>auth.uid() then raise exception 'USER_CONTEXT_MISMATCH'; end if;
 if v_target in ('FAILED','SHOW_NO','CANCELLED') and nullif(trim(coalesce(p_reason,'')),'') is null then raise exception 'TRIP_REASON_REQUIRED'; end if;
 select r.status,r.customer_id,b.captain_id into v_status,v_customer,v_driver
 from public.mantigo_rides r left join public.mantigo_bids b on b.id=r.accepted_bid_id
 where r.id=p_ride_id for update;
 if v_status is null then raise exception 'RIDE_NOT_FOUND'; end if;
 select f.payment_status into v_payment_status from public.mantigo_financial_ledger f where f.ride_id=p_ride_id;
 v_financial_exists:=found;
 if p_user_id=v_customer then
   v_ok:=(v_status='OPEN' and v_target in ('OPEN_FOR_BIDS','CANCELLED','EXPIRED'))
      or (v_status='OPEN_FOR_BIDS' and v_target in ('MATCHING','CANCELLED','EXPIRED'))
      or (v_status='MATCHING' and v_target='ACCEPTED');
 elsif p_user_id=v_driver then
   v_ok:=(v_status='ACCEPTED' and v_target='ARRIVED')
      or (v_status='ARRIVED' and v_target='STARTED' and v_financial_exists and v_payment_status in ('PAID','CASH_CONFIRMED'))
      or (v_status='STARTED' and v_target='IN_PROGRESS')
      or (v_status='IN_PROGRESS' and v_target='COMPLETED' and v_financial_exists and v_payment_status in ('PAID','CASH_CONFIRMED'))
      or (v_status in ('ACCEPTED','ARRIVED','STARTED','IN_PROGRESS') and v_target in ('FAILED','SHOW_NO'))
      or (v_status in ('ACCEPTED','ARRIVED') and v_target='CANCELLED');
 else raise exception 'TRIP_ACTOR_FORBIDDEN'; end if;
 if not v_ok then
   if p_user_id=v_driver and v_target in ('STARTED','COMPLETED')
      and (not v_financial_exists or v_payment_status not in ('PAID','CASH_CONFIRMED')) then
     raise exception 'PAYMENT_REQUIRED_BEFORE_TRIP_PROGRESS';
   end if;
   raise exception 'INVALID_TRIP_TRANSITION';
 end if;
 update public.mantigo_rides set status=v_target,updated_at=now() where id=p_ride_id;
 insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
 values('AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_user_id,'MANTIGO_TRIP_STATUS_CHANGED','MANTIGO_RIDE',p_ride_id,
 jsonb_build_object('status',v_status,'payment_status',v_payment_status),
 jsonb_build_object('status',v_target,'reason',p_reason),'SUCCESS');
 v_other:=case when p_user_id=v_customer then v_driver else v_customer end;
 if v_other is not null then
   v_title:=case v_target
    when 'OPEN_FOR_BIDS' then 'طلب الرحلة يستقبل عروضًا' when 'MATCHING' then 'جارٍ مطابقة الرحلة'
    when 'ACCEPTED' then 'تم قبول الكابتن' when 'ARRIVED' then 'الكابتن وصل'
    when 'STARTED' then 'بدأت الرحلة' when 'IN_PROGRESS' then 'الرحلة جارية'
    when 'COMPLETED' then 'اكتملت الرحلة' when 'CANCELLED' then 'تم إلغاء الرحلة'
    when 'FAILED' then 'تعذر إكمال الرحلة' when 'SHOW_NO' then 'لم يتم الحضور'
    when 'EXPIRED' then 'انتهى طلب الرحلة' else 'تحديث رحلة MantiGO' end;
   v_body:=trim(coalesce(p_reason,'')); if v_body='' then v_body:='تم تحديث حالة رحلتك إلى '||v_target; end if;
   begin
    insert into public.notifications(id,tenant_id,user_id,type,title,body,entity_type,entity_id)
    values('NTF-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',v_other,'MANTIGO_STATUS',v_title,v_body,'MANTIGO_RIDE',p_ride_id);
   exception when others then
    insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
    values('AUD-MG-'||replace(gen_random_uuid()::text,'-',''),'MNTY-PLATFORM',p_user_id,'MANTIGO_NOTIFICATION_FAILED','MANTIGO_RIDE',p_ride_id,'{}'::jsonb,
    jsonb_build_object('notification_type','MANTIGO_STATUS','target_status',v_target,'error',sqlerrm),'PARTIAL');
   end;
 end if;
 return jsonb_build_object('id',p_ride_id,'previous_status',v_status,'status',v_target,'payment_status',v_payment_status,'reason',p_reason);
end $function$;


CREATE OR REPLACE FUNCTION public.assert_financial_membership(p_tenant_id character varying)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE v_role varchar;
begin
  perform public.mnty_require_confirmed_auth();
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'UNAUTHENTICATED'; END IF;
  SELECT role INTO v_role FROM public.user_memberships
  WHERE user_id = auth.uid() AND tenant_id = p_tenant_id AND status = 'ACTIVE'
  ORDER BY created_at ASC LIMIT 1;
  IF v_role IS NULL THEN RAISE EXCEPTION 'TENANT_ACCESS_DENIED'; END IF;
  IF upper(v_role) NOT IN ('ADMIN','SUPER_ADMIN','OWNER','BUSINESS_OWNER','ACCOUNTANT','FINANCE_MANAGER','FINANCE') THEN RAISE EXCEPTION 'FINANCE_ROLE_REQUIRED'; END IF;
END; $function$;

CREATE OR REPLACE FUNCTION public.claim_digital_page_payment_intent_backend(p_order_id uuid, p_user_id uuid, p_idempotency_key text, p_claim_token text)
 RETURNS TABLE(id uuid, user_id uuid, amount numeric, currency text, payment_status text, fulfillment_status text, pricing_hash text, provider_intent_id text, title text, page_type text, claim_status text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp', 'pg_temp'
AS $function$
declare
  v_order public.digital_page_orders%rowtype;
  v_claim jsonb;
  v_claimed_at timestamptz;
begin
  perform public.mnty_require_confirmed_auth();
  if auth.uid() is null or auth.uid() <> p_user_id then
    raise exception 'FORBIDDEN';
  end if;

  select * into v_order
  from public.digital_page_orders
  where id = p_order_id
  for update;

  if not found then
    raise exception 'ORDER_NOT_FOUND';
  end if;

  if v_order.user_id <> p_user_id then
    raise exception 'FORBIDDEN';
  end if;

  if v_order.idempotency_key <> p_idempotency_key then
    raise exception 'IDEMPOTENCY_KEY_MISMATCH';
  end if;

  if v_order.payment_status = 'PAID' then
    raise exception 'ALREADY_PAID';
  end if;

  if v_order.provider_intent_id is not null then
    return query
      select v_order.id,v_order.user_id,v_order.amount,v_order.currency,v_order.payment_status,
             v_order.fulfillment_status,v_order.pricing_hash,v_order.provider_intent_id,
             v_order.title,v_order.page_type,'EXISTING'::text;
    return;
  end if;

  v_claim := coalesce(v_order.metadata->'payment_intent_claim','null'::jsonb);
  v_claimed_at := nullif(v_claim->>'claimed_at','')::timestamptz;

  if v_claim ? 'token'
     and v_claimed_at is not null
     and v_claimed_at > now() - interval '5 minutes'
     and (v_claim->>'token') <> p_claim_token then
    return query
      select v_order.id,v_order.user_id,v_order.amount,v_order.currency,v_order.payment_status,
             v_order.fulfillment_status,v_order.pricing_hash,v_order.provider_intent_id,
             v_order.title,v_order.page_type,'IN_PROGRESS'::text;
    return;
  end if;

  update public.digital_page_orders
  set metadata = jsonb_set(
      coalesce(metadata,'{}'::jsonb),
      '{payment_intent_claim}',
      jsonb_build_object('token',p_claim_token,'claimed_at',now()::text),
      true
    ),
    updated_at = now()
  where id = v_order.id;

  return query
    select v_order.id,v_order.user_id,v_order.amount,v_order.currency,v_order.payment_status,
           v_order.fulfillment_status,v_order.pricing_hash,v_order.provider_intent_id,
           v_order.title,v_order.page_type,'CLAIMED'::text;
end;
$function$;

CREATE OR REPLACE FUNCTION public.finalize_digital_page_payment_intent_backend(p_order_id uuid, p_user_id uuid, p_claim_token text, p_provider_intent_id text)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp', 'pg_temp'
AS $function$
declare
  v_claim jsonb;
begin
  perform public.mnty_require_confirmed_auth();
  if auth.uid() is null or auth.uid() <> p_user_id then
    raise exception 'FORBIDDEN';
  end if;

  update public.digital_page_orders
  set provider='PAYMOB',
      provider_intent_id=p_provider_intent_id,
      payment_status='PENDING',
      metadata=metadata - 'payment_intent_claim',
      updated_at=now()
  where id=p_order_id
    and user_id=p_user_id
    and provider_intent_id is null
    and payment_status='PENDING'
    and metadata->'payment_intent_claim'->>'token'=p_claim_token;

  if found then
    return true;
  end if;

  select metadata->'payment_intent_claim' into v_claim
  from public.digital_page_orders
  where id=p_order_id
    and user_id=p_user_id;

  return false;
end;
$function$;

CREATE OR REPLACE FUNCTION public.mnty_platform_admin_manage_membership(p_membership_id uuid, p_action text, p_role text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_actor uuid := auth.uid();
  v_membership public.user_memberships%rowtype;
  v_old jsonb;
  v_action text := upper(coalesce(p_action,''));
begin
  if v_actor is null or coalesce((auth.jwt()->>'is_anonymous')::boolean,false) then raise exception 'AUTH_REQUIRED'; end if;
  if not exists(select 1 from private.platform_admins pa where pa.user_id=v_actor) then raise exception 'PLATFORM_ADMIN_REQUIRED'; end if;
  if v_action not in ('SUSPEND','RESTORE','CHANGE_ROLE') then raise exception 'INVALID_MEMBERSHIP_ACTION'; end if;
  select * into v_membership from public.user_memberships where id=p_membership_id for update;
  if not found then raise exception 'MEMBERSHIP_NOT_FOUND'; end if;
  if not exists (
    select 1 from auth.users u
    where u.id=v_membership.user_id and u.is_anonymous is false
  ) then
    raise exception 'TARGET_CONFIRMED_AUTH_USER_REQUIRED';
  end if;
  if upper(coalesce(v_membership.role,'')) in ('SUPER_ADMIN','PLATFORM_ADMIN')
    or exists(select 1 from private.platform_admins pa where pa.user_id=v_membership.user_id) then
    raise exception 'PLATFORM_OWNER_MEMBERSHIP_PROTECTED';
  end if;
  v_old:=jsonb_build_object('user_id',v_membership.user_id,'role',v_membership.role,'status',v_membership.status);
  if v_action='SUSPEND' then
    update public.user_memberships set status='INACTIVE' where id=p_membership_id returning * into v_membership;
  elsif v_action='RESTORE' then
    update public.user_memberships set status='ACTIVE' where id=p_membership_id returning * into v_membership;
  else
    if nullif(trim(p_role),'') is null or upper(trim(p_role)) in ('SUPER_ADMIN','PLATFORM_ADMIN','SERVICE_ROLE') then raise exception 'INVALID_MEMBERSHIP_ROLE'; end if;
    update public.user_memberships set role=upper(trim(p_role)) where id=p_membership_id returning * into v_membership;
  end if;
  insert into public.audit_logs(id,tenant_id,actor_user_id,action,entity_type,entity_id,old_values,new_values,result)
  values(gen_random_uuid()::text,v_membership.tenant_id,v_actor,
    case v_action when 'SUSPEND' then 'PLATFORM_MEMBERSHIP_SUSPENDED' when 'RESTORE' then 'PLATFORM_MEMBERSHIP_RESTORED' else 'PLATFORM_MEMBERSHIP_ROLE_CHANGED' end,
    'user_membership',v_membership.id::text,v_old,
    jsonb_build_object('user_id',v_membership.user_id,'role',v_membership.role,'status',v_membership.status),'SUCCESS');
  return jsonb_build_object('id',v_membership.id,'user_id',v_membership.user_id,'role',v_membership.role,'status',v_membership.status);
end;
$function$;

CREATE OR REPLACE FUNCTION public.release_digital_page_payment_intent_claim_backend(p_order_id uuid, p_user_id uuid, p_claim_token text)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp', 'pg_temp'
AS $function$
begin
  perform public.mnty_require_confirmed_auth();
  if auth.uid() is null or auth.uid() <> p_user_id then
    raise exception 'FORBIDDEN';
  end if;

  update public.digital_page_orders
  set metadata=metadata - 'payment_intent_claim',
      updated_at=now()
  where id=p_order_id
    and user_id=p_user_id
    and provider_intent_id is null
    and metadata->'payment_intent_claim'->>'token'=p_claim_token;

  return found;
end;
$function$;

CREATE OR REPLACE FUNCTION public.submit_job_application_backend(p_user_id uuid, p_job_id uuid, p_applicant_name text, p_applicant_phone text, p_qualifications text, p_cv_summary_text text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp', 'pg_temp'
AS $function$
declare v_id uuid;
begin
  perform public.mnty_require_confirmed_auth();
 if p_user_id is null or p_user_id<>auth.uid() then raise exception 'AUTH_USER_MISMATCH'; end if;
 if p_job_id is null then raise exception 'INVALID_JOB'; end if;
 if nullif(trim(coalesce(p_applicant_name,'')),'') is null then raise exception 'APPLICANT_NAME_REQUIRED'; end if;
 if nullif(trim(coalesce(p_applicant_phone,'')),'') is null then raise exception 'APPLICANT_PHONE_REQUIRED'; end if;
 if nullif(trim(coalesce(p_qualifications,'')),'') is null then raise exception 'QUALIFICATIONS_REQUIRED'; end if;
 if nullif(trim(coalesce(p_cv_summary_text,'')),'') is null then raise exception 'CV_SUMMARY_REQUIRED'; end if;
 if not exists(select 1 from public.jobs where id=p_job_id) then raise exception 'JOB_NOT_FOUND'; end if;
 if exists(select 1 from public.job_applications where job_id=p_job_id and applicant_user_id=auth.uid()) then
  select id into v_id from public.job_applications where job_id=p_job_id and applicant_user_id=auth.uid() limit 1;
  return jsonb_build_object('id',v_id,'status','ALREADY_APPLIED');
 end if;
 insert into public.job_applications(job_id,applicant_user_id,applicant_name,applicant_phone,qualifications,cv_summary_text)
 values(p_job_id,auth.uid(),trim(p_applicant_name),trim(p_applicant_phone),trim(p_qualifications),trim(p_cv_summary_text))
 returning id into v_id;
 return jsonb_build_object('id',v_id,'status','SUBMITTED');
end $function$;

CREATE OR REPLACE FUNCTION public.upsert_catalog_item_backend(p_tenant_id character varying, p_business_id uuid, p_branch_id character varying, p_legacy_ref character varying, p_item_type character varying, p_name_ar text, p_name_en text, p_description text, p_sku character varying, p_tax_rate numeric, p_metadata jsonb, p_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_id uuid;
  v_public jsonb;
  v_image_url text;
  v_compare_price numeric;
  v_active_count integer;
begin
  perform public.mnty_require_confirmed_auth();
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'AUTH_REQUIRED';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.user_memberships m
    WHERE m.user_id = auth.uid()
      AND m.tenant_id = p_tenant_id
      AND coalesce(m.status, 'ACTIVE') = 'ACTIVE'
      AND (
        (
          upper(m.role) = 'SUPER_ADMIN'
          AND coalesce(m.permissions->>'scope', '') = 'PLATFORM'
          AND coalesce((m.permissions->>'full_control')::boolean, false) = true
        )
        OR (
          upper(m.role) IN ('OWNER', 'ADMIN', 'MANAGER', 'BUSINESS_OWNER')
          AND (m.business_id = p_business_id OR (upper(m.role::text) = 'OWNER' AND m.business_id IS NULL AND m.branch_id IS NULL))
          AND ((upper(m.role::text) = 'MANAGER' AND m.branch_id IS NOT NULL AND m.branch_id = p_branch_id) OR (upper(m.role::text) <> 'MANAGER' AND (m.branch_id IS NULL OR m.branch_id = p_branch_id)))
        )
      )
  ) THEN
    RAISE EXCEPTION 'CATALOG_WRITE_FORBIDDEN';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.businesses b
    WHERE b.id = p_business_id
      AND b.tenant_id = p_tenant_id
  ) THEN
    RAISE EXCEPTION 'BUSINESS_TENANT_MISMATCH';
  END IF;

  IF p_branch_id IS NOT NULL AND NOT EXISTS (
    SELECT 1
    FROM public.branches br
    WHERE br.id = p_branch_id
      AND br.tenant_id = p_tenant_id
      AND br.business_id = p_business_id
      AND upper(coalesce(br.status, '')) = 'ACTIVE'
  ) THEN
    RAISE EXCEPTION 'BRANCH_BUSINESS_MISMATCH';
  END IF;

  IF p_name_ar IS NULL OR nullif(trim(p_name_ar), '') IS NULL
     OR p_tax_rate IS NULL OR p_tax_rate < 0 OR p_tax_rate > 100
     OR p_tax_rate::text IN ('NaN', 'Infinity', '-Infinity') THEN
    RAISE EXCEPTION 'INVALID_CATALOG_ITEM';
  END IF;

  IF upper(coalesce(p_item_type, 'PRODUCT')) NOT IN ('PRODUCT', 'SERVICE') THEN
    RAISE EXCEPTION 'INVALID_CATALOG_ITEM_TYPE';
  END IF;

  v_image_url := nullif(trim(coalesce(p_metadata->'catalog_public'->>'image_url', '')), '');
  IF length(coalesce(v_image_url, '')) > 1500
     OR (v_image_url IS NOT NULL AND v_image_url !~* '^https://') THEN
    RAISE EXCEPTION 'INVALID_CATALOG_IMAGE_URL';
  END IF;

  BEGIN
    v_compare_price := nullif(trim(coalesce(p_metadata->'catalog_public'->>'compare_price', '')), '')::numeric;
  EXCEPTION WHEN invalid_text_representation OR numeric_value_out_of_range THEN
    RAISE EXCEPTION 'INVALID_COMPARE_PRICE';
  END;

  IF v_compare_price IS NOT NULL AND
     (v_compare_price < 0 OR v_compare_price::text IN ('NaN', 'Infinity', '-Infinity')) THEN
    RAISE EXCEPTION 'INVALID_COMPARE_PRICE';
  END IF;

  IF length(coalesce(p_metadata->'catalog_public'->>'category', '')) > 100
     OR length(coalesce(p_metadata->'catalog_public'->>'unit', '')) > 40 THEN
    RAISE EXCEPTION 'INVALID_CATALOG_METADATA';
  END IF;

  v_public := jsonb_strip_nulls(jsonb_build_object(
    'category', nullif(trim(coalesce(p_metadata->'catalog_public'->>'category', '')), ''),
    'unit', nullif(trim(coalesce(p_metadata->'catalog_public'->>'unit', '')), ''),
    'image_url', v_image_url,
    'compare_price', v_compare_price,
    'track_stock', CASE
      WHEN jsonb_typeof(p_metadata->'catalog_public'->'track_stock') = 'boolean'
      THEN (p_metadata->'catalog_public'->>'track_stock')::boolean
      ELSE false
    END,
    'is_available', CASE
      WHEN jsonb_typeof(p_metadata->'catalog_public'->'is_available') = 'boolean'
      THEN (p_metadata->'catalog_public'->>'is_available')::boolean
      ELSE true
    END
  ));

  IF p_id IS NULL THEN
    -- Serialize item creation per business to prevent concurrent requests from
    -- exceeding the published module limit of 150 active products/services.
    PERFORM pg_advisory_xact_lock(hashtext(p_business_id::text)::bigint);
    SELECT count(*)::integer INTO v_active_count
      FROM public.catalog_items
     WHERE business_id = p_business_id AND status = 'ACTIVE';
    IF v_active_count >= 150 THEN
      RAISE EXCEPTION 'CATALOG_ITEM_LIMIT_REACHED';
    END IF;

    INSERT INTO public.catalog_items(
      tenant_id, business_id, branch_id, legacy_ref, item_type,
      name_ar, name_en, description, sku, tax_rate, metadata
    ) VALUES (
      p_tenant_id, p_business_id, p_branch_id,
      nullif(trim(p_legacy_ref), ''), upper(coalesce(p_item_type, 'PRODUCT')),
      trim(p_name_ar), nullif(trim(p_name_en), ''), p_description, nullif(trim(p_sku), ''),
      p_tax_rate, jsonb_strip_nulls(jsonb_build_object('source', left(coalesce(nullif(trim(p_metadata->>'source'), ''), 'MNTY_CATALOG_MANAGER'), 80), 'provider_kind', nullif(trim(coalesce(p_metadata->>'provider_kind', '')), ''), 'catalog_public', v_public))
    )
    RETURNING id INTO v_id;
  ELSE
    UPDATE public.catalog_items
       SET branch_id = p_branch_id,
           legacy_ref = nullif(trim(p_legacy_ref), ''),
           item_type = upper(coalesce(p_item_type, item_type)),
           name_ar = trim(p_name_ar),
           name_en = nullif(trim(p_name_en), ''),
           description = p_description,
           sku = nullif(trim(p_sku), ''),
           tax_rate = p_tax_rate,
           metadata = jsonb_set(coalesce(metadata, '{}'::jsonb), '{catalog_public}', v_public, true),
           updated_at = now()
     WHERE id = p_id
       AND tenant_id = p_tenant_id
       AND business_id = p_business_id
       AND (
         branch_id = p_branch_id
         OR (
           branch_id IS NULL
           AND EXISTS (
             SELECT 1 FROM public.user_memberships m
              WHERE m.user_id = auth.uid() AND m.tenant_id = p_tenant_id
                AND m.status = 'ACTIVE' AND (m.business_id = p_business_id OR (upper(m.role::text) = 'OWNER' AND m.business_id IS NULL AND m.branch_id IS NULL))
                AND m.branch_id IS NULL
                AND upper(m.role) IN ('OWNER','ADMIN','BUSINESS_OWNER')
           )
         )
         OR EXISTS (
           SELECT 1 FROM public.user_memberships m
            WHERE m.user_id = auth.uid() AND m.tenant_id = p_tenant_id
              AND m.status = 'ACTIVE' AND upper(m.role) = 'SUPER_ADMIN'
              AND m.business_id IS NULL
              AND coalesce(m.permissions->>'scope','') = 'PLATFORM'
              AND coalesce((m.permissions->>'full_control')::boolean,false) = true
         )
       )
    RETURNING id INTO v_id;

    IF v_id IS NULL THEN
      RAISE EXCEPTION 'CATALOG_ITEM_NOT_FOUND';
    END IF;
  END IF;

  RETURN jsonb_build_object('id', v_id);
END
$function$;

CREATE OR REPLACE FUNCTION public.upsert_catalog_price_backend(p_tenant_id character varying, p_business_id uuid, p_catalog_item_id uuid, p_branch_id character varying, p_currency character varying, p_unit_price numeric, p_effective_from timestamp with time zone DEFAULT now(), p_effective_to timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_id uuid;
  v_version bigint;
  v_item_branch_id character varying;
begin
  perform public.mnty_require_confirmed_auth();
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'AUTH_REQUIRED';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.user_memberships m
    WHERE m.user_id = auth.uid()
      AND m.tenant_id = p_tenant_id
      AND coalesce(m.status, 'ACTIVE') = 'ACTIVE'
      AND (
        (
          upper(m.role) = 'SUPER_ADMIN'
          AND coalesce(m.permissions->>'scope', '') = 'PLATFORM'
          AND coalesce((m.permissions->>'full_control')::boolean, false) = true
        )
        OR (
          upper(m.role) IN ('OWNER', 'ADMIN', 'MANAGER', 'BUSINESS_OWNER')
          AND (m.business_id = p_business_id OR (upper(m.role::text) = 'OWNER' AND m.business_id IS NULL AND m.branch_id IS NULL))
          AND ((upper(m.role::text) = 'MANAGER' AND m.branch_id IS NOT NULL AND m.branch_id = p_branch_id) OR (upper(m.role::text) <> 'MANAGER' AND (m.branch_id IS NULL OR m.branch_id = p_branch_id)))
        )
      )
  ) THEN
    RAISE EXCEPTION 'CATALOG_WRITE_FORBIDDEN';
  END IF;

  SELECT ci.branch_id
    INTO v_item_branch_id
    FROM public.catalog_items ci
   WHERE ci.id = p_catalog_item_id
     AND ci.tenant_id = p_tenant_id
     AND ci.business_id = p_business_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'CATALOG_ITEM_NOT_FOUND';
  END IF;

  -- A branch-owned item can only receive a price for the same branch.
  -- Shared items (branch_id IS NULL) may still have global or branch-specific prices.
  IF v_item_branch_id IS NOT NULL
     AND p_branch_id IS DISTINCT FROM v_item_branch_id THEN
    RAISE EXCEPTION 'CATALOG_ITEM_BRANCH_MISMATCH';
  END IF;

  IF p_branch_id IS NOT NULL AND NOT EXISTS (
    SELECT 1
    FROM public.branches br
    WHERE br.id = p_branch_id
      AND br.tenant_id = p_tenant_id
      AND br.business_id = p_business_id
      AND upper(coalesce(br.status, '')) = 'ACTIVE'
  ) THEN
    RAISE EXCEPTION 'BRANCH_BUSINESS_MISMATCH';
  END IF;

  IF p_unit_price IS NULL OR p_unit_price < 0
     OR p_unit_price::text IN ('NaN', 'Infinity', '-Infinity') THEN
    RAISE EXCEPTION 'INVALID_PRICE';
  END IF;

  IF p_currency IS NULL OR upper(trim(p_currency)) !~ '^[A-Z]{3}
DECLARE
  v_mantigo integer;
  v_confirmed_rpc_count integer;
BEGIN
  SELECT count(*) INTO v_mantigo
  FROM pg_catalog.pg_proc p
  JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='public'
    AND p.prosecdef
    AND p.proname = ANY(ARRAY['accept_mantigo_bid_backend','confirm_mantigo_cash_payment_backend','create_mantigo_bid_backend','create_mantigo_ride_backend','create_mantigo_ride_backend_v2','expire_stale_mantigo_rides_backend','get_mantigo_admin_dashboard_backend','get_mantigo_admin_financial_report_backend','get_mantigo_captain_earnings_backend','list_mantigo_captain_rides_backend','list_mantigo_customer_rides_backend','list_open_mantigo_rides_backend','lock_mantigo_fare_backend','mantigo_rate_ride','match_mantigo_ride_backend','review_mantigo_captain_application','set_mantigo_financial_config_backend','settle_mantigo_captain_backend','submit_mantigo_captain_application','update_mantigo_captain_presence_backend','update_mantigo_trip_status_backend'])
    AND pg_catalog.pg_get_functiondef(p.oid) ILIKE '%PERFORM public.mnty_require_confirmed_auth()%'
    AND p.proconfig @> ARRAY['search_path=public, pg_temp'];

  IF v_mantigo<>21 THEN
    RAISE EXCEPTION 'RC935_MANTIGO_CONFIRMED_AUTH_GUARD_MISSING: expected 21, found %',v_mantigo;
  END IF;

  SELECT count(*) INTO v_confirmed_rpc_count
  FROM pg_catalog.pg_proc p
  JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='public'
    AND p.prosecdef
    AND p.proname = ANY(ARRAY['accept_mantigo_bid_backend','confirm_mantigo_cash_payment_backend','create_mantigo_bid_backend','create_mantigo_ride_backend','create_mantigo_ride_backend_v2','expire_stale_mantigo_rides_backend','get_mantigo_admin_dashboard_backend','get_mantigo_admin_financial_report_backend','get_mantigo_captain_earnings_backend','list_mantigo_captain_rides_backend','list_mantigo_customer_rides_backend','list_open_mantigo_rides_backend','lock_mantigo_fare_backend','mantigo_rate_ride','match_mantigo_ride_backend','review_mantigo_captain_application','set_mantigo_financial_config_backend','settle_mantigo_captain_backend','submit_mantigo_captain_application','update_mantigo_captain_presence_backend','update_mantigo_trip_status_backend','claim_digital_page_payment_intent_backend','finalize_digital_page_payment_intent_backend','release_digital_page_payment_intent_claim_backend','submit_job_application_backend','assert_financial_membership','upsert_catalog_item_backend','upsert_catalog_price_backend'])
    AND pg_catalog.pg_get_functiondef(p.oid) ILIKE '%PERFORM public.mnty_require_confirmed_auth()%'
    AND p.proconfig @> ARRAY['search_path=public, pg_temp'];

  IF v_confirmed_rpc_count<>28 THEN
    RAISE EXCEPTION 'RC935_CONFIRMED_AUTH_RPC_GUARD_MISSING: expected 28, found %',v_confirmed_rpc_count;
  END IF;

  IF pg_catalog.pg_get_functiondef('public.mnty_platform_admin_assign_custom_role(uuid,uuid,character varying,uuid,character varying,boolean,uuid)'::pg_catalog.regprocedure)
       NOT ILIKE '%TARGET_CONFIRMED_AUTH_USER_REQUIRED%' THEN
    RAISE EXCEPTION 'RC935_PLATFORM_ROLE_TARGET_MUST_BE_PERMANENT_AUTH_USER';
  END IF;

  IF pg_catalog.pg_get_functiondef('public.mnty_platform_admin_manage_membership(uuid,text,text)'::pg_catalog.regprocedure)
       NOT ILIKE '%TARGET_CONFIRMED_AUTH_USER_REQUIRED%' THEN
    RAISE EXCEPTION 'RC935_PLATFORM_MEMBERSHIP_TARGET_MUST_BE_PERMANENT_AUTH_USER';
  END IF;

  IF (SELECT count(*) FROM pg_catalog.pg_proc p
      WHERE p.oid='public.mnty_business_employee_upsert(character varying,uuid,uuid,text,text,text,uuid,text,jsonb,character varying,uuid)'::pg_catalog.regprocedure
        AND (length(pg_catalog.pg_get_functiondef(p.oid))-length(replace(pg_catalog.pg_get_functiondef(p.oid),'u.is_anonymous is false','')))/length('u.is_anonymous is false')>=2)<>1 THEN
    RAISE EXCEPTION 'RC935_EMPLOYEE_TARGET_MUST_BE_PERMANENT_AUTH_USER';
  END IF;

  IF pg_catalog.has_function_privilege('anon','public.mnty_require_confirmed_auth()','EXECUTE')
     OR NOT pg_catalog.has_function_privilege('authenticated','public.mnty_require_confirmed_auth()','EXECUTE') THEN
    RAISE EXCEPTION 'RC935_CONFIRMED_AUTH_HELPER_ACL_INVALID';
  END IF;
END;
$postflight$;

COMMIT;
 THEN
    RAISE EXCEPTION 'INVALID_CURRENCY';
  END IF;

  -- Serialize version allocation for this exact item/branch scope.
  -- The unique expression index below remains the final race-safety guard.
  PERFORM pg_advisory_xact_lock(
    hashtextextended(p_catalog_item_id::text || '|' || coalesce(p_branch_id, ''), 0)
  );

  SELECT coalesce(max(version), 0) + 1
    INTO v_version
    FROM public.catalog_item_prices
   WHERE catalog_item_id = p_catalog_item_id
     AND coalesce(branch_id, '') = coalesce(p_branch_id, '');

  INSERT INTO public.catalog_item_prices(
    tenant_id, catalog_item_id, branch_id, currency, unit_price,
    version, effective_from, effective_to
  ) VALUES (
    p_tenant_id, p_catalog_item_id, p_branch_id, upper(trim(p_currency)),
    p_unit_price, v_version, coalesce(p_effective_from, now()), p_effective_to
  )
  RETURNING id INTO v_id;

  RETURN jsonb_build_object('id', v_id, 'version', v_version);
END
$function$;
DO $postflight$
DECLARE
  v_mantigo integer;
BEGIN
  SELECT count(*) INTO v_mantigo
  FROM pg_catalog.pg_proc p
  JOIN pg_catalog.pg_namespace n ON n.oid=p.pronamespace
  WHERE n.nspname='public'
    AND p.prosecdef
    AND p.proname = ANY(ARRAY['accept_mantigo_bid_backend','confirm_mantigo_cash_payment_backend','create_mantigo_bid_backend','create_mantigo_ride_backend','create_mantigo_ride_backend_v2','expire_stale_mantigo_rides_backend','get_mantigo_admin_dashboard_backend','get_mantigo_admin_financial_report_backend','get_mantigo_captain_earnings_backend','list_mantigo_captain_rides_backend','list_mantigo_customer_rides_backend','list_open_mantigo_rides_backend','lock_mantigo_fare_backend','mantigo_rate_ride','match_mantigo_ride_backend','review_mantigo_captain_application','set_mantigo_financial_config_backend','settle_mantigo_captain_backend','submit_mantigo_captain_application','update_mantigo_captain_presence_backend','update_mantigo_trip_status_backend'])
    AND pg_catalog.pg_get_functiondef(p.oid) ILIKE '%PERFORM public.mnty_require_confirmed_auth()%'
    AND p.proconfig @> ARRAY['search_path=public, pg_temp'];

  IF v_mantigo<>21 THEN
    RAISE EXCEPTION 'RC935_MANTIGO_CONFIRMED_AUTH_GUARD_MISSING: expected 21, found %',v_mantigo;
  END IF;

  IF pg_catalog.pg_get_functiondef('public.mnty_platform_admin_assign_custom_role(uuid,uuid,character varying,uuid,character varying,boolean,uuid)'::pg_catalog.regprocedure)
       NOT ILIKE '%TARGET_CONFIRMED_AUTH_USER_REQUIRED%' THEN
    RAISE EXCEPTION 'RC935_PLATFORM_ROLE_TARGET_MUST_BE_PERMANENT_AUTH_USER';
  END IF;

  IF (SELECT count(*) FROM pg_catalog.pg_proc p
      WHERE p.oid='public.mnty_business_employee_upsert(character varying,uuid,uuid,text,text,text,uuid,text,jsonb,character varying,uuid)'::pg_catalog.regprocedure
        AND (length(pg_catalog.pg_get_functiondef(p.oid))-length(replace(pg_catalog.pg_get_functiondef(p.oid),'u.is_anonymous is false','')))/length('u.is_anonymous is false')>=2)<>1 THEN
    RAISE EXCEPTION 'RC935_EMPLOYEE_TARGET_MUST_BE_PERMANENT_AUTH_USER';
  END IF;

  IF pg_catalog.has_function_privilege('anon','public.mnty_require_confirmed_auth()','EXECUTE')
     OR NOT pg_catalog.has_function_privilege('authenticated','public.mnty_require_confirmed_auth()','EXECUTE') THEN
    RAISE EXCEPTION 'RC935_CONFIRMED_AUTH_HELPER_ACL_INVALID';
  END IF;
END;
$postflight$;

COMMIT;
