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
assert.match(appContext, /setDirectoryInitialError\(error instanceof Error \? error\.message/,
  'Initial public directory failures must be stored in UI state.');
assert.match(directoryView, /directoryInitialError \? 'تعذر تحميل الأنشطة المنشورة'/,
  'The directory must distinguish a load failure from a genuinely empty catalog.');
assert.match(directoryView, /إعادة المحاولة/,
  'The initial directory failure state must expose a retry action.');
console.log('DIRECTORY_INITIAL_LOAD_ERROR_STATE=PASS');
