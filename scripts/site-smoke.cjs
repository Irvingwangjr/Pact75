#!/usr/bin/env node
'use strict';

// Entry: node scripts/site-smoke.cjs [url]; WEBKIT=1 adds Playwright WebKit.
// Requires only Node builtins + playwright (NODE_PATH is supported by Node).
// No server startup, Git, native simulator, beta clicks or external requests.
const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const path = require('node:path');
const { createHash } = require('node:crypto');
const { setTimeout: sleep } = require('node:timers/promises');
const { chromium, webkit } = require('playwright');

const OUTPUT = path.resolve(__dirname, '../build/site-smoke');
const BETA = 'https://testflight.apple.com/join/evD9bSVE';
const PRIVATE = 'SMOKE_SYNTHETIC_PRIVATE_DO_NOT_SHARE';
const HABITS = ['walk', 'read', 'water'];
const COVERS = ['sweet', 'coast', 'cafe', 'book'];
const DAYS = [30, 60, 75, 90];
const TABS = ['today', 'journey', 'album', 'share', 'closing'];
const CASES = [
  { width: 1440, height: 1000, lang: 'en', touch: false, webgl: 'enabled' },
  { width: 390, height: 844, lang: 'zh', touch: true },
  { width: 320, height: 740, lang: 'en', touch: true, webgl: 'fallback', reduced: true },
  { width: 820, height: 1180, lang: 'en', touch: true },
];

function websiteURL(raw) {
  const url = new URL(raw);
  assert.ok(['http:', 'https:'].includes(url.protocol), 'Website URL must use HTTP(S)');
  assert.ok(!url.username && !url.password, 'Credentials are not allowed in the URL');
  assert.ok(!url.search && !url.hash, 'Supply the static entry URL without query/hash');
  assert.ok(url.pathname.endsWith('/') || url.pathname.endsWith('/index.html'),
    'Supply a directory URL ending in /, or index.html');
  return url;
}

async function eventually(label, check, timeout = 12000) {
  const deadline = Date.now() + timeout;
  let last;
  do {
    try { await check(); return; } catch (error) { last = error; }
    await sleep(75);
  } while (Date.now() < deadline);
  throw new Error(`${label}: ${last?.message || 'timed out'}`, { cause: last });
}

async function attribute(page, selector, name, value) {
  await eventually(`${selector} [${name}=${value}]`, async () => {
    assert.equal(await page.locator(selector).getAttribute(name), value);
  });
}

async function activate(page, selector, touch) {
  const target = typeof selector === 'string' ? page.locator(selector) : selector;
  // Locator actionability must succeed; no force, evaluate-click or dispatchEvent.
  await target.scrollIntoViewIfNeeded();
  if (touch) await target.tap(); else await target.click();
}

async function screenshot(page, prefix, name) {
  await page.screenshot({ path: path.join(OUTPUT, `${prefix}-${name}.png`) });
}

async function healthy(page, errors, label) {
  const layout = await page.evaluate(() => ({
    viewport: document.documentElement.clientWidth,
    document: document.documentElement.scrollWidth,
    body: document.body.scrollWidth,
    raw: document.body.innerText.match(/<\/?(?:span|div|em|strong|br|p|a|svg|button)\b[^>]*>|&(?:lt|gt);|\[object Object\]/gi),
  }));
  assert.ok(layout.document <= layout.viewport + 1 && layout.body <= layout.viewport + 1,
    `${label}: horizontal overflow ${JSON.stringify(layout)}`);
  assert.equal(layout.raw, null, `${label}: raw HTML/localization leakage`);
  assert.deepEqual(errors, [], `${label}: browser/static-request errors`);
}

async function loaded(page, url) {
  const response = await page.goto(url, { waitUntil: 'load' });
  assert.ok(response && response.ok(), `Entry failed: ${url}`);
  await page.locator('#ritual-habit-walk').waitFor({ state: 'visible' });
  await page.evaluate(() => document.fonts.ready.then(() => undefined));
  await attribute(page, '#ritual-card', 'aria-busy', 'false');
}

