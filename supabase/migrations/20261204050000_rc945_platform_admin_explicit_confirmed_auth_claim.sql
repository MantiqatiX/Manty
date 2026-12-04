-- RC945: close the missing-anonymous-claim gap in the registry-backed platform root helper.
-- Keep the existing function owner and ACL; only tighten the JWT identity predicate.
BEGIN;

CREATE OR REPLACE FUNCTION public.mnty_is_registered_platform_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $function$
  SELECT
    (SELECT auth.uid()) IS NOT NULL
    AND (SELECT auth.jwt() ->> 'is_anonymous') = 'false'
    AND EXISTS (
      SELECT 1
      FROM private.platform_admins AS platform_admin
      WHERE platform_admin.user_id = (SELECT auth.uid())
    );
$function$;

COMMENT ON FUNCTION public.mnty_is_registered_platform_admin() IS
  'RC945: returns true only for a registry-listed, non-null Auth identity with an explicit is_anonymous=false JWT claim; missing and anonymous claims fail closed.';

COMMIT;
