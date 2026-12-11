import { readFileSync } from 'node:fs';
import { runInNewContext } from 'node:vm';
import { test } from 'node:test';
import assert from 'node:assert/strict';

const read = (path: string) => readFileSync(new URL('../public/' + path, import.meta.url));
const worker = read('sw.js').toString();
const origin = 'https://kvideo.example';

function setup(fetchFn: () => Promise<Response>) {
    const listeners = new Map<string, (event: unknown) => void>();
    runInNewContext(worker, {
        URL, Response, fetch: fetchFn,
        self: {
            location: { origin },
            addEventListener: (name: string, listener: (event: unknown) => void) => listeners.set(name, listener),
        },
    });
    return (url: string, method = 'GET', mode = 'navigate') => {
        let pending: Promise<Response> | undefined;
        listeners.get('fetch')?.({
            request: { url, method, mode },
            respondWith: (value: Promise<Response>) => { pending = value; },
        });
        return pending;
    };
}

test('offline app navigation returns an anonymous, non-cacheable fallback', async () => {
    const route = setup(async () => { throw new TypeError('offline'); });
    const response = await route(origin + '/player?q=no-secret');
    assert.equal(response?.status, 503);
    assert.equal(response?.headers.get('Cache-Control'), 'no-store');
    const html = await response?.text();
    assert.match(html ?? '', /重试当前页面/);
    assert.doesNotMatch(html ?? '', /no-secret/);
});

test('online navigation preserves the server response including auth errors', async () => {
    const reply = new Response('login required', { status: 401 });
    const route = setup(async () => reply);
    assert.equal(await route(origin + '/settings'), reply);
});

test('worker does not intercept APIs, RSC requests, video or external resources', () => {
    const route = setup(async () => { throw new Error('should not be called'); });
    assert.equal(route(origin + '/api/auth'), undefined);
    assert.equal(route(origin + '/?q=demo&_rsc=test'), undefined);
    assert.equal(route(origin + '/_next/data'), undefined);
    assert.equal(route(origin + '/player', 'POST'), undefined);
    assert.equal(route(origin + '/sample/segment.ts', 'GET', 'cors'), undefined);
    assert.equal(route('https://media.example/player'), undefined);
});

test('installation manifest links to real, correctly sized PNG assets', () => {
    const manifest = JSON.parse(read('manifest.json').toString()) as {
        id: string; start_url: string; icons: { src: string; sizes: string; purpose: string }[];
    };
    assert.equal(manifest.id, '/');
    assert.equal(manifest.start_url, '/');
    assert.deepEqual(manifest.icons.filter(icon => icon.purpose === 'any').map(icon => icon.sizes), ['192x192', '512x512']);
    assert.equal(manifest.icons.some(icon => icon.purpose === 'maskable'), true);
    for (const icon of [...manifest.icons, { src: '/pwa/apple-touch-icon.png', sizes: '180x180' }]) {
        const png = read(icon.src.slice(1));
        assert.equal(png.toString('ascii', 12, 16), 'IHDR');
        assert.equal(`${png.readUInt32BE(16)}x${png.readUInt32BE(20)}`, icon.sizes);
    }
});
