/* RI Creative Agency — Offline-Ready Service Worker */
const CACHE_NAME = "ri-creative-pwa-v4";
const APP_SHELL = [
  "./",
  "./index.html",
  "./ri_creative_agency_portal.html",
  "./manifest.webmanifest",
  "./assets/founder-studio.jpg",
  "./assets/hero-student-4x3.jpg",
  "./assets/live-classroom-16x9.jpg",
  "./assets/course-photoshop-16x9.jpg",
  "./assets/course-illustrator-16x9.jpg",
  "./assets/course-level4-16x9.jpg",
  "./assets/instructor-pass-2x3.jpg",
  "./icons/icon-192.png",
  "./icons/icon-512.png",
  "./icons/apple-touch-icon.png"
];

self.addEventListener("install", event => {
  event.waitUntil(
    caches.open(CACHE_NAME)
      .then(cache => cache.addAll(APP_SHELL))
      .then(() => self.skipWaiting())
      .catch(() => {})
  );
});

self.addEventListener("activate", event => {
  event.waitUntil(
    caches.keys()
      .then(keys => Promise.all(keys.filter(k => k !== CACHE_NAME).map(k => caches.delete(k))))
      .then(() => self.clients.claim())
  );
});

self.addEventListener("fetch", event => {
  const req = event.request;
  if (req.method !== "GET") return;
  const url = new URL(req.url);
  if (url.origin !== self.location.origin) return;

  const isHtml = req.mode === "navigate" || url.pathname.endsWith(".html") || url.pathname.endsWith("/");
  if (isHtml) {
    // Network-first for HTML so updates appear immediately while online, offline fallback to cache
    event.respondWith(
      fetch(req)
        .then(res => {
          if (res && res.ok) {
            const copy = res.clone();
            caches.open(CACHE_NAME).then(c => c.put(req, copy)).catch(() => {});
          }
          return res;
        })
        .catch(() => caches.match(req).then(m => m || caches.match("./ri_creative_agency_portal.html")))
    );
    return;
  }

  // Cache-first for local icons, images & manifest
  event.respondWith(
    caches.match(req).then(cached => {
      if (cached) return cached;
      return fetch(req).then(res => {
        if (res && res.ok) {
          const copy = res.clone();
          caches.open(CACHE_NAME).then(c => c.put(req, copy)).catch(() => {});
        }
        return res;
      });
    })
  );
});
