-- RC933 regression: even a registry-listed identity is not a platform root while its JWT is Anonymous Auth.
-- Run after rc484_platform_admin_integration.sql on the disposable PostgreSQL 17 fixture.
SET ROLE authenticated;
DO $anonymous$
BEGIN
  PERFORM pg_catalog.set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000003',true);
  PERFORM pg_catalog.set_config(
    'request.jwt.claims',
    '{"sub":"10000000-0000-4000-8000-000000000003","is_anonymous":true}',
    true
  );
  IF public.is_platform_admin() THEN
    RAISE EXCEPTION 'RC933_ANONYMOUS_AUTH_PLATFORM_ROOT_BYPASS';
  END IF;

  PERFORM pg_catalog.set_config(
    'request.jwt.claims',
    '{"sub":"10000000-0000-4000-8000-000000000003"}',
    true
  );
  IF public.is_platform_admin() THEN
    RAISE EXCEPTION 'RC933_MISSING_ANONYMOUS_CLAIM_PLATFORM_ROOT_BYPASS';
  END IF;

  PERFORM pg_catalog.set_config(
    'request.jwt.claims',
    '{"sub":"10000000-0000-4000-8000-000000000003","is_anonymous":false}',
    true
  );
  IF NOT public.is_platform_admin() THEN
    RAISE EXCEPTION 'RC933_CONFIRMED_REGISTERED_PLATFORM_ROOT_DENIED';
  END IF;

  PERFORM pg_catalog.set_config('request.jwt.claim.sub','',true);
  PERFORM pg_catalog.set_config('request.jwt.claims','{}',true);
  IF public.is_platform_admin() THEN
    RAISE EXCEPTION 'RC933_NULL_AUTH_UID_PLATFORM_ROOT_BYPASS';
  END IF;
END;
$anonymous$;
RESET ROLE;
