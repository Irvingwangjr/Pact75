const { chromium } = require('playwright'),
  sharp = require('sharp'),
  { pathToFileURL } = require('node:url');
(async () => {
  const browser = await chromium.launch({ channel: 'chrome' });
  try {
    const page = await browser.newPage({
      viewport: { width: 1300, height: 970 },
      deviceScaleFactor: 2,
      reducedMotion: 'reduce',
    });
    page.on('pageerror', (e) => console.log(e.message));
    await page.goto(pathToFileURL(process.cwd() + '/index.html').href);
    await page.evaluate(async () => {
      let img = new Image();
      img.src = 'art/wax.webp';
      await img.decode();
      window.preloaded = img;
    });
    await page.addStyleTag({
      content:
        'body{display:block}aside{display:none!important}#stage{outline:none;border-radius:0;zoom:1!important}main{display:block;width:390px}',
    });
    const nums = process.argv.slice(2).map(Number);
    for (const n of nums.length ? nums : Array.from({ length: 56 }, (_, j) => j + 1)) {
      let r = await page.evaluate(async (n) => {
        if (n > 54) {
          start(1);
          state.answers = Array(3).fill(n - 54);
          act('match');
        } else start(n);
        await Promise.all([...document.images].map((el) => el.decode()));
        await document.fonts.ready;
        const t = document.querySelector('section');
        return [
          t.scrollWidth - t.clientWidth,
          t.scrollHeight - t.clientHeight,
          ...[...phone.querySelectorAll('button')]
            .filter((b) => b.offsetWidth > 345 || b.offsetWidth < 44)
            .map((b) => b.dataset.act),
        ];
      }, n);
      if (r[0] || r[1] || r.length > 2) console.log(n, r);
      const buf = await page.screenshot({ clip: { x: 0, y: 0, width: 390, height: 844 } });
      await sharp(buf)
        .jpeg({ quality: 91, mozjpeg: true })
        .toFile(
          'boards/' + (n > 54 ? '06-' + ['pace', 'still'][n - 55] : String(n).padStart(2, '0')) + '.jpg',
        );
    }
  } finally {
    await browser.close();
  }
})().catch((e) => {
  console.error(e);
  process.exitCode = 1;
});
