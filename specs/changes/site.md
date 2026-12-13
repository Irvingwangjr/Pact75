# Pact75 Official Marketing Website (`site`)

## Why
Pact75 needs a tactile, editorial homepage hosted statically on GitHub Pages (`/Pact75/` under `docs/`). It introduces the iPhone habit journal, lets visitors try a sample Day 1 and make a shareable keepsake, showcases real app previews and a sample future-self letter, and directs early testers to the official iPhone TestFlight beta without implying App Store availability.

## What Changes
- **Homepage and navigation** — `docs/index.html`, `docs/site.css`, and `docs/site.js` provide an English/Simplified Chinese site, social metadata, canonical `https://irvingwangjr.github.io/Pact75/`, relative asset links, language switching, and TestFlight entry points.
- **Interactive share tool** — `docs/ritual.css` and `docs/ritual.js` populate `<section id="ritual"></section>` with selectable 30/60/75/90-day durations, three editable walking/reading/water commitments, individual check-offs, a Day 1 seal, four print designs, a live canvas preview, PNG download, supported native file sharing, and invitation links.
- **Local assets** — `docs/assets/` supplies self-hosted fonts and licenses, GSAP/ScrollTrigger, app preview screenshots, journal illustrations, task stickers, Sweet Promise paper, cherry artwork, a social preview image, and WebGL wax with a PNG fallback.
- **Maintainable wax source** — `scripts/site-wax.mjs` preserves the geometry, material, lighting, pointer interaction, context/font adaptations, and `window.PactWax` wrapper used by `build/assets.cjs`. Its build comment records local `three@0.180.0` and `esbuild@0.28.2` dependencies and the bundle command.

### Visual & Content Architecture
1. **Header and hero** — Language control and section links above an asymmetrical pink scrapbook composition, serif typography, local illustrations, a clickable iPhone preview, and a wax seal. The primary action leads to the ritual; beta links lead to TestFlight.
2. **Day 1 ritual** — An ivory-paper commitment checklist beside a customizable 4:5 keepsake preview. Checking all three commitments enables sealing; sealing enables PNG export once the selected paper and fonts are ready.
3. **Journal and letter** — Five gallery spreads cover daily check-offs, the seal wall, photos, milestone sharing, and closing. Tabs and previous/next controls switch the previews; a separate sample letter unfolds and folds back.
4. **FAQ and exits** — An accordion explains durations, missed days/backfill/pause, edits, beta availability, and privacy/support. Final beta entry points and relative `privacy.html` / `terms.html` links remain available.

## Non-Goals
- No changes to native iOS sources, Xcode/project configuration, GitHub workflows, `docs/privacy.html`, or `docs/terms.html`.
- No CDN font/script requests, runtime bundler, analytics/tracking, accounts, or saved ritual progress.
- No App Store badge, pricing table, fabricated statistics, or third-party challenge trademarks.
- The website ritual is a sample-day share tool, not a replacement for the app's daily history or earned milestone tracking.

## Interfaces & Edge Cases
- **Load and language contract** — `site.css` precedes `ritual.css` and supplies global fonts. Deferred scripts load in order: `assets/gsap.min.js`, `assets/ScrollTrigger.min.js`, `site.js`, `assets/wax.js`, `ritual.js`. `site.js` initializes `document.documentElement.lang` to `en` or `zh-CN`, translates outside `#ritual`, and dispatches `pactlang` on switching. The ritual maintains its own copy and redraws the card in the selected language.
- **Completion and edits** — Zero to two checks cannot seal or export. Unchecking a commitment invalidates the seal/export. Changing duration preserves checks but requires resealing; switching print preserves a sealed sample and regenerates its export. Edited amounts must be integers from 1–999; changed commitments lose their checks. Reset clears checks and the seal while retaining selected duration, print, and committed amounts.
- **Sharing and invitations** — Export uses the same 1080 × 1350 canvas as the preview. Native file sharing appears only when supported. Invitation URLs carry only public `days` and `cover` choices and target `#ritual`; a recipient starts with no checks or seal and default commitment amounts. Invalid choices fall back to 75 days and the Sweet print. Clipboard failure exposes the link for manual copying.
- **Rendering and recovery** — The hero probes `window.PactWax` on `DOMContentLoaded`, retaining `assets/seal.png` when initialization is unavailable. The wrapper caches one pour function per canvas and returns false for unavailable/lost contexts or failed pours. The ritual uses 2D canvas independently of WebGL, offers paper/export retries, and shows an image fallback with saving unavailable if 2D canvas is missing. Revision checks prevent stale asynchronous PNGs from becoming the current export.
- **Responsive access and motion** — Keep controls keyboard-accessible and layouts readable across desktop, tablet, and narrow mobile widths. Reduced motion disables decorative choreography; background-tab visibility pauses ambient tweens. The static hero remains available without JavaScript; the ritual requires JavaScript.

## Tasks
- Maintain the bilingual homepage, responsive scrapbook layout, and local asset references.
- Maintain language synchronization, preview/gallery controls, letter, FAQ, and optional motion.
- Maintain the ritual's completion guards, editable commitments, print rendering, export, and invitation behavior.
- Keep readable wax source aligned with its bundled API and pinned local build dependencies.
- Run `scripts/site-smoke.cjs` and inspect its screenshots and exported cards using the website coverage plan in `TEST_PLAN.md`.
