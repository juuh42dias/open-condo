/* OpenCondo PWA service worker
 * - Precaches the offline shell and app icons.
 * - Network-first for pages with cached-page + offline.html fallback.
 * - Stale-while-revalidate for static assets.
 * - Clears cached pages on sign-out so shared devices never leak private data.
 * - Handles Web Push + notification click events.
 */
const VERSION = "opencondo-v4";
const STATIC_CACHE = `${VERSION}-static`;
const RUNTIME_CACHE = `${VERSION}-runtime`;
const PAGE_CACHE = `${VERSION}-pages`;
const MAX_PAGES = 30;

const PRECACHE_URLS = [
  "/offline.html",
  "/manifest.json",
  "/icons/icon.svg",
  "/icons/icon-192.png",
  "/icons/icon-512.png",
  "/icons/icon-maskable-512.png",
  "/icons/apple-touch-icon.png",
  "/icons/badge-96.png"
];

const AUTH_OR_SENSITIVE_PATHS = [
  "/users/sign_in",
  "/users/sign_out",
  "/users/password",
  "/users/confirmation",
  "/users/unlock",
  "/users/edit",
  "/notifications/feed",
  "/cable",
  "/rails/active_storage",
  "/_health"
];

function isSensitivePath(pathname) {
  return AUTH_OR_SENSITIVE_PATHS.some((path) => pathname === path || pathname.startsWith(`${path}/`))
    || pathname === "/users"
    || pathname.startsWith("/users/");
}

self.addEventListener("install", (event) => {
  event.waitUntil(
    caches.open(STATIC_CACHE)
      .then((cache) => Promise.allSettled(PRECACHE_URLS.map((url) => cache.add(url))))
      .catch(() => {})
  );
});

self.addEventListener("activate", (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(
        keys.filter((key) => !key.startsWith(VERSION)).map((key) => caches.delete(key))
      ))
      .then(() => self.clients.claim())
  );
});

self.addEventListener("message", (event) => {
  const data = event.data || {};
  const type = typeof data === "string" ? data : data.type;

  if (type === "SKIP_WAITING") {
    self.skipWaiting();
  }

  if (type === "CLEAR_CACHES") {
    event.waitUntil(caches.delete(PAGE_CACHE));
  }
});

async function trimCache(cacheName, maxEntries) {
  const cache = await caches.open(cacheName);
  const keys = await cache.keys();
  if (keys.length <= maxEntries) return;
  const excess = keys.length - maxEntries;
  await Promise.all(keys.slice(0, excess).map((key) => cache.delete(key)));
}

async function cachePage(request, response) {
  const url = new URL(request.url);
  if (isSensitivePath(url.pathname)) return;
  if (!response || !response.ok || response.type !== "basic" || response.redirected) return;

  const cache = await caches.open(PAGE_CACHE);
  await cache.put(request, response.clone());
  await trimCache(PAGE_CACHE, MAX_PAGES);
}

async function networkFirstPage(request) {
  try {
    const response = await fetch(request);
    await cachePage(request, response);
    return response;
  } catch (error) {
    const cached = await caches.match(request, { ignoreSearch: true });
    if (cached) return cached;

    const offline = await caches.match("/offline.html");
    if (offline) return offline;

    return new Response(
      "<!doctype html><title>Offline</title><h1>You are offline</h1><p>Reconnect to continue using OpenCondo.</p>",
      { status: 503, headers: { "Content-Type": "text/html; charset=utf-8" } }
    );
  }
}

async function staleWhileRevalidate(request) {
  const cache = await caches.open(RUNTIME_CACHE);
  const cached = await cache.match(request);

  const network = fetch(request)
    .then((response) => {
      if (response && response.ok && response.type === "basic") {
        cache.put(request, response.clone()).catch(() => {});
      }
      return response;
    })
    .catch(() => cached);

  return cached || network;
}

async function cacheFirst(request) {
  const cached = await caches.match(request);
  if (cached) return cached;

  const response = await fetch(request);
  if (response && response.ok && response.type === "basic") {
    const cache = await caches.open(STATIC_CACHE);
    cache.put(request, response.clone()).catch(() => {});
  }
  return response;
}

self.addEventListener("fetch", (event) => {
  const request = event.request;
  const url = new URL(request.url);

  if (request.method !== "GET") {
    if (url.origin === self.location.origin && url.pathname.startsWith("/users/sign_out")) {
      event.waitUntil(caches.delete(PAGE_CACHE));
    }
    return;
  }

  if (url.origin !== self.location.origin) return;

  const accept = request.headers.get("accept") || "";
  const isTurboFrame = request.headers.has("turbo-frame");
  const isPageRequest = (request.mode === "navigate" || accept.includes("text/html"))
    && !isTurboFrame
    && !url.pathname.match(/\.(json|ics|csv|xml|txt)$/);

  if (isPageRequest && !url.pathname.startsWith("/assets/")) {
    event.respondWith(networkFirstPage(request));
    return;
  }

  if (
    url.pathname.startsWith("/assets/") ||
    ["style", "script", "font", "image"].includes(request.destination)
  ) {
    event.respondWith(staleWhileRevalidate(request));
    return;
  }

  if (
    url.pathname.startsWith("/icons/") ||
    url.pathname === "/manifest.json" ||
    url.pathname === "/offline.html"
  ) {
    event.respondWith(cacheFirst(request));
  }
});

self.addEventListener("push", (event) => {
  let payload = {};
  try {
    payload = event.data ? event.data.json() : {};
  } catch (error) {
    payload = { body: event.data ? event.data.text() : "" };
  }

  const language = String((self.navigator && self.navigator.language) || "en").toLowerCase();
  const fallbackBody = language.startsWith("pt")
    ? "Você tem uma nova atualização."
    : language.startsWith("es")
      ? "Tienes una nueva actualización."
      : "You have a new update.";
  const title = payload.title || "OpenCondo";
  const options = {
    body: payload.body || fallbackBody,
    icon: "/icons/icon-192.png",
    badge: "/icons/badge-96.png",
    tag: payload.tag || "opencondo-notification",
    renotify: true,
    data: { url: payload.url || "/notifications" }
  };

  event.waitUntil(self.registration.showNotification(title, options));
});

self.addEventListener("notificationclick", (event) => {
  event.notification.close();
  const targetUrl = new URL(event.notification.data?.url || "/notifications", self.location.origin).href;

  event.waitUntil(
    self.clients.matchAll({ type: "window", includeUncontrolled: true }).then((windowClients) => {
      for (const client of windowClients) {
        if (client.url === targetUrl && "focus" in client) return client.focus();
      }
      if (self.clients.openWindow) return self.clients.openWindow(targetUrl);
      return undefined;
    })
  );
});
