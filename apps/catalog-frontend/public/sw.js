const CACHE_NAME = 'mantiqatix-primary-catalog-shell-v5';
const APP_BASE_URL = new URL("./", self.registration.scope);
const APP_BASE_PATH = APP_BASE_URL.pathname;
const APP_SHELL = [
  APP_BASE_PATH,
  new URL("manifest.webmanifest", APP_BASE_URL).pathname,
  new URL("icons/mantiqatix-approved.svg", APP_BASE_URL).pathname,
  new URL("brand/mantiqatix-approved-logo.jpg", APP_BASE_URL).pathname,
  new URL("icons/mantiqatix-192.png", APP_BASE_URL).pathname,
  new URL("icons/mantiqatix-512.png", APP_BASE_URL).pathname,
  new URL("icons/mantiqatix-red-gold-app-icon.jpg", APP_BASE_URL).pathname
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME)
      .then((cache) => cache.addAll(APP_SHELL))
      .then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((key) => (key.startsWith('mantiqatix-catalog-shell-') || key.startsWith('mantiqatix-primary-catalog-shell-')) && key !== CACHE_NAME).map((key) => caches.delete(key))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (event) => {
  if (event.request.method !== 'GET' || new URL(event.request.url).origin !== self.location.origin) return;
  event.respondWith(
    fetch(event.request)
      .then((response) => {
        if (response.ok && (event.request.mode === 'navigate' || APP_SHELL.includes(new URL(event.request.url).pathname))) {
          const copy = response.clone();
          caches.open(CACHE_NAME).then((cache) => cache.put(event.request, copy));
        }
        return response;
      })
      .catch(async () => (await caches.match(event.request)) || (event.request.mode === 'navigate' ? caches.match(APP_BASE_PATH) : undefined))
  );
});
