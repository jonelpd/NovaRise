/* Planeta Nova · service worker: permite jugar sin conexión / lets the game run offline
   Páginas: primero la red (siempre la versión más reciente) y, sin conexión, la copia guardada.
   Resto de archivos: primero la copia guardada (rápido). */
const CACHE = 'novaquest-v21';
const ASSETS = ['./', './index.html', './privacidad.html', './portada-760.webp', './portada-1200.webp', './portada-1200.jpg', './portada-en-760.webp', './portada-en-1200.webp', './portada-en-1200.jpg', './mapa-fondo-960.webp', './mapa-fondo-1600.webp', './mapa-fondo-1600.jpg', './manifest.webmanifest', './icon-192.png', './icon-512.png'];
self.addEventListener('install', e => {
  e.waitUntil(caches.open(CACHE).then(c => c.addAll(ASSETS)).then(() => self.skipWaiting()));
});
self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(keys => Promise.all(keys.filter(k => k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim()));
});
const save = (req, res) => {
  if (res.ok && (req.url.startsWith(self.location.origin) || req.url.includes('fonts.g'))) {
    const copy = res.clone(); caches.open(CACHE).then(c => c.put(req, copy));
  }
  return res;
};
self.addEventListener('fetch', e => {
  const req = e.request;
  if (req.method !== 'GET') return;
  if (req.mode === 'navigate') {
    e.respondWith(fetch(req).then(res => save(req, res))
      .catch(() => caches.match(req).then(hit => hit || caches.match('./index.html'))));
    return;
  }
  e.respondWith(caches.match(req).then(hit => hit || fetch(req).then(res => save(req, res)).catch(() => caches.match('./index.html'))));
});
