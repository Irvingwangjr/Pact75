/* Pact75's day-one studio. No persistence, network APIs, or runtime dependencies. */
(() => {
  'use strict';

  const root = document.getElementById('ritual');
  if (!root || root.dataset.ritualReady) return;
  root.dataset.ritualReady = 'true';
  root.setAttribute('aria-labelledby', 'ritual-title');

  const copy = {
    en: {
      title: 'Try a day.', intro: 'Check three promises, then stamp your card.',
      days: 'How many days?', dayOption: '{days} days', habits: 'Your little promises',
      walk: 'Walk {n} minutes', read: 'Read {n} pages', water: 'Drink {n} oz',
      progress: '{count} of 3 checked', ready: 'All three. Ready for your seal.',
      hint: 'Tap each promise to try checking it off.',
      checked: '{habit} — checked. {count} of 3.', unchecked: '{habit} — unchecked. {count} of 3.',
      seal: 'Seal day one', sealed: 'Day one, sealed.', sealHint: 'Check all three to make your print.',
      sealReady: 'Ready to stamp.', sealedHint: 'Your sample card is sealed.',
      reset: 'Try again', resetDone: 'A fresh page. Your choices are still here.',
      edit: 'Edit the little things', minutes: 'Walking · minutes', pages: 'Reading · pages', ounces: 'Water · oz',
      apply: 'Keep these promises', cancel: 'Cancel', invalid: 'Choose a whole number from 1 to 999.',
      edited: 'Promises updated. Try the new ones before sealing.',
      lengthChanged: '{days} days it is. {count} of 3 promises checked.',
      covers: 'Pick your print', sweet: 'Sweet promise', coast: 'Riviera', cafe: 'Slow mornings', book: 'After hours',
      coverChanged: '{cover} selected.', preview: 'Your day-one print · preview',
      finishedPreview: 'Your sealed day-one print · sample day',
      save: 'Save card', share: 'Share card', invite: 'Invite a friend',
      exportHint: '1080 × 1350 · yours to keep', beforeSave: 'Seal your sample day to save its print.',
      loading: 'Laying out your paper…', preparing: 'Making your full-size PNG…',
      savedReady: 'Your print is ready. Save the PNG or share it with a friend.',
      artError: 'This paper couldn’t load. Try loading it again.', retry: 'Load the paper again',
      exportError: 'Your PNG couldn’t be made. Try again.', retryExport: 'Try making the PNG again',
      noCanvas: 'This browser can’t make the PNG. Try a newer browser to save your print.',
      shareError: 'Sharing didn’t open. Try Save card instead.',
      shared: 'Share sheet closed.', shareTitle: 'My day-one promise · Pact75',
      linkLabel: 'Your invite link', copyLink: 'Copy link',
      linkHelp: 'Same days and print. A fresh start for your friend.',
      linkCopied: 'Link copied. Send it to a friend.',
      manualCopy: 'Select the link to copy it yourself.',
      linkUpdated: 'Link updated: {days} days · {cover}. Copy it again to send.',
      cardLabel: 'Day 1 / {days}. {cover}. {state}', cardDraft: 'Unsealed sample print.', cardSealed: 'Sealed sample print.',
      pact: 'My {days}-day pact', headline: 'Day 1 / {days}', annotation: 'I pinky promised.',
      sweetNote: 'a little promise to myself', coastNote: 'a little more fresh air',
      cafeNote: 'saving a little time for me', bookNote: 'a date with my next chapter',
      coastCaption: 'meet me by the sea', cafeCaption: 'take the slow morning', bookCaption: 'just one more page',
      sealSpace: 'your seal', made: 'Made a little promise.'
    },
    zh: {
      title: '先试过一天。', intro: '勾选三个小约定，再给纪念卡盖个章。',
      days: '想给自己多少天？', dayOption: '{days} 天', habits: '今天的小约定',
      walk: '散步 {n} 分钟', read: '读 {n} 页书', water: '喝 {n} 盎司水',
      progress: '已勾选 {count} / 3 项', ready: '三项都好了，盖个章吧。',
      hint: '点一点，试着完成今天的小约定。',
      checked: '{habit}，已勾选。共完成 {count} / 3 项。', unchecked: '{habit}，已取消。共完成 {count} / 3 项。',
      seal: '为第一天盖章', sealed: '第一天，盖好章了。', sealHint: '勾完三项，就能留下这张纪念。',
      sealReady: '第一个小约定，值得好好收藏。', sealedHint: '把这份小开心存进相册。',
      reset: '再试一次', resetDone: '翻到新的一页，你选的天数和纸样都还在。',
      edit: '改改小约定', minutes: '散步 · 分钟', pages: '阅读 · 页', ounces: '喝水 · 盎司',
      apply: '就这样约定', cancel: '取消', invalid: '请输入 1 到 999 之间的整数。',
      edited: '约定改好了。试着完成新约定，再盖章吧。',
      lengthChanged: '就选 {days} 天。已勾选 {count} / 3 项。',
      covers: '选一张喜欢的纸', sweet: '拉钩约定', coast: '海边来信', cafe: '慢慢的早晨', book: '灯下读书',
      coverChanged: '已选「{cover}」。', preview: '你的第一天纪念卡 · 预览',
      finishedPreview: '盖好章的第一天 · 体验样张',
      save: '保存纪念卡', share: '分享纪念卡', invite: '邀请朋友',
      exportHint: '1080 × 1350 · 留给自己的纪念', beforeSave: '为体验日盖章后，就能保存纪念卡。',
      loading: '正在铺好你选的纸……', preparing: '正在制作高清纪念卡……',
      savedReady: '纪念卡做好了。存下来，或分享给朋友吧。',
      artError: '这张纸还没加载好，再试一次吧。', retry: '重新加载纸样',
      exportError: '纪念卡没能做好，再试一次吧。', retryExport: '重新制作纪念卡',
      noCanvas: '这个浏览器暂时无法制作图片，换一个较新的浏览器再试试吧。',
      shareError: '暂时打不开分享，试试「保存纪念卡」。',
      shared: '分享面板已关闭。', shareTitle: '我的第一天小约定 · Pact75',
      linkLabel: '给朋友的邀请链接', copyLink: '复制链接',
      linkHelp: '同样的天数和纸样，各自从第一天开始。',
      linkCopied: '链接已复制，发给朋友吧。',
      manualCopy: '请选中链接，手动复制。',
      linkUpdated: '链接已更新：{days} 天 · {cover}。请重新复制。',
      cardLabel: '第 1 天 / {days} 天。「{cover}」。{state}', cardDraft: '尚未盖章的体验样张。', cardSealed: '已盖章的体验样张。',
      pact: '给自己的 {days} 天', headline: '第 1 天 / {days}', annotation: '拉钩，说好了。',
      sweetNote: '和自己，约定一件小事', coastNote: '把日子交还给海风',
      cafeNote: '留一点时间给自己', bookNote: '和下一页的自己见面',
      coastCaption: '下一站，去看海', cafeCaption: '早晨不必匆忙', bookCaption: '再读一页就好',
      sealSpace: '等你盖章', made: '和自己，约好了。'
    }
  };
  const themes = {
    sweet: { image: 'sweet', color: '#ffd1df', ink: '#BC183C', note: 'sweetNote' },
    coast: { image: 'coast', color: '#fffaf3', ink: '#BC183C', note: 'coastNote', sticker: 'walk' },
    cafe: { image: 'cafe', color: '#fff4ce', ink: '#8b3041', note: 'cafeNote', sticker: 'water' },
    book: { image: 'book', color: '#401629', ink: '#fff4ce', note: 'bookNote', sticker: 'read' }
  };
  const habitKeys = ['walk', 'read', 'water'];
  const validDays = [30, 60, 75, 90];
  const query = new URLSearchParams(window.location.search);
  const requestedDays = Number(query.get('days'));
  const requestedCover = query.get('cover');
  const state = {
    days: validDays.includes(requestedDays) ? requestedDays : 75,
    cover: Object.prototype.hasOwnProperty.call(themes, requestedCover) ? requestedCover : 'sweet',
    amounts: { walk: 20, read: 10, water: 64 }, checked: new Set(), sealed: false,
    lang: document.documentElement.lang.toLowerCase().startsWith('zh') ? 'zh' : 'en'
  };
  const t = (key, values = {}) => (copy[state.lang][key] || copy.en[key] || key)
    .replace(/\{(\w+)\}/g, (_, name) => String(values[name] ?? ''));
  const habitText = key => t(key, { n: state.amounts[key] });
  const checkSVG = '<svg viewBox="0 0 28 28" aria-hidden="true"><path d="M5 14.5 11 21 24 6"/></svg>';

  root.innerHTML = `
    <div class="r-shell">
      <div class="r-layout">
        <div class="r-journal">
          <header class="r-heading">
            <h2 id="ritual-title" data-ritual-copy="title"></h2>
            <p class="r-intro" data-ritual-copy="intro"></p>
          </header>
          <fieldset class="r-days" id="ritual-days">
            <legend data-ritual-copy="days"></legend>
            <div class="r-day-options">${validDays.map(days => `
              <label class="r-day"><input type="radio" name="ritual-days" value="${days}" id="ritual-days-${days}"><span>${days}</span></label>
            `).join('')}</div>
          </fieldset>
          <div class="r-promises" role="group" aria-labelledby="ritual-habits-title">
            <h3 class="r-sr" id="ritual-habits-title" data-ritual-copy="habits"></h3>
            ${habitKeys.map(key => `
              <button type="button" class="r-habit" id="ritual-habit-${key}" data-ritual-habit="${key}" aria-pressed="false">
                <img class="r-sticker" src="assets/${key}.webp" alt="" width="72" height="72" decoding="async">
                <span class="r-habit-label"></span><span class="r-check">${checkSVG}</span>
              </button>
            `).join('')}
          </div>
          <div class="r-progress-line r-sr">
            <span id="ritual-progress"></span>
            <span class="r-progress-marks" aria-hidden="true"><i></i><i></i><i></i></span>
          </div>
          <div class="r-seal-actions">
            <button type="button" id="ritual-seal" class="r-seal-button" disabled aria-describedby="ritual-seal-hint">
              <span class="r-button-wax" aria-hidden="true">75</span><span id="ritual-seal-label"></span>
            </button>
            <button type="button" class="r-text-button" id="ritual-reset" data-ritual-copy="reset"></button>
          </div>
          <p id="ritual-seal-hint" class="r-sr"></p>
          <details class="r-editor" id="ritual-editor">
            <summary data-ritual-copy="edit"></summary>
            <form id="ritual-edit-form" novalidate>
              <div class="r-edit-fields">${habitKeys.map((key, index) => `
                <label for="ritual-amount-${key}"><span data-ritual-copy="${['minutes', 'pages', 'ounces'][index]}"></span>
                  <input id="ritual-amount-${key}" name="${key}" type="number" inputmode="numeric" min="1" max="999" step="1" required value="${state.amounts[key]}">
                </label>
              `).join('')}</div>
              <div class="r-edit-actions"><button type="submit" data-ritual-copy="apply"></button><button type="button" id="ritual-edit-cancel" data-ritual-copy="cancel"></button></div>
            </form>
          </details>
        </div>
        <div class="r-studio">
          <figure class="r-figure">
            <div class="r-card-stage" id="ritual-card-stage">
              <canvas id="ritual-card" width="1080" height="1350" role="img"></canvas>
              <img id="ritual-card-fallback" src="assets/sweet.webp" alt="" hidden>
              <span class="r-impact-seal" aria-hidden="true"><span>75</span><img src="assets/seal.png" alt=""></span>
              <div class="r-confetti" aria-hidden="true">${Array.from({ length: 12 }, (_, i) => `<i style="--i:${i};--x:${Math.round(Math.cos(i * Math.PI / 6) * (110 + (i % 3) * 35))}px;--y:${Math.round(Math.sin(i * Math.PI / 6) * (95 + (i % 4) * 28))}px">${i % 3 === 0 ? '✦' : '·'}</i>`).join('')}</div>
            </div>
            <figcaption id="ritual-caption" class="r-sr"></figcaption>
          </figure>
          <fieldset class="r-covers" id="ritual-covers">
            <legend data-ritual-copy="covers"></legend>
            <div class="r-cover-options">${Object.keys(themes).map(key => `
              <label class="r-cover" style="--print-color:${themes[key].color}">
                <input type="radio" name="ritual-cover" id="ritual-cover-${key}" value="${key}">
                <span class="r-cover-thumb"><img src="assets/${themes[key].image}.webp" alt="" width="68" height="48" decoding="async"><span class="r-cover-check" aria-hidden="true">${checkSVG}</span></span>
                <span data-ritual-copy="${key}"></span>
              </label>
            `).join('')}</div>
          </fieldset>
          <div class="r-export-actions" id="ritual-export-actions">
            <a id="ritual-save" class="r-save" aria-disabled="true" tabindex="-1" data-ritual-copy="save" aria-describedby="ritual-export-note"></a>
            <button type="button" id="ritual-share" class="r-share" hidden data-ritual-copy="share"></button>
            <button type="button" id="ritual-invite" class="r-invite" data-ritual-copy="invite" aria-controls="ritual-invitation" aria-expanded="false"></button>
          </div>
          <p class="r-helper r-export-note" id="ritual-export-note"></p>
          <p class="r-helper" id="ritual-share-feedback" hidden></p>
          <button type="button" id="ritual-retry" class="r-text-button" hidden></button>
          <div class="r-invitation" id="ritual-invitation" hidden>
            <label for="ritual-invite-url" data-ritual-copy="linkLabel"></label>
            <p id="ritual-invite-feedback"></p>
            <div class="r-link-row"><input id="ritual-invite-url" type="url" readonly spellcheck="false" autocomplete="off" aria-describedby="ritual-invite-feedback"><button type="button" id="ritual-copy" data-ritual-copy="copyLink"></button></div>
          </div>
        </div>
      </div>
      <p id="ritual-status" class="r-sr" role="status" aria-live="polite" aria-atomic="true"></p>
    </div>`;

  const $ = selector => root.querySelector(selector);
  const $$ = selector => Array.from(root.querySelectorAll(selector));
  const canvas = $('#ritual-card');
  const ctx = canvas.getContext('2d');
  const stage = $('#ritual-card-stage');
  const save = $('#ritual-save');
  const share = $('#ritual-share');
  const retry = $('#ritual-retry');
  const status = $('#ritual-status');
  const assets = new Map();
  const pendingAssets = new Map();
  let fontsReady = !document.fonts;
  let revision = 0;
  let exportURL = null;
  let exportFile = null;
  let exportFailure = false;
  let assetBatch = 0;
  let impactTimer = 0;
  let revealFrame = 0;
  let inviteFeedback = 'linkHelp';
  let shareFeedback = '';
  let messageKey = 'hint';
  let messageValues = {};
  let texture = null;

  function announce(key, values = {}) {
    messageKey = key;
    messageValues = values;
    status.textContent = t(key, values);
    if (['linkCopied', 'manualCopy', 'linkUpdated'].includes(key)) {
      inviteFeedback = key;
      renderFeedback();
    }
    if (key === 'shareError') {
      shareFeedback = key;
      renderFeedback();
    }
  }

  function renderFeedback() {
    const feedback = $('#ritual-invite-feedback');
    feedback.textContent = t(inviteFeedback, { days: state.days, cover: t(state.cover) });
    feedback.classList.toggle('is-confirmed', inviteFeedback === 'linkCopied');
    $('#ritual-share-feedback').hidden = !shareFeedback;
    $('#ritual-share-feedback').textContent = shareFeedback ? t(shareFeedback) : '';
  }

  function invitationURL() {
    // Deliberately exclude existing queries: only these two public choices travel.
    const url = new URL(window.location.pathname, window.location.href);
    url.searchParams.set('days', String(state.days));
    url.searchParams.set('cover', state.cover);
    url.hash = 'ritual';
    return url.href;
  }

  function updateInvitation() {
    const input = $('#ritual-invite-url');
    const url = invitationURL();
    if (input.value && input.value !== url) inviteFeedback = 'linkUpdated';
    input.value = url;
    renderFeedback();
  }

  function updateUI() {
    $$('[data-ritual-copy]').forEach(node => { node.textContent = t(node.dataset.ritualCopy); });
    $$('input[name="ritual-days"]').forEach(input => {
      input.checked = Number(input.value) === state.days;
      input.setAttribute('aria-label', t('dayOption', { days: input.value }));
    });
    $$('input[name="ritual-cover"]').forEach(input => { input.checked = input.value === state.cover; });
    habitKeys.forEach(key => {
      const button = $(`#ritual-habit-${key}`);
      button.setAttribute('aria-pressed', String(state.checked.has(key)));
      button.querySelector('.r-habit-label').textContent = habitText(key);
    });
    const count = state.checked.size;
    const reset = $('#ritual-reset');
    reset.disabled = count === 0;
    reset.style.visibility = count === 0 ? 'hidden' : 'visible';
    $('#ritual-progress').textContent = count === 3 ? t('ready') : t('progress', { count });
    $$('.r-progress-marks i').forEach((mark, index) => { mark.classList.toggle('is-done', index < count); });
    $('#ritual-seal').disabled = count !== 3 || state.sealed;
    $('#ritual-seal-label').textContent = t(state.sealed ? 'sealed' : 'seal');
    $('#ritual-seal-hint').textContent = t(state.sealed ? 'sealedHint' : count === 3 ? 'sealReady' : 'sealHint');
    $('#ritual-caption').textContent = t(state.sealed ? 'finishedPreview' : 'preview');
    root.dataset.ritualState = state.sealed ? 'sealed' : count === 3 ? 'ready' : 'draft';
    root.dataset.ritualCover = state.cover;
    root.dataset.ritualLang = state.lang;
    canvas.setAttribute('aria-label', t('cardLabel', {
      days: state.days, cover: t(state.cover), state: t(state.sealed ? 'cardSealed' : 'cardDraft')
    }));
    canvas.textContent = canvas.getAttribute('aria-label');
    updateInvitation();
  }

  function stopImpact() {
    window.clearTimeout(impactTimer);
    window.cancelAnimationFrame(revealFrame);
    stage.classList.remove('is-stamping');
  }

  function invalidateExport() {
    revision += 1;
    exportFile = null;
    exportFailure = false;
    save.removeAttribute('href');
    save.removeAttribute('download');
    save.setAttribute('aria-disabled', 'true');
    save.tabIndex = -1;
    share.hidden = true;
    share.disabled = false;
    shareFeedback = '';
    if (exportURL) {
      // Give an already-started browser download time to consume the previous URL.
      const oldURL = exportURL;
      window.setTimeout(() => URL.revokeObjectURL(oldURL), 60000);
      exportURL = null;
    }
  }

  function updateExportNote() {
    let key = 'beforeSave';
    retry.hidden = true;
    if (!ctx) key = 'noCanvas';
    else if (!fontsReady || pendingAssets.has(state.cover)) key = 'loading';
    else if (!assets.get(state.cover)) {
      key = 'artError';
      retry.hidden = false;
      retry.textContent = t('retry');
    } else if (exportFailure) {
      key = 'exportError';
      retry.hidden = false;
      retry.textContent = t('retryExport');
    } else if (state.sealed) key = exportURL ? 'exportHint' : 'preparing';
    const note = $('#ritual-export-note');
    note.textContent = t(key);
    note.classList.toggle('r-sr', key === 'beforeSave' || key === 'exportHint');
    canvas.setAttribute('aria-busy', String(!fontsReady || pendingAssets.has(state.cover)));
    $('#ritual-export-actions').setAttribute('aria-busy', String(key === 'preparing'));
  }

  function refresh() {
    stopImpact();
    invalidateExport();
    updateUI();
    drawCard();
    updateExportNote();
    if (state.sealed && ctx && fontsReady && assets.get(state.cover)) makePNG(revision);
  }

  function loadAsset(name) {
    if (assets.get(name)) return Promise.resolve(assets.get(name));
    if (pendingAssets.has(name)) return pendingAssets.get(name);
    const source = `assets/${name === 'seal' ? 'seal.png' : `${name}.webp`}`;
    const job = new Promise(resolve => {
      const image = new Image();
      image.decoding = 'async';
      image.onload = () => {
        assets.set(name, image);
        // A successful retry repairs any previously failed decorative thumbnail too.
        $$('img').forEach(node => {
          if (node.getAttribute('src') === source && node.complete && !node.naturalWidth) node.src = source;
        });
        resolve(image);
      };
      image.onerror = () => { assets.set(name, null); resolve(null); };
      image.src = source;
    });
    pendingAssets.set(name, job);
    job.then(() => pendingAssets.delete(name));
    return job;
  }

  async function loadPaper() {
    const batch = ++assetBatch;
    const jobs = ['sweet', 'coast', 'cafe', 'book', 'walk', 'read', 'water', 'seal'].map(loadAsset);
    updateExportNote();
    await Promise.all(jobs);
    if (batch !== assetBatch) return;
    refresh();
  }

  function font(size, family = 'serif', weight = 500, italic = false) {
    const families = {
      serif: '"Fraunces", "Songti SC", "Noto Serif CJK SC", serif',
      sans: '"Inter", "PingFang SC", "Microsoft YaHei", sans-serif',
      hand: state.lang === 'zh'
        ? '"Kaiti SC", "STKaiti", KaiTi, "Songti SC", serif'
        : '"Caveat", cursive'
    };
    return `${italic && state.lang !== 'zh' ? 'italic ' : ''}${weight} ${size}px ${families[family]}`;
  }

  function text(value, x, y, size, options = {}) {
    ctx.save();
    ctx.fillStyle = options.color || '#401629';
    ctx.textAlign = options.align || 'left';
    ctx.textBaseline = 'alphabetic';
    ctx.font = font(size, options.family, options.weight, options.italic);
    if (options.max) {
      const width = ctx.measureText(value).width;
      if (width > options.max) ctx.font = font(size * options.max / width, options.family, options.weight, options.italic);
    }
    if (options.shadow) {
      ctx.shadowColor = options.shadow;
      ctx.shadowOffsetX = 2;
      ctx.shadowOffsetY = 5;
    }
    ctx.fillText(value, x, y);
    ctx.restore();
  }

  function coverImage(image, x, y, width, height) {
    const scale = Math.max(width / image.naturalWidth, height / image.naturalHeight);
    const sourceWidth = width / scale;
    const sourceHeight = height / scale;
    ctx.drawImage(image, (image.naturalWidth - sourceWidth) / 2, (image.naturalHeight - sourceHeight) / 2,
      sourceWidth, sourceHeight, x, y, width, height);
  }

  function star(x, y, size, color) {
    ctx.save();
    ctx.fillStyle = color;
    ctx.beginPath();
    ctx.moveTo(x, y - size);
    ctx.quadraticCurveTo(x + size * 0.17, y - size * 0.12, x + size, y);
    ctx.quadraticCurveTo(x + size * 0.17, y + size * 0.12, x, y + size);
    ctx.quadraticCurveTo(x - size * 0.17, y + size * 0.12, x - size, y);
    ctx.quadraticCurveTo(x - size * 0.17, y - size * 0.12, x, y - size);
    ctx.fill();
    ctx.restore();
  }

  function paperGrain() {
    if (!texture) {
      const tile = document.createElement('canvas');
      tile.width = tile.height = 128;
      const pen = tile.getContext('2d');
      if (!pen) return;
      let seed = 75;
      for (let i = 0; i < 1800; i += 1) {
        seed = (seed * 1664525 + 1013904223) >>> 0;
        const x = seed % 128;
        seed = (seed * 1664525 + 1013904223) >>> 0;
        pen.fillStyle = i % 2 ? 'rgba(64,22,41,0.035)' : 'rgba(255,250,243,0.14)';
        pen.fillRect(x, seed % 128, 1, 1);
      }
      texture = ctx.createPattern(tile, 'repeat');
    }
    if (texture) {
      ctx.fillStyle = texture;
      ctx.fillRect(0, 0, 1080, 1350);
    }
  }

  function drawSeal() {
    const x = 864;
    const y = 1038;
    ctx.save();
    if (!state.sealed) {
      ctx.strokeStyle = state.cover === 'book' ? '#e5bcbd' : '#a65a6a';
      ctx.lineWidth = 2;
      ctx.setLineDash([6, 9]);
      ctx.beginPath();
      ctx.arc(x, y, 78, 0, Math.PI * 2);
      ctx.stroke();
      text(t('sealSpace'), x, y + 9, 25, {
        family: 'sans', align: 'center', color: state.cover === 'book' ? '#fff4ce' : '#763446', max: 132
      });
    } else if (assets.get('seal')) {
      ctx.shadowColor = 'rgba(57,9,25,.28)';
      ctx.shadowBlur = 14;
      ctx.shadowOffsetY = 10;
      ctx.drawImage(assets.get('seal'), x - 93, y - 93, 186, 186);
    } else {
      // A local canvas wax impression also works when the optional seal PNG is absent.
      ctx.translate(x, y);
      ctx.rotate(-0.12);
      const wax = ctx.createLinearGradient(-65, -80, 70, 85);
      wax.addColorStop(0, '#ee6982'); wax.addColorStop(0.35, '#bc183c'); wax.addColorStop(1, '#7f1230');
      ctx.fillStyle = wax;
      ctx.shadowColor = 'rgba(57,9,25,.3)'; ctx.shadowBlur = 14; ctx.shadowOffsetY = 12;
      ctx.beginPath();
      for (let i = 0; i <= 100; i += 1) {
        const angle = i * Math.PI * 2 / 100;
        const radius = 82 + Math.sin(angle * 7) * 4 + Math.cos(angle * 5) * 3;
        const px = Math.cos(angle) * radius; const py = Math.sin(angle) * radius;
        if (i === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
      }
      ctx.closePath(); ctx.fill(); ctx.shadowColor = 'transparent';
      ctx.lineWidth = 3; ctx.strokeStyle = '#f18292';
      ctx.beginPath(); ctx.arc(0, 0, 64, 0, Math.PI * 2); ctx.stroke();
      text('75', 0, 22, 67, { align: 'center', weight: 700, color: '#ffb9be', shadow: '#82132e' });
    }
    ctx.restore();
  }

  function drawCard() {
    if (!ctx) {
      canvas.hidden = true;
      const fallback = $('#ritual-card-fallback');
      fallback.hidden = false;
      fallback.src = `assets/${themes[state.cover].image}.webp`;
      fallback.alt = canvas.getAttribute('aria-label');
      return;
    }
    const theme = themes[state.cover];
    const art = assets.get(theme.image);
    ctx.clearRect(0, 0, 1080, 1350);
    ctx.fillStyle = theme.color;
    ctx.fillRect(0, 0, 1080, 1350);
    ctx.imageSmoothingEnabled = true;
    ctx.imageSmoothingQuality = 'high';

    if (state.cover === 'sweet') {
      if (art) coverImage(art, 0, 0, 1080, 1350);
      else {
        // A clearly labelled draft while the designed paper is loading.
        ctx.save(); ctx.translate(540, 675); ctx.rotate(-0.09);
        ctx.fillStyle = '#BC183C'; ctx.beginPath(); ctx.moveTo(0, 195);
        ctx.bezierCurveTo(-435, -55, -210, -360, 0, -150);
        ctx.bezierCurveTo(210, -360, 435, -55, 0, 195); ctx.fill(); ctx.restore();
        paperGrain();
      }
      text(t('pact', { days: state.days }), 540, 88, 29, { family: 'sans', weight: 700, align: 'center', max: 860 });
      text(t('headline', { days: state.days }), 540, 258, 153, {
        weight: 700, italic: true, align: 'center', color: '#fffaf3', shadow: '#BC183C', max: 935
      });
      text(t(theme.note), 540, 335, 47, { family: 'hand', align: 'center', max: 890 });
      drawSeal();
      text(t('annotation'), 540, 1212, 79, { family: 'hand', align: 'center', max: 890 });
      text('Pact75', 540, 1300, 32, { family: 'sans', weight: 700, align: 'center' });
      return;
    }

    // Each landscape is a different piece of stationery, not a recolored UI card.
    if (state.cover === 'coast') {
      ctx.strokeStyle = '#BC183C'; ctx.lineWidth = 2;
      ctx.strokeRect(30, 30, 1020, 1290);
      ctx.strokeRect(42, 42, 996, 1266);
      for (let y = 65; y < 1290; y += 34) {
        ctx.fillStyle = y % 68 === 31 ? '#ffd1df' : '#BC183C';
        ctx.fillRect(12, y, 8, 17); ctx.fillRect(1060, y, 8, 17);
      }
    } else if (state.cover === 'cafe') {
      for (let x = 0; x < 1080; x += 30) {
        for (let y = 0; y < 1350; y += 30) {
          if ((x < 55 || x > 1000 || y < 55 || y > 1270) && (x / 30 + y / 30) % 2 === 0) {
            ctx.fillStyle = '#d98487'; ctx.fillRect(x, y, 30, 30);
          }
        }
      }
    } else {
      [[70, 350, 17], [987, 306, 22], [954, 902, 18], [67, 934, 12], [975, 1185, 21], [124, 1231, 13]].forEach(
        ([x, y, size]) => star(x, y, size, '#e9c58d')
      );
      ctx.strokeStyle = '#885464'; ctx.lineWidth = 1.5; ctx.strokeRect(30, 30, 1020, 1290);
    }
    paperGrain();
    text(t('pact', { days: state.days }), 98, 119, 28, { family: 'sans', weight: 700, color: theme.ink, max: 850 });
    text(t('headline', { days: state.days }), 90, 272, 149, {
      weight: 700, italic: true, color: theme.ink, max: 902
    });
    text(t(theme.note), 99, 346, 47, { family: 'hand', color: theme.ink, max: 850 });

    ctx.save();
    ctx.translate(540, 650);
    ctx.rotate(state.cover === 'cafe' ? 0.035 : -0.037);
    ctx.shadowColor = state.cover === 'book' ? 'rgba(0,0,0,.38)' : 'rgba(64,22,41,.20)';
    ctx.shadowBlur = 24; ctx.shadowOffsetY = 14; ctx.shadowOffsetX = 5;
    ctx.fillStyle = state.cover === 'book' ? '#ffdce4' : '#fffdf8';
    ctx.fillRect(-459, -255, 918, 510);
    ctx.shadowColor = 'transparent';
    if (art) coverImage(art, -434, -230, 868, 379);
    else {
      ctx.fillStyle = '#f2dfd3'; ctx.fillRect(-434, -230, 868, 379);
      text(t('loading'), 0, -20, 40, { family: 'hand', align: 'center', max: 790 });
    }
    text(t(`${state.cover}Caption`), 0, 217, 51, { family: 'hand', align: 'center', max: 760 });
    ctx.save(); ctx.rotate(-0.065); ctx.fillStyle = 'rgba(229,203,160,.64)';
    ctx.fillRect(-99, -278, 198, 48); ctx.restore();
    ctx.restore();

    const sticker = assets.get(theme.sticker);
    if (sticker) {
      ctx.save(); ctx.translate(896, 843); ctx.rotate(0.15);
      ctx.shadowColor = 'rgba(64,22,41,.15)'; ctx.shadowBlur = 8; ctx.shadowOffsetY = 5;
      ctx.drawImage(sticker, -82, -82, 164, 164); ctx.restore();
    }
    habitKeys.forEach((key, index) => {
      const y = 961 + index * 50;
      ctx.save(); ctx.strokeStyle = state.cover === 'book' ? '#ead2cf' : '#7d4654'; ctx.lineWidth = 2;
      ctx.strokeRect(101, y - 23, 24, 24);
      if (state.checked.has(key)) {
        ctx.strokeStyle = state.cover === 'book' ? '#fff4ce' : '#47725F'; ctx.lineWidth = 3.5;
        ctx.beginPath(); ctx.moveTo(105, y - 13); ctx.lineTo(112, y - 5); ctx.lineTo(126, y - 25); ctx.stroke();
      }
      ctx.restore();
      text(habitText(key), 145, y, 29, { family: 'sans', color: theme.ink, max: 585 });
    });
    drawSeal();
    text(t('annotation'), 540, 1198, 77, { family: 'hand', align: 'center', color: theme.ink, max: 880 });
    text('Pact75', 540, 1282, 30, { family: 'sans', weight: 700, align: 'center', color: theme.ink });
  }

  function makePNG(version) {
    const fail = () => {
      if (version !== revision) return;
      exportFailure = true;
      updateExportNote();
      announce('exportError');
    };
    try {
      // Export the very same 1080 × 1350 pixels displayed in the live preview.
      canvas.toBlob(blob => {
        if (version !== revision || !state.sealed) return;
        if (!blob) { fail(); return; }
        try {
          const filename = `Pact75-day-1-of-${state.days}-${state.cover}-${state.lang}.png`;
          exportURL = URL.createObjectURL(blob);
          save.href = exportURL;
          save.download = filename;
          save.removeAttribute('aria-disabled');
          save.tabIndex = 0;
          if (typeof File === 'function') {
            try {
              exportFile = new File([blob], filename, { type: 'image/png' });
              share.hidden = !(typeof navigator.share === 'function' && typeof navigator.canShare === 'function'
                && navigator.canShare({ files: [exportFile] }));
            } catch (_) { exportFile = null; share.hidden = true; }
          }
          updateExportNote();
          announce('savedReady');
        } catch (_) { fail(); }
      }, 'image/png');
    } catch (_) { fail(); }
  }

  function stamp() {
    if (state.checked.size !== 3 || state.sealed) return;
    state.sealed = true;
    refresh();
    announce('sealed');
    const reduced = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    if (reduced) return; // No automatic travel or stamp motion when reduced motion is requested.
    const version = revision;
    const play = () => {
      if (version !== revision || !state.sealed
        || window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
      void stage.offsetWidth;
      stage.classList.add('is-stamping');
      impactTimer = window.setTimeout(() => stage.classList.remove('is-stamping'), 1350);
    };
    const sealIsVisible = () => {
      const bounds = stage.getBoundingClientRect();
      const viewport = window.visualViewport;
      const top = (viewport ? viewport.offsetTop : 0) + 88;
      const bottom = (viewport ? viewport.offsetTop + viewport.height : window.innerHeight) - 24;
      return bounds.top + bounds.height * .62 >= top && bounds.top + bounds.height * .92 <= bottom;
    };
    if (sealIsVisible()) { play(); return; }
    // Reveal the paper once, then stamp after native smooth scrolling settles.
    // Never move keyboard focus or repeatedly chase a user who scrolls away.
    stage.scrollIntoView({ behavior: 'smooth', block: 'center', inline: 'nearest' });
    const started = performance.now();
    let previousTop = stage.getBoundingClientRect().top;
    let settled = 0;
    const waitForPaper = now => {
      if (version !== revision || !state.sealed) return;
      const top = stage.getBoundingClientRect().top;
      settled = Math.abs(top - previousTop) < .5 ? settled + 1 : 0;
      previousTop = top;
      if (now - started > 120 && settled >= 3 && sealIsVisible()) { play(); return; }
      if (now - started < 1600) revealFrame = window.requestAnimationFrame(waitForPaper);
    };
    revealFrame = window.requestAnimationFrame(waitForPaper);
  }

  habitKeys.forEach(key => {
    $(`#ritual-habit-${key}`).addEventListener('click', () => {
      if (state.checked.has(key)) state.checked.delete(key); else state.checked.add(key);
      state.sealed = false;
      refresh();
      announce(state.checked.has(key) ? 'checked' : 'unchecked', { habit: habitText(key), count: state.checked.size });
    });
  });
  $$('input[name="ritual-days"]').forEach(input => input.addEventListener('change', () => {
    if (!input.checked) return;
    state.days = Number(input.value);
    state.sealed = false;
    refresh();
    announce('lengthChanged', { days: state.days, count: state.checked.size });
  }));
  $$('input[name="ritual-cover"]').forEach(input => input.addEventListener('change', () => {
    if (!input.checked) return;
    state.cover = input.value;
    refresh();
    announce('coverChanged', { cover: t(state.cover) });
  }));
  $('#ritual-seal').addEventListener('click', stamp);
  $('#ritual-reset').addEventListener('click', () => {
    state.checked.clear(); state.sealed = false;
    $('#ritual-editor').open = false;
    restoreEditFields();
    refresh(); announce('resetDone');
  });

  function restoreEditFields() {
    habitKeys.forEach(key => {
      const input = $(`#ritual-amount-${key}`);
      input.value = String(state.amounts[key]);
      input.setCustomValidity('');
    });
  }
  $('#ritual-edit-cancel').addEventListener('click', () => {
    restoreEditFields();
    $('#ritual-editor').open = false;
    $('#ritual-editor summary').focus();
  });
  $('#ritual-edit-form').addEventListener('submit', event => {
    event.preventDefault();
    const next = {};
    for (const key of habitKeys) {
      const input = $(`#ritual-amount-${key}`);
      const value = Number(input.value);
      if (!Number.isInteger(value) || value < 1 || value > 999) {
        input.setCustomValidity(t('invalid')); input.reportValidity(); return;
      }
      next[key] = value;
    }
    let changed = false;
    habitKeys.forEach(key => {
      if (next[key] !== state.amounts[key]) { state.checked.delete(key); changed = true; }
      state.amounts[key] = next[key];
    });
    if (changed) state.sealed = false;
    $('#ritual-editor').open = false;
    $('#ritual-editor summary').focus();
    refresh();
    announce(changed ? 'edited' : 'hint');
  });
  $$('#ritual-edit-form input').forEach(input => input.addEventListener('input', () => input.setCustomValidity('')));

  save.addEventListener('click', event => {
    if (!save.hasAttribute('href') || !state.sealed) event.preventDefault();
  });
  share.addEventListener('click', async () => {
    if (!exportFile || !state.sealed) return;
    const version = revision;
    share.disabled = true;
    shareFeedback = '';
    renderFeedback();
    try {
      // The File is prepared beforehand, keeping native share within the user gesture.
      await navigator.share({ files: [exportFile], title: t('shareTitle') });
      if (version === revision) announce('shared');
    } catch (error) {
      if (version === revision && error.name !== 'AbortError') announce('shareError');
    } finally {
      if (version === revision) share.disabled = false;
    }
  });

  async function copyInvitation() {
    const panel = $('#ritual-invitation');
    panel.hidden = false;
    $('#ritual-invite').setAttribute('aria-expanded', 'true');
    updateInvitation();
    const input = $('#ritual-invite-url');
    const url = input.value;
    try {
      if (!window.isSecureContext || !navigator.clipboard || !navigator.clipboard.writeText) throw new Error('manual-copy');
      await navigator.clipboard.writeText(url);
      if (url === invitationURL()) announce('linkCopied');
      else announce('linkUpdated', { days: state.days, cover: t(state.cover) });
    } catch (_) {
      input.focus(); input.select(); input.setSelectionRange(0, input.value.length);
      announce('manualCopy');
    }
  }
  $('#ritual-invite').addEventListener('click', copyInvitation);
  $('#ritual-copy').addEventListener('click', copyInvitation);
  $('#ritual-invite-url').addEventListener('click', event => event.currentTarget.select());
  retry.addEventListener('click', () => {
    if (!assets.get(state.cover)) { announce('loading'); loadPaper(); }
    else { refresh(); announce('preparing'); }
  });

  // The host alone owns document.lang and its language switch. No data-zh contract leakage.
  window.addEventListener('pactlang', () => {
    state.lang = document.documentElement.lang.toLowerCase().startsWith('zh') ? 'zh' : 'en';
    $$('#ritual-edit-form input').forEach(input => input.setCustomValidity(''));
    refresh();
    announce(state.sealed ? 'sealed' : 'hint');
  });
  // Broken decorative images should not leave browser error glyphs on the paper.
  $$('img').forEach(image => {
    image.addEventListener('error', () => { image.style.visibility = 'hidden'; });
    image.addEventListener('load', () => { image.style.visibility = ''; });
  });

  updateUI();
  drawCard();
  announce(messageKey, messageValues);
  loadPaper();
  if (document.fonts) {
    Promise.allSettled([
      document.fonts.load('500 48px "Fraunces"'),
      document.fonts.load('700 68px "Fraunces"'),
      document.fonts.load('italic 700 150px "Fraunces"'),
      document.fonts.load('500 80px "Caveat"'),
      document.fonts.load('500 30px "Inter"'),
      document.fonts.load('700 30px "Inter"')
    ]).then(() => { fontsReady = true; refresh(); });
  }
})();
