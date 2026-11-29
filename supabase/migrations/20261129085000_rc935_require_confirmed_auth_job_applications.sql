-- RC935: reject anonymous Auth sessions when applying to jobs.
-- A dedicated no-login definer role can only read the columns needed for the
-- job lock/idempotency check and insert the application payload columns.
DO $role$
BEGIN
  CREATE ROLE mantiqatix_job_applicant
    NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION BYPASSRLS;
EXCEPTION WHEN duplicate_object THEN
  NULL;
END
$role$;

DO $role_profile$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_catalog.pg_roles AS r
    WHERE r.rolname = 'mantiqatix_job_applicant'
      AND NOT r.rolsuper
      AND NOT r.rolcanlogin
      AND NOT r.rolcreatedb
      AND NOT r.rolcreaterole
      AND NOT r.rolinherit
      AND NOT r.rolreplication
      AND r.rolbypassrls
  ) THEN
    RAISE EXCEPTION 'RC935_JOB_APPLICANT_ROLE_PROFILE_INVALID';
  END IF;
END
$role_profile$;


GRANT USAGE, CREATE ON SCHEMA public TO mantiqatix_job_applicant;
GRANT USAGE ON SCHEMA auth TO mantiqatix_job_applicant;
GRANT EXECUTE ON FUNCTION auth.uid() TO mantiqatix_job_applicant;
GRANT EXECUTE ON FUNCTION auth.jwt() TO mantiqatix_job_applicant;
GRANT SELECT (id, is_active) ON public.jobs TO mantiqatix_job_applicant;
GRANT UPDATE (id) ON public.jobs TO mantiqatix_job_applicant;
GRANT SELECT (id, job_id, applicant_user_id)
  ON public.job_applications TO mantiqatix_job_applicant;
GRANT INSERT (
  job_id, applicant_user_id, applicant_name, applicant_phone,
  qualifications, cv_summary_text
) ON public.job_applications TO mantiqatix_job_applicant;

