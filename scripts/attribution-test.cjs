// Run with node scripts/attribution-test.cjs. No SDK, browser, network or credentials needed.
"use strict";

const assert = require("node:assert/strict");
const { readFileSync, existsSync } = require("node:fs");
const path = require("node:path");
const { test } = require("node:test");
const vm = require("node:vm");

const read = name => readFileSync(path.join(__dirname, "..", "docs", name), "utf8");
const source = new vm.Script(read("attribution.js"), { filename: "attribution.js" });
// Independent of any site's live HTML, campaign names or project token.
const origin = "https://product.example.org";
const placements = ["header", "hero", "closing", "footer"];
const campaigns = ["profile", "demo-one", "demo-two", "demo-three"];
const fixture = { siteOrigin: origin, projectToken: "phc_test_only", campaigns: campaigns.join(",") };
const endpoint = "https://us.i.posthog.com/i/v0/e/?ip=0";
let serial = 0;

function page(options = {}) {
  const requests = [];
  const touches = [];
  const links = placements.map(testflightPlacement => {
    const listeners = [];
    return {
      origin: "https://testflight.apple.com",
      dataset: { testflightPlacement },
      addEventListener(type, fn, flags) { listeners.push({ type, fn, flags }); },
      click(overrides = {}) {
        let cancelled = false;
        const event = { isTrusted: true, preventDefault() { cancelled = true; }, ...overrides };
        for (const { type, fn, flags } of listeners) {
          assert.equal(type, "click");
          assert.equal(flags.passive, true);
          assert.equal(fn(event), undefined);
        }
        assert.equal(cancelled, false);
      }
    };
  });
  const config = { ...fixture, ...options.config };
  let activate;
  const document = {
    currentScript: { dataset: config },
    referrer: options.referrer || "",
    prerendering: Boolean(options.prerender),
    querySelectorAll: selector => selector === "a[data-testflight-placement]" ? links : [],
    addEventListener(type, fn) { if (type === "prerenderingchange") activate = fn; }
  };
  const sandbox = {
    document, URL, URLSearchParams,
    location: new URL((options.origin || origin) + "/?private=TOP_SECRET&" + (options.query || "")),
    navigator: { ...options.navigator },
    doNotTrack: options.dnt,
    __ATTRIBUTION_QA__: options.qa,
    crypto: { randomUUID: () => "test-visit-" + ++serial },
    fetch(url, init) {
      requests.push({ url, init, payload: JSON.parse(init.body) });
      if (options.failure === "throw") throw new Error("blocked");
      if (options.failure === "reject") return Promise.reject(new Error("offline"));
      if (options.failure === "pending") return new Promise(() => {});
      return Promise.resolve({ ok: false });
    }
  };
  sandbox.window = sandbox;
  for (const [obj, prop] of [[document, "cookie"], [sandbox, "localStorage"], [sandbox, "sessionStorage"],
                             [sandbox, "indexedDB"], [sandbox.navigator, "sendBeacon"]]) {
    Object.defineProperty(obj, prop, {
      get() { touches.push(prop); return undefined; },
      set() { touches.push(prop); }
    });
  }
  if (options.failure === "crypto") sandbox.crypto = undefined;
  if (options.failure === "fetch") sandbox.fetch = undefined;
  const context = vm.createContext(sandbox);
  const run = () => source.runInContext(context);
  run();
  return { links, requests, touches, run, sandbox, activate: () => activate() };
}

test("if a site has configured live links, each native CTA has the correct placement", () => {
  if (!existsSync(path.join(__dirname, "..", "docs", "index.html"))) return;
  const html = read("index.html");
  const scripts = html.match(/<script\b[^>]*src="attribution\.js"[^>]*>/g) || [];
  const anchors = (html.match(/<a\b[^>]*>/g) || []).filter(tag => tag.includes("testflight.apple.com"));
  if (!scripts.length && !anchors.length) return;
  assert.equal(scripts.length, 1);
  const configured = /data-site-origin="https:\/\/[^"]+"/.test(scripts[0]);
  assert.equal(/data-project-token="phc_[\w-]+"/.test(scripts[0]), configured);
  if (!configured) return;
  assert.ok(scripts[0].includes("defer"));
  assert.equal(anchors.length, 4);
  anchors.forEach((tag, i) => {
    assert.ok(/href="https:\/\/testflight\.apple\.com\/join\/[a-zA-Z0-9]+"/.test(tag));
    assert.ok(tag.includes('data-testflight-placement="' + placements[i] + '"'));
    assert.ok(tag.includes('target="_blank"') && tag.includes('rel="noopener noreferrer"'));
  });
  assert.match(read("privacy.html"), /Global Privacy Control/);
});

test("one landing, one click per placement, one memory-only ID for the document", () => {
  const p = page({ query: "utm_source=youtube&utm_campaign=demo-two", referrer: "https://instagram.com/me" });
  p.run();
  p.links.forEach(link => { link.click(); link.click(); });
  assert.equal(p.requests.length, 5);
  p.requests.forEach(({ payload }, index) => {
    assert.equal(payload.event, index ? "web_testflight_click" : "web_landing");
    assert.equal(payload.distinct_id, p.requests[0].payload.distinct_id);
    assert.equal(payload.properties.$lib, "pact75-web-http");
    assert.equal(payload.properties.placement, placements[index - 1]);
    assert.equal(payload.properties.source, "youtube");
    assert.equal(payload.properties.campaign, "demo-two");
  });
  assert.notEqual(page().requests[0].payload.distinct_id, p.requests[0].payload.distinct_id);
  assert.deepEqual(p.touches, []);
});

