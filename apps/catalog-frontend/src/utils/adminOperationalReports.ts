export type OperationalReportItem = { label: string; count: number };
export type OperationalReportRow = readonly [section: string, metric: string, count: number];

export const countByOperationalValue = (
  values: Array<string | undefined | null>,
  fallback = 'غير محدد',
): OperationalReportItem[] => {
  const counts = new Map<string, number>();
  values.forEach((value) => {
    const label = String(value || '').trim() || fallback;
    counts.set(label, (counts.get(label) || 0) + 1);
  });
  return [...counts.entries()]
    .map(([label, count]) => ({ label, count }))
    .sort((a, b) => b.count - a.count || a.label.localeCompare(b.label, 'ar'))
    .slice(0, 6);
};

const csvCell = (value: string | number): string => {
  const raw = String(value);
  // Neutralize spreadsheet formula starters, including those preceded by whitespace.
  const safe = /^[\\t\\r ]*[=+@-]/.test(raw) ? "'" + raw : raw;
  return '"' + safe.replace(/"/g, '""') + '"';
};

/**
 * Serialize aggregate-only operational report rows.
 * The function accepts no person/account fields by design.
 */
export const buildOperationalReportCsv = (rows: ReadonlyArray<OperationalReportRow>): string => {
  const header = ['التقرير', 'المؤشر', 'العدد'].map(csvCell).join(',');
  const body = rows.map((row) => row.map(csvCell).join(','));
  return '\\uFEFF' + [header, ...body].join('\\r\\n');
};
