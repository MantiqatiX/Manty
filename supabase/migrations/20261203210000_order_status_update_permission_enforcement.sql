-- Restore the order-module permission checks lost by the later status-transition replacement.
-- Preserve the current live contract: actor binding, business/branch scope, pending-only
-- customer cancellation, paid-order cancellation protection, reason bound and audit history.
-- This is a source-only forward repair; do not apply to Production before coordinated release approval.

DO $preflight$
BEGIN
  IF pg_catalog.to_regprocedure(
    'public.update_order_status_backend(uuid,character varying,uuid,character varying,text)'
  ) IS NULL THEN
    RAISE EXCEPTION 'ORDER_STATUS_PERMISSION_REPAIR_BASE_RPC_MISSING';
  END IF;

  IF pg_catalog.to_regclass('public.orders') IS NULL
     OR pg_catalog.to_regclass('public.user_memberships') IS NULL
     OR pg_catalog.to_regclass('public.payment_intents') IS NULL
     OR pg_catalog.to_regclass('public.order_status_history') IS NULL THEN
    RAISE EXCEPTION 'ORDER_STATUS_PERMISSION_REPAIR_REQUIRED_TABLE_MISSING';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM information_schema.columns
    WHERE table_schema = 'public'
      AND table_name = 'user_memberships'
      AND column_name = 'permissions'
      AND data_type = 'jsonb'
  ) THEN
    RAISE EXCEPTION 'ORDER_STATUS_PERMISSION_REPAIR_MEMBERSHIP_PERMISSIONS_MISSING';
  END IF;
END;
$preflight$;