async function language(page, lang, touch) {
  const before = await page.locator('html').getAttribute('lang');
  if (before.toLowerCase().startsWith('zh') !== (lang === 'zh')) {
    await activate(page, '#language', touch);
  }
  await eventually(`document language ${lang}`, async () => {
    const current = await page.locator('html').getAttribute('lang');
    assert.equal(current.toLowerCase().startsWith('zh'), lang === 'zh');
    assert.equal(current.toLowerCase().startsWith('en'), lang === 'en');
  });
  await attribute(page, '#ritual', 'data-ritual-lang', lang);
  assert.equal((await page.locator('#ritual-title').innerText()).trim(),
    lang === 'zh' ? '先试过一天。' : 'Try a day.');
  assert.equal((await page.locator('.hero-line-1').innerText()).trim(),
    lang === 'zh' ? '和自己' : 'A pinky');
}

async function links(page, entry) {
  const beta = page.locator('a[href*="testflight.apple.com"]');
  assert.ok(await beta.count() >= 3, 'Header/hero/closing beta links must exist');
  for (const link of await beta.all()) {
    assert.equal(await link.getAttribute('href'), BETA);
    assert.equal(await link.getAttribute('target'), '_blank');
    assert.match(await link.getAttribute('rel'), /\bnoopener\b/);
  }
  for (const file of ['privacy.html', 'terms.html']) {
    const legal = page.locator(`.footer-links a[href="${file}"]`);
    assert.equal(await legal.count(), 1, `Relative legal link: ${file}`);
    assert.equal(await legal.evaluate(node => node.href), new URL(file, entry).href);
  }
  assert.ok(await page.locator('a[href="mailto:kiinkrft@gmail.com"]').count() >= 1,
    'Support mailto must exist (do not launch a mail client)');
}

async function wax(page, testCase) {
  if (testCase.webgl === 'enabled') {
    await eventually('Hero must actually create WebGL, not silently fall back', async () => {
      const attempts = await page.evaluate(() => window.__siteSmokeGL);
      assert.ok(attempts.some(item => item.id === 'hero-seal-canvas' && item.ok),
        `No successful hero WebGL context: ${JSON.stringify(attempts)}`);
      assert.ok(await visiblyPainted(page, '#hero-seal-canvas'), 'WebGL canvas is hidden');
    });
  } else if (testCase.webgl === 'fallback') {
    assert.equal(await page.evaluate(() => matchMedia('(prefers-reduced-motion: reduce)').matches), true);
    assert.equal(await page.evaluate(() => document.createElement('canvas').getContext('webgl')), null);
    assert.ok(await visiblyPainted(page, '.hero-seal-img'), 'Fallback seal image must be visible');
    assert.equal(await page.locator('.hero-seal-img').evaluate(img => img.complete && img.naturalWidth > 0), true);
    const attempts = await page.evaluate(() => window.__siteSmokeGL);
    assert.ok(attempts.every(item => !item.ok), 'WebGL must remain unavailable in fallback case');
  }
}

async function visiblyPainted(page, selector) {
  return page.locator(selector).evaluate(node => {
    if (!node.getBoundingClientRect().width || !node.getBoundingClientRect().height) return false;
    for (let current = node; current; current = current.parentElement) {
      const style = getComputedStyle(current);
      if (style.display === 'none' || style.visibility === 'hidden' || Number(style.opacity) === 0) return false;
    }
    return true;
  });
}

