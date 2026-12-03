-- RC940: forward repair for the public provider-profile base-table SELECT grant.
-- Live Production ACL inspection on 2026-12-04 confirmed anon still has SELECT.
-- Public provider discovery continues through curated service-role Edge projections.
-- This does not alter authenticated or service_role table privileges.
REVOKE ALL PRIVILEGES ON TABLE public.marketing_provider_profiles FROM anon;
