// Keeps what is needed to start without internet: out on the water there often is none. The big files are kept by the page
// itself (see PRINTS in index.html); here is only the page around it, the engine script, the pictures at the start and the radio.
const SHELL = 'weerribben-schil', BIG = 'weerribben', HOME = new URL('./', location.href).href;
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil(clients.claim()));

const later = (ms) => new Promise((_, no) => setTimeout(() => no(new Error('te traag')), ms));
// The newest page when there is internet, and otherwise the last one that really worked.
const page = async (req) => {
	const box = await caches.open(SHELL), old = await box.match(HOME);
	const net = fetch(req.url, { cache: 'no-cache', credentials: 'same-origin' });
	if (!old) return net;
	try { const got = await Promise.race([net, later(4000)]); return got.ok ? got : old; } catch (e) { return old; }
};
// Straight from the phone, and meanwhile look whether there is something newer.
const quick = async (e, fixed) => {
	const box = await caches.open(SHELL), old = await box.match(e.request.url);
	if (old && fixed) return old;
	const net = fetch(e.request.url, { cache: 'no-cache', credentials: 'same-origin' }).then(async got => { if (got.ok) await box.put(e.request.url, got.clone()); return got; });
	if (!old) return net;
	e.waitUntil(net.catch(() => {}));
	return old;
};
self.addEventListener('fetch', e => {
	const url = new URL(e.request.url);
	if (e.request.method !== 'GET' || !url.href.startsWith(HOME) || e.request.headers.has('range')) return;
	const path = url.href.slice(HOME.length).split(/[?#]/)[0];
	if (e.request.mode === 'navigate' && (path === '' || path === 'index.html')) e.respondWith(page(e.request));
	else if (path === 'index.js') e.respondWith(quick(e, url.search !== ''));
	else if (path.startsWith('start/') || path.startsWith('radio/') || path.startsWith('index.audio')) e.respondWith(quick(e, false));
});

// The game runs: this version is good. Keep the page that belongs to it, throw away what is older, and fetch the other places.
self.addEventListener('message', e => { if (e.data && e.data.klaar) e.waitUntil(good(e.data)); });
const good = async (d) => {
	const box = await caches.open(SHELL), big = await caches.open(BIG);
	try {
		const got = await fetch(HOME, { cache: 'no-cache' }), text = await got.clone().text();
		if (got.ok && text.includes(d.js) && Object.values(d.prints).every(p => text.includes(p))) await box.put(HOME, got);
		else return;
		for (const f of [d.js].concat(d.rest)) { const u = new URL(f, HOME).href; if (!await box.match(u)) { const g = await fetch(u); if (g.ok) await box.put(u, g); } }
	} catch (err) { return; }
	const want = new Set(Object.keys(d.prints).map(n => new URL(n, HOME).href + '?p=' + d.prints[n]));
	for (const k of await box.keys()) if (k.url.startsWith(HOME + 'index.js') && k.url !== new URL(d.js, HOME).href) await box.delete(k);
	for (const k of await big.keys()) if (!want.has(k.url)) await big.delete(k);
	if (d.zuinig) return;
	for (const u of want) if (!await big.match(u)) try { const g = await fetch(u); if (g.ok) await big.put(u, g); } catch (err) { return; }
};
