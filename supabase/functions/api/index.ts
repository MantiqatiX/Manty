import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.39.0"
import { canCreateOrderAsStaff, hasExplicitPublicPricePermission, isActiveCustomerMembership, isPubliclyAvailableCatalogItem } from "../_shared/catalog-authorization.mjs";

const allowedOrigin = "https://islamnagy2022-eng.github.io"
const corsHeaders = {
  "Access-Control-Allow-Origin": allowedOrigin,
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Vary": "Origin",
}

serve(async (req) => {
  const origin = req.headers.get("Origin")
  if (req.method === "OPTIONS") {
    if (origin && origin !== allowedOrigin) {
      return new Response(JSON.stringify({ error: "origin_not_allowed" }), { status: 403, headers: { ...corsHeaders, "Content-Type": "application/json" } })
    }
    return new Response("ok", { status: 200, headers: corsHeaders })
  }
  if (origin && origin !== allowedOrigin) {
    return new Response(JSON.stringify({ error: "origin_not_allowed" }), { status: 403, headers: { ...corsHeaders, "Content-Type": "application/json" } })
  }
  const requestId = req.headers.get("x-request-id")?.trim() || crypto.randomUUID()
  const url = new URL(req.url)
  const path = url.pathname
  const json = (body: unknown, status = 200, extra: Record<string,string> = {}) =>
    new Response(JSON.stringify(body), { status, headers: { ...corsHeaders, "Content-Type": "application/json", "Cache-Control": "no-store", "X-Request-Id": requestId, ...extra } })

  if (path === "/api/health" || path === "/health") return json({ status: "ok", requestId })

  const authHeader = req.headers.get("Authorization")
  if (!authHeader?.startsWith("Bearer ")) return json({ error: "Unauthorized" }, 401)
  const token = authHeader.slice(7)

  const supabaseAdmin = createClient(
    Deno.env.get("SUPABASE_URL") ?? "",
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
    { auth: { persistSession: false, autoRefreshToken: false } },
  )

  const { data: { user }, error: authError } = await supabaseAdmin.auth.getUser(token)
  if (authError || !user || user.is_anonymous) return json({ error: "Unauthorized" }, 401)

  if (req.method === "GET" && path === "/api/v1/brand") {
    const { data: brand, error } = await supabaseAdmin.from("platform_brand_identity")
      .select("brand_key,brand_name_en,brand_name_ar,tagline_ar,primary_colors,typography,logo_usage,icon_sizes,version,status,logo_asset_ref,app_icon_asset_ref")
      .eq("brand_key", "MANTIQATIX").eq("status", "ACTIVE").single()
    if (error || !brand) { console.error(`[${requestId}] brand read failed`); return json({ error: "Brand identity not found", requestId }, 404) }
    return new Response(JSON.stringify(brand), { headers: { ...corsHeaders, "Content-Type": "application/json", "Cache-Control": "public, max-age=300" } })
  }

  if (path === "/api/v1/me") {
    const { data, error } = await supabaseAdmin.from("user_memberships")
      .select("id,tenant_id,organization_id,business_id,branch_id,role,permissions,status")
      .eq("user_id", user.id).eq("status", "ACTIVE")
    if (error) { console.error(`[${requestId}] memberships read failed`, error); return json({ error: "Failed to load memberships", requestId }, 500) }
    return json({ id: user.id, memberships: data ?? [] })
  }

  if (req.method === "GET" && path === "/api/v1/catalog") {
    const requestedTenantId = url.searchParams.get("tenantId");
    const businessId = (url.searchParams.get("businessId") || "").trim();
    const branchId = (url.searchParams.get("branchId") || "").trim();
    const parsedLimit = Number(url.searchParams.get("limit") ?? "100");
    const limit = Math.min(Math.max(Number.isFinite(parsedLimit) ? parsedLimit : 100, 1), 150);
    if (!businessId) return json({ error: "businessId is required" }, 400);
    if (branchId && (branchId.length > 80 || !/^[a-z0-9_-]+$/i.test(branchId))) {
      return json({ error: "Invalid branchId" }, 400);
    }

    const { data: business, error: businessError } = await supabaseAdmin.from("businesses")
      .select("id,tenant_id,status,settings").eq("id", businessId).single();
    if (businessError || !business || String(business.status ?? "").toUpperCase() !== "ACTIVE")
      return json({ error: "Business not available" }, 404);
    const tenantId = String(business.tenant_id);
    if (requestedTenantId && requestedTenantId !== tenantId) return json({ error: "Business tenant mismatch" }, 403);

    const { data: activeBranches, error: branchesError } = await supabaseAdmin.from("branches")
      .select("id,business_id,name,code,status,address,phone")
      .eq("tenant_id", tenantId).eq("business_id", businessId).eq("status", "ACTIVE")
      .order("name", { ascending: true }).limit(100);
    if (branchesError) return json({ error: "Failed to load branches" }, 500);
    const branches = activeBranches || [];
    if (!branches.length) return json({ error: "No active branch available" }, 404);
    const selectedBranch = branchId
      ? branches.find((branch: any) => String(branch.id) === branchId) || null
      : null;
    if (branchId && !selectedBranch) return json({ error: "Branch not available" }, 404);

    // Private workspace access is bound to an exact business membership and
    // either a business-wide membership or the requested branch membership.
    const { data: memberships, error: membershipError } = await supabaseAdmin.from("user_memberships")
      .select("id,role,permissions,business_id,branch_id")
      .eq("user_id", user.id).eq("tenant_id", tenantId)
      .eq("status", "ACTIVE").limit(250);
    if (membershipError) return json({ error: "Failed to verify catalog access" }, 500);

    const catalogReadRoles = new Set([
      "OWNER", "BUSINESS_OWNER", "ADMIN", "MANAGER", "SALES", "EMPLOYEE", "STAFF",
      "SERVICE_PROVIDER", "PROVIDER_OWNER", "PROVIDER_ADMIN", "BRANCH_MANAGER",
    ]);
    const canReadCatalog = (membership: any) => {
      const role = String(membership?.role || "").toUpperCase();
      if (!catalogReadRoles.has(role)) return false;
      const membershipBusiness = membership?.business_id == null ? null : String(membership.business_id);
      const membershipBranch = membership?.branch_id == null ? null : String(membership.branch_id);
      // A tenant-wide OWNER is the only null-business membership that may
      // administer/read catalog data across businesses in the tenant.
      if (membershipBusiness !== businessId && !(role === "OWNER" && membershipBusiness === null && membershipBranch === null)) return false;
      if (membershipBranch !== null && (!branchId || membershipBranch !== branchId)) return false;
      // SALES may read only the exact selected branch for its order-create action.
      if (role === "SALES" && (!branchId || membershipBranch !== branchId)) return false;
      const permissions = membership?.permissions && typeof membership.permissions === "object" && !Array.isArray(membership.permissions)
        ? membership.permissions : {};
      const modules = permissions.modules && typeof permissions.modules === "object" && !Array.isArray(permissions.modules)
        ? permissions.modules : {};
      const catalog = modules.CATALOG;
      if (permissions.account_restricted === true || permissions.catalog === false || catalog === false) return false;
      if (catalog && typeof catalog === "object" && catalog.view === false) return false;
      if (Array.isArray(catalog) && !catalog.includes("view")) return false;
      return true;
    };
    const authorizedStaffMemberships = (memberships || []).filter(canReadCatalog);
    const staffCatalogAccess = Boolean(selectedBranch) && authorizedStaffMemberships.length > 0;
    const salesOrderOnlyAccess = staffCatalogAccess && authorizedStaffMemberships.every(
      (membership: any) => String(membership.role || "").toUpperCase() === "SALES"
    );

    // Marketplace customers may belong to another tenant, but only see the
    // explicitly published public projection; that never grants staff rights.
    let customerMembership: any = null;
    if (!staffCatalogAccess) {
      // RC183 allows an authenticated member of the provider tenant to consume
      // the published public projection, without granting private staff scope.
      const { data: tenantCustomerMembership, error: tenantMembershipError } = await supabaseAdmin.from("user_memberships")
        .select("id,user_id,tenant_id,role,status").eq("user_id", user.id).eq("tenant_id", tenantId).eq("status", "ACTIVE")
        .eq("role", "CUSTOMER").limit(1).maybeSingle();
      if (tenantMembershipError) return json({ error: "Failed to verify tenant membership" }, 500);
      if (isActiveCustomerMembership(tenantCustomerMembership, { userId: user.id, tenantId })) {
        customerMembership = tenantCustomerMembership;
      } else {
        const { data, error } = await supabaseAdmin.from("user_memberships")
          .select("id,user_id,tenant_id,role,status").eq("user_id", user.id).eq("status", "ACTIVE").eq("role", "CUSTOMER")
          .limit(1).maybeSingle();
        if (error) return json({ error: "Failed to verify customer access" }, 500);
        customerMembership = isActiveCustomerMembership(data, { userId: user.id }) ? data : null;
      }
    }
    const publicCustomerAccess = !staffCatalogAccess && Boolean(customerMembership);
    if (!staffCatalogAccess && !publicCustomerAccess) {
      return json({ error: "Catalog access forbidden for this business/branch" }, 403);
    }

    const { data: provider, error: providerError } = await supabaseAdmin.from("marketing_provider_profiles")
      .select("id").eq("business_id", businessId).eq("status", "ACTIVE")
      .limit(1).maybeSingle();
    if (providerError) return json({ error: "Provider lookup failed" }, 500);
    if (!provider) return json({ error: "Provider not available" }, 404);

    const bizcatalog = business.settings?.bizcatalog && typeof business.settings.bizcatalog === "object"
      ? business.settings.bizcatalog : {};
    const operationalStatus = String(bizcatalog.operationalStatus || (bizcatalog.isFrozen ? "FROZEN" : "ACTIVE")).toUpperCase();
    const operationallyActive = operationalStatus === "ACTIVE"
      && bizcatalog.isFrozen !== true
      && String(bizcatalog.paymentStatus || "").toLowerCase() !== "frozen";
    if (publicCustomerAccess && business.settings?.catalog_public_enabled !== true) {
      return json({ error: "Catalog not published" }, 404);
    }

    const publicBranches = branches.map((branch: any) => ({
      id: branch.id, name: branch.name, code: branch.code, status: branch.status,
    }));
    // Public callers need the complete active branch picker; staff callers only
    // receive the branch explicitly authorized above.
    const responseBranches = publicCustomerAccess ? publicBranches : [selectedBranch];

    let rawItems: any[] = [];
    if (!publicCustomerAccess || operationallyActive) {
      const itemColumns = salesOrderOnlyAccess
        ? "id,tenant_id,business_id,branch_id,item_type,name_ar,name_en,description,status"
        : "id,tenant_id,business_id,branch_id,legacy_ref,item_type,name_ar,name_en,description,sku,status,tax_rate,metadata";
      let itemQuery = supabaseAdmin.from("catalog_items")
        .select(itemColumns)
        .eq("tenant_id", tenantId).eq("business_id", businessId).eq("status", "ACTIVE")
        .order("name_ar", { ascending: true }).limit(limit);
      if (branchId) itemQuery = itemQuery.or("branch_id.is.null,branch_id.eq." + branchId);
      else itemQuery = itemQuery.is("branch_id", null);
      const { data: items, error: itemError } = await itemQuery;
      if (itemError) return json({ error: "Failed to load catalog" }, 500);
      rawItems = items || [];
      if (publicCustomerAccess) {
        rawItems = rawItems.filter(isPubliclyAvailableCatalogItem);
      }
    }

    const itemIds = rawItems.map((item: any) => String(item.id));
    const nowIso = new Date().toISOString();
    let priceRows: any[] = [];
    let optionRows: any[] = [];
    if (itemIds.length && !salesOrderOnlyAccess) {
      const priceQuery = () => {
        let query = supabaseAdmin.from("catalog_item_prices")
          .select("id,catalog_item_id,branch_id,currency,unit_price,version,status,effective_from,effective_to")
          .eq("tenant_id", tenantId).in("catalog_item_id", itemIds).eq("status", "ACTIVE")
          .lte("effective_from", nowIso);
        if (branchId) {
          query = query.or(
            "and(branch_id.is.null,effective_to.is.null),and(branch_id.is.null,effective_to.gte." + nowIso + "),and(branch_id.eq." + branchId + ",effective_to.is.null),and(branch_id.eq." + branchId + ",effective_to.gte." + nowIso + ")"
          );
        } else {
          query = query.is("branch_id", null).or("effective_to.is.null,effective_to.gte." + nowIso);
        }
        return query.order("version", { ascending: false });
      };
      const [pricesResult, optionsResult] = await Promise.all([
        priceQuery(),
        supabaseAdmin.from("catalog_item_options")
          .select("id,catalog_item_id,name_ar,name_en,price_delta,status,metadata")
          .eq("tenant_id", tenantId).in("catalog_item_id", itemIds).eq("status", "ACTIVE")
          .order("name_ar", { ascending: true }),
      ]);
      if (pricesResult.error || optionsResult.error) return json({ error: "Failed to load catalog pricing" }, 500);
      priceRows = pricesResult.data || [];
      optionRows = optionsResult.data || [];
    }

    if (publicCustomerAccess) {
      const publicPriceItemIds = new Set(rawItems
        .filter(hasExplicitPublicPricePermission)
        .map((item: any) => String(item.id)));
      priceRows = priceRows.filter((row: any) => publicPriceItemIds.has(String(row.catalog_item_id)));
      optionRows = optionRows.filter((row: any) => publicPriceItemIds.has(String(row.catalog_item_id)));
      rawItems = rawItems.map((item: any) => {
        const source = item.metadata?.catalog_public && typeof item.metadata.catalog_public === "object"
          ? item.metadata.catalog_public : {};
        const safeImage = String(source.image_url || "").trim();
        const metadata = {
          catalog_public: {
            category: String(source.category || "").slice(0, 100),
            unit: String(source.unit || "").slice(0, 40),
            image_url: safeImage.length <= 1500 && /^https:\/\//i.test(safeImage) && !/^https:\/\/images\.unsplash\.com\//i.test(safeImage)
              ? safeImage : "",
            compare_price: hasExplicitPublicPricePermission(item) && source.compare_price != null && Number.isFinite(Number(source.compare_price)) && Number(source.compare_price) >= 0
              ? Number(source.compare_price) : null,
            show_price: hasExplicitPublicPricePermission(item),
            track_stock: source.track_stock === true,
            is_available: source.is_available === true,
          },
        };
        return {
          id: item.id, tenant_id: item.tenant_id, business_id: item.business_id,
          branch_id: item.branch_id, item_type: item.item_type, name_ar: item.name_ar,
          name_en: item.name_en, description: item.description, status: item.status, metadata,
        };
      });
      optionRows = optionRows.map((row: any) => ({
        id: row.id, catalog_item_id: row.catalog_item_id, name_ar: row.name_ar,
        name_en: row.name_en, price_delta: row.price_delta, status: row.status,
      }));
    }

    return json({
      tenantId, businessId, branchId: branchId || null,
      pricingAuthority: "catalog_v1",
      branches: responseBranches ?? [],
      items: rawItems,
      prices: priceRows,
      options: optionRows,
    });
  }

  if (req.method === "POST" && path === "/api/v1/orders") {
    const body = await req.json().catch(() => null);
    if (!body || typeof body !== "object" || Array.isArray(body)) return json({ error: "INVALID_BODY" }, 400);
    const required = ["orderId", "tenantId", "businessId", "branchId", "clientIdempotencyKey", "items"];
    if (required.some((key) => body[key] == null || body[key] === "")) {
      return json({ error: "MISSING_ORDER_FIELDS" }, 400);
    }
    if (!/^[0-9a-f-]{36}$/i.test(String(body.orderId))) return json({ error: "INVALID_ORDER_ID" }, 400);
    if (String(body.clientIdempotencyKey).trim().length < 8 || String(body.clientIdempotencyKey).length > 200) {
      return json({ error: "INVALID_IDEMPOTENCY_KEY" }, 400);
    }
    if (!Array.isArray(body.items) || body.items.length < 1 || body.items.length > 100) {
      return json({ error: "INVALID_ITEMS" }, 400);
    }
    const businessId = String(body.businessId).trim();
    const branchId = String(body.branchId).trim();
    if (!branchId || branchId.length > 80 || !/^[a-z0-9_-]+$/i.test(branchId)) {
      return json({ error: "INVALID_BRANCH_ID" }, 400);
    }
    const itemTokens = body.items.map((item: any) =>
      String(item?.catalogItemId ?? item?.productId ?? "").trim()
    );
    if (itemTokens.some((token: string) => !token)) return json({ error: "INVALID_ITEMS" }, 400);
    const itemIds = [...new Set(itemTokens)];
    if (!["EGP"].includes(String(body.currency || "EGP").toUpperCase())) {
      return json({ error: "UNSUPPORTED_CURRENCY" }, 400);
    }

    const { data: business, error: businessError } = await supabaseAdmin.from("businesses")
      .select("id,tenant_id,status,settings")
      .eq("id", businessId).maybeSingle();
    if (businessError || !business || String(business.status ?? "").toUpperCase() !== "ACTIVE") {
      return json({ error: "BUSINESS_NOT_AVAILABLE" }, 404);
    }
    const tenantId = String(business.tenant_id);
    if (String(body.tenantId) !== tenantId) return json({ error: "BUSINESS_TENANT_MISMATCH" }, 403);

    const { data: branch, error: branchError } = await supabaseAdmin.from("branches")
      .select("id").eq("id", branchId).eq("tenant_id", tenantId)
      .eq("business_id", businessId).eq("status", "ACTIVE").maybeSingle();
    if (branchError) return json({ error: "BRANCH_READ_FAILED" }, 500);
    if (!branch) return json({ error: "BRANCH_NOT_AVAILABLE" }, 409);

    // Retain the legacy compatibility route, but use the same exact-business,
    // exact-branch staff grant as the current order-create function.
    const { data: staffMembershipCandidate, error: staffMembershipError } = await supabaseAdmin
      .from("user_memberships")
      .select("id,user_id,tenant_id,business_id,branch_id,role,status")
      .eq("user_id", user.id).eq("tenant_id", tenantId).eq("business_id", businessId)
      .eq("branch_id", branchId).eq("status", "ACTIVE")
      .in("role", ["OWNER", "SALES"]).limit(1).maybeSingle();
    if (staffMembershipError) return json({ error: "MEMBERSHIP_READ_FAILED" }, 500);
    const staffMembership = canCreateOrderAsStaff(staffMembershipCandidate, {
      userId: user.id, tenantId, businessId, branchId,
    }) ? staffMembershipCandidate : null;

    let marketplaceCustomerAccess = false;
    if (!staffMembership) {
      const { data: tenantCustomerMembership, error: tenantMembershipError } = await supabaseAdmin
        .from("user_memberships")
        .select("id,user_id,tenant_id,role,status").eq("user_id", user.id).eq("tenant_id", tenantId).eq("status", "ACTIVE")
        .eq("role", "CUSTOMER").limit(1).maybeSingle();
      if (tenantMembershipError) return json({ error: "TENANT_CUSTOMER_MEMBERSHIP_READ_FAILED" }, 500);
      let customerMembership = isActiveCustomerMembership(tenantCustomerMembership, { userId: user.id, tenantId }) ? tenantCustomerMembership : null;
      if (!customerMembership) {
        const { data, error: customerMembershipError } = await supabaseAdmin
          .from("user_memberships")
          .select("id,user_id,tenant_id,role,status").eq("user_id", user.id).eq("status", "ACTIVE").eq("role", "CUSTOMER")
          .limit(1).maybeSingle();
        if (customerMembershipError) return json({ error: "CUSTOMER_MEMBERSHIP_READ_FAILED" }, 500);
        customerMembership = isActiveCustomerMembership(data, { userId: user.id }) ? data : null;
      }
      if (!customerMembership) return json({ error: "FORBIDDEN" }, 403);
      marketplaceCustomerAccess = true;

      if (business.settings?.catalog_public_enabled !== true) {
        return json({ error: "CATALOG_NOT_PUBLISHED" }, 409);
      }
      const bizcatalog = business.settings?.bizcatalog && typeof business.settings.bizcatalog === "object"
        ? business.settings.bizcatalog : {};
      const operationalStatus = String(bizcatalog.operationalStatus || (bizcatalog.isFrozen ? "FROZEN" : "ACTIVE")).toUpperCase();
      const operationallyActive = operationalStatus === "ACTIVE"
        && bizcatalog.isFrozen !== true
        && String(bizcatalog.paymentStatus || "").toLowerCase() !== "frozen";
      if (!operationallyActive) return json({ error: "CATALOG_NOT_AVAILABLE" }, 409);
    }

    const { data: provider, error: providerError } = await supabaseAdmin.from("marketing_provider_profiles")
      .select("id").eq("business_id", businessId).eq("status", "ACTIVE")
      .limit(1).maybeSingle();
    if (providerError) return json({ error: "PROVIDER_READ_FAILED" }, 500);
    if (!provider) return json({ error: "PROVIDER_NOT_AVAILABLE" }, 404);

    const { data: catalogItems, error: catalogError } = await supabaseAdmin.from("catalog_items")
      .select("id,branch_id,status,metadata")
      .eq("tenant_id", tenantId).eq("business_id", businessId)
      .in("id", itemIds).eq("status", "ACTIVE");
    if (catalogError) return json({ error: "CATALOG_READ_FAILED" }, 500);
    const allowedItems = (catalogItems || []).filter((item: any) =>
      (!item.branch_id || String(item.branch_id) === branchId) &&
      (!marketplaceCustomerAccess || (
        isPubliclyAvailableCatalogItem(item) &&
        hasExplicitPublicPricePermission(item)
      ))
    );
    if (allowedItems.length !== itemIds.length) {
      return json({ error: marketplaceCustomerAccess ? "PUBLIC_CATALOG_ITEM_NOT_AVAILABLE" : "CATALOG_ITEM_NOT_AVAILABLE" }, 409);
    }

    const { data, error } = await supabaseAdmin.rpc("create_order_backend", {
      p_order_id: String(body.orderId),
      p_tenant_id: tenantId,
      p_business_id: businessId,
      p_branch_id: branchId,
      p_customer_id: user.id,
      p_client_idempotency_key: String(body.clientIdempotencyKey),
      p_subtotal: 0,
      p_discount: 0,
      p_tax: 0,
      p_delivery_fee: 0,
      p_total_amount: 0,
      p_currency: String(body.currency || "EGP").toUpperCase(),
      p_customer_name: typeof body.customerName === "string" ? body.customerName.slice(0, 200) : "",
      p_customer_phone: typeof body.customerPhone === "string" ? body.customerPhone.slice(0, 32) : "",
      p_delivery_address: typeof body.deliveryAddress === "string" ? body.deliveryAddress.slice(0, 500) : "",
      p_items_json: body.items,
      p_notes: typeof body.notes === "string" ? body.notes.slice(0, 2000) : null,
      p_metadata: body.metadata && typeof body.metadata === "object" && !Array.isArray(body.metadata) ? body.metadata : {},
    });
    if (error) return json({ error: error.message || "ORDER_CREATE_FAILED" }, 400);
    return json(data, 201);
  }

  const orderMatch = path.match(/^\/api\/v1\/orders\/([^/]+)$/)
  if (req.method === "GET" && orderMatch) {
    const { data: order, error } = await supabaseAdmin.from("orders").select("*").eq("id", orderMatch[1]).single()
    if (error || !order) return json({ error: "Order not found" }, 404)
    const { data: membership } = await supabaseAdmin.from("user_memberships").select("id,role,permissions,business_id")
      .eq("user_id", user.id).eq("tenant_id", order.tenant_id).eq("status", "ACTIVE").limit(1).maybeSingle()
    if (!membership) return json({ error: "Forbidden" }, 403)
    const role = String(membership.role ?? "").toUpperCase()
    const permissions = Array.isArray(membership.permissions) ? membership.permissions : []
    const operationalOrderRead =
      ["SUPER_ADMIN","ADMIN","OWNER","MANAGER","STAFF","CASHIER","DELIVERY_PARTNER"].includes(role) ||
      permissions.includes("ORDER_READ_ALL")
    const providerOrderRead =
      role === "SERVICE_PROVIDER" &&
      !!membership.business_id &&
      String(membership.business_id) === String(order.business_id)
    if (order.customer_id !== user.id && !operationalOrderRead && !providerOrderRead) return json({ error: "Forbidden" }, 403)
    return json(order)
  }

  if (req.method === "POST" && path === "/api/v1/payments/intents") {
    const body = await req.json().catch(() => null)
    if (!body) return json({ error: "Invalid JSON body" }, 400)
    const { orderId, provider, idempotencyKey } = body
    if (provider !== "CASH_ON_DELIVERY") return json({ error: "Only CASH_ON_DELIVERY is enabled in production" }, 400)
    if (!orderId || !idempotencyKey || String(idempotencyKey).length > 200) return json({ error: "orderId and idempotencyKey are required" }, 400)

    const { data: order, error: orderError } = await supabaseAdmin.from("orders")
      .select("id,tenant_id,total,currency,customer_id").eq("id", orderId).single()
    if (orderError || !order) return json({ error: "Order not found" }, 404)

    const { data: membership } = await supabaseAdmin.from("user_memberships").select("id,role,permissions")
      .eq("user_id", user.id).eq("tenant_id", order.tenant_id).eq("status", "ACTIVE").limit(1).maybeSingle()
    if (!membership) return json({ error: "Forbidden" }, 403)

    const role = String(membership.role ?? "").toUpperCase()
    const permissions = Array.isArray(membership.permissions) ? membership.permissions : []
    const operationalPaymentAccess =
      ["SUPER_ADMIN","ADMIN","OWNER","MANAGER","CASHIER","STAFF"].includes(role) ||
      permissions.includes("PAYMENT_CREATE")
    const isOrderOwner = order.customer_id === user.id
    if (!isOrderOwner && !operationalPaymentAccess) return json({ error: "Forbidden" }, 403)

    const { data: configuredMethod } = await supabaseAdmin.from("tenant_payment_methods").select("id")
      .eq("tenant_id", order.tenant_id).eq("payment_method", "CASH_ON_DELIVERY")
      .eq("provider", "CASH_ON_DELIVERY").eq("is_enabled", true).limit(1).maybeSingle()
    if (!configuredMethod) return json({ error: "Cash payment is not enabled for this tenant" }, 409)

    const newIntent = {
      id: crypto.randomUUID(),
      tenant_id: order.tenant_id,
      order_id: order.id,
      amount: order.total,
      currency: order.currency,
      status: "CREATED",
      provider: "CASH_ON_DELIVERY",
      payment_method: "CASH_ON_DELIVERY",
      idempotency_key: String(idempotencyKey),
    }
    const { data, error } = await supabaseAdmin.from("payment_intents")
      .upsert(newIntent, { onConflict: "tenant_id,idempotency_key" }).select().single()
    if (error) return json({ error: "Failed to create payment intent" }, 500)
    return json(data)
  }

  const paymentIntentMatch = path.match(/^\/api\/v1\/payments\/intents\/([^/]+)$/)
  if (req.method === "GET" && paymentIntentMatch) {
    const { data: intent, error } = await supabaseAdmin.from("payment_intents").select("*").eq("id", paymentIntentMatch[1]).single()
    if (error || !intent) return json({ error: "Intent not found" }, 404)
    const { data: membership } = await supabaseAdmin.from("user_memberships").select("id,role,permissions")
      .eq("user_id", user.id).eq("tenant_id", intent.tenant_id).eq("status", "ACTIVE").limit(1).maybeSingle()
    if (!membership) return json({ error: "Forbidden" }, 403)
    const role = String(membership.role ?? "").toUpperCase()
    const permissions = Array.isArray(membership.permissions) ? membership.permissions : []
    const operationalPaymentRead =
      ["SUPER_ADMIN","ADMIN","OWNER","MANAGER","CASHIER","STAFF"].includes(role) ||
      permissions.includes("PAYMENT_READ_ALL")
    const { data: linkedOrder } = await supabaseAdmin.from("orders").select("customer_id").eq("id", intent.order_id).eq("tenant_id", intent.tenant_id).maybeSingle()
    if (linkedOrder?.customer_id !== user.id && !operationalPaymentRead) return json({ error: "Forbidden" }, 403)
    return json(intent)
  }

  const cashConfirmMatch = path.match(/^\/api\/v1\/payments\/([^/]+)\/cash\/confirm$/)
  if (req.method === "POST" && cashConfirmMatch) {
    const intentId = cashConfirmMatch[1]
    const { data: intent, error: intentError } = await supabaseAdmin.from("payment_intents")
      .select("tenant_id").eq("id", intentId).single()
    if (intentError || !intent) return json({ error: "Payment intent not found" }, 404)

    const { data: membership } = await supabaseAdmin.from("user_memberships")
      .select("role,permissions").eq("user_id", user.id).eq("tenant_id", intent.tenant_id)
      .eq("status", "ACTIVE").limit(1).maybeSingle()
    if (!membership) return json({ error: "Forbidden" }, 403)

    const permissions = Array.isArray(membership.permissions) ? membership.permissions : []
    const authorized = ["ADMIN","MANAGER","CASHIER","STAFF","OWNER"].includes(String(membership.role ?? "").toUpperCase()) ||
      permissions.includes("PAYMENT_CONFIRM_CASH")
    if (!authorized) return json({ error: "Forbidden: insufficient permissions" }, 403)

    const { data, error } = await supabaseAdmin.rpc("confirm_cash_payment", {
      p_payment_intent_id: intentId,
      p_user_id: user.id,
    })
    if (error) return json({ error: error.message }, 400)
    return json(data)
  }

  return json({ error: "Not Found" }, 404)
})