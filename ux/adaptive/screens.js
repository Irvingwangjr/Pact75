const i = (n, w = 21) =>
  `<svg aria-hidden="true" width="${w}" height="${w}" viewBox="0 0 24 24">${
    glyphs[n] ||
    (() => {
      throw Error('Missing icon ' + n);
    })()
  }</svg>`;
const art = (n, h = 160, cl = '') =>
  `<img class="art ${cl}" src="art/a${n}.webp" style="height:${h}px" alt="">`;
const s = (n, w = 56) =>
  `<img class="sticker" src="art/s${n}.webp" style="width:${w}px;height:${w}px" alt="">`;
const wax = (n, w = 64) =>
  `<span class="wax" style="width:${w}px;height:${w}px;font-size:${w * 0.365}px">${n}</span>`;
const esc = (x) =>
  String(x)
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
const b = (action, html, cls = '', label = '') =>
  `<button class="${cls}" data-act="${action}" ${label ? 'aria-label="' + esc(label) + '"' : ''}>${html}</button>`;
const ib = (action, icon, label) => b(action, i(icon), 'icon', label);
const p = (txt, cl = '') => `<p class="${cl}">${txt}</p>`;
const h = (txt, sub = '') => `<h1>${txt}</h1>${sub ? p(sub) : ''}`;
const pair = (left, right, cl = '') =>
  `<div class="pair ${cl}">${left}<span class="tail">${right}</span></div>`;
const counter = (a, b, c) => '<div class="pair counter">' + a + b + c + '</div>';
const big = (n, unit = '') => `<div class="big">${n}<small> ${unit}</small></div>`;
const note = (txt) => `<div class="script">${txt}</div>`;
const sub = (txt) => `<h3>${txt}</h3>`;
const block = (html, cl = '') => `<div class="block ${cl}">${html}</div>`;
const center = (html, cl = '') => `<div class="center ${cl}">${html}</div>`;
const row = (to, icon, txt, desc = '', end = i('chevron-right', 17), cl = '') =>
  b(
    to,
    `${typeof icon === 'number' ? s(icon, 44) : icon ? i(icon, 23) : ''}<span>${txt}${desc ? '<small>' + desc + '</small>' : ''}</span>${end}`,
    'row ' + cl,
  );
const choose = (to, icon, txt, desc, on) =>
  row(to, icon, txt, desc, `<u class="radio">${on ? i('check', 15) : ''}</u>`, on ? 'on' : '');
const list = (items, cl = '') => `<div class="list ${cl}">${items.join('')}</div>`;
const options = (name, values, sel) =>
  `<div class="seg">${values.map((x, j) => b(name + ':' + j, x, j === sel ? 'active' : '')).join('')}</div>`;
const link = (a, txt) => b(a, txt, 'link');
const cta = (a, txt) => b(a, txt, 'primary');
const bottom = (a, txt, second = '', extra = '') => `<footer>${extra}${cta(a, txt)}${second}</footer>`;
const picture = (a, tag, sticker, height = 148) =>
  `<div class="print">${art(a, height)}${note(tag)}${s(sticker, 69)}</div>`;
const caption = (txt) => p(txt, 'caption');
const ring = (number, txt, percent) =>
  center(`<div class="ring" style="--pct:${percent}%"><div>${big(number)}${txt}</div></div>`);
const chart = (data, selected = 6) =>
  `<div class="chart">${data.map((x, j) => `<div class="${j === selected ? 'hot' : ''}"><small>${x}</small><u style="height:${(x * 100) / Math.max(...data)}px"></u>${'MTWTFSS'[j]}</div>`).join('')}</div>`;
const bar = (value, of) =>
  `<div class="track"><div style="width:${Math.min(100, (value / of) * 100)}%"></div></div>`;
const week = (n = 7) =>
  `<div class="week">${Array.from({ length: 7 }, (_, k) => (k < n ? wax(k + 1, 40) : '<u>' + (k + 1) + '</u>')).join('')}</div>`;
const field = (key, txt, rows = 4) =>
  `<textarea rows="${rows}" aria-label="${key}" maxlength="500" data-field="${key}" placeholder="${txt}">${esc(state[key] || '')}</textarea>`;

