// Plain HTTP events only. Omit the configured site origin or public project token to disable a copied site.
(() => {
  "use strict";

  const config = document.currentScript?.dataset;
  const endpoint = "https://us.i.posthog.com/i/v0/e/?ip=0";
  const sources = ["youtube", "instagram", "tiktok"];
  const campaigns = (config?.campaigns || "").split(",").filter(name => /^[a-z0-9][a-z0-9_-]{0,63}$/.test(name));
  const placements = ["header", "hero", "closing", "footer"];

  function optedOut() {
    return navigator.globalPrivacyControl || navigator.webdriver ||
      [navigator.doNotTrack, window.doNotTrack, navigator.msDoNotTrack]
        .some(flag => /^(1|yes)$/i.test(flag));
  }

  // Only return constants. Neither the query nor the referring URL leaves this function.
  function attribution(params) {
    const tags = params.getAll("utm_source");
    const names = params.getAll("utm_campaign");
    const campaign = names.length === 1 && campaigns.includes(names[0])
      ? names[0] : names.length ? "other" : "none";

    if (tags.length === 1 && sources.includes(tags[0])) return { source: tags[0], campaign };
    if (!document.referrer) return { source: tags.length ? "other" : "direct", campaign };
    try {
      const url = new URL(document.referrer);
      if (["https:", "http:"].includes(url.protocol)) {
        const match = domain => url.hostname === domain || url.hostname.endsWith("." + domain);
        if (match("youtube.com") || match("youtu.be")) return { source: "youtube", campaign };
        if (match("instagram.com")) return { source: "instagram", campaign };
        if (match("tiktok.com")) return { source: "tiktok", campaign };
      }
    } catch { /* Unparseable referrers stay in the unknown group. */ }
    return { source: "other", campaign };
  }

  function start() {
    try {
      const params = new URLSearchParams(location.search);
      const started = Symbol.for("site.attribution.started");
      if (!config?.siteOrigin || location.origin !== config.siteOrigin ||
          location.protocol !== "https:" || !/^phc_[A-Za-z0-9_-]+$/.test(config.projectToken) ||
          document[started] || optedOut() || params.has("qa") || window.__ATTRIBUTION_QA__) return;

      const id = crypto.randomUUID();
      const labels = attribution(params);
      const sent = new Set();
      document[started] = true;

      function send(event, placement) {
        try {
          if (optedOut() || sent.has(placement)) return;
          sent.add(placement);
          const body = JSON.stringify({
            api_key: config.projectToken, event, distinct_id: id,
            properties: {
              ...labels, placement, $lib: "pact75-web-http",
              $process_person_profile: false, $geoip_disable: true, $ip: null
            }
          });
          // Keep the request alive across navigation. Never pause the CTA or send cookies.
          fetch(endpoint, {
            method: "POST", body, keepalive: true, credentials: "omit",
            mode: "cors", redirect: "error", referrerPolicy: "no-referrer", cache: "no-store"
          }).catch(() => {});
        } catch { /* Analytics are optional. Keep the native link working. */ }
      }

      send("web_landing");
      for (const link of document.querySelectorAll("a[data-testflight-placement]")) {
        const placement = link.dataset.testflightPlacement;
        if (!placements.includes(placement)) continue;
        link.addEventListener("click", event => {
          if (event.isTrusted && !event.defaultPrevented && link.origin === "https://testflight.apple.com") {
            send("web_testflight_click", placement);
          }
        }, { passive: true });
      }
    } catch { /* Unsupported or restricted browsers keep the unmodified page. */ }
  }

  if (document.prerendering) document.addEventListener("prerenderingchange", start, { once: true });
  else start();
})();