async function discovery(page, testCase, prefix, errors) {
  const touch = testCase.touch;
  const original = await page.locator('#hero-phone-img').getAttribute('src');
  const hint = await page.locator('#hero-phone-label').innerText();
  await activate(page, '#hero-phone', touch);
  await eventually('Hero phone advances', async () => {
    assert.notEqual(await page.locator('#hero-phone-img').getAttribute('src'), original);
    assert.notEqual(await page.locator('#hero-phone-label').innerText(), hint);
    assert.equal(await page.locator('#hero-phone-img').evaluate(img => img.complete && img.naturalWidth > 0), true);
  });
  await healthy(page, errors, 'hero');
  await screenshot(page, prefix, 'hero');

  const shots = [];
  for (const [index, tab] of TABS.entries()) {
    await activate(page, `#tab-${tab}`, touch);
    await attribute(page, `#tab-${tab}`, 'aria-selected', 'true');
    await eventually(`Journal page ${index + 1}`, async () => {
      assert.equal((await page.locator('#journal-counter').innerText()).replace(/\s/g, ''), `${index + 1}/5`);
      const image = await page.locator('#spread-phone-img').getAttribute('src');
      if (index) assert.notEqual(image, shots[index - 1]);
      assert.equal(await page.locator('#spread-phone-img').evaluate(img => img.complete && img.naturalWidth > 0), true);
    });
    shots.push(await page.locator('#spread-phone-img').getAttribute('src'));
    assert.equal(await page.locator('.journal-tab[aria-selected="true"]').count(), 1);
    await healthy(page, errors, `journal ${tab}`);
  }
  await activate(page, '#tab-today', touch);
  await eventually('Today restored', async () => assert.equal(await page.locator('#spread-phone-img').getAttribute('src'), shots[0]));
  await activate(page, '#journal-next', touch);
  await attribute(page, '#tab-journey', 'aria-selected', 'true');
  await eventually('Next image', async () => assert.equal(await page.locator('#spread-phone-img').getAttribute('src'), shots[1]));
  await activate(page, '#journal-prev', touch);
  await attribute(page, '#tab-today', 'aria-selected', 'true');
  await eventually('Previous image', async () => assert.equal(await page.locator('#spread-phone-img').getAttribute('src'), shots[0]));
  await screenshot(page, prefix, 'journal');

  await activate(page, '#letter-toggle', touch);
  await attribute(page, '#letter-toggle', 'aria-expanded', 'true');
  await page.locator('#letter-body-panel').waitFor({ state: 'visible' });
  await healthy(page, errors, 'open letter');
  await screenshot(page, prefix, 'letter');
  await activate(page, '#letter-toggle', touch);
  await attribute(page, '#letter-toggle', 'aria-expanded', 'false');
  await page.locator('#letter-body-panel').waitFor({ state: 'hidden' });

  // Current markup uses accessible disclosure buttons; native details are also supported.
  const details = page.locator('#faq details');
  if (await details.count()) {
    for (const [index, detail] of (await details.all()).entries()) {
      const summary = detail.locator('summary');
      if (await detail.evaluate(node => node.open)) await activate(page, summary, touch);
      await activate(page, summary, touch);
      assert.equal(await detail.evaluate(node => node.open), true);
      await healthy(page, errors, 'open FAQ details');
      await screenshot(page, prefix, `faq-${index + 1}-open`);
      await activate(page, summary, touch);
      assert.equal(await detail.evaluate(node => node.open), false);
    }
  } else {
    for (let i = 1; i <= 5; i += 1) {
      const selector = `#faq-btn-${i}`;
      if (await page.locator(selector).getAttribute('aria-expanded') === 'true') await activate(page, selector, touch);
      await activate(page, selector, touch);
      await attribute(page, selector, 'aria-expanded', 'true');
      await page.locator(`#faq-panel-${i}`).waitFor({ state: 'visible' });
      await healthy(page, errors, `open FAQ ${i}`);
      if (i === 5) await screenshot(page, prefix, 'faq');
      await activate(page, selector, touch);
      await attribute(page, selector, 'aria-expanded', 'false');
      await page.locator(`#faq-panel-${i}`).waitFor({ state: 'hidden' });
    }
  }
}

