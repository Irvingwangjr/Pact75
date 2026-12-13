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
  return [
    title,
    j === 0
      ? state.pages + ' pages'
      : j === 1
        ? state.walk + ' minutes'
        : j === 2
          ? volume(state.ounces)
          : goal,
    ...more,
  ];
}
function volume(oz) {
  return state.unit ? Math.round(oz * 29.57353) + ' mL' : oz + ' fl oz';
}
function build(id, z) {
  const m = z.match,
    today = 16,
    review = 32,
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
        if (editable)
          return pair(
            row(j < 3 ? 'edit:' + j : 'remove:' + j, icon, title, goal, j < 3 ? i('pencil', 17) : ''),
            ib('remove:' + j, 'minus', 'Remove ' + title),
            'editGoal',
          );
        return row(dest || 'tick:' + j, icon, title, goal);
      }),
    );
  const action = (j) => {
    const [title, goal, icon, dest] = task(j),
      done = z.done.includes(j);
    const detail = done
      ? 'Done'
      : j === 0
        ? z.read + ' of ' + goal
        : j === 2
          ? (z.unit ? Math.round(z.water * 29.57353) : z.water) + ' of ' + goal
          : goal;
    return `<div class="task ${done ? 'done' : ''}">${b(dest || 'tick:' + j, s(icon, 46) + `<span>${title}<small>${detail}</small></span>`, 'tasklabel')}${b('tick:' + j, '<u>' + (done ? i('check', 18) : '') + '</u>', 'tick', (done ? 'Undo ' : 'Complete ') + title)}</div>`;
  };
  const help = pair(
    link(support[2], i(support[1], 18) + support[0]),
    ib('more', 'ellipsis', 'Daily options'),
    'help',
  );
  const topopt = { right: ib(53, 'palette', 'Choose cover'), root: true };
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
        bottom(
          'quick',
          'Set up in three steps ' + i('arrow-right', 18),
          link(2, 'Help me choose my habits'),
        ),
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
        bottom('match', 'See my match'),
        { right: link('quick', 'Skip') },
      );
    case 6:
      return out(
        'Your match',
        center(
          h(types[m]) +
            p(
              [
                'Keep a little piece of each day.',
                'Mark your progress with a daily goal.',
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
          sub('A starting point') +
          p(sets[m].map((j) => task(j)[0]).join(' · ')) +
          caption('You can edit each promise before signing.'),
        bottom(8, 'Use these habits', link(7, 'Compare starter sets')),
      );
    case 7:
      return out(
        'Your match',
        h('Start small.', 'Choose a routine for your journal.') +
          list(
            types.map((t, j) =>
              choose(
                'preview:' + j,
                [3, 2, 7][j],
                t,
                sets[j].map((k) => task(k)[0]).join(' · '),
                (z.preview ?? m) === j,
              ),
            ),
            'quiz',
          ),
        bottom('apply', 'Use this routine'),
      );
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
          h('Daily promises', 'Pick 3 to 7. Tap a pencil to edit a goal or minus to remove it.') +
          goalRows(true) +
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
              z.chosen.includes(j) ? '' : row('add:' + j, k, t, task(j)[1], i('plus', 19)),
            ),
          ),
        bottom(12, 'Create my own'),
      );
    case 11: {
      const j = z.edit ?? 0,
        val = z.draft ?? z.pages;
      return out(
        ['Reading', 'Walking', 'Water'][j] + ' goal',
        center(
          s(task(j)[2], 106) +
            h(['A few pages', 'Time outside', 'A daily pour'][j], 'How much feels doable each day?') +
            counter(
              ib('adjust:-1', 'minus', 'Decrease goal'),
              big(j === 2 ? volume(val) : val, j === 2 ? '' : ['pages', 'min'][j]),
              ib('adjust:1', 'plus', 'Increase goal'),
            ),
        ),
        bottom('useGoal', 'Use this goal'),
      );
    }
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
            h(
              'A little nudge?',
              'A reminder at ' + times[z.time] + ' can bring you back to your journal.',
            ),
        ) +
          row(48, 'clock-3', 'Reminder time', times[z.time]) +
          caption('Your iPhone will ask for permission next.'),
        bottom('notify', 'Turn on reminders', link(today, 'Not now')),
      );
    case 17:
    case 18:
    case 16:
      return out(
        z.started ? 'Monday, June 1' : 'Sunday, June 14',
        pair(
          h('Day ' + D + ' <em>of ' + N + '</em>'),
          F === K && !z.paused ? wax(D, 56) : '<span class="imprint" aria-label="Seal pending"></span>',
          'todaytitle',
        ) +
          picture(z.cover, D === 1 ? 'the first page' : 'the long way home', 0, 115) +
          (z.hasCue && D >= 8 && D <= 14 ? p(i('feather', 16) + ' ' + cues[z.experiment], 'cue') : '') +
          pair(sub('My promises'), '<strong>' + F + ' of ' + K + ' complete</strong>') +
          z.chosen.map((j) => action(j)).join('') +
          help,
        tabs(0),
        topopt,
      );
    case 19:
      return out(
        'Water',
        center(
          s(4, 90) +
            h('A glass at a time') +
            big(z.unit ? Math.round(z.water * 29.57353) : z.water, '/ ' + volume(z.ounces)),
        ) +
          bar(z.water, z.ounces) +
          sub('Add a drink') +
          options('serving', [8, 12, 16].map(volume), z.serving) +
          pair('Daily goal', volume(z.ounces), 'rule') +
          link(47, 'Change units'),
        bottom('save:2', 'Add ' + volume([8, 12, 16][z.serving])),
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
          caption('Add the pages you just read. Your total can go beyond your goal.'),
        bottom('save:0', 'Save reading'),
      );
    case 21:
      return out(
        'Walk',
        center(
          h('Take a walk') +
            ring('<span id="clock">15:00</span>', 'left', 100) +
            cta(
              z.seconds === 0 && !z.running ? 'save:1' : 'timer',
              z.seconds === 0 && !z.running
                ? 'Save walk'
                : i(z.running ? 'pause' : 'play', 17) + (z.running ? 'Pause timer' : 'Start timer'),
            ) +
            link('resetTimer', 'Reset timer'),
        ) + caption('Already went out today? You can log your walk without starting a timer.'),
        z.seconds === 0 && !z.running
          ? ''
          : '<footer>' + link('save:1', 'Log my walk manually') + '</footer>',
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
          s(6, 135) +
            h('Take today off?', 'Nothing to catch up on. Your seals and notes stay right here.'),
        ) +
          pair('Today', 'No seal', 'rule') +
          pair('Tomorrow', 'Day ' + D, 'rule') +
          pair(
            'Finish date',
            new Date(Date.UTC(2026, 5, N + 1)).toLocaleDateString('en-US', {
              month: 'long',
              day: 'numeric',
              timeZone: 'UTC',
            }),
            'rule',
          ) +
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
          `<div class="wall">${Array.from({ length: 21 }, (_, j) => (j < D - 1 || (j === D - 1 && F === K && !z.paused) ? b('past:' + (j + 1), wax(j + 1, 42), '', 'Day ' + (j + 1)) : j === D - 1 ? b(today, D, 'current') : `<span>${j + 1}</span>`)).join('')}</div>` +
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
        { root: true, right: ib(53, 'palette', 'Choose cover') },
      );
    case 30:
      if (z.started)
        return out(
          'Journal entry',
          center(wax(D, 136) + h('My first day')) +
            list(z.chosen.map((j) => pair(task(j)[0], task(j)[1], 'rule'))),
          bottom(29, 'Back to my journey'),
        );
      return out(
        'Journal entry',
        pair(h('Day ' + (z.past || 7), 'June ' + (z.past || 7)), wax(z.past || 7, 69)) +
          picture(1, 'a slow morning', 12, 132) +
          p('“I took my book to the bakery and stayed for another chapter.”', 'quote') +
          list(
            [
              'Walk · ' + ((z.past || 7) <= 8 ? 20 : 15) + ' minutes',
              'Read · ' + (firstWeekPages[(z.past || 7) - 1] ?? 10) + ' pages',
              'Water · ' + volume(z.ounces),
            ].map((t, j) => pair(i('check', 18) + t, '', 'rule')),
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
          link(33, 'See week totals'),
        bottom(36, 'Plan next week'),
      );
    case 33:
      return out(
        'June 1–7',
        h('Week one') +
          sub('7 of 7 days sealed') +
          week() +
          pair(sub('Pages read'), link(35, 'Details ' + i('arrow-right', 15))) +
          chart(firstWeekPages) +
          pair('Total reading', '76 pages', 'rule') +
          pair('Time walking', '140 min', 'rule') +
          link(34, 'Write a reflection'),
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
          chart(firstWeekPages) +
          sub('Seven days on target') +
          p('You hit 10 pages every day. Saturday was your longest read at 14 pages.') +
          row('past:7', 'book-open', 'Open Sunday’s note'),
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
            cues.map((txt, j) => choose('experiment:' + j, [3, 2, 4][j], txt, '', z.experiment === j)),
            'quiz',
          ) +
          caption('Shown on Today from June 8 through June 14.'),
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
      if (!z.started)
        return out(
          'Amend my pact',
          h(
            'Next change on June 15',
            'Today is June 14. You can change your pact once every seven days.',
          ) +
            center(s(5, 108)) +
            pair('Last edit', 'June 8', 'rule') +
            pair('Walking', '20 → 15 minutes', 'rule') +
            caption('Changes start the next day. Earlier seals and goals stay as they were.'),
          bottom(44, 'View change history'),
        );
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
            ...(!z.started ? [row(42, 2, 'June 8 · Walking', '20 → 15 minutes from June 9')] : []),
            row(
              42,
              10,
              'June 1 · Signed',
              z.started ? K + ' daily promises' : 'Walk 20 min · Read 10 pages · 64 fl oz',
            ),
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
            row(53, 'brush', 'Cover art'),
            row(47, 'ruler', 'Units and calendar'),
            row(48, 'bell', 'Reminders', z.remind ? times[z.time] : 'Off'),
            row(49, 'lock-keyhole', 'Privacy and data'),
            row(51, 'badge-check', 'Pact75 Pro'),
            row(52, 'refresh-cw', 'Restore purchases'),
          ]),
      );
    case 47:
      return out(
        'Preferences',
        h('Make it local', 'Your records stay the same when you switch units.') +
          sub('Water') +
          options('unit', ['US fl oz', 'mL'], z.unit) +
          pair('Daily goal', volume(z.ounces), 'rule') +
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
            row(50, 'download', 'Export a copy', 'Review the CSV fields'),
            row(38, 'share', 'Shared cards', 'No personal notes or photos'),
            row(50, 'image', 'Photos', 'Photos and letters are never exported'),
          ]) +
          caption('Deleting the app will delete local entries. Exports are partial records.'),
      );
    case 50:
      return out(
        'Export',
        h('Your journal', 'Create a copy for your own records.') +
          center(s(3, 104)) +
          pair('Dates and totals', i('check', 20), 'rule') +
          caption(
            'CSV includes dates, day numbers, status and task counts. Photos, notes and letters stay on this iPhone.',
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
                [
                  '$2.99 per month',
                  z.eligible ? '7 days free, then $19.99 per year' : '$19.99 per year',
                  '$29.99 once',
                ][j],
                z.plan === j,
              ),
            ),
          ) +
          caption(
            z.plan === 2
              ? 'One payment. No renewal.'
              : z.plan === 1
                ? z.eligible
                  ? 'After 7 free days, $19.99 is charged each year unless canceled. Manage in App Store settings.'
                  : '$19.99 is charged each year unless canceled. Manage in App Store settings.'
                : 'Renews monthly until canceled. Manage in App Store settings.',
          ) +
          pair(link('terms', 'Terms'), link(49, 'Privacy')),
        bottom(
          'buy',
          [
            'Subscribe · $2.99/month',
            z.eligible ? 'Start 7-day free trial' : 'Subscribe · $19.99/year',
            'Buy once · $29.99',
          ][z.plan],
          link(52, 'Restore purchases'),
          link(29, 'Just view my journal'),
        ),
      );
    case 52:
      return out(
        'Pact75 Pro',
        center(
          s(10, 120) +
            h(
              'No purchase found',
              'Check that you’re signed in to the Apple Account you used for Pact75.',
            ),
        ) +
          row(51, 'badge-check', 'See plans') +
          caption('Your first week is still here. You can read your past entries at any time.'),
        bottom('restore', 'Try again', link(29, 'Open my journal')),
      );
    case 53:
      return out(
        'Journal cover',
        h('Pick a cover', 'Use your favorite scene on your journal.') +
          `<div class="gallery">${['Seaside', 'Breakfast', 'Hills', 'Book nook', 'Gulls', 'Letters'].map((x, j) => b('newCover:' + j, art(j, 97) + pair(x, (z.newCover ?? z.cover) === j ? i('check', 16) : ''), (z.newCover ?? z.cover) === j ? 'photo picked' : 'photo')).join('')}</div>`,
        bottom('setcover', 'Use this cover'),
      );
    case 54:
      return out(
        'Journey',
        h('Find a page') +
          `<input type="search" data-field="query" value="${esc(z.query || '')}" placeholder="Search your journal" aria-label="Search journal"><div id="matches">${matches('')}</div>` +
          caption('Search stays on this device.'),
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
