/* 厨伴 KitchenMate — Service Worker
 *
 * 策略：
 * - App shell（HTML/CSS/JS/图标）：安装时预缓存，运行时缓存优先
 *   → 添加到主屏幕后完全离线可用，断网照常打开
 * - 更新：navigation 请求用「网络优先、失败回落缓存」，
 *   联网时拿到新版本，离线时用旧版本，不需要重签、不需要应用商店
 * - 用户数据：localStorage，由 app.js 管理，SW 不碰
 */

const CACHE = 'kitchenmate-v2';
const SHELL = [
  './index.html',
  './styles.css',
  './app.js',
  './data.js',
  './recipes_data.js',
  './manifest.webmanifest',
  './favicon.png',
  './icons/icon-192.png',
  './icons/icon-512.png',
  './icons/apple-touch-icon.png'
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE)
      .then((cache) => cache.addAll(SHELL))
      .then(() => self.skipWaiting())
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

  // 导航：网络优先 → 失败回落缓存（保证离线可打开）
  if (req.mode === 'navigate') {
    event.respondWith(
      fetch(req)
        .then((res) => {
          const copy = res.clone();
          caches.open(CACHE).then((c) => c.put('./index.html', copy));
          return res;
        })
        .catch(() => caches.match('./index.html'))
    );
    return;
  }

  // 静态资源：缓存优先 → 未命中则网络拉取并缓存
  event.respondWith(
    caches.match(req).then((cached) => {
      if (cached) return cached;
      return fetch(req).then((res) => {
        if (res.ok) {
          const copy = res.clone();
          caches.open(CACHE).then((c) => c.put(req, copy));
        }
        return res;
      });
    })
  );
});
