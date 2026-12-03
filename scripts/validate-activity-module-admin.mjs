import fs from 'node:fs';
import assert from 'node:assert/strict';

const read = (path) => fs.readFileSync(path, 'utf8');
const adminUi = read('apps/catalog-frontend/src/components/admin/ActivityModulesAdmin.tsx');
const adminDashboard = read('apps/catalog-frontend/src/components/admin/AdminDashboard.tsx');
const types = read('apps/catalog-frontend/src/types/index.ts');
const registry = read('apps/catalog-frontend/src/modules/activities/activityModuleRegistry.ts');
const moduleView = read('apps/catalog-frontend/src/modules/activities/ActivityModuleView.tsx');
const context = read('apps/catalog-frontend/src/context/AppContext.tsx');
const backend = read('supabase/functions/catalog-platform-admin/index.ts');
const sanitizer = read('supabase/functions/_shared/activity-module-overrides.mjs');
const publicDirectory = read('supabase/functions/public-catalog-directory/index.ts');
const production = read('apps/catalog-frontend/src/lib/production.ts');
const todo = read('docs/MASTER_PRODUCTION_TODO.md');

assert.match(adminDashboard, /'activity_modules'/, 'The activity module editor must be reachable from the existing admin navigation.');
assert.match(adminDashboard, /<ActivityModulesAdmin \/>/, 'The admin navigation must render the activity module editor.');
assert.match(adminUi, /updateAdminSettings\(\{ activityModuleOverrides: nextOverrides \}\)/, 'Activity overrides must use the existing server-authoritative settings action.');
assert.match(adminUi, /platformSettingsWriteAvailable/, 'Activity settings writes must be controlled by the server-verified atomic audit capability.');
assert.match(read('apps/catalog-frontend/tests/professional-dashboard.browser.e2e.mjs'), /activity-module-admin-writes-disabled-until-atomic-audit-backend/, 'Browser E2E must prove the unverified activity settings editor is read-only.');
assert.match(adminUi, /ACTIVITY_SPECIFIC_OVERRIDES\[category\.id\]/, 'The admin editor must be limited to the 50 canonical activity IDs.');
assert.doesNotMatch(adminUi, /\.from\(['"]bizcatalog_platform_settings['"]\)/, 'The browser must never write platform settings directly.');
assert.match(adminUi, /draft\.capabilities\.length !== 3/, 'The editor must preserve exactly three reviewed capabilities per canonical activity.');
assert.match(adminUi, /قيد التجهيز/, 'The editor must keep unintegrated operational capabilities explicitly planned.');
assert.match(adminUi, /لا يمكن تفعيل حالة «متاح»/, 'The editor must not allow administrative copy changes to activate unverified workflows.');
assert.match(types, /export type ActivityModuleOverrides = Record<string, ActivityModuleSettingsOverride>/, 'Persisted activity module settings must be typed.');
assert.match(types, /activityModuleOverrides\?: ActivityModuleOverrides/, 'Admin settings must carry the optional activity override map.');
assert.match(registry, /persistedOverrides\?: ActivityModuleOverrides/, 'The activity resolver must accept persisted overrides.');
assert.match(registry, /state: 'planned' as const/, 'Persisted configuration must never promote a planned capability to available.');
assert.match(moduleView, /resolveActivityModuleConfig\(category, adminSettings\.activityModuleOverrides\)/, 'Public activity pages must consume saved admin configuration.');
assert.match(backend, /sanitizeActivityModuleOverrides/, 'The Edge Function must validate activity settings server-side.');
assert.match(backend, /userClient\.rpc\("mnty_can_platform_admin"\)/, 'Platform settings must use the canonical private registry.');
assert.match(backend, /registryResult !== true/, 'Registry false and malformed results must fail closed.');
assert.doesNotMatch(backend, /platformMemberships =|activeMemberships\.some\(isPlatformAdmin\)/, 'Membership rows must not confer platform-root authority.');
assert.match(backend, /PLATFORM_ADMIN_REQUIRED/, 'Non-platform users must be denied by the Edge Function.');
assert.match(backend, /p_settings: safe/, 'Only the validated settings allowlist may be passed to the atomic RPC.');
assert.match(backend, /mnty_platform_admin_bizcatalog_settings_write_ready/, 'The UI capability must be read from a server-side authorization/readiness check.');

assert.match(backend, /_shared\/activity-module-overrides\.mjs/, 'The Edge Function must use the independently tested shared validator.');
assert.match(sanitizer, /entries\.length > 50/, 'The shared validator must enforce the 50-activity limit.');
assert.match(sanitizer, /120000/, 'The shared validator must enforce a bounded settings payload.');
assert.match(backend, /"activityModuleOverrides"/, 'The existing settings allowlist must explicitly permit only the new settings key.');
assert.match(backend, /mnty_platform_admin_save_bizcatalog_settings_backend/, 'All settings and activity-module writes must use the transaction-atomic database RPC.');
assert.match(backend, /atomicResult\.auditLogged === true/, 'The Edge Function must only acknowledge the database-confirmed audit result.');
assert.doesNotMatch(backend, /service\.from\("bizcatalog_platform_settings"\)\.upsert\(/, 'The Edge Function must not retain the legacy non-atomic settings upsert.');
assert.match(backend, /auditLogged/, 'The server response must disclose audit logging status.');
assert.match(backend, /productionTenantIds\[0\]/, 'The audit entry must use a verified production tenant from the authenticated platform-admin scope.');
assert.match(context, /result\?\.auditLogged === false/, 'The client must surface a persisted-but-unaudited result instead of claiming full success.');
assert.match(publicDirectory, /sanitizeActivityModuleOverrides\(platformSettings\?\.settings\?\.activityModuleOverrides/, 'The public directory must sanitize the public activity settings projection.');
assert.match(publicDirectory, /activityModuleOverridesAvailable/, 'The public endpoint must distinguish a valid empty settings object from an unavailable settings read.');
assert.doesNotMatch(publicDirectory, /settings: platformSettings\?\.settings/, 'The public endpoint must not expose the complete private platform settings object.');
assert.match(production, /activityModuleOverridesAvailable: data\?\.activityModuleOverridesAvailable === true/, 'The frontend must preserve whether the public settings read was authoritative.');
assert.match(context, /if \(directory\.activityModuleOverridesAvailable\)/, 'Public pages must only replace settings after a verified public settings read.');
assert.match(todo, /CAT-ACTIVITY-MODULE-ADMIN-20261031-02/, 'The implementation must remain registered in the master TODO.');


const updateAdminSettingsBlock = context.slice(
  context.indexOf('const updateAdminSettings = async'),
  context.indexOf('const addBusinessCategory', context.indexOf('const updateAdminSettings = async')),
);
assert.match(updateAdminSettingsBlock, /platformSettingsWriteAvailable/, 'The client must require the server-verified atomic settings capability before writing.');
assert.match(updateAdminSettingsBlock, /callPlatformAdmin\(\{ action: 'SAVE_SETTINGS'/, 'The client must route settings writes through the protected platform Edge Function.');
assert.match(backend, /if \(action === "SAVE_SETTINGS"\) \{[\s\S]*?mnty_platform_admin_save_bizcatalog_settings_backend/, 'SAVE_SETTINGS must invoke the transaction-atomic database RPC.');
assert.match(backend, /ATOMIC_SETTINGS_WRITE_FAILED/, 'Atomic RPC errors must fail closed with an explicit API error.');
assert.match(backend, /mnty_platform_admin_bizcatalog_settings_write_ready/, 'The capability must come from the authorized server readiness check.');
assert.match(adminDashboard, /platformSettingsWriteAvailable/, 'Settings and taxonomy controls must be conditional on the server capability.');
assert.match(adminDashboard, /data-testid="taxonomy-write-disabled"/, 'Taxonomy must expose a read-only state when the atomic capability is absent.');
assert.match(adminDashboard, /data-testid="taxonomy-write-enabled"/, 'Taxonomy must expose an enabled state only when the atomic capability is true.');
assert.match(adminDashboard, /data-testid="taxonomy-delete-disabled"/, 'Custom taxonomy deletion must remain disabled without the atomic capability.');
assert.match(adminDashboard, /data-testid="platform-settings-write-disabled"/, 'Platform settings must remain read-only when the atomic capability is absent.');
assert.match(adminDashboard, /data-testid="platform-settings-save-disabled"/, 'Platform settings save must remain disabled without the atomic capability.');
const browserE2E = read('apps/catalog-frontend/tests/professional-dashboard.browser.e2e.mjs');
for (const marker of [
  'platform-taxonomy-read-only-until-atomic-audit-backend',
  'platform-settings-read-only-until-atomic-audit-backend',
  'platform-settings-enable-only-after-server-atomic-audit-capability',
  'platform-taxonomy-editor-enabled-by-atomic-audit-capability',
  'activity-module-editor-enabled-through-atomic-audit-capability',
]) assert.ok(browserE2E.includes(marker), 'Missing browser capability contract: ' + marker);

console.log('Activity module admin contract: PASS');