CREATE OR REPLACE FUNCTION public.submit_job_application_backend(
  p_user_id uuid,
  p_job_id uuid,
  p_applicant_name text,
  p_applicant_phone text,
  p_qualifications text,
  p_cv_summary_text text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_id uuid;
  v_job_is_active boolean;
BEGIN
  IF coalesce(auth.jwt() ->> 'is_anonymous', 'true') <> 'false' THEN
    RAISE EXCEPTION 'AUTHENTICATED_USER_REQUIRED';
  END IF;

  IF p_user_id IS DISTINCT FROM auth.uid() THEN
    RAISE EXCEPTION 'AUTH_USER_MISMATCH';
  END IF;

  IF p_job_id IS NULL THEN
    RAISE EXCEPTION 'INVALID_JOB';
  END IF;

  IF nullif(trim(coalesce(p_applicant_name, '')), '') IS NULL THEN
    RAISE EXCEPTION 'APPLICANT_NAME_REQUIRED';
  END IF;
  IF nullif(trim(coalesce(p_applicant_phone, '')), '') IS NULL THEN
    RAISE EXCEPTION 'APPLICANT_PHONE_REQUIRED';
  END IF;
  IF nullif(trim(coalesce(p_qualifications, '')), '') IS NULL THEN
    RAISE EXCEPTION 'QUALIFICATIONS_REQUIRED';
  END IF;
  IF nullif(trim(coalesce(p_cv_summary_text, '')), '') IS NULL THEN
    RAISE EXCEPTION 'CV_SUMMARY_REQUIRED';
  END IF;

  -- Enforce the same payload limits at the database boundary; browser limits
  -- are UX only and can be bypassed by direct RPC calls.
  IF length(trim(p_applicant_name)) > 120 THEN
    RAISE EXCEPTION 'APPLICANT_NAME_TOO_LONG';
  END IF;
  IF length(trim(p_applicant_phone)) > 30 THEN
    RAISE EXCEPTION 'APPLICANT_PHONE_TOO_LONG';
  END IF;
  IF length(trim(p_qualifications)) > 2000 THEN
    RAISE EXCEPTION 'QUALIFICATIONS_TOO_LONG';
  END IF;
  IF length(trim(p_cv_summary_text)) > 4000 THEN
    RAISE EXCEPTION 'CV_SUMMARY_TOO_LONG';
  END IF;

  -- Serialize application submission against concurrent job deactivation.
  SELECT j.is_active
    INTO v_job_is_active
    FROM public.jobs AS j
   WHERE j.id = p_job_id
   FOR SHARE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'JOB_NOT_FOUND';
  END IF;

  -- Existing applications remain idempotent even if the employer later closes the job.
  IF EXISTS (
    SELECT 1
      FROM public.job_applications AS a
     WHERE a.job_id = p_job_id
       AND a.applicant_user_id = auth.uid()
  ) THEN
    SELECT a.id
      INTO v_id
      FROM public.job_applications AS a
     WHERE a.job_id = p_job_id
       AND a.applicant_user_id = auth.uid()
     LIMIT 1;

    RETURN jsonb_build_object('id', v_id, 'status', 'ALREADY_APPLIED');
  END IF;

  IF v_job_is_active IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'JOB_NOT_ACTIVE';
  END IF;

  INSERT INTO public.job_applications (
    job_id,
    applicant_user_id,
    applicant_name,
    applicant_phone,
    qualifications,
    cv_summary_text
  )
  VALUES (
    p_job_id,
    auth.uid(),
    trim(p_applicant_name),
    trim(p_applicant_phone),
    trim(p_qualifications),
    trim(p_cv_summary_text)
  )
  ON CONFLICT (job_id, applicant_user_id) DO NOTHING
  RETURNING id INTO v_id;

  -- A simultaneous request may pass the initial existence check before the
  -- first request commits. The unique constraint arbitrates that race; return
  -- the existing application as an idempotent success instead of leaking 23505.
  IF NOT FOUND THEN
    SELECT a.id
      INTO v_id
      FROM public.job_applications AS a
     WHERE a.job_id = p_job_id
       AND a.applicant_user_id = auth.uid()
     LIMIT 1;

    IF v_id IS NULL THEN
      RAISE EXCEPTION 'JOB_APPLICATION_CONFLICT_RETRY_REQUIRED';
    END IF;

    RETURN jsonb_build_object('id', v_id, 'status', 'ALREADY_APPLIED');
  END IF;

  RETURN jsonb_build_object('id', v_id, 'status', 'SUBMITTED');
END;
$function$;

DO $owner$
DECLARE
  v_applicant_role_oid oid;
  v_member_name record;
  v_parent_role_name record;
BEGIN
  IF NOT pg_catalog.pg_has_role(current_user, 'mantiqatix_job_applicant', 'SET') THEN
    EXECUTE pg_catalog.format(
      'GRANT mantiqatix_job_applicant TO %I WITH SET TRUE',
      current_user
    );
  END IF;

  EXECUTE 'ALTER FUNCTION public.submit_job_application_backend(uuid,uuid,text,text,text,text) OWNER TO mantiqatix_job_applicant';

  SELECT oid INTO v_applicant_role_oid
  FROM pg_catalog.pg_roles
  WHERE rolname = 'mantiqatix_job_applicant';

  FOR v_member_name IN
    SELECT
      pg_catalog.pg_get_userbyid(am.member) AS member_name,
      pg_catalog.pg_get_userbyid(am.grantor) AS grantor_name
    FROM pg_catalog.pg_auth_members AS am
    WHERE am.roleid = v_applicant_role_oid
  LOOP
    EXECUTE pg_catalog.format(
      'REVOKE mantiqatix_job_applicant FROM %I GRANTED BY %I',
      v_member_name.member_name,
      v_member_name.grantor_name
    );
  END LOOP;

  FOR v_parent_role_name IN
    SELECT
      pg_catalog.pg_get_userbyid(am.roleid) AS parent_role_name,
      pg_catalog.pg_get_userbyid(am.grantor) AS grantor_name
    FROM pg_catalog.pg_auth_members AS am
    WHERE am.member = v_applicant_role_oid
  LOOP
    EXECUTE pg_catalog.format(
      'REVOKE %I FROM mantiqatix_job_applicant GRANTED BY %I',
      v_parent_role_name.parent_role_name,
      v_parent_role_name.grantor_name
    );
  END LOOP;
END
$owner$;

DO $applicant_membership_profile$
DECLARE
  v_role_oid oid;
  v_memberships text;
BEGIN
  SELECT oid INTO v_role_oid
  FROM pg_catalog.pg_roles
  WHERE rolname = 'mantiqatix_job_applicant';

  SELECT string_agg(
    pg_catalog.format(
      'granted_role=%s member=%s',
      pg_catalog.pg_get_userbyid(am.roleid),
      pg_catalog.pg_get_userbyid(am.member)
    ),
    '; ' ORDER BY am.roleid, am.member, am.grantor
  )
  INTO v_memberships
  FROM pg_catalog.pg_auth_members AS am
  WHERE am.roleid = v_role_oid OR am.member = v_role_oid;

  IF v_role_oid IS NULL OR v_memberships IS NOT NULL THEN
    RAISE EXCEPTION 'RC935_JOB_APPLICANT_ROLE_MEMBERSHIP_REMAINS'
      USING DETAIL = coalesce(v_memberships, 'role OID not found');
  END IF;
END
$applicant_membership_profile$;
REVOKE CREATE ON SCHEMA public FROM mantiqatix_job_applicant;
REVOKE EXECUTE ON FUNCTION public.submit_job_application_backend(uuid,uuid,text,text,text,text)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.submit_job_application_backend(uuid,uuid,text,text,text,text)
  TO authenticated;
