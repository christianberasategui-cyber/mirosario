// Mi Rosario: guarda la web para rezar sin internet.
// Primero intenta la red (para recibir cambios) y si no hay conexión usa lo guardado.
const CACHE = 'mi-rosario-v71';
const VOCES = 'mi-rosario-voces';
const BASE = ['./', 'index.html', 'manifest.webmanifest', 'mr-maria-192.png', 'mr-maria-512.png', 'mr-maria-180.png',
  'pinturas/dol-1.jpg?v=39', 'pinturas/dol-2.jpg?v=39', 'pinturas/dol-3.jpg?v=39', 'pinturas/dol-4.jpg?v=39', 'pinturas/dol-5.jpg?v=39', 'pinturas/glo-1.jpg?v=39', 'pinturas/glo-2.jpg?v=39', 'pinturas/glo-3.jpg?v=39', 'pinturas/glo-4.jpg?v=39', 'pinturas/glo-5.jpg?v=39', 'pinturas/goz-1.jpg?v=39', 'pinturas/goz-2.jpg?v=39', 'pinturas/goz-3.jpg?v=39', 'pinturas/goz-4.jpg?v=39', 'pinturas/goz-5.jpg?v=39', 'pinturas/lum-1.jpg?v=39', 'pinturas/lum-2.jpg?v=39', 'pinturas/lum-3.jpg?v=39', 'pinturas/lum-4.jpg?v=39', 'pinturas/lum-5.jpg?v=39'];
self.addEventListener('install', e => {
  e.waitUntil(caches.open(CACHE).then(c => c.addAll(BASE)).then(() => self.skipWaiting()));
});
self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(ks => Promise.all(ks.filter(k => k !== CACHE && k !== VOCES && k !== 'mi-rosario-julia').map(k => caches.delete(k)))).then(() => self.clients.claim()));
});
self.addEventListener('fetch', e => {
  const r = e.request;
  if (r.method !== 'GET') return;
  const u = new URL(r.url);
  const propio = u.origin === location.origin;
  const fuente = u.hostname === 'fonts.googleapis.com' || u.hostname === 'fonts.gstatic.com';
  if (!propio && !fuente) return;
  // los audios que ya sonaron quedan guardados: si la red falla, se usan esos
  if (propio && u.pathname.includes('/voz/')) {
    if (r.headers.has('range')) return;
    e.respondWith(fetch(r).then(res => {
      if (res.status === 200) { const copia = res.clone(); e.waitUntil(caches.open(VOCES).then(c => c.put(r, copia)).catch(() => {})); }
      return res;
    }).catch(() => caches.open(VOCES).then(c => c.match(r)).then(m => m || Response.error())));
    return;
  }
  e.respondWith(
    fetch(r).then(res => {
      if (res && (res.ok || res.type === 'opaque')) {
        const copia = res.clone();
        caches.open(CACHE).then(c => c.put(r, copia));
      }
      return res;
    }).catch(() => caches.match(r, {ignoreSearch: true}).then(m => m || (r.mode === 'navigate' ? caches.match('index.html') : undefined)))
  );
});
