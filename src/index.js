import React from 'react';
import ReactDOM from 'react-dom/client';
import App from './App';

const root = ReactDOM.createRoot(document.getElementById('root'));
root.render(
  <React.StrictMode>
    <App />
  </React.StrictMode>
);

// The app used to register a service worker, so the programme stayed readable
// when the venue wifi dropped. The conference is over and that worker is now
// retired - but anyone who installed the app still has it running in their
// browser, where it would happily serve the old cached app shell forever.
// Unregister it and throw the caches away, so the home-screen icon lands here.
if ('serviceWorker' in navigator) {
  window.addEventListener('load', async () => {
    try {
      const regs = await navigator.serviceWorker.getRegistrations();
      await Promise.all(regs.map((r) => r.unregister()));
      if (window.caches) {
        const keys = await caches.keys();
        await Promise.all(keys.map((k) => caches.delete(k)));
      }
    } catch (e) {
      /* nothing to clean up, or the browser said no - either is fine */
    }
  });
}
