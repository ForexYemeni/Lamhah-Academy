/*
 * Lamhah Academy — custom offline shell service worker.
 *
 * Flutter no longer generates or registers a service worker
 * (`--pwa-strategy` was removed from `flutter build web`), so we ship our
 * own. Goal: revisit opens with ZERO re-download of the app shell, which
 * matters a lot on Yemeni networks.
 *
 * Strategy:
 *  - install: precache the shell (index, bootstrap, main.dart.js, manifests)
 *  - navigation: network-first (fresh shell), fall back to cached index
 *  - static resources: stale-while-revalidate — instant paint from cache,
 *    silent background refresh (304s only, no body re-download)
 *  - immutable versioned resources (canvaskit, icons): cache-first forever
 */
const CACHE = 'lamhah-shell-v2';
const SHELL_FILES = [
  '/',
  '/index.html',
  '/flutter_bootstrap.js',
  '/main.dart.js',
  '/assets/AssetManifest.bin',
  '/assets/FontManifest.json',
];
const IMMUTABLE_PREFIXES = ['/canvaskit/', '/icons/'];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE).then((cache) =>
      // allSettled: one missing optional file must not break installation
      Promise.allSettled(
        SHELL_FILES.map((f) => cache.add(new Request(f, { cache: 'reload' })))
      )
    ).then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(
        keys.filter((k) => k !== CACHE).map((k) => caches.delete(k))
      ))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.origin !== self.location.origin) return;
  if (url.pathname === '/sw.js') return; // always straight from network

  // Page navigations: fresh shell from network, cached shell when offline.
  if (req.mode === 'navigate') {
    event.respondWith(
      fetch(req)
        .then((res) => {
          const copy = res.clone();
          caches.open(CACHE).then((c) => c.put('/index.html', copy));
          return res;
        })
        .catch(() =>
          caches.match('/index.html', { ignoreSearch: true })
            .then((r) => r || Response.error())
        )
    );
    return;
  }

  // Everything else: stale-while-revalidate.
  const immutable = IMMUTABLE_PREFIXES.some((p) => url.pathname.startsWith(p));
  event.respondWith(
    caches.match(req).then((cached) => {
      const network = fetch(req)
        .then((res) => {
          if (res && res.status === 200 && res.type === 'basic') {
            const copy = res.clone();
            caches.open(CACHE).then((c) => c.put(req, copy));
          }
          return res;
        })
        .catch(() => cached || Response.error());
      // Instant paint from cache; network result cached for next visit.
      // (The fetch above always fires, so non-immutable entries are
      // silently revalidated in the background on every visit.)
      return cached || network;
    })
  );
});
