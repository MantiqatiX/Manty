import assert from 'node:assert/strict';
import fs from 'node:fs';

const migration = fs.readFileSync('supabase/migrations/20261204010000_p9_targeted_ad_no_global_fallback.sql', 'utf8');
const integration = fs.readFileSync('supabase/tests/p9_targeted_ad_no_global_fallback_integration.sql', 'utf8');
const workflow = fs.readFileSync('.github/workflows/module-professionalization.yml', 'utf8');

assert.match(migration, /create or replace function public\.get_mnty_targeted_advertisements/);
assert.match(migration, /set search_path = ''/);
assert.match(migration, /public\.advertisements/);
assert.match(migration, /public\.advertisement_target_locations/);
assert.match(migration, /public\.platform_geo_areas/);
assert.match(migration, /public\.platform_global_advertisements/);
assert.match(migration, /b\.match_rank between 1 and 4 or b\.match_rank=6/,
  'only exact, country, nearest and separately registered platform-global ads may be returned');
assert.match(migration, /revoke all on function[\s\S]*from public, anon, authenticated/);
assert.match(migration, /grant execute on function[\s\S]*to anon, authenticated/);
assert.match(migration, /P9_GEO_01_TARGETED_AD_EMPTY_SEARCH_PATH_REQUIRED/);
assert.match(migration, /P9_GEO_01_PUBLIC_TARGETED_AD_EXECUTE_GRANTS_REQUIRED/);
assert.doesNotMatch(migration, /\b(?:INSERT|UPDATE|DELETE|DROP TABLE|TRUNCATE)\b/i,
  'the migration must not change campaign, targeting or business rows');

assert.match(integration, /P9_GEO_01_UNMATCHED_REGION_LEAKED_WITHOUT_GPS/);
assert.match(integration, /P9_GEO_01_NEAREST_MATCH_NOT_PRESERVED/);
assert.match(integration, /P9_GEO_01_NON_GLOBAL_ID_LABELLED_GLOBAL/);
assert.match(integration, /P9_GEO_01_REAL_PLATFORM_GLOBAL_AD_NOT_PRESERVED/);
assert.match(integration, /'NEAREST'/);
assert.match(integration, /'GLOBAL'/);

assert.match(workflow, /p9-targeted-ad-scope-postgres:/,
  'a disposable PostgreSQL regression job must exist');
assert.match(workflow, /20261204010000_p9_geo_01_targeted_ad_no_global_fallback\.sql/);
assert.match(workflow, /p9_geo_01_targeted_ad_no_global_fallback_integration\.sql/);
assert.match(workflow, /node scripts\/validate-p9-targeted-ad-scope-fix\.mjs/);

console.log('P9 targeted-ad database false-global guard: PASS');
