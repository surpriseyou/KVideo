const LEGACY_CACHE_PREFIXES = ['video-cache-'];

self.addEventListener('install', () => {
    self.skipWaiting();
});

self.addEventListener('activate', (event) => {
    event.waitUntil(
        caches.keys()
            .then((cacheNames) => Promise.all(
                cacheNames
                    .filter((cacheName) => LEGACY_CACHE_PREFIXES.some((prefix) => cacheName.startsWith(prefix)))
                    .map((cacheName) => caches.delete(cacheName))
            ))
            .then(() => self.clients.claim())
    );
});

// The only offline response is anonymous HTML. Do not store pages, API results,
// account state, or video, and do not replace valid server error responses.
const OFFLINE_HTML = `<!doctype html>
<html lang="zh-CN">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>网络未连接 · KVideo</title>
<style>
  :root { color-scheme: dark; font-family: system-ui, sans-serif; }
  body { margin: 0; min-height: 100vh; min-height: 100dvh; display: grid; place-items: center; background: #0c1118; color: #f4f7fb; }
  main { box-sizing: border-box; width: min(90%, 25rem); padding: 1.5rem; background: #151d28; border: 1px solid #344154; border-radius: 1rem; }
  h1 { margin: .5rem 0; font-size: 1.5rem; }
  p { line-height: 1.6; color: #b7c5d6; }
  small, a { color: #57f3c8; }
  a { display: inline-flex; min-height: 2.75rem; align-items: center; text-underline-offset: .25em; }
</style>
<main>
  <small>KVideo</small>
  <h1>网络未连接</h1>
  <p>搜索和在线播放需要联网。恢复连接后，请重试当前页面。</p>
  <a href="">重试当前页面</a>
</main>
</html>`;

self.addEventListener('fetch', (event) => {
    const request = event.request;
    if (request.method !== 'GET' || request.mode !== 'navigate') return;
    const url = new URL(request.url);
    if (url.origin !== self.location.origin ||
        /^\/(?:api|_next)(?:\/|$)/.test(url.pathname) || url.searchParams.has('_rsc')) return;

    event.respondWith(fetch(request).catch(() => new Response(OFFLINE_HTML, {
        status: 503,
        headers: {
            'Content-Type': 'text/html; charset=utf-8',
            'Cache-Control': 'no-store',
        },
    })));
});
