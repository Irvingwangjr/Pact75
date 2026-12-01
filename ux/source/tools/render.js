const { chromium } = require('playwright');
const fs = require('fs'); const path = require('path');
(async () => {
  const site = process.argv[2], out = process.argv[3];
  const canvas = JSON.parse(fs.readFileSync(path.join(site, 'canvas.json'), 'utf8'));
  fs.mkdirSync(out, { recursive: true });
  const browser = await chromium.launch();
  for (const file of canvas.order) {
    const b = canvas.boards[file];
    const page = await browser.newPage({ viewport: { width: b.w, height: b.h }, deviceScaleFactor: 2 });
    page.on('pageerror', e => console.log('ERR', file, e.message));
    await page.goto('http://127.0.0.1:8765/' + file);
    await page.waitForFunction(() => window.__dcReady === true, null, { timeout: 15000 }).catch(() => console.log('timeout', file));
    await page.waitForTimeout(400);
    await page.screenshot({ path: path.join(out, file.replace('.dc.html', '.png')), clip: { x: 0, y: 0, width: b.w, height: b.h } });
    await page.close();
    console.log('ok', file);
  }
  await browser.close();
})();
