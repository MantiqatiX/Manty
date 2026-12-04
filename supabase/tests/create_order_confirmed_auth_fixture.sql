DO $roles$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='anon') THEN CREATE ROLE anon NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='authenticated') THEN CREATE ROLE authenticated NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname='service_role') THEN CREATE ROLE service_role NOLOGIN BYPASSRLS; END IF;
END;
$roles$;

CREATE SCHEMA auth;
CREATE SCHEMA extensions;
GRANT USAGE ON SCHEMA auth TO PUBLIC;

CREATE OR REPLACE FUNCTION auth.uid()
RETURNS uuid
LANGUAGE sql STABLE
AS $$
  SELECT NULLIF(pg_catalog.current_setting('request.jwt.claim.sub', true), '')::uuid;
$$;

CREATE OR REPLACE FUNCTION auth.jwt()
RETURNS jsonb
LANGUAGE sql STABLE
AS $$
  SELECT NULLIF(pg_catalog.current_setting('request.jwt.claims', true), '')::jsonb;
$$;

GRANT EXECUTE ON FUNCTION auth.uid() TO PUBLIC;
GRANT EXECUTE ON FUNCTION auth.jwt() TO PUBLIC;

-- The function's row variables require these relation row types at CREATE time.
CREATE TABLE public.orders (id uuid);
CREATE TABLE public.catalog_business_settings (id uuid);
CREATE TABLE public.businesses (id uuid);
CREATE TABLE public.catalog_items (id uuid);
CREATE TABLE public.catalog_item_prices (id uuid);

-- The real function reaches digest only after identity, request, membership,
-- catalog, and price validation. This stub satisfies the migration preflight;
-- no test invokes the pricing path.
CREATE FUNCTION extensions.digest(text, text)
RETURNS bytea
LANGUAGE sql IMMUTABLE
AS $$ SELECT decode('00', 'hex') $$;

CREATE FUNCTION public.create_order_backend(
  uuid, character varying, uuid, character varying, uuid, character varying,
  numeric, numeric, numeric, numeric, numeric, character varying,
  text, text, text, jsonb, text, jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  RETURN '{}'::jsonb;
END;
$$;

GRANT EXECUTE ON FUNCTION public.create_order_backend(
  uuid, character varying, uuid, character varying, uuid, character varying,
  numeric, numeric, numeric, numeric, numeric, character varying,
  text, text, text, jsonb, text, jsonb
) TO authenticated, service_role;
