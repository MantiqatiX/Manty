import assert from "node:assert/strict";
import test from "node:test";
import { selectAuthoritativeCatalogPrice } from "./catalog-pricing.mjs";
import {
  canCreateOrderAsStaff,
  filterAuthorizedCatalogStaffMemberships,
  filterPublicCatalogPriceAndOptionRows,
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

test("private catalog read access is limited to allowed roles and the exact business/branch", () => {
  const scope = { userId: "user-a", tenantId: "tenant-a", businessId: "business-a", branchId: "branch-a" };
  const rows = [
    membership({ id: "owner-branch", role: "OWNER" }),
    membership({ id: "manager-branch", role: "MANAGER" }),
    membership({ id: "employee-branch", role: "EMPLOYEE" }),
    membership({ id: "sales-branch", role: "SALES" }),
    membership({ id: "sibling-branch", role: "OWNER", branch_id: "branch-b" }),
    membership({ id: "other-business", role: "OWNER", business_id: "business-b" }),
    membership({ id: "customer", role: "CUSTOMER" }),
    membership({ id: "suspended", role: "OWNER", status: "SUSPENDED" }),
    membership({ id: "restricted", role: "OWNER", permissions: { account_restricted: true } }),
    membership({ id: "catalog-hidden", role: "MANAGER", permissions: { modules: { CATALOG: { view: false } } } }),
    membership({ id: "wrong-user", user_id: "user-b", role: "OWNER" }),
    membership({ id: "wrong-tenant", tenant_id: "tenant-b", role: "OWNER" }),
  ];
  assert.deepEqual(
    filterAuthorizedCatalogStaffMemberships(rows, scope).map((row) => row.id),
    ["owner-branch", "manager-branch", "employee-branch", "sales-branch"],
  );
});

test("business-wide staff memberships and tenant-wide unscoped OWNER follow explicit exceptions", () => {
  const rows = [
    membership({ id: "business-wide", role: "OWNER", branch_id: null }),
    membership({ id: "tenant-wide", role: "OWNER", business_id: null, branch_id: null }),
    membership({ id: "business-wide-admin", role: "ADMIN", business_id: "business-a", branch_id: null }),
    membership({ id: "business-wide-sales", role: "SALES", branch_id: null }),
  ];
  assert.deepEqual(
    filterAuthorizedCatalogStaffMemberships(rows, { userId: "user-a", tenantId: "tenant-a", businessId: "business-a", branchId: "branch-a" }).map((row) => row.id),
    ["business-wide", "tenant-wide", "business-wide-admin"],
  );
  assert.deepEqual(
    filterAuthorizedCatalogStaffMemberships(rows, { userId: "user-a", tenantId: "tenant-a", businessId: "business-a", branchId: null }).map((row) => row.id),
    ["business-wide", "tenant-wide", "business-wide-admin"],
  );
});

test("branch-scoped staff never pass when no branch is selected or a sibling branch is requested", () => {
  const rows = [
    membership({ id: "branch-a-owner", role: "OWNER", branch_id: "branch-a" }),
    membership({ id: "branch-a-sales", role: "SALES", branch_id: "branch-a" }),
  ];
  assert.deepEqual(filterAuthorizedCatalogStaffMemberships(rows, {
    businessId: "business-a", branchId: null,
  }), []);
  assert.deepEqual(filterAuthorizedCatalogStaffMemberships(rows, {
    businessId: "business-a", branchId: "branch-b",
  }), []);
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

test("public price and option deltas are filtered by each item's explicit consent", () => {
  const items = [
    { id: "public-item", metadata: { catalog_public: { show_price: true } } },
    { id: "hidden-price-item", metadata: { catalog_public: { show_price: false } } },
    { id: "missing-consent-item", metadata: { catalog_public: {} } },
  ];
  const prices = [
    { catalog_item_id: "public-item", unit_price: 50 },
    { catalog_item_id: "hidden-price-item", unit_price: 20 },
    { catalog_item_id: "missing-consent-item", unit_price: 10 },
    { catalog_item_id: "unknown-item", unit_price: 5 },
  ];
  const options = [
    { id: "public-option", catalog_item_id: "public-item", price_delta: 4 },
    { id: "hidden-price-option", catalog_item_id: "hidden-price-item", price_delta: 7 },
    { id: "missing-consent-option", catalog_item_id: "missing-consent-item", price_delta: 9 },
    { id: "unknown-option", catalog_item_id: "unknown-item", price_delta: 11 },
  ];

  const result = filterPublicCatalogPriceAndOptionRows(items, prices, options);
  assert.deepEqual(result.prices, [{ catalog_item_id: "public-item", unit_price: 50 }]);
  assert.deepEqual(result.options, [
    { id: "public-option", catalog_item_id: "public-item", price_delta: 4 },
  ]);
});

test("public price and option filters fail closed for malformed input", () => {
  assert.deepEqual(
    filterPublicCatalogPriceAndOptionRows(null, [{ catalog_item_id: "x" }], [{ catalog_item_id: "x" }]),
    { prices: [], options: [] },
  );
});

test("branch-specific effective prices outrank shared prices and use the database ordering", () => {
  const rows = [
    { id: "shared-high-version", branch_id: null, effective_from: "2026-05-01T00:00:00.000Z", version: 2500000 },
    { id: "branch-b", branch_id: "branch-b", effective_from: "2026-06-01T00:00:00.000Z", version: 9999999 },
    { id: "branch-a-older", branch_id: "branch-a", effective_from: "2026-01-01T00:00:00.000Z", version: 100 },
    { id: "branch-a-newer-low-version", branch_id: "branch-a", effective_from: "2026-04-01T00:00:00.000Z", version: 1 },
    { id: "branch-a-newer-high-version", branch_id: "branch-a", effective_from: "2026-04-01T00:00:00.000Z", version: 2 },
  ];

  assert.equal(selectAuthoritativeCatalogPrice(rows, "branch-a")?.id, "branch-a-newer-high-version");
  assert.equal(selectAuthoritativeCatalogPrice(rows, "branch-b")?.id, "branch-b");
  assert.equal(selectAuthoritativeCatalogPrice(rows, "branch-c")?.id, "shared-high-version");
  assert.equal(selectAuthoritativeCatalogPrice(rows, null)?.id, "shared-high-version");
  assert.equal(selectAuthoritativeCatalogPrice([], "branch-a"), null);
});