async function guarded(page, count = 0) {
  assert.equal(await page.locator('[data-ritual-habit][aria-pressed="true"]').count(), count);
  assert.equal(await page.locator('#ritual-seal').isDisabled(), true, `Seal guard at ${count} checks`);
  assert.equal(await page.locator('#ritual-save').getAttribute('href'), null, 'No unearned PNG URL');
  await attribute(page, '#ritual-save', 'aria-disabled', 'true');
  await attribute(page, '#ritual', 'data-ritual-state', 'draft');
}

async function choose(page, kind, value, touch) {
  const selector = `#ritual-${kind}-${value}`;
  // Radios may be visually hidden; tap the visible associated label instead.
  await activate(page, page.locator(selector).locator('..'), touch);
  assert.equal(await page.locator(selector).isChecked(), true);
}

async function complete(page, touch) {
  for (const [index, habit] of HABITS.entries()) {
    await guarded(page, index);
    await activate(page, `#ritual-habit-${habit}`, touch);
    await attribute(page, `#ritual-habit-${habit}`, 'aria-pressed', 'true');
  }
  await attribute(page, '#ritual', 'data-ritual-state', 'ready');
  assert.equal(await page.locator('#ritual-seal').isEnabled(), true);
  assert.equal(await page.locator('#ritual-save').getAttribute('href'), null, 'Three checks alone do not earn a PNG');
  await activate(page, '#ritual-seal', touch);
  await attribute(page, '#ritual', 'data-ritual-state', 'sealed');
}

function inspectPNG(bytes) {
  assert.deepEqual(bytes.subarray(0, 8), Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), 'PNG signature');
  assert.equal(bytes.readUInt32BE(8), 13, 'IHDR length');
  assert.equal(bytes.toString('ascii', 12, 16), 'IHDR');
  assert.equal(bytes.readUInt32BE(16), 1080, 'PNG pixel width');
  assert.equal(bytes.readUInt32BE(20), 1350, 'PNG pixel height');
  let offset = 8;
  let imageData = false;
  let end = false;
  while (offset + 12 <= bytes.length) {
    const size = bytes.readUInt32BE(offset);
    const type = bytes.toString('ascii', offset + 4, offset + 8);
    assert.ok(offset + size + 12 <= bytes.length, 'Truncated PNG chunk');
    assert.ok(!['tEXt', 'zTXt', 'iTXt'].includes(type), `Unexpected private-capable PNG metadata: ${type}`);
    if (type === 'eXIf') {
      // Playwright WebKit canvas adds this deterministic 68-byte payload: only sRGB
      // (0xa001) and dimensions (0xa002 = 1080, 0xa003 = 1350), with no private data.
      // Allow exact bytes only; reject every other eXIf payload.
      assert.ok(bytes.subarray(offset + 8, offset + 8 + size).equals(Buffer.from(
        '4d4d002a00000008000187690004000000010000001a000000000003a00100030000000100010000a00200040000000100000438a0030004000000010000054600000000',
        'hex'
      )), 'Unexpected private-capable PNG metadata: eXIf');
    }
    if (type === 'IDAT') imageData = true;
    offset += size + 12;
    if (type === 'IEND') { end = true; break; }
  }
  assert.ok(imageData && end && offset === bytes.length, 'Complete PNG with no trailing private data');
  assert.equal(bytes.includes(Buffer.from(PRIVATE)), false);
}

async function downloadCard(page, testCase, prefix, days, cover) {
  await eventually('Earned PNG ready', async () => {
    assert.match(await page.locator('#ritual-save').getAttribute('href') || '', /^blob:/);
    assert.notEqual(await page.locator('#ritual-save').getAttribute('aria-disabled'), 'true');
  });
  assert.match(await page.locator('#ritual-card').getAttribute('aria-label'), new RegExp(`\\b${days}\\b`));
  await attribute(page, '#ritual', 'data-ritual-cover', cover);
  const [download] = await Promise.all([
    page.waitForEvent('download'),
    activate(page, '#ritual-save', testCase.touch),
  ]);
  assert.equal(await download.failure(), null);
  assert.equal(download.suggestedFilename(), `Pact75-day-1-of-${days}-${cover}-${testCase.lang}.png`);
  const file = path.join(OUTPUT, `${prefix}-card-${days}-${cover}.png`);
  await download.saveAs(file);
  const bytes = await fs.readFile(file);
  inspectPNG(bytes);
  return createHash('sha256').update(bytes).digest('hex');
}

