const normalizeRole = (value) => String(value ?? "").trim().toUpperCase();

export const isActiveMembership = (membership, { userId, tenantId } = {}) => {
  if (!membership || normalizeRole(membership.status) !== "ACTIVE") return false;
  if (userId != null && String(membership.user_id ?? "") !== String(userId)) return false;
  if (tenantId != null && String(membership.tenant_id ?? "") !== String(tenantId)) return false;
  return true;
};

export const isActiveCustomerMembership = (membership, scope = {}) =>
  isActiveMembership(membership, scope) && normalizeRole(membership.role) === "CUSTOMER";

export const canCreateOrderAsStaff = (
  membership,
  { userId, tenantId, businessId, branchId } = {},
) => {
  if (!isActiveMembership(membership, { userId, tenantId })) return false;
  if (![ "OWNER", "SALES" ].includes(normalizeRole(membership.role))) return false;
  if (businessId == null || String(membership.business_id ?? "") !== String(businessId)) return false;

  const membershipBranch = membership.branch_id == null ? null : String(membership.branch_id);
  const requestedBranch = branchId == null || branchId === "" ? null : String(branchId);
  return membershipBranch === requestedBranch;
};


const CATALOG_READ_ROLES = new Set([
  "OWNER", "BUSINESS_OWNER", "ADMIN", "MANAGER", "SALES", "EMPLOYEE", "STAFF",
  "SERVICE_PROVIDER", "PROVIDER_OWNER", "PROVIDER_ADMIN", "BRANCH_MANAGER",
]);

/**
 * Return only active memberships allowed to read a private business catalog.
 * Tenant-wide access is reserved for an entirely unscoped OWNER; all other
 * staff records must belong to the exact business and selected branch scope.
 */
export const filterAuthorizedCatalogStaffMemberships = (
  memberships,
  { userId, tenantId, businessId, branchId } = {},
) => (Array.isArray(memberships) ? memberships : []).filter((membership) => {
  if (!isActiveMembership(membership, { userId, tenantId })) return false;
  const role = normalizeRole(membership.role);
  if (!CATALOG_READ_ROLES.has(role)) return false;

  const membershipBusiness = membership.business_id == null ? null : String(membership.business_id);
  const membershipBranch = membership.branch_id == null ? null : String(membership.branch_id);
  const requestedBusiness = businessId == null ? "" : String(businessId);
  const requestedBranch = branchId == null || branchId === "" ? null : String(branchId);

  const tenantWideOwner = role === "OWNER" && membershipBusiness === null && membershipBranch === null;
  if (membershipBusiness !== requestedBusiness && !tenantWideOwner) return false;
  if (membershipBranch !== null && (!requestedBranch || membershipBranch !== requestedBranch)) return false;
  if (role === "SALES" && (!requestedBranch || membershipBranch !== requestedBranch)) return false;

  const permissions = membership.permissions && typeof membership.permissions === "object" && !Array.isArray(membership.permissions)
    ? membership.permissions : {};
  const modules = permissions.modules && typeof permissions.modules === "object" && !Array.isArray(permissions.modules)
    ? permissions.modules : {};
  const catalog = modules.CATALOG;
  if (permissions.account_restricted === true || permissions.catalog === false || catalog === false) return false;
  if (catalog && typeof catalog === "object" && catalog.view === false) return false;
  if (Array.isArray(catalog) && !catalog.includes("view")) return false;
  return true;
});

export const isPubliclyAvailableCatalogItem = (item) =>
  item?.metadata?.catalog_public?.is_available === true;

export const hasExplicitPublicPricePermission = (item) =>
  item?.metadata?.catalog_public?.show_price === true;

/**
 * Prevent public catalog reads from disclosing stored prices or option deltas
 * unless the owning item has an explicit boolean show_price consent.
 */
export const filterPublicCatalogPriceAndOptionRows = (items, priceRows, optionRows) => {
  const publicPriceItemIds = new Set(
    (Array.isArray(items) ? items : [])
      .filter(hasExplicitPublicPricePermission)
      .map((item) => String(item?.id ?? ""))
      .filter(Boolean),
  );
  const filterRows = (rows) => (Array.isArray(rows) ? rows : []).filter((row) =>
    publicPriceItemIds.has(String(row?.catalog_item_id ?? ""))
  );
  return {
    prices: filterRows(priceRows),
    options: filterRows(optionRows),
  };
};