function task(j) {
  const [title, goal, ...more] = tasks[j] || [esc(state.custom), 'Check off', 9, 0];
  return [title, j === 0 ? state.pages + ' pages' : j === 2 ? volume(64) : goal, ...more];
}
function volume(oz) {
  return state.unit ? Math.round(oz * 29.57353) + ' mL' : oz + ' fl oz';
}
function build(id, z) {
  const m = z.mode,
    today = 16 + m,
    review = 32 + m,
    N = z.days,
    D = z.day,
    K = z.chosen.length,
    F = z.done.length;
  const out = (title, body, foot = '', opts = {}) => ({ title, body, foot, ...opts });
  const tabs = (selected) =>
    `<footer class="tabs">${['Today', 'Journey', 'Pacts'].map((x, j) => b([today, 29, 41][j], i(['sun', 'book-open', 'library'][j], 23) + x, j === selected ? 'here' : '')).join('')}</footer>`;
  const support = [
    ['A note to myself', 'mail', 22],
    ['What’s left', 'list-filter', 'left'],
    ['Pause today', 'circle-pause', 26],
  ][z.answers[2]];

  const goalRows = (editable = false) =>
    list(
      z.chosen.map((j) => {
        const [title, goal, icon, dest] = task(j);
        return row(
          editable ? 'remove:' + j : dest || 'tick:' + j,
          icon,
          title,
          goal,
          editable ? i('minus', 18) : i('chevron-right', 18),
        );
      }),
    );
  const action = (j, pace = false) => {
    const [title, goal, icon, dest] = task(j),
      done = z.done.includes(j);
    const detail = done
      ? 'Done'
      : j === 0
        ? z.read + ' of ' + goal
        : j === 2
          ? (z.unit ? Math.round(z.water * 29.57353) : z.water) + ' of ' + goal
          : goal;
    return `<div class="task ${done ? 'done' : ''}">${b(dest || 'tick:' + j, (pace ? '' : s(icon, 46)) + `<span>${title}<small>${detail}</small></span>`, 'tasklabel')}${b('tick:' + j, '<u>' + (done ? i('check', 18) : pace ? i('plus', 19) : '') + '</u>', 'tick', (done ? 'Undo ' : 'Complete ') + title)}</div>`;
  };
  const help = pair(
    link(support[2], i(support[1], 18) + support[0]),
    ib('more', 'ellipsis', 'Daily options'),
    'help',
  );
  const topopt = { right: ib(7, 'palette', 'Switch view'), root: true };
  if (id >= 2 && id <= 4) {
    const q = id - 2,
      [title, subtitle, pics, labels, descs] = quizzes[q];
    return out(
      'Find your fit',
      bar(q + 1, 4) +
        h(title, subtitle) +
        (q === 1 ? '' : art([1, 0, 2][q], 104)) +
        list(
          labels.map((text, j) =>
            q === 1
              ? b(
                  'answer:' + j,
                  art([1, 4, 3][j], 77) +
                    '<span>' +
                    text +
                    '<small>' +
                    descs[j] +
                    '</small></span><u class="radio">' +
                    (z.answers[q] === j ? i('check', 15) : '') +
                    '</u>',
                  'row ' + (z.answers[q] === j ? 'on' : ''),
                )
              : choose('answer:' + j, pics[j], text, descs[j], z.answers[q] === j),
          ),
          'quiz',
        ),
      bottom(id + 1, 'Continue ' + i('arrow-right', 18)),
      { right: link('quick', 'Skip') },
    );
  }
  switch (id) {
    case 1:
      return out(
        '',
        center(
          `<div class="word">Pact<i>75</i></div>` +
            picture(0, 'a little every day', 0, 240) +
            h(
              'A promise<br>to <em>yourself.</em>',
              'Choose a few daily habits. Collect a wax seal for each day you finish.',
            ),
        ),
        bottom(2, 'Find my style ' + i('arrow-right', 18), link('quick', 'Set up in three steps')),
        { root: true },
      );
    case 5:
      return out(
        'Find your fit',
        bar(4, 4) +
          h(
            'When is there<br><em>a little time?</em>',
            'We’ll suggest a reminder. You decide whether to turn it on.',
          ) +
          list(
            times.map((v, j) =>
              choose(
                'time:' + j,
                [14, 1, 7, 6][j],
                ['After breakfast', 'Lunch break', 'Before bed', 'No set time'][j],
                v,
                z.time === j,
              ),
            ),
            'quiz',
          ),
        bottom('match', 'See my journal'),
      );
    case 6:
      return out(
        'Your match',
        center(
          h(types[m]) +
            p(
              [
                'Keep a little piece of each day.',
                'Put your numbers up front.',
                'Take one promise at a time.',
              ][m],
            ) +
            picture(
              [1, 4, 3][m],
              ['keep this one', 'in your stride', 'room to breathe'][m],
              [0, 2, 7][m],
              165,
            ),
        ) +
          sub('Why ' + modes[m] + '?') +
          p(
            (m === recommend(z.answers)
              ? m === z.answers[1]
                ? [
                    'You like keeping memories.',
                    'You like seeing numbers move.',
                    'You prefer a clear next step.',
                  ][m]
                : ['You value small rituals.', 'You like measurable routines.', 'You want a quieter day.'][
                    m
                  ]
              : 'You chose this layout.') +
              ' ' +
              [
                'A note keeps your reason close.',
                'A short list shows what’s left.',
                'A pause is always close by.',
              ][z.answers[2]],
          ) +
          caption('You can change your view at any time.'),
        bottom(z.revisit ? 'confirmView' : 8, 'Use ' + modes[m], link(7, 'Compare all three views')),
        { skin: m },
      );
    case 7: {
      const a = z.preview ?? m;
      const snippet = [
        picture(z.cover, 'Sunday, June 14', 0, 132),
        big(F, '/ ' + K + ' done') +
          bar(F, K) +
          z.chosen
            .slice(0, 2)
            .map((j) => pair(task(j)[0], task(j)[1], 'rule'))
            .join(''),
        center(
          art(3, 131) +
            sub(task(z.chosen.find((j) => !z.done.includes(j)) ?? 0)[0]) +
            p('One promise at a time.'),
        ),
      ][a];
      return out(
        'Journal view',
        h('Your style', 'Keep the same promises and history.') +
          options('preview', modes, a) +
          block(snippet, 'sample') +
          p(
            [
              'Pictures, a daily list and a weekly scrapbook.',
              'Quick checks and a weekly breakdown.',
              'One thing in focus and a quiet weekly reflection.',
            ][a],
          ),
        bottom('apply', 'Use ' + modes[a]),
        { skin: a },
      );
    }
    case 8:
      return out(
        'Your pact',
        bar(1, 3) +
          h('How long shall<br>we go?', 'Start today. A pause moves the end date by one day.') +
          center(wax(N, 160)) +
          options(
            'duration',
            ['30', '60', '75', '90'].map((x) => x + 'd'),
            [30, 60, 75, 90].indexOf(N),
          ) +
          pair('Day 1', 'June 1', 'rule') +
          pair(
            'Last day',
            ['June 30', 'July 30', 'August 14', 'August 29'][[30, 60, 75, 90].indexOf(N)],
            'rule',
          ),
        bottom(9, 'Choose my promises'),
      );
    case 9:
      return out(
        'Your pact',
        bar(2, 3) +
          h(
            'Daily promises',
            'Choose 3 to 7. Use the pencil for pages or the minus sign to remove an item.',
          ) +
          goalRows(true) +
          (z.chosen.includes(0) ? link(11, i('pencil', 16) + ' Reading goal') : '') +
          (K < 7 ? link(10, i('plus', 18) + ' Add a promise') : '') +
          caption(K + ' of 7 slots used'),
        bottom('validate', 'Review my pact'),
      );
    case 10:
      return out(
        'Add a promise',
        h('Try something', 'Add one thing you can repeat tomorrow.') +
          list(
            tasks.map(([t, g, k], j) =>
              z.chosen.includes(j) ? '' : row('add:' + j, k, t, g, i('plus', 19)),
            ),
          ),
        bottom(12, 'Create my own'),
      );
    case 11:
      return out(
        'Reading goal',
        center(
          s(3, 108) +
            h('A few pages', 'How many pages feels doable each day?') +
            counter(
              ib('pages:-1', 'minus', 'Fewer pages'),
              big(z.pages),
              ib('pages:1', 'plus', 'More pages'),
            ),
        ) +
          options(
            'pageGoal',
            [5, 10, 15, 20].map((x) => x + ' pp'),
            [5, 10, 15, 20].indexOf(z.pages),
          ) +
          caption('Count pages as you go. You can make a new plan after signing.'),
        bottom(9, 'Use this goal'),
      );
    case 12:
      return out(
        'Custom habit',
        h('In your words', 'What would you like to do each day?') +
          center(s(5, 112)) +
          sub('Daily promise') +
          `<input data-field="custom" maxlength="36" value="${esc(z.custom)}" aria-label="Daily promise">` +
          p('Make it easy to check off. Try “Play guitar for ten minutes.”'),
        bottom('custom', 'Add to my pact'),
      );
    case 13:
      return out(
        'Your pact',
        bar(3, 3) +
          h('Make it official.') +
          p('For the next ' + N + ' days, I’ll make time for these ' + K + ' promises.') +
          list(z.chosen.map((j) => row(9, task(j)[2], task(j)[0], task(j)[1], i('check', 18)))) +
          pair(note('With love, me'), wax(N, 83), 'sign') +
          link(
            14,
            i('mail', 17) + (z.savedLetter ? ' My sealed letter' : ' Add a letter to my future self'),
          ),
        bottom('sign', 'Sign my pact ' + i('feather', 18)),
      );
    case 14:
      return out(
        'A private letter',
        h('Dear me,', 'I’ll open this on Day ' + N + '.') +
          field('letter', 'What do you hope you’ll remember?', 6) +
          pair(note('From Day 1'), s(10, 82)) +
          caption('Only on this iPhone. Your letter stays out of shared cards.'),
        bottom('letter', 'Seal my letter', link(13, 'Maybe later')),
      );
    case 15:
      return out(
        'Reminders',
        center(
          picture(3, 'later, tonight', 7) +
            h('A little nudge?', 'A reminder at ' + times[z.time] + ' can bring you back to your journal.'),
        ) +
          row(48, 'clock-3', 'Reminder time', times[z.time]) +
          caption('Your iPhone will ask for permission next.'),
        bottom('notify', 'Turn on reminders', link(today, 'Not now')),
      );
    case 16:
      return out(
        z.started ? 'Monday, June 1' : 'Sunday, June 14',
        pair(h('Day ' + D + ' <em>of ' + N + '</em>'), wax(D, 56), 'todaytitle') +
          picture(z.cover, z.day === 1 ? 'the first page' : 'the long way home', 0, 132) +
          pair(sub('My promises'), `<strong>${F} of ${K}</strong>`) +
          z.chosen.map((j) => action(j)).join('') +
          help,
        tabs(0),
        topopt,
      );
    case 17:
      return out(
        z.started ? 'Monday, June 1' : 'Sunday, June 14',
        block(
          `<div class="sports">Day ${D}<span> / ${N}</span></div>` +
            big(F, '/ ' + K + ' done') +
            bar(F, K) +
            s(2, 102),
          'score',
        ) +
          pair(sub('Today’s targets'), ib('more', 'ellipsis', 'Daily options')) +
          z.chosen.map((j) => action(j, true)).join('') +
          link(support[2], i(support[1], 18) + support[0]),
        tabs(0),
        topopt,
      );
    case 18: {
      const available = z.chosen.filter((j) => !z.done.includes(j)),
        j = available[z.focus % available.length],
        entry = task(j);
      return out(
        'Day ' + D + ' of ' + N,
        center(
          art(z.coverSet ? z.cover : 2, 199, 'arch') +
            note(F + ' of ' + K + ' complete') +
            h(j == null ? 'All done' : entry[0], j == null ? 'Today is sealed.' : entry[1]) +
            cta(
              j == null ? 25 : entry[3] || 'tick:' + j,
              j == null ? 'See my seal' : entry[3] ? 'Start here' : 'Mark as done',
            ) +
            (available.length > 1 ? link('next', 'Do something else first') : ''),
        ) + help,
        tabs(0),
        topopt,
      );
    }

    case 19:
      return out(
        'Water',
        center(
          s(4, 90) +
            h('A glass at a time') +
            big(z.unit ? Math.round(z.water * 29.57353) : z.water, '/ ' + volume(64)),
        ) +
          bar(z.water, 64) +
          sub('Add a drink') +
          options('drink', [8, 12, 16].map(volume), -1) +
          pair('Daily goal', volume(64), 'rule') +
          link(47, 'Change units'),
        bottom('save:2', 'Save water'),
      );
    case 20:
      return out(
        'Reading',
        picture(3, 'just one more page', 3, 126) +
          h('Pages today') +
          counter(
            ib('read:-1', 'minus', 'Remove a page'),
            big(z.read, '/ ' + z.pages),
            ib('read:1', 'plus', 'Add a page'),
          ) +
          bar(z.read, z.pages) +
          options('morePages', ['+1', '+5', '+10'], -1) +
          caption('Add the pages you just read. Your total can go beyond your goal.'),
        bottom('save:0', 'Save reading'),
      );
    case 21:
      return out(
        'Walk',
        center(
          h('Take a walk') +
            ring('<span id="clock">15:00</span>', 'minutes left', 100) +
            cta(
              'timer',
              i(z.running ? 'pause' : 'play', 17) + (z.running ? 'Pause timer' : 'Start timer'),
            ) +
            link('resetTimer', 'Reset timer'),
        ) + caption('Already went out today? You can log your walk without starting a timer.'),
        bottom('save:1', 'Log my walk'),
      );
    case 22:
      return out(
        'Daily note',
        h('One thing<br>to <em>remember.</em>') +
          field('note', 'A moment I want to keep…', 5) +
          pair(link(23, i('camera') + ' Add photo'), link(24, i('heart') + ' Mood')) +
          caption('Your notes stay on this iPhone.'),
        bottom('save:3', 'Save my note'),
      );
    case 23:
      return out(
        'A moment',
        h('Keep this one?') +
          picture(z.photo ?? 1, 'Sunday morning', 8, 206) +
          pair(link('swap', i('refresh-cw', 18) + ' Choose another'), link(22, 'Write a note')) +
          caption('Only the photo you choose is added. Your shared card stays private by default.'),
        bottom('save:4', 'Keep in my journal'),
      );
    case 24:
      return out(
        'Check-in',
        h('How did today feel?', 'Choose what fits, or leave this page blank.') +
          list(
            ['Heavy', 'Quiet', 'Bright', 'Full of energy'].map((x, j) =>
              choose('mood:' + j, [7, 6, 9, 14][j], x, '', z.mood === j),
            ),
            'quiz',
          ) +
          caption('This is just for your journal. It won’t change your daily goals.'),
        bottom(22, 'Add to my note', link(22, 'Skip')),
      );
    case 25:
      return out(
        'Day ' + D,
        center(
          `<div class="award">${wax(D, 158)}${s(13, 104)}${s(9, 70)}</div>` +
            h('Day ' + D + ', <em>sealed.</em>', 'You kept all ' + K + ' promises today.') +
            note(['Worth a page.', 'That’s a full set.', 'Time to rest.'][m]),
        ) + list([row(22, 'pencil', 'Write a line'), row(38, 'share', 'Make a keepsake')]),
        bottom(29, 'See my journey'),
      );
    case 26:
      return out(
        'Pause today',
        center(
          s(6, 135) + h('Take today off?', 'Nothing to catch up on. Your seals and notes stay right here.'),
        ) +
          pair('Today', 'No seal', 'rule') +
          pair('Tomorrow', 'Day ' + D, 'rule') +
          pair('Finish date', 'One day later', 'rule') +
          caption('You can undo this pause today.'),
        bottom('pause', 'Pause today', link(today, 'Keep today open')),
      );
    case 27:
      return out(
        'Yesterday',
        h('Missed a check?', 'Only mark what you actually did yesterday.') +
          sub('Saturday, June 13') +
          list(
            z.chosen.map((j, k) =>
              choose(
                'yesterday:' + j,
                task(j)[2],
                task(j)[0],
                task(j)[1],
                (z.yesterday || z.chosen.slice(0, 2)).includes(j),
              ),
            ),
          ) +
          caption('After midnight this page becomes read-only. Today’s list stays separate.'),
        bottom('saveYesterday', 'Save yesterday'),
      );
    case 28:
      return out(
        'Today',
        center(
          picture(3, 'a little breathing room', 6) +
            h(
              'A day to rest.',
              'Your journal is on pause today. You’ll pick up at Day ' + D + ' tomorrow.',
            ),
        ) +
          pair('Your seals', 'Kept', 'rule') +
          pair('Next reminder', z.remind ? 'Tomorrow' : 'Off', 'rule'),
        bottom('resume', 'Undo today’s pause', link(29, 'View my journal')),
      );
    case 29:
      return out(
        'Journey',
        h('My seals') +
          pair(p('June 1–21'), link(54, i('search', 17) + ' Search')) +
          `<div class="wall">${Array.from({ length: 21 }, (_, j) => (j < D - 1 || (j === D - 1 && F === K) ? b('past:' + (j + 1), wax(j + 1, 42), '', 'Day ' + (j + 1)) : j === D - 1 ? b(today, D, 'current') : `<span>${j + 1}</span>`)).join('')}</div>` +
          (z.started
            ? block(
                sub('Your first week') +
                  p('Your weekly review will appear after Day 7.') +
                  link(today, 'Go to today'),
              )
            : list([
                row(review, 'book-open', 'My week', 'June 1–7'),
                row(31, 'image', 'Memory album', '6 moments'),
                row(37, 'award', 'Milestones', 'Seven seals'),
              ])),
        tabs(1),
        { root: true, right: ib(7, 'palette', 'Journal view') },
      );
    case 30:
      if (z.started)
        return out(
          'Journal entry',
          center(wax(D, 136) + h('My first day')) +
            list(z.chosen.map((j) => pair(task(j)[0], task(j)[1], 'rule'))),
          bottom(29, 'Back to my journey'),
        );
    case 30:
      return out(
        'Journal entry',
        pair(h('Day ' + (z.past || 7), 'June ' + (z.past || 7)), wax(z.past || 7, 69)) +
          picture(1, 'a slow morning', 12, 132) +
          p('“I took my book to the bakery and stayed for another chapter.”', 'quote') +
          list(
            ['Walk · 15 minutes', 'Read · 10 pages', 'Water · ' + volume(64)].map((t, j) =>
              pair(i('check', 18) + t, '', 'rule'),
            ),
          ) +
          caption('Saved in your private journal.'),
        bottom(31, 'Open memory album'),
      );
    case 31:
      return out(
        'Journey',
        h('Little moments', 'June · 6 saved pages') +
          `<div class="gallery">${[1, 4, 3, 2, 0, 5].map((v, j) => b('past:' + (12 - j), art(v, 100) + note('June ' + (12 - j)), 'photo')).join('')}</div>`,
        tabs(1),
        { right: ib(54, 'search', 'Find a memory') },
      );
    case 32:
      return out(
        'June 1–7',
        h('One whole <em>week.</em>') +
          week() +
          picture(1, 'Sunday at the bakery', 12, 150) +
          p('“I took my book to the bakery and stayed for another chapter.”', 'quote') +
          pair(link(35, '76 pages read ' + i('arrow-right', 16)), link(31, '6 moments')) +
          link(37, 'See my first milestone'),
        bottom(36, 'Plan next week'),
      );
    case 33:
      return out(
        'June 1–7',
        h('Week one') +
          block(big('7', '/ 7 days sealed') + bar(7, 7), 'score') +
          pair(sub('Pages read'), link(35, 'Details ' + i('arrow-right', 15))) +
          chart([10, 12, 10, 10, 10, 14, 10]) +
          pair('Total reading', '76 pages', 'rule') +
          pair('Time walking', '105 min', 'rule'),
        bottom(36, 'Plan next week'),
      );
    case 34:
      return out(
        'June 1–7',
        center(
          art(4, 154, 'arch') +
            h('What felt easy?', 'Seven days sealed. Take a moment to notice what worked.'),
        ) +
          field('reflection', 'I found it easier when…', 3) +
          caption('Just for you.'),
        bottom(36, 'Save and look ahead', link(36, 'Skip reflection')),
      );
    case 35:
      return out(
        'Reading',
        pair(h('This week', 'June 1–7'), s(3, 72)) +
          big('76', 'pages') +
          chart([10, 12, 10, 10, 10, 14, 10]) +
          sub('Seven days on target') +
          p('You hit 10 pages every day. Saturday was your longest read at 14 pages.') +
          row(30, 'book-open', 'Open Sunday’s note'),
        bottom(36, 'Plan next week'),
      );
    case 36:
      return out(
        'Next week',
        h(
          'Try one small shift.',
          'Choose a cue for your next seven days. Your signed goals will stay the same.',
        ) +
          list(
            ['Leave my book on my pillow', 'Put my shoes by the door', 'Fill my glass at breakfast'].map(
              (txt, j) => choose('experiment:' + j, [3, 2, 4][j], txt, '', z.experiment === j),
            ),
            'quiz',
          ) +
          caption('See this on your Today page next week.'),
        bottom('cue', 'Keep this cue', link(today, 'Skip')),
      );
    case 37:
      return out(
        'Milestones',
        center(
          `<div class="award">${wax(7, 170)}${s(13, 100)}${s(14, 86)}</div>` +
            h('Seven seals.', 'Your first seven complete days belong together.'),
        ) +
          week() +
          row(review, 'book-open', 'Look back at the week'),
        bottom(38, 'Make a keepsake', link(29, 'Back to my journal')),
      );
    case 38:
      return out(
        'Share preview',
        `<div class="postcard ${z.format ? 'plain' : ''}">${art(z.format ? 4 : z.cover, 145)}${wax(z.shareDay || 7, 81)}${h(z.shareDay ? 'Day ' + z.shareDay + ', sealed.' : 'Seven days sealed.')}${note('Pact75')}</div>` +
          options('format', ['Postcard', 'Sea blue'], z.format) +
          caption(
            'Only the illustration and milestone are shared. Your name, notes and photos stay private.',
          ),
        bottom('share', 'Share card ' + i('share', 19)),
      );
    case 39:
      return out(
        'From Day 1',
        picture(5, 'for today', 10, 133) +
          h('Dear me,') +
          p(esc(z.letter), 'quote') +
          note('With love, Day 1') +
          caption('A private letter from the day you started.'),
        bottom(40, 'Close this chapter'),
      );
    case 40:
      return out(
        'Last page',
        center(
          art(z.cover, 186, 'arch') +
            h('Day ' + N + '.<br><em>Here you are.</em>') +
            p('These pages are yours to keep.'),
        ) +
          row(39, 10, 'Read my letter') +
          row(31, 8, 'Look through my photos'),
        bottom('archive', 'Archive my pact', link(38, 'Make a keepsake')),
      );
    case 41:
      return out(
        'Pacts',
        h('My journals') +
          (z.archived
            ? ''
            : b(
                42,
                art(z.cover, 133) +
                  pair(sub('The long way home'), i('arrow-right')) +
                  p('Day ' + D + ' of ' + N),
                'cover',
              )) +
          sub('On the shelf') +
          list([
            row(40, 3, 'A chapter a day', '75 days · Finished'),
            row(39, 10, 'Letter from Day 1', 'Open again'),
          ]) +
          link(45, i('plus', 17) + ' Browse new pacts'),
        tabs(2),
        { root: true, right: ib(46, 'settings-2', 'Settings') },
      );
    case 42:
      return out(
        'My pact',
        pair(h('The long<br>way home'), wax(N, 81)) +
          p('Day ' + D + ' of ' + N) +
          bar(D, N) +
          sub('Daily promises') +
          goalRows() +
          link(44, i('clock-3', 17) + ' Change history'),
        bottom(43, 'Review a change'),
      );
    case 43:
      return out(
        'Amend my pact',
        h('A better fit', 'Changes begin tomorrow. All earlier pages keep their original goals.') +
          center(s(3, 95)) +
          pair('Current reading', z.pages + ' pages', 'rule') +
          pair('New daily goal', options('newGoal', ['5', '10', '15'], z.newGoal ?? 0), 'rule') +
          caption('One amendment every seven days. Your past seals are safe.') +
          field('reason', 'Private reason, optional', 2),
        bottom('amend', 'Confirm and re-seal', link(42, 'Keep my current goal')),
      );
    case 44:
      return out(
        'My pact',
        h('Change history', 'Each version belongs to the day it began.') +
          list([
            ...(z.amended
              ? [row(42, 'pen-line', 'Tomorrow', 'Read ' + [5, 10, 15][z.newGoal ?? 0] + ' pages')]
              : []),
            row(42, 3, 'June 8 · Reading', '15 pages → 10 pages'),
            row(42, 10, 'June 1 · Signed', 'Three daily promises'),
          ]) +
          picture(5, 'the first draft', 5, 130),
        bottom(42, 'Back to my pact'),
      );
    case 45:
      return out(
        'New pact',
        h('A fresh chapter', 'Choose a starting point. You can edit every promise.') +
          ['Creative mornings', 'Move a little', 'Screen-free nights']
            .map((x, j) =>
              b(
                'template:' + j,
                art([1, 2, 3][j], 88) + pair('<b>' + x + '</b>', i('arrow-right', 18)),
                'template',
              ),
            )
            .join(''),
      );
    case 46:
      return out(
        'Preferences',
        h('Settings') +
          list([
            row(7, 'palette', 'Journal view', modes[m]),
            row(53, 'brush', 'Cover art'),
            row(47, 'ruler', 'Units and calendar'),
            row(48, 'bell', 'Reminders', z.remind ? times[z.time] : 'Off'),
            row(49, 'lock-keyhole', 'Privacy and data'),
            row(51, 'badge-check', 'Pact75 Pro'),
            row(52, 'refresh-cw', 'Restore purchases'),
          ]) +
          link(2, 'Revisit my preferences'),
      );
    case 47:
      return out(
        'Preferences',
        h('Make it local', 'Your records stay the same when you switch units.') +
          sub('Water') +
          options('unit', ['US fl oz', 'mL'], z.unit) +
          pair('Daily goal', volume(64), 'rule') +
          sub('Week starts on') +
          options('first', ['Monday', 'Sunday'], z.first) +
          center(s(4, 100)) +
          caption('Start with the region set on this iPhone.'),
        bottom('back', 'Done'),
      );
    case 48:
      return out(
        'Reminders',
        h('A time that fits') +
          art(3, 143) +
          sub('Daily reminder') +
          options('time', times, z.time) +
          block(
            i('bell', 21) +
              p(
                [
                  'One line to remember today?',
                  'Ready to finish your list?',
                  'A quiet minute for yourself?',
                ][m],
              ),
            'notice',
          ) +
          caption('This is a preview. You can turn reminders off at any time.'),
        bottom('remind', 'Save reminder'),
      );
    case 49:
      return out(
        'Preferences',
        center(
          s(10, 124) +
            h('Yours to keep.', 'Pact75 stores your journal on this iPhone. You choose what to export.'),
        ) +
          list([
            row(50, 'download', 'Export a copy', 'Review what to include'),
            row(38, 'share', 'Shared cards', 'No personal notes or photos'),
            row(23, 'image', 'Photos', 'Only the ones you choose'),
          ]) +
          caption('Deleting the app can remove local entries. Save a copy before changing devices.'),
      );
    case 50:
      return out(
        'Export',
        h('Your journal', 'Create a copy for your own records.') +
          center(s(3, 104)) +
          pair('Dates and totals', i('check', 20), 'rule') +
          choose(
            'private',
            'lock-keyhole',
            'Include private notes',
            'Photos and letters stay out.',
            z.private,
          ) +
          sub('Review') +
          p(
            z.private
              ? 'Export will include private writing. Check the destination carefully.'
              : 'Dates, daily goals and progress only.',
          ),
        bottom('export', 'Export a copy'),
      );
    case 51:
      return out(
        'Pact75 Pro',
        h('Keep going.', 'Days 1–7 are free. Unlock Day 8 and beyond to keep logging.') +
          list(
            ['Monthly', 'Yearly', 'Lifetime'].map((x, j) =>
              choose(
                'plan:' + j,
                '',
                x,
                ['$2.99 per month', '$19.99 per year', '$29.99 once'][j],
                z.plan === j,
              ),
            ),
          ) +
          caption(
            z.plan === 2
              ? 'One payment. No renewal.'
              : 'Renews automatically until canceled. Manage your subscription in App Store settings.',
          ) +
          pair(link('terms', 'Terms'), link(49, 'Privacy')),
        bottom(
          'buy',
          ['Subscribe · $2.99/month', 'Subscribe · $19.99/year', 'Buy once · $29.99'][z.plan],
          link(52, 'Restore purchases'),
          link(29, 'Keep reading for free'),
        ),
      );
    case 52:
      return out(
        'Pact75 Pro',
        center(
          s(10, 120) +
            h('No purchase found', 'Check that you’re signed in to the Apple Account you used for Pact75.'),
        ) +
          row(51, 'badge-check', 'See plans') +
          caption('Your first week is still here. You can read your past entries at any time.'),
        bottom('restore', 'Try again', link(29, 'Open my journal')),
      );
    case 53:
      return out(
        'Journal cover',
        h('Pick a cover', 'Use your favorite scene on your journal.') +
          `<div class="gallery">${['Seaside', 'Breakfast', 'Hills', 'Book nook', 'Gulls', 'Letters'].map((x, j) => b('newCover:' + j, art(j, 97) + pair(x, (z.newCover ?? z.cover) === j ? i('check', 16) : ''), 'photo')).join('')}</div>`,
        bottom('setcover', 'Use this cover'),
      );
    case 54:
      return out(
        'Journey',
        h('Find a page') +
          `<input type="search" data-field="query" value="${esc(z.query || '')}" placeholder="Search your journal" aria-label="Search journal"><div id="matches">${matches('')}</div>` +
          caption('Search stays on this device.'),
        bottom(29, 'Back to my journey'),
      );
  }
}
function matches(query) {
  const data = [
    'A book at the bakery',
    'The long way home',
    'Swallows over the water',
    'Ten pages before bed',
    'A slow Sunday',
  ];
  const result = data
    .map((x, j) =>
      x.toLowerCase().includes(query.toLowerCase())
        ? row('past:' + (7 - j), [3, 2, 15, 7, 1][j], x, 'June ' + (7 - j))
        : '',
    )
    .join('');
  return result || center(s(6, 110) + sub('No matching pages') + link('clear', 'Clear search'));
}
