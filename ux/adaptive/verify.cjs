const { chromium } = require('playwright'),
  { pathToFileURL } = require('node:url');
(async () => {
  const browser = await chromium.launch({ channel: 'chrome' });
  try {
    const page = await browser.newPage({
      viewport: { width: 1280, height: 920 },
      reducedMotion: 'reduce',
    });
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
            ok(id === 6 && state.match === m && state.time === 0, 'recommendation');
            counts[m]++;
            ok(state.chosen.join() == sets[m].join(), 'starter set');
            tap(8, 'duration:0', 9, 'validate', 'sign');
            ok(id === 16 && state.days === 30 && state.day === 1 && !state.remind, 'signature');
            ok(phone.querySelector('[data-act="' + ['22', 'left', '26'][c] + '"]'), 'support');
          }
      start(1);
      tap(
        'quick',
        9,
        'edit:1',
        'adjust:1',
        'useGoal',
        'edit:2',
        'adjust:1',
        'useGoal',
        'edit:0',
        'adjust:1',
        'useGoal',
        'validate',
        'sign',
      );
      ok(
        id === 16 &&
          state.walk === 25 &&
          state.pages === 11 &&
          state.ounces === 72 &&
          !phone.querySelector('.wax'),
        'quick setup',
      );
      tap('tick:0', 'tick:1', 'tick:2');
      ok(id === 25, 'award');
      tap(29, 'past:1');
      ok(id === 30, 'history');
      start(16);
      ok(!phone.querySelector('.wax') && phone.querySelector('.imprint'), 'seal too soon');
      tap(20, 'read:1', 'back');
      ok(state.read === 4, 'cancel');
      tap('tick:0', 19, 'serving:2');
      ok(state.water === 32, 'draft');
      tap('save:2', 19, 'save:2');
      ok(id === 25 && state.water === 64, 'seal once');
      tap(38);
      ok(!phone.textContent.includes(state.note), 'privacy');
      start(16);
      tap('more', 26, 'pause', 'resume');
      ok(id === 16 && state.done.join() === '1', 'resume');
      start(29);
      tap(32, 33);
      ok(phone.querySelectorAll('.week .wax').length === 7, '7 seals');
      tap(34, 36, 'experiment:1', 'cue');
      ok(phone.textContent.includes(cues[1]), 'cue');
      start(43);
      ok(!phone.querySelector('[data-act=amend]') && phone.textContent.includes('June 15'), 'cooldown');
      start(51);
      ok(phone.textContent.includes('7-day free trial'), 'trial');
      tap('plan:2');
      ok(phone.querySelector('.primary').textContent.includes('once'), 'lifetime');
      start(53);
      tap('newCover:1');
      ok(phone.querySelector('.picked').textContent.includes('Breakfast'), 'cover');
      start(54);
      ok(!phone.querySelector('.primary'), 'duplicate exit');
      start(5);
      ok(phone.querySelector('.primary').textContent.includes('See my match'), 'last question');
      tap('quick');
      ok(id === 8, 'skip last question');
      start(21);
      ok(
        phone.querySelectorAll('.primary').length === 1 && phone.textContent.includes('15:00'),
        'timer hierarchy',
      );
      tap('timer', 'timer', 'resetTimer');
      ok(!state.running && state.seconds === 900, 'reset');
      start(26);
      ok(phone.textContent.includes('August 15'), 'finish date');
      start(35);
      ok(
        firstWeekPages.reduce((a, b) => a + b) === 76 && firstWeekPages.every((x) => x >= state.pages),
        'weekly detail',
      );
      start(51);
      state.eligible = false;
      paint();
      ok(
        !phone.textContent.includes('trial') && !phone.textContent.includes('7 days free'),
        'no intro offer',
      );
      ok(overflow.length === 0, 'vertical overflow ' + overflow);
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
