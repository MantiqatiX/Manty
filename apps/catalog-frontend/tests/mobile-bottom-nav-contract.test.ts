import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const app = readFileSync('src/App.tsx', 'utf8');
const navigation = readFileSync('src/components/MobileBottomNav.tsx', 'utf8');

assert.ok(app.includes("import { MobileBottomNav } from './components/MobileBottomNav';"),
  'The primary app must mount the dedicated mobile navigation component.');
assert.ok(app.includes('<MobileBottomNav />'),
  'The mobile navigation must be present in the application shell.');
assert.ok(app.includes('h-16 md:hidden'),
  'Mobile page content must reserve space for the fixed bottom navigation.');

for (const contract of [
  'setCurrentView(\'directory\')',
  'setIsCartOpen(true)',
  'setCurrentView(\'contact_us\')',
  'canAccessMerchantDashboard(authSession)',
  'canAccessProfessionalDashboard(authSession)',
  'setIsLoginModalOpen(true)',
  'env(safe-area-inset-bottom)',
  'aria-label="التنقل الرئيسي للهاتف"',
]) {
  assert.ok(navigation.includes(contract), 'Missing mobile navigation contract: ' + contract);
}

assert.ok(navigation.includes('currentView === \'super_admin\''),
  'Admin account routing must remain visible only as the current authenticated route.');
assert.ok(navigation.includes('authSession.role === \'admin\''),
  'Super-admin routing must be based on the authenticated session role.');
assert.doesNotMatch(navigation, /service_role|SUPABASE_SERVICE_ROLE|localStorage/,
  'The mobile navigation must not introduce privileged credentials or local role persistence.');

console.log('R7_MOBILE_BOTTOM_NAV_CONTRACT=PASS');
