-- Runtime integration contract for the owner profile RPC.
-- This file is executed only by the isolated forward-migration replay workflow.
-- All fixture writes are rolled back before the test finishes.
BEGIN;

DO $test$
DECLARE
  v_tenant_id varchar := 'MNTY-PLATFORM';
  v_business_id uuid;
  v_branch_id varchar := 'MNTY-HOMEWARES-QADAM-ALSAAD-MAIN';
  v_owner_id uuid := 'f7914ac7-4b03-4456-afdd-e386f2ac6a5b';
  v_owner_membership_id text;
  v_owner_permissions jsonb;
  v_original_bizcatalog jsonb;
  v_manager_id uuid := 'a631baef-8347-4dd2-a8c5-6d5b5e3e0f44';
  v_branch_admin_id uuid := 'b742c5ff-9458-4ee3-b9d6-7e6c6f4f1a55';
  v_provider_id uuid;
  v_result jsonb;
  v_settings jsonb;
  v_original_cover_url text;
  v_error text;
BEGIN
  SELECT b.id INTO v_business_id
    FROM public.businesses b
   WHERE b.tenant_id = v_tenant_id
     AND b.code = 'MNTY-HOMEWARES-QADAM-ALSAAD'
     AND upper(b.status) = 'ACTIVE'
   LIMIT 1;

  IF v_business_id IS NULL THEN
    RAISE EXCEPTION 'OWNER_PROFILE_TEST_BUSINESS_FIXTURE_MISSING';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.branches br
     WHERE br.id = v_branch_id AND br.business_id = v_business_id
       AND br.tenant_id = v_tenant_id AND upper(br.status) = 'ACTIVE'
  ) THEN
    RAISE EXCEPTION 'OWNER_PROFILE_TEST_BRANCH_FIXTURE_MISSING';
  END IF;

  INSERT INTO auth.users
    (id, aud, role, email, encrypted_password, email_confirmed_at,
     raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
     is_sso_user, is_anonymous)
  VALUES
    (v_manager_id, 'authenticated', 'authenticated',
     'owner-profile-manager-fixture@example.invalid', '',
     now(), '{"provider":"email","providers":["email"]}'::jsonb,
     '{"test_fixture":true}'::jsonb, now(), now(), false, false),
    (v_branch_admin_id, 'authenticated', 'authenticated',
     'owner-profile-branch-admin-fixture@example.invalid', '',
     now(), '{"provider":"email","providers":["email"]}'::jsonb,
     '{"test_fixture":true}'::jsonb, now(), now(), false, false)
  ON CONFLICT (id) DO NOTHING;

  -- Reuse pre-existing membership fixtures when the unique business/scope
  -- membership already exists; do not assume the surrogate ID is the conflict key.
  IF NOT EXISTS (
    SELECT 1 FROM public.user_memberships m
     WHERE m.user_id = v_owner_id AND m.tenant_id = v_tenant_id
       AND m.business_id = v_business_id AND m.branch_id IS NULL
  ) THEN
    INSERT INTO public.user_memberships
      (id, user_id, tenant_id, business_id, branch_id, role, permissions, status)
    VALUES
      ('OWNER-PROFILE-TEST-OWNER', v_owner_id, v_tenant_id, v_business_id,
       NULL, 'OWNER', '["*"]'::jsonb, 'ACTIVE');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.user_memberships m
     WHERE m.user_id = v_manager_id AND m.tenant_id = v_tenant_id
       AND m.business_id = v_business_id AND m.branch_id = v_branch_id
  ) THEN
    INSERT INTO public.user_memberships
      (id, user_id, tenant_id, business_id, branch_id, role, permissions, status)
    VALUES
      ('OWNER-PROFILE-TEST-MANAGER', v_manager_id, v_tenant_id, v_business_id,
       v_branch_id, 'MANAGER', '[]'::jsonb, 'ACTIVE');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.user_memberships m
     WHERE m.user_id = v_branch_admin_id AND m.tenant_id = v_tenant_id
       AND m.business_id = v_business_id AND m.branch_id = v_branch_id
       AND upper(m.role::text) = 'ADMIN'
  ) THEN
    INSERT INTO public.user_memberships
      (id, user_id, tenant_id, business_id, branch_id, role, permissions, status)
    VALUES
      ('OWNER-PROFILE-TEST-BRANCH-ADMIN', v_branch_admin_id, v_tenant_id, v_business_id,
       v_branch_id, 'ADMIN', '["*"]'::jsonb, 'ACTIVE');
  END IF;

  INSERT INTO public.marketing_provider_profiles
    (provider_kind, business_id, owner_user_id, name_ar, slug, status)
  VALUES
    ('OFFICIAL', v_business_id, v_owner_id,
     'Owner Profile Test', 'owner-profile-persistence-integration-test', 'ACTIVE')
  RETURNING id INTO v_provider_id;

  UPDATE public.businesses
     SET settings = coalesce(settings, '{}'::jsonb) || jsonb_build_object(
       'catalog_public_enabled', true,
       'unrelated_settings_marker', 'keep-top-level',
       'catalog_profile', jsonb_build_object(
         'google_maps_url', 'https://maps.google.com/?q=owner-profile-test',
         'custom_preserved_key', 'keep-me',
         'logo_url', 'https://cdn.example.test/before-logo.webp',
         'cover_url', 'https://cdn.example.test/before-cover.webp',
         'bio', 'before'
       )
     )
   WHERE id = v_business_id AND tenant_id = v_tenant_id;

  PERFORM set_config('request.jwt.claim.sub', v_owner_id::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', v_owner_id::text, 'role', 'authenticated', 'is_anonymous', false)::text,
    true);

  v_result := public.upsert_catalog_business_profile_backend(
    v_tenant_id, v_business_id, v_branch_id,
    'Owner Profile Test Updated', 'updated bio', '+201000000000',
    'Test Street', 'Test Governorate', 'Test Markaz', 'Test District',
    'Sun-Thu 9:00-17:00', '', '', false
  );

  IF v_result->>'success' IS DISTINCT FROM 'true' THEN
    RAISE EXCEPTION 'OWNER_PROFILE_RPC_DID_NOT_SUCCEED: %', v_result;
  END IF;
  IF v_result->'publicEnabled' IS DISTINCT FROM 'true'::jsonb THEN
    RAISE EXCEPTION 'OWNER_PROFILE_RPC_RETURNED_STALE_PUBLICATION_STATE: %', v_result;
  END IF;

  SELECT settings INTO v_settings
    FROM public.businesses WHERE id = v_business_id AND tenant_id = v_tenant_id;

  IF v_settings->'catalog_public_enabled' IS DISTINCT FROM 'true'::jsonb THEN
    RAISE EXCEPTION 'OWNER_PROFILE_RPC_CHANGED_PUBLICATION_STATE';
  END IF;
  IF v_settings->'catalog_profile'->>'google_maps_url' IS DISTINCT FROM 'https://maps.google.com/?q=owner-profile-test'
     OR v_settings->'catalog_profile'->>'custom_preserved_key' IS DISTINCT FROM 'keep-me'
     OR v_settings->'catalog_profile'->>'bio' IS DISTINCT FROM 'updated bio' THEN
    RAISE EXCEPTION 'OWNER_PROFILE_RPC_FAILED_TO_MERGE_PROFILE_METADATA: %', v_settings->'catalog_profile';
  END IF;

  -- RC928: standard profile fields + optional metadata + promotional gallery
  -- are persisted in one transaction under the same business-row lock.
  v_result := public.upsert_catalog_business_profile_atomic_backend(
    v_tenant_id, v_business_id, v_branch_id,
    'Owner Profile Gallery Test', 'atomic gallery bio', '+201000000000',
    'Gallery Test Street', 'Test Governorate', 'Test Markaz', 'Test District',
    'Sun-Thu 9:00-17:00', '', '', false,
    jsonb_build_object(
      'facebook_url', 'https://facebook.com/owner-profile-gallery-test',
      'additional_contact_phones', jsonb_build_array('+201011111111', '+201022222222'),
      'promotional_images', jsonb_build_array(
        'https://cdn.example.test/promo-1.webp',
        'https://cdn.example.test/promo-1.webp',
        'https://cdn.example.test/promo-2.webp'
      ),
      'public_contact_enabled', false
    )
  );

  IF v_result->>'success' IS DISTINCT FROM 'true' THEN
    RAISE EXCEPTION 'RC928_ATOMIC_PROFILE_RPC_DID_NOT_SUCCEED: %', v_result;
  END IF;
  IF v_result->'previousPublicContactEnabled' IS DISTINCT FROM 'false'::jsonb THEN
    RAISE EXCEPTION 'RC928_PREVIOUS_PUBLIC_CONTACT_STATE_WRONG: %', v_result;
  END IF;

  SELECT settings INTO v_settings
    FROM public.businesses WHERE id = v_business_id AND tenant_id = v_tenant_id;

  IF v_settings->'catalog_profile'->>'bio' IS DISTINCT FROM 'atomic gallery bio'
     OR v_settings->'catalog_profile'->>'facebook_url' IS DISTINCT FROM 'https://facebook.com/owner-profile-gallery-test'
     OR v_settings->'catalog_profile'->'promotional_images' IS DISTINCT FROM
       '["https://cdn.example.test/promo-1.webp","https://cdn.example.test/promo-2.webp"]'::jsonb
     OR jsonb_array_length(v_settings->'catalog_profile'->'additional_contact_phones') IS DISTINCT FROM 2
     OR v_settings->'catalog_profile'->>'google_maps_url' IS DISTINCT FROM 'https://maps.google.com/?q=owner-profile-test'
     OR v_settings->'catalog_profile'->>'custom_preserved_key' IS DISTINCT FROM 'keep-me'
     OR v_settings->'catalog_profile'->>'public_contact_enabled' IS DISTINCT FROM 'false'
     OR v_settings->'catalog_profile'->>'public_contact_consent_audit_verified' IS DISTINCT FROM 'false' THEN
    RAISE EXCEPTION 'RC928_ATOMIC_PROFILE_MERGE_OR_GALLERY_FAILED: %', v_settings->'catalog_profile';
  END IF;
  v_original_cover_url := v_settings->'catalog_profile'->>'cover_url';

  -- Dedicated branding writes update exactly one image and preserve the current profile.
  v_result := public.update_catalog_business_image_backend(
    v_tenant_id, v_business_id, v_branch_id, 'logo',
    'https://cdn.example.test/owner-logo.webp'
  );
  IF v_result->>'success' IS DISTINCT FROM 'true'
     OR v_result->>'imageKind' IS DISTINCT FROM 'logo' THEN
    RAISE EXCEPTION 'CATALOG_IMAGE_LOGO_RPC_DID_NOT_SUCCEED: %', v_result;
  END IF;

  SELECT settings INTO v_settings
    FROM public.businesses WHERE id = v_business_id AND tenant_id = v_tenant_id;
  IF v_settings->'catalog_profile'->>'logo_url' IS DISTINCT FROM 'https://cdn.example.test/owner-logo.webp'
     OR v_settings->'catalog_profile'->>'cover_url' IS DISTINCT FROM v_original_cover_url
     OR v_settings->'catalog_profile'->>'bio' IS DISTINCT FROM 'atomic gallery bio'
     OR v_settings->'catalog_profile'->>'google_maps_url' IS DISTINCT FROM 'https://maps.google.com/?q=owner-profile-test'
     OR v_settings->'catalog_profile'->>'custom_preserved_key' IS DISTINCT FROM 'keep-me'
     OR v_settings->'catalog_profile'->'promotional_images' IS DISTINCT FROM
       '["https://cdn.example.test/promo-1.webp","https://cdn.example.test/promo-2.webp"]'::jsonb
     OR v_settings->'catalog_profile'->>'logo_image_source' IS DISTINCT FROM 'owner'
     OR v_settings->'catalog_profile'->>'cover_image_source' IS DISTINCT FROM 'auto'
     OR v_settings->>'unrelated_settings_marker' IS DISTINCT FROM 'keep-top-level' THEN
    RAISE EXCEPTION 'CATALOG_IMAGE_LOGO_WRITE_CHANGED_UNRELATED_PROFILE_FIELDS: %', v_settings;
  END IF;

  v_result := public.update_catalog_business_image_backend(
    v_tenant_id, v_business_id, v_branch_id, 'cover',
    'https://cdn.example.test/owner-cover.webp'
  );
  IF v_result->>'success' IS DISTINCT FROM 'true'
     OR v_result->>'imageKind' IS DISTINCT FROM 'cover' THEN
    RAISE EXCEPTION 'CATALOG_IMAGE_COVER_RPC_DID_NOT_SUCCEED: %', v_result;
  END IF;

  SELECT settings INTO v_settings
    FROM public.businesses WHERE id = v_business_id AND tenant_id = v_tenant_id;
  IF v_settings->'catalog_profile'->>'logo_url' IS DISTINCT FROM 'https://cdn.example.test/owner-logo.webp'
     OR v_settings->'catalog_profile'->>'cover_url' IS DISTINCT FROM 'https://cdn.example.test/owner-cover.webp'
     OR v_settings->'catalog_profile'->>'bio' IS DISTINCT FROM 'atomic gallery bio'
     OR v_settings->'catalog_profile'->'promotional_images' IS DISTINCT FROM
       '["https://cdn.example.test/promo-1.webp","https://cdn.example.test/promo-2.webp"]'::jsonb
     OR v_settings->'catalog_profile'->>'logo_image_source' IS DISTINCT FROM 'owner'
     OR v_settings->'catalog_profile'->>'cover_image_source' IS DISTINCT FROM 'owner'
     OR v_settings->>'unrelated_settings_marker' IS DISTINCT FROM 'keep-top-level' THEN
    RAISE EXCEPTION 'CATALOG_IMAGE_COVER_WRITE_CHANGED_UNRELATED_PROFILE_FIELDS: %', v_settings;
  END IF;

  -- Direct RPC calls must retain the same catalog write permission gate as Edge.
  SELECT m.id, m.permissions
    INTO v_owner_membership_id, v_owner_permissions
    FROM public.user_memberships m
   WHERE m.user_id = v_owner_id
     AND m.tenant_id = v_tenant_id
     AND m.business_id = v_business_id
     AND m.branch_id IS NULL
     AND upper(m.role::text) = 'OWNER'
   LIMIT 1;
  IF v_owner_membership_id IS NULL THEN
    RAISE EXCEPTION 'CATALOG_IMAGE_OWNER_MEMBERSHIP_FIXTURE_MISSING';
  END IF;
  UPDATE public.user_memberships
     SET permissions = '{"catalog_read_only":true}'::jsonb
   WHERE id = v_owner_membership_id;
  BEGIN
    PERFORM public.update_catalog_business_image_backend(
      v_tenant_id, v_business_id, v_branch_id, 'logo',
      'https://cdn.example.test/read-only-bypass.webp'
    );
    RAISE EXCEPTION 'CATALOG_IMAGE_CATALOG_READ_ONLY_WAS_BYPASSED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error = 'CATALOG_IMAGE_CATALOG_READ_ONLY_WAS_BYPASSED' THEN RAISE; END IF;
    IF v_error NOT LIKE '%CATALOG_READ_ONLY%' THEN
      RAISE EXCEPTION 'CATALOG_IMAGE_EXPECTED_READ_ONLY_DENIAL_BUT_GOT: %', v_error;
    END IF;
  END;
  UPDATE public.user_memberships
     SET permissions = v_owner_permissions
   WHERE id = v_owner_membership_id;

  -- Direct RPC calls must enforce both subscription freeze indicators inside the DB.
  SELECT coalesce(settings->'bizcatalog', '{}'::jsonb)
    INTO v_original_bizcatalog
    FROM public.businesses
   WHERE id = v_business_id AND tenant_id = v_tenant_id;

  UPDATE public.businesses
     SET settings = pg_catalog.jsonb_set(
       coalesce(settings, '{}'::jsonb), '{bizcatalog}',
       v_original_bizcatalog || '{"isFrozen":true}'::jsonb, true
     )
   WHERE id = v_business_id AND tenant_id = v_tenant_id;
  BEGIN
    PERFORM public.update_catalog_business_image_backend(
      v_tenant_id, v_business_id, v_branch_id, 'logo',
      'https://cdn.example.test/frozen-bypass.webp'
    );
    RAISE EXCEPTION 'CATALOG_IMAGE_SUBSCRIPTION_FREEZE_WAS_BYPASSED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error = 'CATALOG_IMAGE_SUBSCRIPTION_FREEZE_WAS_BYPASSED' THEN RAISE; END IF;
    IF v_error NOT LIKE '%SUBSCRIPTION_FROZEN%' THEN
      RAISE EXCEPTION 'CATALOG_IMAGE_EXPECTED_SUBSCRIPTION_FREEZE_DENIAL_BUT_GOT: %', v_error;
    END IF;
  END;

  UPDATE public.businesses
     SET settings = pg_catalog.jsonb_set(
       coalesce(settings, '{}'::jsonb), '{bizcatalog}', v_original_bizcatalog, true
     )
   WHERE id = v_business_id AND tenant_id = v_tenant_id;
  UPDATE public.businesses
     SET settings = pg_catalog.jsonb_set(
       coalesce(settings, '{}'::jsonb), '{bizcatalog}',
       v_original_bizcatalog || '{"paymentStatus":"frozen"}'::jsonb, true
     )
   WHERE id = v_business_id AND tenant_id = v_tenant_id;
  BEGIN
    PERFORM public.update_catalog_business_image_backend(
      v_tenant_id, v_business_id, v_branch_id, 'cover',
      'https://cdn.example.test/payment-frozen-bypass.webp'
    );
    RAISE EXCEPTION 'CATALOG_IMAGE_PAYMENT_STATUS_FREEZE_WAS_BYPASSED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error = 'CATALOG_IMAGE_PAYMENT_STATUS_FREEZE_WAS_BYPASSED' THEN RAISE; END IF;
    IF v_error NOT LIKE '%SUBSCRIPTION_FROZEN%' THEN
      RAISE EXCEPTION 'CATALOG_IMAGE_EXPECTED_PAYMENT_FREEZE_DENIAL_BUT_GOT: %', v_error;
    END IF;
  END;
  UPDATE public.businesses
     SET settings = pg_catalog.jsonb_set(
       coalesce(settings, '{}'::jsonb), '{bizcatalog}', v_original_bizcatalog, true
     )
   WHERE id = v_business_id AND tenant_id = v_tenant_id;

  -- Invalid image URLs and missing image kinds are rejected without partial writes.
  BEGIN
    PERFORM public.update_catalog_business_image_backend(
      v_tenant_id, v_business_id, v_branch_id, 'cover',
      'http://not-https.example.test/invalid.webp'
    );
    RAISE EXCEPTION 'CATALOG_IMAGE_INVALID_URL_WAS_ALLOWED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error = 'CATALOG_IMAGE_INVALID_URL_WAS_ALLOWED' THEN RAISE; END IF;
    IF v_error NOT LIKE '%INVALID_BUSINESS_IMAGE_URL%' THEN
      RAISE EXCEPTION 'CATALOG_IMAGE_EXPECTED_INVALID_URL_DENIAL_BUT_GOT: %', v_error;
    END IF;
  END;

  BEGIN
    PERFORM public.update_catalog_business_image_backend(
      v_tenant_id, v_business_id, v_branch_id, NULL,
      'https://cdn.example.test/should-not-write.webp'
    );
    RAISE EXCEPTION 'CATALOG_IMAGE_MISSING_KIND_WAS_ALLOWED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error = 'CATALOG_IMAGE_MISSING_KIND_WAS_ALLOWED' THEN RAISE; END IF;
    IF v_error NOT LIKE '%INVALID_BUSINESS_IMAGE_INPUT%' THEN
      RAISE EXCEPTION 'CATALOG_IMAGE_EXPECTED_MISSING_KIND_DENIAL_BUT_GOT: %', v_error;
    END IF;
  END;

  SELECT settings INTO v_settings
    FROM public.businesses WHERE id = v_business_id AND tenant_id = v_tenant_id;
  IF v_settings->'catalog_profile'->>'logo_url' IS DISTINCT FROM 'https://cdn.example.test/owner-logo.webp'
     OR v_settings->'catalog_profile'->>'cover_url' IS DISTINCT FROM 'https://cdn.example.test/owner-cover.webp' THEN
    RAISE EXCEPTION 'CATALOG_IMAGE_INVALID_WRITE_PARTIALLY_CHANGED_PROFILE: %', v_settings->'catalog_profile';
  END IF;

  -- Invalid gallery URLs are rejected before the canonical profile RPC runs.
  BEGIN
    PERFORM public.upsert_catalog_business_profile_atomic_backend(
      v_tenant_id, v_business_id, v_branch_id,
      'Should Roll Back', 'must not replace profile', '+201000000000',
      'Test Street', 'Test Governorate', 'Test Markaz', 'Test District',
      'Sun-Thu 9:00-17:00', '', '', false,
      jsonb_build_object('promotional_images', jsonb_build_array('http://not-https.example.test/image.webp'))
    );
    RAISE EXCEPTION 'RC928_INVALID_GALLERY_URL_WAS_ALLOWED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error = 'RC928_INVALID_GALLERY_URL_WAS_ALLOWED' THEN RAISE; END IF;
    IF v_error NOT LIKE '%INVALID_PROMOTIONAL_IMAGE_URL%' THEN
      RAISE EXCEPTION 'RC928_EXPECTED_INVALID_GALLERY_DENIAL_BUT_GOT: %', v_error;
    END IF;
  END;

  SELECT settings INTO v_settings
    FROM public.businesses WHERE id = v_business_id AND tenant_id = v_tenant_id;
  IF v_settings->'catalog_profile'->>'bio' IS DISTINCT FROM 'atomic gallery bio'
     OR v_settings->'catalog_profile'->'promotional_images' IS DISTINCT FROM
       '["https://cdn.example.test/promo-1.webp","https://cdn.example.test/promo-2.webp"]'::jsonb THEN
    RAISE EXCEPTION 'RC928_INVALID_GALLERY_PARTIALLY_CHANGED_PROFILE: %', v_settings->'catalog_profile';
  END IF;

  -- More than ten URLs is rejected; no partial profile update is allowed.
  BEGIN
    PERFORM public.upsert_catalog_business_profile_atomic_backend(
      v_tenant_id, v_business_id, v_branch_id,
      'Gallery Limit Edit', 'must not persist', '+201000000000',
      'Test Street', 'Test Governorate', 'Test Markaz', 'Test District',
      'Sun-Thu 9:00-17:00', '', '', false,
      jsonb_build_object('promotional_images', (
        SELECT pg_catalog.jsonb_agg('https://cdn.example.test/limit-' || n || '.webp')
          FROM generate_series(1, 11) AS n
      ))
    );
    RAISE EXCEPTION 'RC928_OVER_LIMIT_GALLERY_WAS_ALLOWED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error = 'RC928_OVER_LIMIT_GALLERY_WAS_ALLOWED' THEN RAISE; END IF;
    IF v_error NOT LIKE '%INVALID_PROMOTIONAL_IMAGES%' THEN
      RAISE EXCEPTION 'RC928_EXPECTED_OVER_LIMIT_DENIAL_BUT_GOT: %', v_error;
    END IF;
  END;

  SELECT settings INTO v_settings
    FROM public.businesses WHERE id = v_business_id AND tenant_id = v_tenant_id;
  IF v_settings->'catalog_profile'->>'bio' IS DISTINCT FROM 'atomic gallery bio'
     OR v_settings->'catalog_profile'->'promotional_images' IS DISTINCT FROM
       '["https://cdn.example.test/promo-1.webp","https://cdn.example.test/promo-2.webp"]'::jsonb THEN
    RAISE EXCEPTION 'RC928_OVER_LIMIT_GALLERY_PARTIALLY_CHANGED_PROFILE: %', v_settings->'catalog_profile';
  END IF;

  -- Authenticated identity with a valid subject but a missing is_anonymous claim is denied.
  PERFORM set_config('request.jwt.claim.sub', v_owner_id::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', v_owner_id::text, 'role', 'authenticated')::text, true);
  BEGIN
    PERFORM public.upsert_catalog_business_profile_atomic_backend(
      v_tenant_id, v_business_id, v_branch_id,
      'Missing Claim Edit', 'must be denied', '+201000000000',
      'Test Street', 'Test Governorate', 'Test Markaz', 'Test District',
      'Sun-Thu 9:00-17:00', '', '', false, '{}'::jsonb
    );
    RAISE EXCEPTION 'RC928_MISSING_IDENTITY_CLAIM_WAS_ALLOWED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error = 'RC928_MISSING_IDENTITY_CLAIM_WAS_ALLOWED' THEN RAISE; END IF;
    IF v_error NOT LIKE '%UNAUTHENTICATED%' THEN
      RAISE EXCEPTION 'RC928_EXPECTED_MISSING_CLAIM_DENIAL_BUT_GOT: %', v_error;
    END IF;
  END;

  BEGIN
    PERFORM public.update_catalog_business_image_backend(
      v_tenant_id, v_business_id, v_branch_id, 'logo',
      'https://cdn.example.test/missing-claim-logo.webp'
    );
    RAISE EXCEPTION 'CATALOG_IMAGE_MISSING_IDENTITY_CLAIM_WAS_ALLOWED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error = 'CATALOG_IMAGE_MISSING_IDENTITY_CLAIM_WAS_ALLOWED' THEN RAISE; END IF;
    IF v_error NOT LIKE '%UNAUTHENTICATED%' THEN
      RAISE EXCEPTION 'CATALOG_IMAGE_EXPECTED_MISSING_CLAIM_DENIAL_BUT_GOT: %', v_error;
    END IF;
  END;

  -- Anonymous Auth is denied even when auth.uid() is the actual owner.
  PERFORM set_config('request.jwt.claim.sub', v_owner_id::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', v_owner_id::text, 'role', 'authenticated', 'is_anonymous', true)::text, true);
  BEGIN
    PERFORM public.upsert_catalog_business_profile_atomic_backend(
      v_tenant_id, v_business_id, v_branch_id,
      'Anonymous Owner Edit', 'must be denied', '+201000000000',
      'Test Street', 'Test Governorate', 'Test Markaz', 'Test District',
      'Sun-Thu 9:00-17:00', '', '', false, '{}'::jsonb
    );
    RAISE EXCEPTION 'RC928_ANONYMOUS_AUTH_WRITE_WAS_ALLOWED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error = 'RC928_ANONYMOUS_AUTH_WRITE_WAS_ALLOWED' THEN RAISE; END IF;
    IF v_error NOT LIKE '%UNAUTHENTICATED%' THEN
      RAISE EXCEPTION 'RC928_EXPECTED_ANONYMOUS_DENIAL_BUT_GOT: %', v_error;
    END IF;
  END;

  BEGIN
    PERFORM public.update_catalog_business_image_backend(
      v_tenant_id, v_business_id, v_branch_id, 'cover',
      'https://cdn.example.test/anonymous-cover.webp'
    );
    RAISE EXCEPTION 'CATALOG_IMAGE_ANONYMOUS_AUTH_WRITE_WAS_ALLOWED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error = 'CATALOG_IMAGE_ANONYMOUS_AUTH_WRITE_WAS_ALLOWED' THEN RAISE; END IF;
    IF v_error NOT LIKE '%UNAUTHENTICATED%' THEN
      RAISE EXCEPTION 'CATALOG_IMAGE_EXPECTED_ANONYMOUS_DENIAL_BUT_GOT: %', v_error;
    END IF;
  END;

  -- Restore the confirmed owner identity before testing the branch manager.
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', v_manager_id::text, 'role', 'authenticated', 'is_anonymous', false)::text,
    true);
  PERFORM set_config('request.jwt.claim.sub', v_manager_id::text, true);

  -- A branch-scoped manager must not update the business-wide profile.
  PERFORM set_config('request.jwt.claim.sub', v_manager_id::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', v_manager_id::text, 'role', 'authenticated', 'is_anonymous', false)::text,
    true);

  BEGIN
    PERFORM public.upsert_catalog_business_profile_atomic_backend(
      v_tenant_id, v_business_id, v_branch_id,
      'Unauthorized Manager Edit', 'should be denied', '+201000000000',
      'Test Street', 'Test Governorate', 'Test Markaz', 'Test District',
      'Sun-Thu 9:00-17:00', '', '', false,
      jsonb_build_object('promotional_images', jsonb_build_array('https://cdn.example.test/manager-spoof.webp'))
    );
    RAISE EXCEPTION 'OWNER_PROFILE_BRANCH_MANAGER_WRITE_WAS_ALLOWED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error = 'OWNER_PROFILE_BRANCH_MANAGER_WRITE_WAS_ALLOWED' THEN
      RAISE;
    END IF;
    IF v_error NOT LIKE '%CATALOG_PROFILE_WRITE_FORBIDDEN%' THEN
      RAISE EXCEPTION 'OWNER_PROFILE_EXPECTED_MANAGER_DENIAL_BUT_GOT: %', v_error;
    END IF;
  END;

  BEGIN
    PERFORM public.update_catalog_business_image_backend(
      v_tenant_id, v_business_id, v_branch_id, 'logo',
      'https://cdn.example.test/manager-logo-spoof.webp'
    );
    RAISE EXCEPTION 'CATALOG_IMAGE_BRANCH_MANAGER_WRITE_WAS_ALLOWED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error = 'CATALOG_IMAGE_BRANCH_MANAGER_WRITE_WAS_ALLOWED' THEN RAISE; END IF;
    IF v_error NOT LIKE '%CATALOG_PROFILE_WRITE_FORBIDDEN%' THEN
      RAISE EXCEPTION 'CATALOG_IMAGE_EXPECTED_MANAGER_DENIAL_BUT_GOT: %', v_error;
    END IF;
  END;

  -- A branch-scoped ADMIN is not a business-wide profile owner either.
  PERFORM set_config('request.jwt.claim.sub', v_branch_admin_id::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', v_branch_admin_id::text, 'role', 'authenticated', 'is_anonymous', false)::text,
    true);
  BEGIN
    PERFORM public.update_catalog_business_image_backend(
      v_tenant_id, v_business_id, v_branch_id, 'logo',
      'https://cdn.example.test/branch-admin-logo-spoof.webp'
    );
    RAISE EXCEPTION 'CATALOG_IMAGE_BRANCH_ADMIN_WRITE_WAS_ALLOWED';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_error = MESSAGE_TEXT;
    IF v_error = 'CATALOG_IMAGE_BRANCH_ADMIN_WRITE_WAS_ALLOWED' THEN RAISE; END IF;
    IF v_error NOT LIKE '%CATALOG_PROFILE_WRITE_FORBIDDEN%' THEN
      RAISE EXCEPTION 'CATALOG_IMAGE_EXPECTED_BRANCH_ADMIN_DENIAL_BUT_GOT: %', v_error;
    END IF;
  END;

  RAISE NOTICE 'PASS: owner profile merge preserves metadata and publication state; independent branding writes change one image only; branch manager/admin are denied';
END
$test$;

ROLLBACK;
