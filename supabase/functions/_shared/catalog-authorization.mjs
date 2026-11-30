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

export const isPubliclyAvailableCatalogItem = (item) =>
  item?.metadata?.catalog_public?.is_available === true;

export const hasExplicitPublicPricePermission = (item) =>
  item?.metadata?.catalog_public?.show_price === true;
