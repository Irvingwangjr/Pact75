const { chromium } = require('playwright'),
  { pathToFileURL } = require('node:url');
(async () => {
  const browser = await chromium.launch({ channel: 'chrome' });
  try {
    const page = await browser.newPage({ viewport: { width: 1280, height: 920 }, reducedMotion: 'reduce' });
    const errors = [];
    page.on('pageerror', (e) => errors.push(e.message));
    await page.goto(pathToFileURL(process.cwd() + '/index.html').href);
    const result = await page.evaluate(async () => {
      await document.fonts.ready;
      const ok = (r, label) => {
        if (!r) throw Error('Screen ' + id + ': ' + label);
      };
      const tap = (...xs) =>
        xs.forEach((x) => {
          const el = phone.querySelector('[data-act="' + x + '"]');
          ok(el, 'Missing action ' + x);
          el.click();
        });
      const overflow = [];
      for (let n = 1; n <= cards.length; n++) {
        start(n);
        await Promise.all([...document.images].map((img) => img.decode()));
        let area = phone.querySelector('section');
        ok(area.scrollWidth <= area.clientWidth, 'width');
        if (area.scrollHeight > area.clientHeight + 1) overflow.push(n);
        ok(!phone.textContent.includes('undefined'), 'undefined text');
        ok(!phone.textContent.includes('">'), 'malformed tag');
        ok(
          [...phone.querySelectorAll('button')].every((b) => b.offsetHeight >= 44 && b.offsetWidth >= 44),
          'small target',
        );
        ok(
          [...phone.querySelectorAll('[data-act]')].every(
            (b) => isNaN(+b.dataset.act) || cards[+b.dataset.act - 1],
          ),
          'unknown route',
        );
      }
      const counts = [0, 0, 0];
      for (let a = 0; a < 3; a++)
        for (let b = 0; b < 3; b++)
          for (let c = 0; c < 3; c++) {
            start(1);
            tap(2, 'answer:' + a, 3, 'answer:' + b, 4, 'answer:' + c, 5, 'time:0', 'match');
            const m = a === c ? a : b;
            ok(id === 6 && state.mode === m && state.time === 0, 'recommendation');
            counts[m]++;
            ok(state.chosen.join() == sets[a].join(), 'starter set');
            tap(8, 'duration:0', 9, 'validate', 'sign');
            ok(id === 16 + m && state.days === 30 && state.day === 1 && !state.remind, 'signature');
            ok(phone.querySelector('[data-act="' + ['22', 'left', '26'][c] + '"]'), 'support');
            const prior = [...state.chosen];
            tap(7, 'preview:' + ((m + 1) % 3), 'apply');
            ok(id === 16 + ((m + 1) % 3) && prior.join() === state.chosen.join(), 'view change');
          }
      for (let m = 0; m < 3; m++) {
        start(16 + m);
        tap(29, 32 + m);
        ok(id === 32 + m, 'week');
        start(16 + m);
        tap(7, 'preview:' + ((m + 2) % 3), 'apply');
        ok(state.done.join() === '1' && state.read === 4 && state.water === 32, 'lost progress');
      }
      start(1);
      tap('quick', 9, 11, 'pages:1', 9, 'validate', 'sign', 'tick:1', 'tick:0', 'tick:3');
      ok(id === 25 && state.pages === 11, 'quick path');
      tap(29, 'past:1');
      ok(id === 30, 'record');
      start(16);
      tap(20, 'morePages:2', 'back');
      ok(state.read === 4, 'cancel');
      tap(20, 'morePages:2', 'save:0', 19, 'drink:2', 'drink:2', 'save:2');
      ok(id === 25, 'measured seal');
      tap(38);
      ok(!phone.textContent.includes(state.note), 'privacy');
      start(16);
      tap('more', 26, 'pause', 'resume');
      ok(id === 16 && state.done.join() === '1', 'pause');
      start(46);
      tap(2, 'answer:2', 3, 'answer:2', 4, 'answer:2', 5, 'match', 'confirmView');
      ok(id === 18 && state.chosen.join() === '1,0,2' && state.done.join() === '1', 'revisit');
      start(16);
      tap(41, 46, 7, 'preview:2', 'apply');
      ok(id === 18, 'direct override');
      start(51);
      tap('plan:2', 'buy');
      ok(id === 51, 'payment simulated');
      return { screens: cards.length, counts, overflow };
    });
    if (errors.length) throw Error(errors.join(', '));
    console.log(result);
  } finally {
    await browser.close();
  }
})().catch((e) => {
  console.error(e);
  process.exitCode = 1;
});