function cleanInvite(raw, entry, days, cover) {
  const url = new URL(raw);
  assert.equal(url.origin, entry.origin);
  assert.equal(url.pathname, entry.pathname);
  assert.equal(url.hash, '#ritual');
  assert.deepEqual([...url.searchParams.keys()].sort(), ['cover', 'days']);
  assert.equal(url.searchParams.get('days'), String(days));
  assert.equal(url.searchParams.get('cover'), cover);
  assert.ok(!url.username && !url.password);
  assert.equal(raw.includes(PRIVATE), false, 'Synthetic private fields must not travel');
  return url.href;
}

async function freshPreset(context, url, days, cover, testCase, prefix, errors) {
  const friend = await context.newPage();
  try {
    await loaded(friend, url);
    assert.equal(new URL(friend.url()).hash, '#ritual');
    assert.equal(await friend.locator(`#ritual-days-${days}`).isChecked(), true);
    assert.equal(await friend.locator(`#ritual-cover-${cover}`).isChecked(), true);
    await guarded(friend);
    await eventually('Invitation lands at ritual', async () => {
      const bounds = await friend.locator('#ritual').boundingBox();
      assert.ok(bounds && bounds.y < testCase.height && bounds.y + bounds.height > 0);
    });
    await healthy(friend, errors, 'fresh invitation/preset');
    await screenshot(friend, prefix, `preset-${days}-${cover}`);
  } finally { await friend.close(); }
}

async function ritual(page, context, entry, testCase, prefix, errors) {
  const hashes = new Set();
  for (const [index, days] of DAYS.entries()) {
    if (index) await activate(page, '#ritual-reset', testCase.touch);
    await choose(page, 'days', days, testCase.touch);
    await choose(page, 'cover', COVERS[index], testCase.touch);
    await complete(page, testCase.touch);
    const hash = await downloadCard(page, testCase, prefix, days, COVERS[index]);
    assert.equal(hashes.has(hash), false, 'Different duration/print must change PNG pixels');
    hashes.add(hash);
    await healthy(page, errors, `sealed ${days}/${COVERS[index]}`);
  }
  // Switching a print after earning the seal must regenerate, not revoke, the earned card.
  await choose(page, 'cover', 'sweet', testCase.touch);
  await attribute(page, '#ritual', 'data-ritual-state', 'sealed');
  const switched = await downloadCard(page, testCase, prefix, 90, 'sweet');
  assert.equal(hashes.has(switched), false, 'Print switch must regenerate the PNG');
  await screenshot(page, prefix, 'ritual-earned');
  await activate(page, '#ritual-invite', testCase.touch);
  await page.locator('#ritual-invitation').waitFor({ state: 'visible' });
  const invite = cleanInvite(await page.locator('#ritual-invite-url').inputValue(), entry, 90, 'sweet');
  await activate(page, '#ritual-copy', testCase.touch); // Clipboard or honest manual-copy fallback; no native share sheet.
  await freshPreset(context, invite, 90, 'sweet', testCase, prefix, errors);

  await activate(page, '#ritual-habit-water', testCase.touch);
  await guarded(page, 2); // Undo immediately revokes the previous earned download.
  await activate(page, '#ritual-reset', testCase.touch);
  await guarded(page);
  assert.equal(await page.locator('#ritual-days-90').isChecked(), true);
  assert.equal(await page.locator('#ritual-cover-sweet').isChecked(), true);
  await choose(page, 'days', 60, testCase.touch);
  await choose(page, 'cover', 'coast', testCase.touch);
  const updated = cleanInvite(await page.locator('#ritual-invite-url').inputValue(), entry, 60, 'coast');
  await freshPreset(context, updated, 60, 'coast', testCase, prefix, errors);
  await healthy(page, errors, 'reset');
  await screenshot(page, prefix, 'ritual-reset');
}

