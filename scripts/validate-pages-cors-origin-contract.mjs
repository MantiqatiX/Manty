import assert from 'node:assert/strict';
import fs from 'node:fs';

const canonicalOrigin = 'https://mantiqatix.github.io';
const edgeFunctionSources = [
  'supabase/functions/api/index.ts',
  'supabase/functions/business-approval/index.ts',
  'supabase/functions/business-branch-admin/index.ts',
  'supabase/functions/business-register/index.ts',
  'supabase/functions/catalog-admin/index.ts',
  'supabase/functions/catalog-platform-admin/index.ts',
  'supabase/functions/digital-page-order-create/index.ts',
  'supabase/functions/digital-page-payment-intent/index.ts',
  'supabase/functions/directory-listings/index.ts',
  'supabase/functions/erp-purchase-receive/index.ts',
  'supabase/functions/facebook-page-import/index.ts',
  'supabase/functions/financial-journal/index.ts',
  'supabase/functions/mantigo-payment-intent/index.ts',
  'supabase/functions/marketing-lead-create/index.ts',
  'supabase/functions/mnty-customer-registration/index.ts',
  'supabase/functions/mnty-provider-onboarding-review/index.ts',
  'supabase/functions/mnty-provider-onboarding-submit/index.ts',
  'supabase/functions/mnty-push-dispatch/index.ts',
  'supabase/functions/mnty-registration-review/index.ts',
  'supabase/functions/order-create/index.ts',
  'supabase/functions/order-status-update/index.ts',
  'supabase/functions/payment-intent/index.ts',
  'supabase/functions/post-financial-journal/index.ts',
  'supabase/functions/public-catalog/index.ts',
  'supabase/functions/public-catalog-directory/index.ts',
  'supabase/functions/settlement-create/index.ts',
  'supabase/functions/settlement-financial-atomic/index.ts',
  'supabase/functions/smm-gateway/index.ts',
];

for (const path of edgeFunctionSources) {
  const source = fs.readFileSync(path, 'utf8');
  assert.ok(source.includes(canonicalOrigin), `Missing canonical browser origin in ${path}`);
  assert.ok(!source.includes('https://MantiqatiX.github.io'), `Mixed-case host remains in ${path}`);
}

console.log(`PAGES_CORS_ORIGIN_CASE_CONTRACT=PASS functions=${edgeFunctionSources.length}`);
