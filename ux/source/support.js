// Pact75 standalone runtime for .dc.html artboards.
// Renders the <x-dc> template with {{holes}}, <sc-for>, <sc-if>, <dc-import>,
// binds event handlers and re-renders on setState, patching the DOM in place
// so CSS animations keep running. Haptics cannot play in a browser: see ../haptics/.
(function () {
  const EVENTS = { onClick: 'click', onMouseDown: 'mousedown', onMouseUp: 'mouseup', onMouseLeave: 'mouseleave',
    onTouchStart: 'touchstart', onTouchEnd: 'touchend', onChange: 'change', onInput: 'input' };
  const EVENTS_LC = Object.fromEntries(Object.entries(EVENTS).map(([k, v]) => [k.toLowerCase(), v]));

  // Hide the raw template until it has been rendered.
  const hide = document.createElement('style');
  hide.textContent = 'x-dc{display:none!important}';
  document.head.appendChild(hide);

  window.DCLogic = class {
    constructor(props) { this.props = props || {}; this.state = {}; this.__rerender = null; }
    setState(update) {
      const next = typeof update === 'function' ? update(this.state, this.props) : update;
      this.state = Object.assign({}, this.state, next);
      if (this.__rerender) this.__rerender();
    }
    forceUpdate() { if (this.__rerender) this.__rerender(); }
  };

  const get = (scope, path) => {
    path = path.trim();
    if (path === 'true') return true;
    if (path === 'false') return false;
    if (/^-?\d+(\.\d+)?$/.test(path)) return Number(path);
    return path.split('.').reduce((o, k) => (o == null ? undefined : o[k]), scope);
  };
  const interp = (s, scope) => s.replace(/\{\{([^}]+)\}\}/g, (_, p) => {
    const v = get(scope, p);
    return v == null || typeof v === 'function' ? '' : String(v);
  });
  const single = (s) => { const m = /^\s*\{\{([^}]+)\}\}\s*$/.exec(s || ''); return m ? m[1] : null; };

  function makeInstance(doc) {
    const sc = doc.querySelector('script[data-dc-script]');
    if (!sc) return { renderVals: () => ({}) };
    const Component = new Function('DCLogic', sc.textContent + '\nreturn Component;')(window.DCLogic);
    const inst = new Component({});
    if (inst.componentDidMount) setTimeout(() => inst.componentDidMount(), 0);
    return inst;
  }

  async function expand(node, scope) {
    for (const child of [...node.childNodes]) {
      if (child.nodeType === 3) { if (child.nodeValue.includes('{{')) child.nodeValue = interp(child.nodeValue, scope); continue; }
      if (child.nodeType !== 1) continue;
      const tag = child.tagName.toLowerCase();
      if (tag === 'sc-for') {
        const list = get(scope, single(child.getAttribute('list')) || '') || [];
        const as = child.getAttribute('as') || 'item';
        const frag = document.createDocumentFragment();
        for (let i = 0; i < list.length; i++) {
          const clone = child.cloneNode(true);
          await expand(clone, Object.assign({}, scope, { [as]: list[i], $index: i }));
          [...clone.childNodes].forEach((n) => frag.appendChild(n));
        }
        child.replaceWith(frag);
        continue;
      }
      if (tag === 'sc-if') {
        if (get(scope, single(child.getAttribute('value')) || '')) { await expand(child, scope); child.replaceWith(...child.childNodes); }
        else child.remove();
        continue;
      }
      if (tag === 'dc-import') {
        const name = child.getAttribute('name');
        const box = document.createElement('div');
        try {
          const html = await (await fetch(name + '.dc.html')).text();
          const d = new DOMParser().parseFromString(html, 'text/html');
          const inst = makeInstance(d);
          const tpl = d.querySelector('x-dc');
          hoistHelmet(tpl);
          const tree = tpl.cloneNode(true);
          await expand(tree, inst.renderVals() || {});
          [...tree.childNodes].forEach((n) => box.appendChild(n));
        } catch (e) {
          box.textContent = 'Open ' + name + '.dc.html via a local server to see this import.';
        }
        child.replaceWith(box);
        continue;
      }
      const handlers = {};
      for (const a of [...child.attributes]) {
        // The HTML parser lowercases attribute names: onClick arrives as "onclick".
        if (/^on[a-z]+$/.test(a.name)) {
          const fn = get(scope, single(a.value) || '');
          const type = EVENTS_LC[a.name];
          if (typeof fn === 'function' && type) handlers[type] = fn;
          child.removeAttribute(a.name);
          continue;
        }
        if (a.value.includes('{{')) child.setAttribute(a.name, interp(a.value, scope));
      }
      child.__h = handlers;
      await expand(child, scope);
    }
  }

  function hoistHelmet(tpl) {
    const helmet = tpl.querySelector('helmet');
    if (!helmet) return;
    [...helmet.children].forEach((c) => document.head.appendChild(c.cloneNode(true)));
    helmet.remove();
  }

  // Patch `cur` to look like `next`, keeping existing elements alive.
  function bind(el) {
    if (!el.__bound) el.__bound = {};
    for (const type of Object.keys(el.__h || {})) {
      if (!el.__bound[type]) {
        el.__bound[type] = true;
        el.addEventListener(type, (e) => { const f = el.__h && el.__h[type]; if (f) f(e); });
      }
    }
  }
  function morph(cur, next) {
    if (cur.nodeType !== next.nodeType || cur.nodeName !== next.nodeName) { cur.replaceWith(next); bindTree(next); return; }
    if (cur.nodeType === 3) { if (cur.nodeValue !== next.nodeValue) cur.nodeValue = next.nodeValue; return; }
    if (cur.nodeType !== 1) return;
    for (const a of [...cur.attributes]) if (!next.hasAttribute(a.name)) cur.removeAttribute(a.name);
    for (const a of [...next.attributes]) if (cur.getAttribute(a.name) !== a.value) cur.setAttribute(a.name, a.value);
    cur.__h = next.__h; bind(cur);
    const a = [...cur.childNodes], b = [...next.childNodes];
    for (let i = 0; i < b.length; i++) { if (i < a.length) morph(a[i], b[i]); else { cur.appendChild(b[i]); bindTree(b[i]); } }
    for (let i = b.length; i < a.length; i++) a[i].remove();
  }
  function bindTree(n) { if (n.nodeType !== 1) return; bind(n); [...n.children].forEach(bindTree); }

  window.addEventListener('DOMContentLoaded', async () => {
    const xdc = document.querySelector('x-dc');
    hoistHelmet(xdc);
    const template = xdc.cloneNode(true);
    const inst = makeInstance(document);
    const host = document.createElement('div');
    xdc.replaceWith(host);
    let busy = false, again = false;
    const render = async () => {
      if (busy) { again = true; return; }
      busy = true;
      const tree = template.cloneNode(true);
      await expand(tree, inst.renderVals() || {});
      const wrap = document.createElement('div');
      [...tree.childNodes].forEach((n) => wrap.appendChild(n));
      if (!host.firstChild) { [...wrap.childNodes].forEach((n) => host.appendChild(n)); bindTree(host); }
      else morph(host, Object.assign(wrap, { __h: {} }));
      busy = false;
      if (again) { again = false; render(); }
    };
    inst.__rerender = render;
    await render();
    if (document.fonts) await document.fonts.ready;
    window.__dcReady = true;
  });
})();
