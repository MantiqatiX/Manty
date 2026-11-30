import assert from 'node:assert/strict';
import { readFileSync, existsSync } from 'node:fs';

const component = readFileSync('apps/catalog-frontend/src/components/storefront/BusinessProfileHeader.tsx', 'utf8');
const marketplace = readFileSync('apps/catalog-frontend/src/components/MarketplaceHome.tsx', 'utf8');
const activity = readFileSync('apps/catalog-frontend/src/modules/activities/ActivityModuleView.tsx', 'utf8');
const utility = readFileSync('apps/catalog-frontend/src/utils/defaultImages.ts', 'utf8');
const defaults = readFileSync('apps/catalog-frontend/src/utils/defaultImages.ts', 'utf8');
const appContext = readFileSync('apps/catalog-frontend/src/context/AppContext.tsx', 'utf8');
const catalogAdmin = readFileSync('supabase/functions/catalog-admin/index.ts', 'utf8');
const publicCatalog = readFileSync('supabase/functions/public-catalog/index.ts', 'utf8');
const publicDirectory = readFileSync('supabase/functions/public-catalog-directory/index.ts', 'utf8');

assert.match(utility, /export function isMantiqatiXBrandName/);
assert.ok(utility.includes('replace(/\\s+/g'), 'brand-name matching must normalize whitespace');
assert.match(marketplace, /const displayLogo = business\.logoUrl \|\| defaultLogo/,
  'homepage cards must show the owner-selected logo while the mapper supplies the official fallback when unset');
assert.match(marketplace, /const displayCover = business\.coverUrl \|\| defaultCover/,
  'homepage cards must show the owner-selected cover while the mapper supplies the official fallback when unset');
assert.doesNotMatch(marketplace, /isPlatformBrandProfile \? default(?:Logo|Cover)/,
  'homepage must not force the official default over owner-selected branding');
assert.doesNotMatch(marketplace, /isMantiqatiXBrandName\(verifiedBusinesses\[0\]\.name\) \? resolveDefaultImage/,
  'homepage hero must not force the official default cover over the owner-selected image');
assert.ok(activity.includes("business.coverUrl || resolveDefaultImage({ name: business.name, description: business.bio, category: business.category, kind: 'cover' })"),
  'activity cover defaults must use the business description and category for relevant artwork');
assert.ok(activity.includes("business.logoUrl || resolveDefaultImage({ name: business.name, description: business.bio, category: business.category, kind: 'activity' })"),
  'activity logo defaults must use the business description and category for relevant artwork');
assert.match(component, /const coverImage = currentBusiness\?\.coverUrl \|\| defaultCover/,
  'MantiqatiX owner-selected cover must take precedence while the mapper supplies the official default when no owner image exists');
assert.match(component, /src=\{currentBusiness\.logoUrl \|\| defaultLogo\}/);
for (const sourceField of ['logo_image_source', 'cover_image_source']) {
  const projection = sourceField + ': String(profile.' + sourceField + ' || "")';
  assert.ok(catalogAdmin.includes(projection),
    'private catalog reads must preserve ' + sourceField + ' for owner-selected brand images');
  assert.ok(publicCatalog.includes(projection),
    'public activity reads must preserve ' + sourceField + ' for owner-selected brand images');
  assert.ok(publicDirectory.includes(projection),
    'public directory reads must preserve ' + sourceField + ' for owner-selected brand images');
}
assert.ok(appContext.includes('const publicCatalog = await fetchPublicCatalog(businessId)'),
  'owner saves must refresh the public storefront projection after the canonical profile write');
assert.ok(appContext.includes('setDirectoryBusinesses((previous) => previous.map((entry) =>'),
  'the public directory must replace the edited activity card with its fresh projection');
assert.doesNotMatch(component, /currentBusiness\.coverImages|merchantCovers|currentSlideIndex|slides\.map/, 'legacy multi-cover rotation must not be used for the main cover');
assert.match(component, /data-testid="storefront-promotional-gallery"/, 'promotional images must have a separate gallery');
assert.match(defaults, /mantiqatix-brand-logo\.svg/);
assert.match(defaults, /mantiqatix-brand-cover\.svg/);
assert.ok(existsSync('apps/catalog-frontend/public/mantiqatix-brand-logo.svg'), 'first-party logo asset must exist');
assert.ok(existsSync('apps/catalog-frontend/public/mantiqatix-brand-cover.svg'), 'first-party cover asset must exist');

console.log('PASS: MantiqatiX official profile keeps first-party defaults when unset, honors owner-selected logo/cover, retains one fixed cover, and keeps promotional images in a separate gallery.');
