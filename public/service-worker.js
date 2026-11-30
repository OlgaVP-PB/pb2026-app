/* PB 2026 - retired service worker.

   This file used to keep the conference programme readable offline. The
   conference is over, so its only remaining job is to get out of the way:
   browsers re-fetch this file when they next load the page, and this version
   deletes every cache it finds and unregisters itself. Anyone still carrying
   the installed app gets the thank-you page instead of a stale shell. */

self.addEventListener("install", () => self.skipWaiting());

self.addEventListener("activate", (event) => {
  event.waitUntil(
    (async () => {
      const keys = await caches.keys();
      await Promise.all(keys.map((k) => caches.delete(k)));
      await self.registration.unregister();
      const clients = await self.clients.matchAll({ type: "window" });
      clients.forEach((c) => c.navigate(c.url));
    })()
  );
});
