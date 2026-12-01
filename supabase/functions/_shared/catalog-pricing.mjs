const normalizeBranch = (value) =>
  value == null || value === "" ? null : String(value);

const effectiveTimestamp = (value) => {
  const timestamp = Date.parse(String(value ?? ""));
  return Number.isFinite(timestamp) ? timestamp : Number.NEGATIVE_INFINITY;
};

/**
 * Selects the authoritative active price from rows already filtered for
 * currency and effective interval. Mirrors create_order_backend ordering:
 * exact branch before shared, then latest effective_from, then version.
 */
export const selectAuthoritativeCatalogPrice = (rows, branchId = null) => {
  const selectedBranch = normalizeBranch(branchId);
  const eligible = (Array.isArray(rows) ? rows : []).filter((row) => {
    const rowBranch = normalizeBranch(row?.branch_id);
    return rowBranch === null || (selectedBranch !== null && rowBranch === selectedBranch);
  });

  eligible.sort((a, b) => {
    const aBranch = normalizeBranch(a?.branch_id);
    const bBranch = normalizeBranch(b?.branch_id);
    const aSpecific = selectedBranch !== null && aBranch === selectedBranch ? 1 : 0;
    const bSpecific = selectedBranch !== null && bBranch === selectedBranch ? 1 : 0;
    if (aSpecific !== bSpecific) return bSpecific - aSpecific;

    const aEffective = effectiveTimestamp(a?.effective_from);
    const bEffective = effectiveTimestamp(b?.effective_from);
    if (aEffective !== bEffective) return bEffective > aEffective ? 1 : -1;

    return Number(b?.version ?? 0) - Number(a?.version ?? 0);
  });

  return eligible[0] ?? null;
};
