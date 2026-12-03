import assert from 'node:assert/strict';
import fs from 'node:fs';

const home = fs.readFileSync('apps/catalog-frontend/src/components/MarketplaceHome.tsx', 'utf8');
const directory = fs.readFileSync('apps/catalog-frontend/src/components/DirectoryView.tsx', 'utf8');
const ads = fs.readFileSync('apps/catalog-frontend/src/utils/targetedAdvertisements.ts', 'utf8');
const tests = fs.readFileSync('apps/catalog-frontend/tests/marketplace-targeted-ads.test.ts', 'utf8');

assert.match(home, /onClick=\{enableNearbyAdTargeting\}/,
  'homepage geolocation must start only after an explicit user action');
assert.match(home, /navigator\.geolocation\.getCurrentPosition/,
  'homepage location action must use the browser geolocation API');
assert.match(home, /if \(!window\.isSecureContext\)/,
  'homepage GPS must fail closed outside a secure browser context');
assert.match(home, /setAdGeography\(\{ governorate: null, centerCode: null \}\)/,
  'a fresh GPS consent must not be combined with a stale manually selected Markaz');
assert.match(home, /latitude < 21\.5 \|\| latitude > 32\.2 \|\| longitude < 24 \|\| longitude > 37\.5/,
  'homepage location targeting must reject coordinates outside the supported Egypt bounds');
assert.match(home, /getPublicCenterAdCode\(markaz, governorate, EGYPT_GEO_DISTRICTS\)/,
  'homepage must resolve only canonical Egypt Markaz identifiers');
assert.match(home, /centerCode: adGeography\.centerCode/,
  'homepage must pass the resolved Markaz code into the sanitized ad delivery contract');
assert.match(home, /latitude: adCoordinates\?\.latitude \?\? null, longitude: adCoordinates\?\.longitude \?\? null/,
  'precise coordinates must be optional and sent only to the existing ad RPC');
assert.match(home, /تعذر تحديد الموقع\. ستظل الإعلانات عامة أو حسب المحافظة المختارة/,
  'location denial/unavailability must preserve the non-precise fallback');
assert.doesNotMatch(home, /localStorage\.setItem\([\s\S]{0,500}(?:latitude|longitude)/,
  'homepage must not persist precise GPS coordinates');

assert.match(directory, /writeStoredGeoPreference\(\{[\s\S]{0,300}governorate: selectedGovFilter,[\s\S]{0,200}markaz: selectedMarkazFilter/,
  'directory must persist selected administrative geography for consistent homepage ad targeting');
assert.doesNotMatch(directory, /writeStoredGeoPreference\([\s\S]{0,500}(?:latitude|longitude|userCoordinates)/,
  'directory preferences must not contain precise GPS coordinates');
assert.match(directory, /latitude: geoPreferenceMode === 'auto' \? userCoordinates\?\.latitude \?\? null : null/,
  'directory precise-coordinate ad targeting must remain tied to auto/GPS mode');

assert.match(ads, /get_mnty_targeted_advertisements/,
  'ad delivery must reuse the canonical sanitized public RPC');
assert.match(ads, /p_center_code: centerCode/,
  'ad delivery must pass validated center code to the server');
assert.match(ads, /21\.5[\s\S]*32\.2[\s\S]*24[\s\S]*37\.5/,
  'the shared ad utility must enforce Egypt coordinate bounds');
assert.match(tests, /resolves only the exact Egyptian Markaz/,
  'unit tests must cover exact Markaz identity and governorate scope');
assert.match(tests, /passes a validated Markaz code to the public ad RPC/,
  'unit tests must cover actual RPC argument propagation');

console.log('P9 geographic ad privacy and targeting contract: PASS');