test("only allowlisted labels are transmitted, without cookies, location lookup or a profile", () => {
  const p = page({ query: "utm_source=TOP_SECRET&utm_campaign=secret%40example.com&utm_term=TOP_SECRET",
                   referrer: "https://example.org/private?token=TOP_SECRET" });
  p.links[0].click();
  assert.equal(p.requests.length, 2);
  p.requests.forEach(({ url, init, payload }, i) => {
    assert.equal(url, endpoint);
    assert.equal(init.method, "POST");
    assert.equal(init.keepalive, true);
    assert.equal(init.credentials, "omit");
    assert.equal(init.referrerPolicy, "no-referrer");
    assert.equal(init.mode, "cors");
    assert.equal(init.redirect, "error");
    assert.doesNotMatch(JSON.stringify(init), /TOP_SECRET|example|private|utm_|https?:/);
    assert.deepEqual(Object.keys(payload).sort(), ["api_key", "distinct_id", "event", "properties"]);
    assert.deepEqual(payload.properties, { source: "other", campaign: "other", $lib: "pact75-web-http",
      ...(i ? { placement: "header" } : {}), $ip: null, $geoip_disable: true, $process_person_profile: false });
  });
  assert.deepEqual(p.touches, []);
});

test("UTM precedence, exact source and campaign lists, safe referring domains", () => {
  for (const [query, referrer, expected] of [
    ["", "", "direct"], ["utm_source=instagram", "https://m.youtube.com/", "instagram"],
    ["utm_source=tiktok", "", "tiktok"], ["utm_source=private", "https://youtu.be/video", "youtube"],
    ["", "https://m.youtube.com/", "youtube"], ["", "https://vt.tiktok.com/x", "tiktok"],
    ["", "https://l.instagram.com/path", "instagram"], ["", "https://fakeinstagram.com", "other"],
    ["", "https://youtube.com.invalid", "other"], ["", "https://youtube.com@example.org", "other"],
    ["", "not a URL", "other"], ["", "file://instagram.com/path", "other"],
    ["utm_source=YOUTUBE", "", "other"], ["utm_source=youtube&utm_source=tiktok", "", "other"],
    ["utm_source=__proto__", "", "other"]
  ]) {
    const props = page({ query, referrer }).requests[0].payload.properties;
    assert.equal(props.source, expected);
    assert.equal(props.campaign, "none");
  }
  for (const label of campaigns) {
    const p = page({ query: "utm_campaign=" + label });
    assert.equal(p.requests[0].payload.properties.campaign, label);
  }
  const unlisted = page({ config: { campaigns: "" }, query: "utm_campaign=demo-one" });
  assert.equal(unlisted.requests[0].payload.properties.campaign, "other");
  const duplicate = page({ query: "utm_campaign=profile&utm_campaign=secret" });
  assert.equal(duplicate.requests[0].payload.properties.campaign, "other");
});

test("opt-out, QA, wrong origins, unsupported browsers and unconfigured templates stay silent", () => {
  for (const options of [
    { origin: "http://product.example.org" }, { origin: "https://product.example.org.evil.org" },
    { origin: "https://demo.github.io" }, { origin: origin + ":9999" },
    { origin: "http://localhost:8080" }, { config: { siteOrigin: "" } }, { config: { projectToken: "" } },
    { navigator: { doNotTrack: "1" } }, { dnt: "yes" }, { navigator: { msDoNotTrack: 1 } },
    { navigator: { globalPrivacyControl: true } }, { navigator: { webdriver: true } },
    { qa: true }, { query: "qa" }, { query: "utm_source=tiktok&qa=1" },
    { failure: "crypto" }, { failure: "fetch" }
  ]) {
    const p = page(options);
    p.links.forEach(link => link.click());
    assert.equal(p.requests.length, 0);
    assert.deepEqual(p.touches, []);
  }
});

test("prerender waits for activation, ignored clicks do not consume placement, opt-out changes honored", () => {
  const p = page({ prerender: true });
  assert.equal(p.requests.length, 0);
  p.activate();
  p.links[0].click({ isTrusted: false });
  p.links[0].click({ defaultPrevented: true });
  p.links[1].origin = "https://example.org";
  p.links[1].click();
  assert.equal(p.requests.length, 1);
  p.links[0].click();
  assert.equal(p.requests.length, 2);
  p.sandbox.navigator.globalPrivacyControl = true;
  p.links[2].click();
  assert.equal(p.requests.length, 2);
});

test("fetch failures and slow requests never delay native clicks or start retries", async () => {
  for (const failure of ["throw", "reject", "pending", "http"]) {
    const p = page({ failure });
    p.links[0].click();
    p.links[0].click();
    await new Promise(resolve => setImmediate(resolve));
    assert.equal(p.requests.length, 2);
  }
});
