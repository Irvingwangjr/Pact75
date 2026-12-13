const $ = (q) => document.querySelector(q);
let state,
  id,
  historyIds = [],
  toastTimer;
const phone = $('#phone');
function fit() {
  const zoom = Math.min(
    1,
    (innerHeight - (innerWidth <= 650 ? 56 : 0)) / 862,
    ($('main').clientWidth - 12) / 390,
  );
  $('#stage').style.zoom = zoom;
}
function start(n) {
  state = fixture(n);
  historyIds = [];
  if (n === 25) state.done = state.chosen.slice();
  if (n === 45) state.archived = true;
  if (n === 28) state.paused = true;

  go(n, true);
}
function step(d) {
  start(Math.max(1, Math.min(cards.length, id + d)));
}
function go(n, reset = false) {
  if (!reset && n !== id) historyIds.push(id);
  id = n;
  history.replaceState(null, '', '#' + n);
  paint();
}
function paint() {
  const z = state;
  const { title, body, foot, root, right = '', skin = z.mode } = build(id, z);
  phone.className = 'v' + skin + ' screen' + id;
  const [number, name, rule] = cards[id - 1];
  const status = pair(
    '9:41',
    `<span>${i('signal', 17)}${i('wifi', 17)}${i('battery-full', 21)}</span>`,
    'status',
  );
  phone.innerHTML =
    status +
    (title
      ? `<div class="toolbar">${root ? '<span></span>' : ib('back', 'chevron-left', 'Back')}<b>${title}</b>${right || '<span></span>'}</div>`
      : '') +
    '<section>' +
    body +
    '</section>' +
    foot +
    '<div class="safe"><u></u></div><div id="toast" hidden role="status"></div>';
  $('#info').innerHTML =
    '<small>' +
    number +
    ' / ' +
    cards.length +
    '</small><h2>' +
    name +
    '</h2><p>' +
    rule +
    '</p><h4>Live preview</h4>' +
    modes[z.mode] +
    ' · ' +
    z.days +
    ' days';
  document
    .querySelectorAll('nav button')
    .forEach((el) => el.classList.toggle('selected', Number(el.value) === id));
  $('nav .selected')?.scrollIntoView({ block: 'nearest' });
  updateClock();
}
function show(msg) {
  const el = $('#toast');
  el.textContent = msg;
  el.hidden = false;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => (el.hidden = true), 2300);
}
function updateClock() {
  if (!$('#clock')) return;
  const t = state.running
    ? Math.max(0, Math.ceil((state.until - Date.now()) / 1000))
    : (state.seconds ?? 900);
  $('#clock').textContent =
    String(Math.floor(t / 60)).padStart(2, '0') + ':' + String(t % 60).padStart(2, '0');
  if (t === 0 && state.running) {
    state.running = false;
    state.seconds = 0;
    paint();
  }
}
setInterval(updateClock, 500);
function back() {
  const last = historyIds.pop();
  if (last === 46 && state.revisit && state.original) {
    Object.assign(state, state.original, { revisit: false });
  }
  if (id === 19 && state.origWater != null) state.water = state.origWater;
  if (id === 20 && state.origRead != null) state.read = state.origRead;
  go(
    last || { 7: 46, 10: 9, 11: 9, 12: 10, 13: 9, 14: 13, 30: 29, 46: 41, 52: 51 }[id] || 16 + state.mode,
    true,
  );
}
function toggle(xs, x) {
  return xs.includes(x) ? xs.filter((j) => j !== x) : xs.concat(x);
}
function act(value) {
  const z = state,
    [a, v] = value.split(':'),
    j = Number(v),
    today = 16 + z.mode;
  if (+a) {
    if (+a === 7) z.preview = z.mode;
    if (+a === 19) z.origWater = z.water;
    if (+a === 20) z.origRead = z.read;
    if (+a === 13 && id === 14) return back();
    if (+a === 53) z.newCover = z.cover;
    if (+a === 2 && id === 1) {
      z.done = [];
      z.water = z.read = 0;
    }
    if (+a === 46) z.revisit = false;
    if (+a === 2 && id === 46) {
      z.revisit = true;
      z.original = { mode: z.mode, answers: z.answers.slice(), time: z.time };
    }
    if (+a === 14 && !z.savedLetter) z.letter = '';
    if (+a === 8 && id === 6) z.revisit = false;
    if (+a === 38) z.shareDay = id === 37 ? 7 : id === 40 ? z.days : z.day;
    if (+a === today && z.paused) return go(28);
    if (+a === today && z.done.length === z.chosen.length) return go(25);
    if (+a === 29 && z.started && z.day === 1) z.past = 1;
    return go(+a);
  }
  switch (a) {
    case 'back':
      return back();
    case 'confirmView':
      z.revisit = false;
      return go(z.paused ? 28 : z.done.length === z.chosen.length ? 25 : today);
    case 'setcover':
      z.cover = z.newCover ?? z.cover;
      z.coverSet = true;
      return go(41);
    case 'answer':
      z.answers[id - 2] = j;
      break;
    case 'quick':
      if (z.revisit) {
        Object.assign(z, z.original, { revisit: false });
        return go(46);
      }
      z.time = 3;
      z.chosen = sets[0].slice();
      z.mode = 0;
      z.answers = [0, 0, 0];
      return go(8);
    case 'match':
      z.mode = recommend(z.answers);
      if (!z.revisit) {
        z.chosen = sets[z.answers[0]].slice();
        z.done = [];
        z.water = z.read = 0;
      }
      return go(6);
    case 'apply':
      z.mode = z.preview ?? z.mode;
      z.preview = undefined;
      if (historyIds.at(-1) === 6) return back();
      z.revisit = false;
      return go(z.paused ? 28 : z.done.length === z.chosen.length ? 25 : 16 + z.mode);
    case 'duration':
      z.days = [30, 60, 75, 90][j];
      break;
    case 'validate':
      if (z.chosen.length < 3) return show('Keep at least three promises.');
      return go(13);
    case 'remove':
      z.chosen = z.chosen.filter((x) => x !== j);
      break;
    case 'add':
      if (z.chosen.length < 7 && !z.chosen.includes(j)) z.chosen.push(j);
      return go(9);
    case 'custom':
      if (
        !z.custom.trim() ||
        z.chosen.some((x) => task(x)[0].toLowerCase() === z.custom.trim().toLowerCase())
      )
        return show('Give this promise a unique name.');
      if (z.chosen.includes(9)) return show('One custom promise in this demo.');
      return act('add:9');
    case 'pages':
      z.pages = Math.max(1, z.pages + j);
      break;
    case 'pageGoal':
      z.pages = [5, 10, 15, 20][j];
      break;
    case 'letter':
      if (!z.letter.trim()) return show('Write a few words or skip.');
      z.savedLetter = true;
      return historyIds.at(-1) === 13 ? back() : go(13);
    case 'sign':
      z.note = '';
      z.archived = false;
      z.done = [];
      z.read = z.water = 0;
      z.day = 1;
      z.started = true;
      z.remind = false;
      z.focus = 0;
      z.paused = false;
      return go(today);
    case 'notify':
      z.remind = true;
      go(today);
      return show('Preview · iOS permission request');
    case 'remind':
      z.remind = z.time !== 3;
      return back();
    case 'more':
      return menu();
    case 'left':
      return menu(true);
    case 'tick':
      z.done = toggle(z.done, j);
      if (j === 0) z.read = z.done.includes(j) ? z.pages : 0;
      if (j === 2) z.water = z.done.includes(j) ? 64 : 0;
      if (z.chosen.length === z.done.length) return go(25);
      break;
    case 'next':
      z.focus++;
      break;
    case 'drink':
      z.water += [8, 12, 16][j];
      break;
    case 'read':
      z.read = Math.max(0, z.read + j);
      break;
    case 'morePages':
      z.read += [1, 5, 10][j];
      break;
    case 'save': {
      if (j === 0) delete z.origRead;
      if (j === 2) delete z.origWater;
      if (j === 3 && !z.note.trim()) return show('Write a line first.');
      const done = j === 0 ? z.read >= z.pages : j === 2 ? z.water >= 64 : true;
      if (z.chosen.includes(j) && z.done.includes(j) !== done) z.done = toggle(z.done, j);
      return go(z.done.length === z.chosen.length ? 25 : today);
    }
    case 'timer':
      if (z.running) z.seconds = Math.max(0, Math.ceil((z.until - Date.now()) / 1000));
      else z.until = Date.now() + (z.seconds || 900) * 1000;
      z.running = !z.running;
      break;
    case 'resetTimer':
      z.running = false;
      z.seconds = 900;
      break;
    case 'swap':
      z.photo = ((z.photo ?? 1) + 1) % 6;
      break;
    case 'pause':
      z.paused = true;
      return go(28);
    case 'resume':
      z.paused = false;
      return go(today);
    case 'yesterday':
      z.yesterday = toggle(z.yesterday || z.chosen.slice(0, 2), j);
      break;
    case 'saveYesterday':
      go(today);
      return show('Yesterday updated');
    case 'past':
      z.past = j;
      return go(30);
    case 'cue':
      z.hasCue = true;
      go(today);
      return show('Saved for next week');
    case 'archive':
      z.archived = true;
      return go(41);
    case 'amend':
      if (z.amended) return show('Next change available in seven days.');
      if ([5, 10, 15][z.newGoal ?? 0] === z.pages) return show('Choose a different goal.');
      z.amended = true;
      return go(44);
    case 'template':
      if (!z.archived && historyIds.includes(41))
        return show('Finish your current pact before signing another.');
      z.chosen = sets[j].slice();
      z.mode = j;
      return go(8);
    case 'clear':
      z.query = '';
      break;
    case 'private':
      z.private = !z.private;
      break;
    case 'share':
    case 'buy':
    case 'restore':
    case 'export':
    case 'terms':
      return show(
        'Prototype · ' +
          {
            share: 'Share sheet',
            buy: 'StoreKit confirmation',
            restore: 'No purchase found',
            export: 'File picker',
            terms: 'Terms of use',
          }[a],
      );
    default:
      if (
        [
          'time',
          'preview',
          'mood',
          'format',
          'experiment',
          'newGoal',
          'first',
          'unit',
          'plan',
          'newCover',
        ].includes(a)
      )
        z[a] = j;
      else throw Error(value);
  }
  paint();
}
function menu(left = false) {
  const z = state,
    dlg = document.createElement('div');
  dlg.className = 'sheet';
  const items = left
    ? z.chosen
        .filter((j) => !z.done.includes(j))
        .map((j) => row(task(j)[3] || 'tick:' + j, task(j)[2], task(j)[0], task(j)[1]))
    : [
        ...(!z.remind && z.time !== 3 ? [row(15, 'bell', 'Set my reminder')] : []),
        row(22, 'pencil', 'Add a note'),
        row(23, 'camera', 'Save a moment'),
        row(24, 'heart', 'Check in'),
        ...(z.day > 1 ? [row(27, 'calendar-days', 'Edit yesterday')] : []),
        row(26, 'pause', 'Pause today'),
      ];
  dlg.innerHTML = block(
    pair(sub(left ? 'Still to do' : 'My day'), ib('dismiss', 'x', 'Close')) + list(items),
    'tray',
  );
  phone.appendChild(dlg);
}
phone.onclick = (e) => {
  const el = e.target.closest('[data-act]');
  if (!el) return;
  phone.querySelector('.sheet')?.remove();
  if (el.dataset.act !== 'dismiss') act(el.dataset.act);
};
phone.oninput = (e) => {
  const k = e.target.dataset.field;
  if (!k) return;
  state[k] = e.target.value;
  if (k === 'query') $('#matches').innerHTML = matches(state[k]);
};
$('nav').innerHTML = cards
  .map(
    ([n, t]) =>
      (groups[+n] ? '<h4>' + groups[+n] + '</h4>' : '') +
      '<button value="' +
      n +
      '"><small>' +
      n +
      '</small>' +
      t +
      '</button>',
  )
  .join('');
$('nav').onclick = (e) => {
  const r = e.target.closest('button');
  if (r) start(+r.value);
};
$('aside input').oninput = (e) =>
  document
    .querySelectorAll('nav button')
    .forEach((el) => (el.hidden = !el.textContent.toLowerCase().includes(e.target.value.toLowerCase())));
window.onkeydown = (e) => {
  if (e.target.matches('input,textarea')) return;
  if (e.key === 'ArrowLeft') step(-1);
  if (e.key === 'ArrowRight') step(1);
};
window.onresize = fit;
fit();
start(cards[+location.hash.slice(1) - 1] ? +location.hash.slice(1) : 1);
