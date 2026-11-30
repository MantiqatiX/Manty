import assert from "node:assert/strict";
import test from "node:test";
import {
  canCreateOrderAsStaff,
  hasExplicitPublicPricePermission,
  isActiveCustomerMembership,
  isActiveMembership,
  isPubliclyAvailableCatalogItem,
} from "./catalog-authorization.mjs";

const membership = (overrides = {}) => ({
  id: "m-1",
  user_id: "user-a",
  tenant_id: "tenant-a",
  business_id: "business-a",
  branch_id: "branch-a",
  role: "CUSTOMER",
  status: "ACTIVE",
  ...overrides,
});

test("active membership checks bind the user and optional tenant", () => {
  const row = membership();
  assert.equal(isActiveMembership(row, { userId: "user-a", tenantId: "tenant-a" }), true);
  assert.equal(isActiveMembership({ ...row, status: "SUSPENDED" }, { userId: "user-a" }), false);
  assert.equal(isActiveMembership(row, { userId: "user-b" }), false);
  assert.equal(isActiveMembership(row, { userId: "user-a", tenantId: "tenant-b" }), false);
  assert.equal(isActiveMembership(row, { userId: "user-a" }), true);
});

test("public customer access requires an ACTIVE CUSTOMER role and matching identity scope", () => {
  assert.equal(isActiveCustomerMembership(membership(), { userId: "user-a", tenantId: "tenant-a" }), true);
  for (const role of ["OWNER", "ADMIN", "MANAGER", "SALES", "EMPLOYEE", "STAFF", "ANONYMOUS"]) {
    assert.equal(isActiveCustomerMembership(membership({ role }), { userId: "user-a", tenantId: "tenant-a" }), false, role);
  }
  assert.equal(isActiveCustomerMembership(membership({ status: "INACTIVE" }), { userId: "user-a" }), false);
  assert.equal(isActiveCustomerMembership(membership({ user_id: "user-b" }), { userId: "user-a" }), false);
  assert.equal(isActiveCustomerMembership(membership({ tenant_id: "tenant-b" }), { userId: "user-a", tenantId: "tenant-a" }), false);
  assert.equal(isActiveCustomerMembership(membership({ tenant_id: "tenant-b" }), { userId: "user-a" }), true);
});

test("staff order creation is limited to OWNER or SALES in the exact business and branch", () => {
  const scope = { userId: "user-a", tenantId: "tenant-a", businessId: "business-a", branchId: "branch-a" };
  assert.equal(canCreateOrderAsStaff(membership({ role: "OWNER" }), scope), true);
  assert.equal(canCreateOrderAsStaff(membership({ role: "SALES" }), scope), true);
  for (const role of ["CUSTOMER", "ADMIN", "MANAGER", "EMPLOYEE", "STAFF", "SUPER_ADMIN"]) {
    assert.equal(canCreateOrderAsStaff(membership({ role }), scope), false, role);
  }
  assert.equal(canCreateOrderAsStaff(membership({ branch_id: "branch-b", role: "OWNER" }), scope), false);
  assert.equal(canCreateOrderAsStaff(membership({ business_id: "business-b", role: "OWNER" }), scope), false);
  assert.equal(canCreateOrderAsStaff(membership({ user_id: "user-b", role: "OWNER" }), scope), false);
  assert.equal(canCreateOrderAsStaff(membership({ tenant_id: "tenant-b", role: "OWNER" }), scope), false);
  assert.equal(canCreateOrderAsStaff(membership({ status: "INACTIVE", role: "OWNER" }), scope), false);
});

test("branchless staff membership cannot create a branch-specific order", () => {
  assert.equal(canCreateOrderAsStaff(
    membership({ role: "OWNER", branch_id: null }),
    { userId: "user-a", tenantId: "tenant-a", businessId: "business-a", branchId: "branch-a" },
  ), false);
  assert.equal(canCreateOrderAsStaff(
    membership({ role: "OWNER", branch_id: null }),
    { userId: "user-a", tenantId: "tenant-a", businessId: "business-a", branchId: null },
  ), true);
});

test("public item availability and price disclosure require strict boolean opt-in", () => {
  for (const value of [false, "true", 1, null, undefined]) {
    assert.equal(isPubliclyAvailableCatalogItem({ metadata: { catalog_public: { is_available: value } } }), false);
    assert.equal(hasExplicitPublicPricePermission({ metadata: { catalog_public: { show_price: value } } }), false);
  }
  assert.equal(isPubliclyAvailableCatalogItem({ metadata: { catalog_public: { is_available: true } } }), true);
  assert.equal(hasExplicitPublicPricePermission({ metadata: { catalog_public: { show_price: true } } }), true);
  assert.equal(isPubliclyAvailableCatalogItem({ metadata: {} }), false);
  assert.equal(hasExplicitPublicPricePermission({ metadata: { catalog_public: null } }), false);
});
