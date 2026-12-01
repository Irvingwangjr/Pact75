// Minimal static renderer for .dc.html artboards (for screenshots only).
window.DCLogic = class { constructor(p){ this.props = p || {}; this.state = {}; } setState(){} forceUpdate(){} };
(function(){
  const get = (scope, path) => {
    path = path.trim();
    if (path === 'true') return true; if (path === 'false') return false;
    if (/^-?\d+(\.\d+)?$/.test(path)) return Number(path);
    return path.split('.').reduce((o,k)=> (o==null? undefined : o[k]), scope);
  };
  const interp = (s, scope) => s.replace(/\{\{([^}]+)\}\}/g, (_,p)=> { const v = get(scope,p); return v==null || typeof v === 'function' ? '' : String(v); });
  const single = (s) => { const m = /^\s*\{\{([^}]+)\}\}\s*$/.exec(s); return m ? m[1] : null; };
  async function loadComponent(doc){
    const sc = doc.querySelector('script[data-dc-script]');
    let vals = {};
    if (sc) {
      const Component = new Function('DCLogic', sc.textContent + '\nreturn Component;')(window.DCLogic);
      const inst = new Component({});
      try { vals = inst.renderVals() || {}; } catch(e) { console.error(e); }
    }
    return vals;
  }
  async function renderInto(container, xdc, scope, baseDoc){
    const tpl = xdc.cloneNode(true);
    const helmet = tpl.querySelector('helmet');
    if (helmet) { [...helmet.children].forEach(c => document.head.appendChild(c.cloneNode(true))); helmet.remove(); }
    await walk(tpl, scope);
    [...tpl.childNodes].forEach(n => container.appendChild(n));
  }
  async function walk(node, scope){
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
          await walk(clone, Object.assign({}, scope, {[as]: list[i], $index: i}));
          [...clone.childNodes].forEach(n => frag.appendChild(n));
        }
        child.replaceWith(frag); continue;
      }
      if (tag === 'sc-if') {
        const v = get(scope, single(child.getAttribute('value')) || '');
        if (v) { await walk(child, scope); child.replaceWith(...child.childNodes); } else child.remove();
        continue;
      }
      if (tag === 'dc-import') {
        const name = child.getAttribute('name');
        const html = await (await fetch(name + '.dc.html')).text();
        const d = new DOMParser().parseFromString(html, 'text/html');
        const vals = await loadComponent(d);
        const box = document.createElement('div');
        await renderInto(box, d.querySelector('x-dc'), vals, d);
        child.replaceWith(box); continue;
      }
      for (const a of [...child.attributes]) {
        if (!a.value.includes('{{')) continue;
        if (/^on[A-Z]/.test(a.name)) { child.removeAttribute(a.name); continue; }
        child.setAttribute(a.name, interp(a.value, scope));
      }
      await walk(child, scope);
    }
  }
  window.addEventListener('DOMContentLoaded', async () => {
    const xdc = document.querySelector('x-dc');
    const vals = await loadComponent(document);
    const host = document.createElement('div');
    xdc.replaceWith(host);
    await renderInto(host, xdc, vals, document);
    document.fonts && await document.fonts.ready;
    window.__dcReady = true;
  });
})();