async function invalidPreset(context, entry, testCase, prefix, errors) {
  const url = new URL(entry);
  url.search = new URLSearchParams({ days: '31', cover: '__proto__', note: PRIVATE, name: PRIVATE,
    email: 'synthetic@example.invalid', photo: PRIVATE, checked: '3', sealed: 'true' }).toString();
  url.hash = 'ritual';
  const page = await context.newPage();
  try {
    await loaded(page, url.href);
    assert.equal(await page.locator('#ritual-days-75').isChecked(), true, 'Invalid duration defaults to 75');
    assert.equal(await page.locator('#ritual-cover-sweet').isChecked(), true, 'Invalid/prototype cover defaults to sweet');
    await guarded(page);
    assert.equal((await page.locator('body').innerText()).includes(PRIVATE), false);
    assert.equal(await page.locator('textarea, input[type="email"], input[type="password"], input[type="file"], [contenteditable="true"]').count(), 0,
      'Demo must not collect private notes/photos/identity');
    const inputIds = await page.locator('input').evaluateAll(nodes => nodes.map(node => node.id));
    const allowed = new Set([
      ...DAYS.map(day => `ritual-days-${day}`), ...COVERS.map(cover => `ritual-cover-${cover}`),
      ...HABITS.map(habit => `ritual-amount-${habit}`), 'ritual-invite-url',
    ]);
    for (const id of inputIds) assert.ok(allowed.has(id), `Unexpected input/private field: ${id}`);
    await activate(page, '#ritual-invite', testCase.touch);
    const clean = cleanInvite(await page.locator('#ritual-invite-url').inputValue(), entry, 75, 'sweet');
    await healthy(page, errors, 'invalid URL choices/private query stripped');
    await screenshot(page, prefix, 'invalid-preset');
    await freshPreset(context, clean, 75, 'sweet', testCase, prefix, errors);
  } finally { await page.close(); }
}

async function runCase(browser, browserName, entry, testCase) {
  const prefix = `${browserName}-${testCase.width}-${testCase.lang}${testCase.reduced ? '-reduced-no-webgl' : ''}`;
  const errors = [];
  const context = await browser.newContext({
    viewport: { width: testCase.width, height: testCase.height },
    isMobile: testCase.touch, hasTouch: testCase.touch, deviceScaleFactor: 1,
    locale: 'en-US', reducedMotion: testCase.reduced ? 'reduce' : 'no-preference',
    acceptDownloads: true, serviceWorkers: 'block',
  });
  context.setDefaultTimeout(12000);
  context.setDefaultNavigationTimeout(30000);
  const base = new URL('.', entry);
  context.on('page', page => {
    page.on('pageerror', error => errors.push(`pageerror: ${error.message}`));
    page.on('console', message => { if (message.type() === 'error') errors.push(`console: ${message.text()}`); });
    page.on('crash', () => errors.push('page crashed'));
  });
  context.on('requestfailed', request => errors.push(`requestfailed: ${request.url()} ${request.failure()?.errorText}`));
  context.on('response', response => { if (response.status() >= 400) errors.push(`HTTP ${response.status()}: ${response.url()}`); });
  await context.route('**/*', async route => {
    const request = route.request();
    const url = new URL(request.url());
    const staticRead = url.origin === entry.origin && url.pathname.startsWith(base.pathname)
      && request.method() === 'GET' && !['xhr', 'fetch', 'eventsource', 'websocket', 'ping'].includes(request.resourceType());
    if (staticRead) return route.continue();
    errors.push(`Blocked non-static/out-of-scope request: ${request.method()} ${request.url()}`);
    await route.abort('blockedbyclient');
  });
  await context.routeWebSocket('**/*', socket => {
    errors.push(`Blocked WebSocket: ${socket.url()}`);
    socket.close();
  });
  await context.addInitScript(({ noWebGL }) => {
    window.__siteSmokeGL = [];
    const original = HTMLCanvasElement.prototype.getContext;
    HTMLCanvasElement.prototype.getContext = function (kind, ...args) {
      if (/^(?:webgl2?|experimental-webgl)$/i.test(String(kind))) {
        const result = noWebGL ? null : original.call(this, kind, ...args);
        window.__siteSmokeGL.push({ id: this.id, kind, ok: Boolean(result) });
        return result;
      }
      return original.call(this, kind, ...args); // Keep real 2D PNG rendering intact.
    };
  }, { noWebGL: testCase.webgl === 'fallback' });

  const page = await context.newPage();
  try {
    console.log(`RUN ${prefix} ${entry.href}`);
    await loaded(page, entry.href);
    for (const lang of ['en', 'zh', 'en']) {
      await language(page, lang, testCase.touch);
      await links(page, entry);
      await healthy(page, errors, `language ${lang}`);
    }
    await language(page, testCase.lang, testCase.touch);
    await wax(page, testCase);
    await discovery(page, testCase, prefix, errors);
    await ritual(page, context, entry, testCase, prefix, errors);
    await invalidPreset(context, entry, testCase, prefix, errors);
    await healthy(page, errors, 'final');
    console.log(`PASS ${prefix} — assertions passed; PNGs still require manual visual review`);
  } catch (error) {
    await screenshot(page, prefix, 'FAIL').catch(captureError => console.error(`Failure capture: ${captureError.message}`));
    if (errors.length) console.error(errors.join('\n'));
    throw new Error(`${prefix}: ${error.message}`, { cause: error });
  } finally { await context.close(); }
}

