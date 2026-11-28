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
const atomicMigration = read('supabase/migrations/20261128191705_activity_module_settings_atomic_audit.sql');
const publicDirectory = read('supabase/functions/public-catalog-directory/index.ts');
const production = read('apps/catalog-frontend/src/lib/production.ts');
const todo = read('docs/MASTER_PRODUCTION_TODO.md');

assert.match(adminDashboard, /'activity_modules'/, 'The activity module editor must be reachable from the existing admin navigation.');
assert.match(adminDashboard, /<ActivityModulesAdmin \/>/, 'The admin navigation must render the activity module editor.');
assert.match(adminUi, /updateAdminSettings\(\{ activityModuleOverrides: nextOverrides \}\)/, 'Activity overrides must use the existing server-authoritative settings action.');
assert.match(adminUi, /ACTIVITY_MODULE_ADMIN_WRITE_ENABLED = false/, 'The activity editor must stay read-only until explicit DEMO identity approval and authenticated acceptance.');
assert.match(adminUi, /لحين اعتماد حساب Super Admin مؤكد على بيئة DEMO/, 'The read-only notice must state the remaining live DEMO identity acceptance gate.');
assert.match(adminUi, /data-testid="activity-module-readonly-preview"/, 'The disabled editor must retain a real read-only activity preview.');
assert.match(adminUi, /معاينة النشاط/, 'The disabled editor must let administrators switch between read-only activity previews.');
assert.match(adminUi, /قراءة فقط/, 'The preview must visibly communicate its read-only state.');
assert.match(read('apps/catalog-frontend/tests/professional-dashboard.browser.e2e.mjs'), /activity-module-admin-writes-disabled-until-approved-demo-admin-acceptance/, 'Browser E2E must prove activity-module preview stays read-only until approved DEMO admin acceptance.');
assert.match(adminUi, /ACTIVITY_SPECIFIC_OVERRIDES\[category\.id\]/, 'The admin editor must be limited to the 50 canonical activity IDs.');
assert.doesNotMatch(adminUi, /\.from\(['"]bizcatalog_platform_settings['"]\)/, 'The browser must never write platform settings directly.');
assert.match(adminUi, /draft\.capabilities\.length !== 3/, 'The editor must preserve exactly three reviewed capabilities per canonical activity.');
assert.match(adminUi, /قيد التجهيز/, 'The editor must keep unintegrated operational capabilities explicitly planned.');
assert.match(adminUi, /لا يمكن تفعيل حالة «متاح»/, 'The editor must not allow administrative copy changes to activate unverified workflows.');
assert.match(types, /export type ActivityModuleOverrides = Record<string, ActivityModuleSettingsOverride>/, 'Persisted activity module settings must be typed.');
assert.match(types, /activityModuleOverrides\?: ActivityModuleOverrides/, 'Admin settings must carry the optional activity override map.');
assert.match(registry, /persistedOverrides\?: ActivityModuleOverrides/, 'The activity resolver must accept persisted overrides.');

const activityOverridesBlock = registry.match(
  /export const ACTIVITY_SPECIFIC_OVERRIDES:\\s*Record<string,\\s*ActivitySpecificOverride>\\s*=\\s*\\{([\\s\\S]*?)^\\};/m,
);
const capabilityOverridesBlock = registry.match(
  /const ACTIVITY_CAPABILITY_OVERRIDES:\\s*Record<string,\\s*CapabilitySeed\\[\\]>\\s*=\\s*\\{([\\s\\S]*?)^\\};/m,
);
assert.ok(activityOverridesBlock, 'The canonical activity registry must expose its reviewed activity IDs.');
assert.ok(capabilityOverridesBlock, 'The registry must define explicit operational capabilities per canonical activity.');

const activityIds = new Set(
  [...activityOverridesBlock[1].matchAll(/^\\s*(cat_[a-z0-9_]+):\\s*\\{/gm)].map((match) => match[1]),
);
const capabilityEntries = [
  ...capabilityOverridesBlock[1].matchAll(/^\\s*(cat_[a-z0-9_]+):\\s*\\[([^\\n]*)\\],?\\s*$/gm),
];
assert.equal(activityIds.size, 50, 'The reviewed activity registry must contain all 50 canonical activity IDs.');
assert.equal(capabilityEntries.length, activityIds.size, 'Every canonical activity must have an explicit capability definition; generic domain fallbacks are not valid for canonical activities.');
for (const [, activityId, capabilityList] of capabilityEntries) {
  const capabilityCount = (capabilityList.match(/\\{\\s*id:/g) || []).length;
  assert.equal(capabilityCount, 3, activityId + ' must keep its three reviewed, activity-specific capabilities.');
}
assert.deepEqual(
  capabilityEntries.map(([, activityId]) => activityId).sort(),
  [...activityIds].sort(),
  'The capability registry must match the canonical activity ID set exactly.',
);
assert.match(registry, /state: 'planned' as const/, 'Persisted configuration must never promote a planned capability to available.');
assert.match(moduleView, /resolveActivityModuleConfig\(category, adminSettings\.activityModuleOverrides\)/, 'Public activity pages must consume saved admin configuration.');
assert.match(backend, /sanitizeActivityModuleOverrides/, 'The Edge Function must validate activity settings server-side.');
assert.ok(backend.includes('userClient.rpc') && backend.includes('mnty_platform_admin_save_bizcatalog_settings'), 'The Edge Function must call the atomic settings RPC with the verified user JWT.');
assert.match(backend, /registryResult !== true/, 'Registry false and malformed results must fail closed.');
assert.doesNotMatch(backend, /platformMemberships =|activeMemberships\.some\(isPlatformAdmin\)/, 'Membership rows must not confer platform-root authority.');
assert.match(backend, /PLATFORM_ADMIN_REQUIRED/, 'Non-platform users must be denied by the Edge Function.');
assert.match(atomicMigration, /changedActivities/, 'The database RPC must capture activity-level before/after values in the audit row.');

assert.match(backend, /_shared\/activity-module-overrides\.mjs/, 'The Edge Function must use the independently tested shared validator.');
assert.match(sanitizer, /entries\.length > 50/, 'The shared validator must enforce the 50-activity limit.');
assert.match(sanitizer, /120000/, 'The shared validator must enforce a bounded settings payload.');
assert.match(backend, /"activityModuleOverrides"/, 'The existing settings allowlist must explicitly permit only the new settings key.');
assert.doesNotMatch(backend, /ACTIVITY_MODULE_SETTINGS_NOT_READY/, 'The obsolete activity-settings write guard must be removed after the atomic backend is present.');
assert.match(atomicMigration, /PLATFORM_ACTIVITY_MODULE_SETTINGS_UPDATED/, 'Activity-module edits must be audited inside the database function.');
assert.match(atomicMigration, /pg_catalog\.pg_advisory_xact_lock/, 'Concurrent settings patches must be serialized.');
assert.doesNotMatch(atomicMigration, /jsonb_object_length/, 'Migration must use functions available in the target Postgres version.');
assert.match(backend, /auditLogged/, 'The Edge response must confirm successful atomic audit persistence.');
assert.match(backend, /PLATFORM_SETTINGS_BACKEND_NOT_READY/, 'The Edge Function must fail safely while the atomic migration is not deployed.');
assert.ok(backend.includes('saveError.code === "PGRST202"'), 'A missing PostgREST RPC must return a service-not-ready response.');
assert.match(context, /result\?\.auditLogged === false/, 'The client must surface a persisted-but-unaudited result instead of claiming full success.');
assert.match(publicDirectory, /sanitizeActivityModuleOverrides\(platformSettings\?\.settings\?\.activityModuleOverrides/, 'The public directory must sanitize the public activity settings projection.');
assert.match(publicDirectory, /activityModuleOverridesAvailable/, 'The public endpoint must distinguish a valid empty settings object from an unavailable settings read.');
assert.doesNotMatch(publicDirectory, /settings: platformSettings\?\.settings/, 'The public endpoint must not expose the complete private platform settings object.');
assert.match(production, /activityModuleOverridesAvailable: data\?\.activityModuleOverridesAvailable === true/, 'The frontend must preserve whether the public settings read was authoritative.');
assert.match(context, /if \(directory\.activityModuleOverridesAvailable\)/, 'Public pages must only replace settings after a verified public settings read.');
assert.match(production, /if \(!user\)[\s\S]*?directory\?\.activityModuleOverridesAvailable === true[\s\S]*?adminSettings\.activityModuleOverrides = directory\.activityModuleOverrides/, 'Guest auth bootstrap must preserve the sanitized public activity projection when it replaces AdminSettings.');
assert.match(production, /publicDirectorySettingsPromise = platform[\s\S]*?fetchPublicDirectory\(\)[\s\S]*?publicDirectorySettings\?\.activityModuleOverridesAvailable === true[\s\S]*?adminSettings\.activityModuleOverrides = publicDirectorySettings\.activityModuleOverrides/, 'Non-root authenticated bootstrap must preserve public activity settings without loading private platform settings.');

const publicProjectionE2E = read('apps/catalog-frontend/tests/professional-dashboard.browser.e2e.mjs');
assert.match(publicProjectionE2E, /public-activity-settings-projection-renders-sanitized-overrides-after-reload-with-planned-capabilities/, 'A public visitor must see sanitized activity overrides after a page reload.');
assert.match(publicProjectionE2E, /publicActivityModuleOverridesAvailable: true/, 'The public visitor E2E must use an authoritative sanitized settings response.');
assert.match(publicProjectionE2E, /PUBLIC_CAFE_OBJECTIVE_E2E/, 'The public visitor E2E must assert that saved marketing copy reaches the activity view.');
assert.match(publicProjectionE2E, /PUBLIC_CAFE_CAPABILITY_SEATING_E2E/, 'The public visitor E2E must assert capability metadata is projected.');

assert.match(todo, /CAT-ACTIVITY-MODULE-ADMIN-20261031-02/, 'The implementation must remain registered in the master TODO.');

console.log('Activity module admin contract: PASS');