CREATE OR REPLACE FUNCTION public.update_order_status_backend(
  p_order_id uuid,
  p_tenant_id character varying,
  p_user_id uuid,
  p_new_status character varying,
  p_reason text DEFAULT NULL::text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_order public.orders;
  v_role varchar;
  v_payment_status text;
  v_allowed boolean := false;
  v_uid uuid := auth.uid();
  v_claims jsonb := auth.jwt();
BEGIN
  -- The RPC is callable through the authenticated user JWT. A service-role
  -- wrapper must not manufacture a user identity; the actor must be this JWT's uid.
  IF p_user_id IS NULL
     OR v_uid IS NULL
     OR p_user_id IS DISTINCT FROM v_uid
     OR (v_claims ->> 'is_anonymous') IS DISTINCT FROM 'false' THEN
    RAISE EXCEPTION 'AUTH_MISMATCH';
  END IF;

  IF p_reason IS NOT NULL AND pg_catalog.length(p_reason) > 500 THEN
    RAISE EXCEPTION 'REASON_TOO_LONG';
  END IF;

  SELECT *
    INTO v_order
  FROM public.orders
  WHERE id = p_order_id
    AND tenant_id = p_tenant_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'ORDER_NOT_FOUND';
  END IF;

  -- Customers may cancel only their own unpaid order while it is still pending.
  -- This path deliberately does not require seller-side membership.
  IF v_order.customer_id = p_user_id
     AND v_order.status IN ('PENDING', 'CREATED')
     AND pg_catalog.upper(p_new_status) = 'CANCELLED' THEN
    v_allowed := true;
  END IF;

  IF NOT v_allowed THEN
    SELECT pg_catalog.upper(m.role)
      INTO v_role
    FROM public.user_memberships AS m
    WHERE m.user_id = p_user_id
      AND m.tenant_id = p_tenant_id
      AND COALESCE(m.status, 'ACTIVE') = 'ACTIVE'
      -- Explicit module-level and legacy flags are all fail-closed.
      AND COALESCE(pg_catalog.lower(m.permissions ->> 'orders_update'), 'true') <> 'false'
      AND COALESCE(pg_catalog.lower(m.permissions ->> 'orders'), 'true') <> 'false'
      AND COALESCE(pg_catalog.lower(m.permissions ->> 'orders_read_only'), 'false') <> 'true'
      AND COALESCE(pg_catalog.lower(m.permissions #>> '{modules,ORDERS}'), 'true') <> 'false'
      AND COALESCE(pg_catalog.lower(m.permissions #>> '{modules,ORDERS,update}'), 'true') <> 'false'
      AND COALESCE(pg_catalog.lower(m.permissions #>> '{modules,ORDERS,write}'), 'true') <> 'false'
      -- Unsupported JSON shapes are denied instead of being treated as an omitted permission.
      AND (
        pg_catalog.jsonb_typeof(m.permissions #> '{modules,ORDERS}') IS NULL
        OR pg_catalog.jsonb_typeof(m.permissions #> '{modules,ORDERS}') IN ('boolean', 'array', 'object', 'null')
      )
      -- Array grants must explicitly contain an update/write/manage capability.
      AND (
        pg_catalog.jsonb_typeof(m.permissions #> '{modules,ORDERS}') IS DISTINCT FROM 'array'
        OR EXISTS (
          SELECT 1
          FROM pg_catalog.jsonb_array_elements_text(
            CASE
              WHEN pg_catalog.jsonb_typeof(m.permissions #> '{modules,ORDERS}') = 'array'
                THEN m.permissions #> '{modules,ORDERS}'
              ELSE '[]'::jsonb
            END
          ) AS action(value)
          WHERE pg_catalog.lower(action.value) IN ('update', 'write', 'manage')
        )
      )
      -- Object grants must explicitly declare a write capability and must not
      -- disable any declared update/write/manage flag.
      AND (
        pg_catalog.jsonb_typeof(m.permissions #> '{modules,ORDERS}') IS DISTINCT FROM 'object'
        OR (
          (
            (m.permissions #> '{modules,ORDERS}') ? 'update'
            OR (m.permissions #> '{modules,ORDERS}') ? 'write'
            OR (m.permissions #> '{modules,ORDERS}') ? 'manage'
          )
          AND (
            NOT ((m.permissions #> '{modules,ORDERS}') ? 'update')
            OR (m.permissions #> '{modules,ORDERS,update}') = 'true'::jsonb
          )
          AND (
            NOT ((m.permissions #> '{modules,ORDERS}') ? 'write')
            OR (m.permissions #> '{modules,ORDERS,write}') = 'true'::jsonb
          )
          AND (
            NOT ((m.permissions #> '{modules,ORDERS}') ? 'manage')
            OR (m.permissions #> '{modules,ORDERS,manage}') = 'true'::jsonb
          )
        )
      )
      AND (
        -- Only a fully unscoped OWNER/ADMIN retains tenant-wide branch access.
        (
          pg_catalog.upper(m.role) IN ('OWNER', 'ADMIN')
          AND m.business_id IS NULL
          AND m.branch_id IS NULL
        )
        OR
        -- Every partially/business-scoped OWNER or ADMIN must match both
        -- the order business and its exact branch (including NULL = NULL).
        (
          pg_catalog.upper(m.role) IN ('OWNER', 'ADMIN')
          AND m.business_id = v_order.business_id
          AND m.branch_id IS NOT DISTINCT FROM v_order.branch_id
        )
        OR
        -- Operational memberships are always exact business + exact branch.
        (
          pg_catalog.upper(m.role) IN (
            'MANAGER', 'STAFF', 'CASHIER', 'DRIVER',
            'BUSINESS_OWNER', 'SERVICE_PROVIDER', 'EMPLOYEE', 'BRANCH_MANAGER'
          )
          AND m.business_id = v_order.business_id
          AND m.branch_id IS NOT DISTINCT FROM v_order.branch_id
        )
      )
    ORDER BY
      CASE WHEN m.branch_id = v_order.branch_id THEN 0 ELSE 1 END,
      CASE WHEN m.business_id = v_order.business_id THEN 0 ELSE 1 END
    LIMIT 1
    FOR SHARE OF m;

    IF v_role IS NOT NULL THEN
      v_allowed := CASE
        WHEN v_order.status IN ('PENDING', 'CREATED')
          AND pg_catalog.upper(p_new_status) IN ('CONFIRMED', 'CANCELLED') THEN true
        WHEN v_order.status = 'CONFIRMED'
          AND pg_catalog.upper(p_new_status) IN ('PREPARING', 'CANCELLED') THEN true
        WHEN v_order.status = 'PREPARING'
          AND pg_catalog.upper(p_new_status) IN ('OUT_FOR_DELIVERY', 'CANCELLED') THEN true
        WHEN v_order.status = 'OUT_FOR_DELIVERY'
          AND pg_catalog.upper(p_new_status) = 'DELIVERED' THEN true
        ELSE false
      END;
    END IF;
  END IF;

  IF NOT v_allowed THEN
    RAISE EXCEPTION 'INVALID_ORDER_TRANSITION';
  END IF;

  IF pg_catalog.upper(p_new_status) = 'CANCELLED' THEN
    SELECT pi.status
      INTO v_payment_status
    FROM public.payment_intents AS pi
    WHERE pi.order_id = v_order.id
      AND pi.status NOT IN ('CANCELLED', 'FAILED')
    ORDER BY pi.created_at DESC
    LIMIT 1;

    IF v_payment_status = 'SUCCEEDED' THEN
      RAISE EXCEPTION 'ORDER_PAID_REQUIRES_REFUND_BEFORE_CANCELLATION';
    END IF;
  END IF;

  UPDATE public.orders
  SET status = pg_catalog.upper(p_new_status),
      updated_at = pg_catalog.now()
  WHERE id = p_order_id
    AND tenant_id = p_tenant_id;

  INSERT INTO public.order_status_history (
    id,
    tenant_id,
    business_id,
    branch_id,
    order_id,
    old_status,
    new_status,
    changed_by,
    reason,
    created_at
  ) VALUES (
    pg_catalog.gen_random_uuid()::text,
    v_order.tenant_id,
    v_order.business_id,
    v_order.branch_id,
    v_order.id,
    v_order.status,
    pg_catalog.upper(p_new_status),
    p_user_id,
    NULLIF(pg_catalog.btrim(COALESCE(p_reason, '')), ''),
    pg_catalog.now()
  );

  RETURN pg_catalog.jsonb_build_object(
    'id', p_order_id,
    'status', pg_catalog.upper(p_new_status)
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.update_order_status_backend(
  uuid, character varying, uuid, character varying, text
) FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.update_order_status_backend(
  uuid, character varying, uuid, character varying, text
) TO authenticated, service_role;

COMMENT ON FUNCTION public.update_order_status_backend(
  uuid, character varying, uuid, character varying, text
) IS
  'Order status changes require a confirmed authenticated JWT, exact actor binding, active tenant/business/branch membership with explicit ORDERS write permission, allowlisted transitions, pending-only customer cancellation and unpaid-order protection.';