async function main() {
  assert.ok(process.argv.length <= 3, 'Usage: node scripts/site-smoke.cjs [url]');
  // Invalid entry input checks are local-only; none of these URLs are requested.
  for (const invalid of ['not a URL', 'file:///tmp/index.html', 'https://user:secret@example.invalid/',
    'https://example.invalid/?private=value']) {
    assert.throws(() => websiteURL(invalid), `Reject invalid entry: ${invalid}`);
  }
  const entry = websiteURL(process.argv[2] || 'http://127.0.0.1:4875/Pact75/');
  await fs.mkdir(OUTPUT, { recursive: true });
  console.log(`Static entry: ${entry.href}\nEvidence: ${OUTPUT}`);
  console.log('Selectors: #language, #hero-phone, #hero-seal-canvas, #tab-*, #journal-next/prev, #letter-toggle, #faq-btn-*, #ritual-*');
  let failures = 0;
  const engines = [{ name: 'chromium', launch: () => chromium.launch({ channel: 'chrome', args: ['--enable-unsafe-swiftshader'] }), cases: CASES }];
  if (process.env.WEBKIT === '1') {
    engines.push({ name: 'webkit', launch: () => webkit.launch(), cases: [CASES[1]] });
  } else console.log('SKIP WebKit — opt in with WEBKIT=1 (Playwright engine, not Safari/iOS Simulator)');
  for (const engine of engines) {
    let browser;
    try {
      browser = await engine.launch();
      console.log(`${engine.name} ${browser.version()}`);
      for (const testCase of engine.cases) {
        try { await runCase(browser, engine.name, entry, testCase); }
        catch (error) { failures += 1; console.error(`FAIL ${error.stack}`); }
      }
    } catch (error) {
      failures += 1;
      console.error(`FAIL ${engine.name} launch/setup: ${error.stack}`);
    } finally { if (browser) await browser.close(); }
  }
  if (failures) {
    process.exitCode = 1;
    console.error(`${failures} failure(s). Do not treat captured evidence as a pass.`);
  } else console.log('Requested browser cases passed. Inspect every screenshot/card manually; visual approval is not automated.');
}

main().catch(error => { console.error(error.stack); process.exitCode = 1; });
