import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const source = readFileSync('src/components/DirectoryListingsView.tsx', 'utf8');
const emptySearchGuard = source.indexOf(
  'if (!detailSlug && searchQuery.trim() && !functionalGroupId && !taxonomyCategoryId && inTaxonomyScope.length === 0) return null;',
);

assert.notEqual(emptySearchGuard, -1, 'The empty global-search guard must remain present.');

const hookCalls = [...source.matchAll(/\buse(?:Effect|Memo|State)\s*\(/g)].map((match) => match.index ?? -1);
assert.ok(hookCalls.length > 0, 'Expected component Hooks to be present.');
const lastHookCall = Math.max(...hookCalls);

assert.ok(
  lastHookCall < emptySearchGuard,
  'The empty-search return must remain after every Hook call to preserve React Hook order.',
);

console.log('DIRECTORY_LISTINGS_HOOK_ORDER=PASS');


const appContext = readFileSync('src/context/AppContext.tsx', 'utf8');
const directoryView = readFileSync('src/components/DirectoryView.tsx', 'utf8');
assert.match(appContext, /setDirectoryInitialError\('تعذر تحميل دليل الأنشطة المنشورة\.'/,
  'Initial public directory failures must store a generic message, not raw backend details.');
assert.match(directoryView, /directoryInitialErrorForView \? 'تعذر تحميل الأنشطة المنشورة'/,
  'The directory must distinguish a load failure from a genuinely empty catalog.');
assert.match(directoryView, /scopedDirectoryBusinesses === null && !scopedDirectoryLoading && !scopedDirectoryError/,
  'The global initial-load error must not mask a scoped directory request or its own error.');
assert.match(directoryView, /إعادة المحاولة/,
  'The initial directory failure state must expose a retry action.');
assert.match(directoryView, /onClick=\{\(\) => window\.location\.reload\(\)\}/,
  'The retry action must reload the directory after an initial transport failure.');
console.log('DIRECTORY_INITIAL_LOAD_ERROR_STATE=PASS');
