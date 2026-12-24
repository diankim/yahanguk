import { icon, esc } from '../core.js';
import { FIGHT_WIN } from '../rules.js';

const KEY = 'yh-fight-win';
const SNAP = 10;
const W = () => document.querySelector('.raid-wrap.playing');
const PANELS = [
  { k: 'hp', sel: () => W()?.querySelector('.raid-boss .raid-hp'), map: 1 },
  { k: 'band', sel: () => W()?.querySelector('.raid-boss .gw-side, .raid-boss #raid-says'), map: 2 },
  { k: 'party', sel: () => W()?.querySelector('.raid-members') },
  { k: 'meter', sel: () => W()?.querySelector('.hud-meter'), bg: 1 },
  { k: 'vit', sel: () => W()?.querySelector('.raid-act .raid-me') },
  { k: 'bar', sel: () => W()?.querySelector('.raid-act .hb-grid') },
  { k: 'chat', sel: () => document.querySelector('body.fight-full:not(.chat-out) #chat-col'), bg: 1 },
];
const MAP_SEL = () => { const r = W()?.querySelector('.raid-boss .raid-ring'); if (r) return r; const m = W()?.querySelector('.raid-boss .mk-duo :is(.gg-map, .by-map, .hx-map, .sea-map, .mk-board)'); let e = m; while (e && e.parentElement && !e.parentElement.classList.contains('mk-duo')) e = e.parentElement; return e && e.parentElement ? e : null; };
const ZOOM = { s: 0.8, m: 1, l: 1.25 };
const MAPZ = { s: 0.8, m: 1, l: 1.15 };
let st = null, editing = false, onChange = null;

const read = () => { try { const v = JSON.parse(localStorage.getItem(KEY) || 'null'); return v && typeof v === 'object' && v.on ? v : null; } catch { return null; } };
const saveNow = () => { try { localStorage.setItem(KEY, JSON.stringify(st)); } catch { } window.dispatchEvent(new Event('yh-prefs-changed')); };
export const fightWinSaved = () => read();
export function setFightWin(v, save = true) { st = v && typeof v === 'object' && v.on ? v : null; try { if (st) localStorage.setItem(KEY, JSON.stringify(st)); else localStorage.removeItem(KEY); } catch { } if (save) window.dispatchEvent(new Event('yh-prefs-changed')); onChange?.(); }
const pcOn = () => document.body.classList.contains('fight-full') && window.matchMedia('(min-width: 1100px) and (hover: hover)').matches;
export const mapZoom = () => (st && document.body.classList.contains('fight-free') ? MAPZ[st.map] || MAPZ.m : 1);

function start() {
  const p = {};
  for (const pn of PANELS) {
    const el = pn.sel(); if (!el) continue;
    const r = el.getBoundingClientRect(); if (!r.width) continue;
    p[pn.k] = pn.map ? { auto: 1, s: 'm', bg: 0 } : { x: r.left / innerWidth, y: r.top / innerHeight, w: r.width, h: pn.k === 'chat' ? r.height : 0, s: 'm', bg: pn.bg ? 1 : 0 };
  }
  p.map = { dx: 0, dy: 0 };
  st = { on: 1, map: 'm', p };
}

function setBox(el, p, x, y, w) {
  el.classList.add('fwin');
  el.classList.toggle('fw-bg', !!p.bg);
  el.style.setProperty('--fw-z', ZOOM[p.s] || 1);
  el.style.setProperty('--fw-w', Math.round(w) + 'px');
  if (p.h) el.style.setProperty('--fw-h', Math.round(p.h) + 'px'); else el.style.removeProperty('--fw-h');
  const r = el.getBoundingClientRect();
  el.style.left = Math.round(Math.max(0, Math.min(innerWidth - Math.min(r.width || w, innerWidth), x))) + 'px';
  el.style.top = Math.round(Math.max(0, Math.min(innerHeight - 30, y))) + 'px';
}
function unplace(el) { el.classList.remove('fwin', 'fw-edit', 'fw-bg'); ['--fw-z', '--fw-w', '--fw-h'].forEach(v => el.style.removeProperty(v)); el.style.left = el.style.top = ''; el.querySelector(':scope > .fw-bar')?.remove(); }

function mapRect() { const m = W()?.querySelector('.raid-boss .mk-duo :is(.gg-map, .by-map, .hx-map, .sea-map, .mk-board), .raid-boss .raid-ring'); return m?.getBoundingClientRect(); }
function placeMap() {
  const el = MAP_SEL(); if (!el) return;
  const q = st?.p?.map;
  if (!q || !document.body.classList.contains('fight-free')) { el.style.translate = ''; el.classList.remove('fw-map', 'fw-edit'); el.querySelector(':scope > .fw-bar')?.remove(); return; }
  el.classList.add('fw-map');
  el.style.translate = `${Math.round((q.dx || 0) * innerWidth)}px ${Math.round((q.dy || 0) * innerHeight)}px`;
  let b = el.querySelector(':scope > .fw-bar');
  if (!editing) { b?.remove(); el.classList.remove('fw-edit'); return; }
  el.classList.add('fw-edit');
  if (!b) {
    b = document.createElement('div'); b.className = 'fw-bar fw-mapbar'; el.prepend(b);
    b.addEventListener('pointerdown', e => {
      if (e.target.closest('button')) return;
      e.preventDefault(); b.setPointerCapture(e.pointerId);
      const x0 = e.clientX, y0 = e.clientY, sx = (q.dx || 0) * innerWidth, sy = (q.dy || 0) * innerHeight;
      const move = ev => { el.style.translate = `${Math.round(sx + ev.clientX - x0)}px ${Math.round(sy + ev.clientY - y0)}px`; fightWinAfter(); };
      const up = ev => { b.removeEventListener('pointermove', move); b.removeEventListener('pointerup', up); q.dx = (sx + ev.clientX - x0) / innerWidth; q.dy = (sy + ev.clientY - y0) / innerHeight; saveNow(); onChange?.(); };
      b.addEventListener('pointermove', move); b.addEventListener('pointerup', up);
    });
    b.addEventListener('click', e => { const t = e.target.closest('[data-fwmz], [data-fwmc]'); if (!t) return; if (t.dataset.fwmz) st.map = t.dataset.fwmz; else { q.dx = 0; q.dy = 0; } saveNow(); onChange?.(); });
  }
  b.innerHTML = `<span class="fw-name">${icon('updown', 12)} ${esc(FIGHT_WIN.names.map)}</span><span class="fw-size"><button type="button" data-fwmc>${esc(FIGHT_WIN.center)}</button>${['s', 'm', 'l'].map(s => `<button type="button" class="${(st.map || 'm') === s ? 'on' : ''}" data-fwmz="${s}">${esc(FIGHT_WIN.sizes[s])}</button>`).join('')}</span>`;
}
function placeAll() {
  for (const pn of PANELS) {
    const el = pn.sel(); if (!el) continue;
    const p = st.p[pn.k]; if (!p) { unplace(el); continue; }
    if (p.auto) continue;
    setBox(el, p, p.x * innerWidth, p.y * innerHeight, p.w);
  }
}
export function fightWinAfter() {
  if (!st || !document.body.classList.contains('fight-free')) return;
  const m = mapRect(); if (!m?.width) return;
  const auto = PANELS.filter(pn => pn.map && st.p[pn.k]?.auto).map(pn => [pn, pn.sel()]).filter(([, e]) => e);
  const w = Math.max(m.width, 420), left = m.left + m.width / 2 - w / 2;
  let y = m.top - 6;
  for (const [pn, el] of auto.sort((a, b) => b[0].map - a[0].map)) {
    const p = st.p[pn.k], z = ZOOM[p.s] || 1;
    setBox(el, p, left, 0, w / z);
    const h = el.getBoundingClientRect().height;
    y -= h; el.style.top = Math.round(Math.max(0, y)) + 'px'; y -= 4;
  }
}
export function mapRoom() {
  if (!st || !document.body.classList.contains('fight-free')) return 0;
  return PANELS.filter(pn => pn.map && st.p[pn.k]?.auto).reduce((a, pn) => { const e = pn.sel(); return a + (e ? e.getBoundingClientRect().height + 4 : 0); }, 6);
}

function others(me) { return PANELS.map(pn => pn.sel()).filter(e => e && e !== me && e.classList.contains('fwin')).map(e => e.getBoundingClientRect()); }
function snap(el, x, y) {
  const r = el.getBoundingClientRect(), w = r.width, h = r.height, xs = [0, innerWidth], ys = [0, innerHeight];
  const m = mapRect(); if (m) { xs.push(m.left, m.right); ys.push(m.top, m.bottom); }
  for (const o of others(el)) { xs.push(o.left, o.right); ys.push(o.top, o.bottom); }
  let bx = x, by = y, dx = SNAP + 1, dy = SNAP + 1;
  for (const v of xs) for (const c of [x, x + w]) { const d = Math.abs(c - v); if (d < dx) { dx = d; bx = x + (v - c); } }
  for (const v of ys) for (const c of [y, y + h]) { const d = Math.abs(c - v); if (d < dy) { dy = d; by = y + (v - c); } }
  return [dx <= SNAP ? bx : x, dy <= SNAP ? by : y];
}

function bar(pn, el) {
  let b = el.querySelector(':scope > .fw-bar');
  if (!editing) { b?.remove(); el.classList.remove('fw-edit'); return; }
  el.classList.add('fw-edit');
  const p = st.p[pn.k];
  if (!b) {
    b = document.createElement('div'); b.className = 'fw-bar';
    el.prepend(b);
    b.addEventListener('pointerdown', e => {
      if (e.target.closest('button')) return;
      e.preventDefault(); b.setPointerCapture(e.pointerId);
      const r = el.getBoundingClientRect(), ox = e.clientX - r.left, oy = e.clientY - r.top, q = st.p[pn.k];
      if (q.auto) { delete q.auto; q.w = r.width / (ZOOM[q.s] || 1); q.h = 0; }
      const move = ev => { const [x, y] = snap(el, ev.clientX - ox, ev.clientY - oy); el.style.left = Math.round(x) + 'px'; el.style.top = Math.round(y) + 'px'; };
      const up = () => {
        b.removeEventListener('pointermove', move); b.removeEventListener('pointerup', up);
        const z = el.getBoundingClientRect(); q.x = z.left / innerWidth; q.y = z.top / innerHeight; saveNow(); onChange?.();
      };
      b.addEventListener('pointermove', move); b.addEventListener('pointerup', up);
    });
    b.addEventListener('click', e => {
      const t = e.target.closest('[data-fws], [data-fwbg], [data-fwmap]'); if (!t) return;
      const q = st.p[pn.k];
      if (t.dataset.fws) q.s = t.dataset.fws;
      else if (t.dataset.fwbg != null) q.bg = q.bg ? 0 : 1;
      else if (t.dataset.fwmap != null) { q.auto = 1; delete q.x; delete q.y; }
      saveNow(); onChange?.();
    });
  }
  const pin = pn.map ? `<button type="button" class="${p.auto ? 'on' : ''}" data-fwmap title="${esc(FIGHT_WIN.mapTip)}">${esc(FIGHT_WIN.onMap)}</button>` : '';
  b.innerHTML = `<span class="fw-name">${icon('updown', 12)} ${esc(FIGHT_WIN.names[pn.k] || pn.k)}</span><span class="fw-size">${pin}<button type="button" class="${p.bg ? 'on' : ''}" data-fwbg>${esc(FIGHT_WIN.bg)}</button>${['s', 'm', 'l'].map(s => `<button type="button" class="${p.s === s ? 'on' : ''}" data-fws="${s}">${esc(FIGHT_WIN.sizes[s])}</button>`).join('')}</span>`;
}

function tools() {
  let t = document.querySelector('.fw-tools');
  if (!pcOn() || !W()) { t?.remove(); return; }
  if (!t) {
    t = document.createElement('div'); t.className = 'fw-tools';
    t.addEventListener('click', e => {
      const b = e.target.closest('[data-fwa]'); if (!b) return;
      const a = b.dataset.fwa;
      if (a === 'edit') { if (!st) start(); editing = true; saveNow(); }
      else if (a === 'done') editing = false;
      else if (a === 'reset') { editing = false; st = null; try { localStorage.removeItem(KEY); } catch { } window.dispatchEvent(new Event('yh-prefs-changed')); }
      else if (a === 'map') { st.map = b.dataset.v; saveNow(); }
      onChange?.();
    });
  }
  const ha = document.querySelector('.view-host > .view-head .head-actions');
  if (!editing && ha) { if (t.parentElement !== ha) ha.prepend(t); } else if (t.parentElement !== document.body) document.body.appendChild(t);
  t.classList.toggle('on', editing);
  t.innerHTML = editing
    ? `<span class="fw-hint">${esc(FIGHT_WIN.hint)}</span><button type="button" class="btn small ghost" data-fwa="reset">${icon('refresh', 13)}<span>${esc(FIGHT_WIN.reset)}</span></button><button type="button" class="btn small primary" data-fwa="done">${icon('pin', 13)}<span>${esc(FIGHT_WIN.done)}</span></button>`
    : `<button type="button" class="btn small ghost fw-open" data-fwa="edit" title="${esc(FIGHT_WIN.tip)}" aria-label="${esc(FIGHT_WIN.edit)}">${icon('gear', 13)}<span>${esc(FIGHT_WIN.edit)}</span></button>`;
}

function gear() {
  const g = W()?.querySelector('.raid-act .hb-gear'), b = W()?.querySelector('.raid-act .hb-grid.fwin');
  if (!g) return;
  if (!b) { g.style.position = g.style.left = g.style.top = ''; return; }
  const r = b.getBoundingClientRect();
  g.style.position = 'fixed'; g.style.left = Math.round(r.right + 4) + 'px'; g.style.top = Math.round(r.top) + 'px';
}

export function fightWin(change) {
  onChange = change;
  if (st === null) st = read();
  const on = pcOn() && !!W();
  tools();
  document.body.classList.toggle('fight-free', on && !!st);
  document.body.classList.toggle('fight-free-edit', on && !!st && editing);
  if (!on || !st) { PANELS.forEach(pn => { const el = pn.sel(); if (el) unplace(el); }); placeMap(); gear(); return false; }
  placeAll(); placeMap();
  for (const pn of PANELS) { const el = pn.sel(); if (el && st.p[pn.k]) bar(pn, el); }
  return true;
}
export function fightWinLate() { if (!st || !document.body.classList.contains('fight-free')) return; fightWinAfter(); gear(); }
export function unFightWin() {
  editing = false;
  document.querySelector('.fw-tools')?.remove();
  document.body.classList.remove('fight-free', 'fight-free-edit');
  document.querySelectorAll('.fwin').forEach(unplace);
  placeMap();
  gear();
}
export function mapFloor() {
  if (!st || !document.body.classList.contains('fight-free')) return 0;
  const cx = innerWidth / 2; let lim = innerHeight;
  for (const pn of PANELS) {
    if (pn.map) continue;
    const el = pn.sel(); if (!el?.classList.contains('fwin')) continue;
    const r = el.getBoundingClientRect();
    if (r.left < cx && r.right > cx && r.top > innerHeight / 2) lim = Math.min(lim, r.top - 6);
  }
  return lim;
}
const DEF = () => ({ on: 1, map: 'm', p: {
  hp: { auto: 1, s: 'm', bg: 0 }, band: { auto: 1, s: 'm', bg: 0 },
  party: { x: 0.008, y: 0.06, w: 300, h: 0, s: 'm', bg: 0 }, meter: { x: 0.008, y: 0.25, w: 300, h: 0, s: 'm', bg: 1 },
  vit: { x: 0.21, y: 0.78, w: 890, h: 0, s: 'm', bg: 0 }, bar: { x: 0.21, y: 0.815, w: 890, h: 0, s: 'm', bg: 0 },
  chat: { x: 0.78, y: 0.06, w: 340, h: Math.round(innerHeight * 0.92), s: 'm', bg: 1 }, map: { dx: 0, dy: 0 },
} });
const PREV_H = { party: 140, meter: 150, vit: 24, bar: 150, hp: 22, band: 90 };
export function fwPrevHtml() {
  return `<p class="muted small">${esc(FIGHT_WIN.prevHelp)}</p><div class="fwp-wrap"><div class="fwp" id="fwp"></div></div>
    <div class="row-btns"><button class="btn small ghost" type="button" data-fwp-reset>${icon('refresh', 13)}<span>${esc(FIGHT_WIN.reset)}</span></button></div>`;
}
export function bindFwPrev(box) {
  const area = box.querySelector('#fwp'); if (!area) return;
  let cur = st || read();
  const draw = () => {
    const v = cur || DEF(), k = area.clientWidth / innerWidth;
    area.style.height = Math.round(innerHeight * k) + 'px';
    const mz = MAPZ[v.map] || 1, ms = Math.min(innerHeight * 0.62, innerWidth * 0.36) * mz, mq = v.p.map || { dx: 0, dy: 0 };
    const mx = innerWidth / 2 - ms / 2 + (mq.dx || 0) * innerWidth, my = innerHeight * 0.27 + (mq.dy || 0) * innerHeight;
    const blk = (key, x, y, w, h, cls = '') => {
      const p = v.p[key] || {};
      const tools = key === 'map'
        ? `<button type="button" data-pmc>${esc(FIGHT_WIN.center)}</button>${['s', 'm', 'l'].map(s => `<button type="button" class="${v.map === s ? 'on' : ''}" data-pmz="${s}">${esc(FIGHT_WIN.sizes[s])}</button>`).join('')}`
        : `${PANELS.find(x => x.k === key)?.map ? `<button type="button" class="${p.auto ? 'on' : ''}" data-pauto>${esc(FIGHT_WIN.onMap)}</button>` : ''}<button type="button" class="${p.bg ? 'on' : ''}" data-pbg>${esc(FIGHT_WIN.bg)}</button>${['s', 'm', 'l'].map(s => `<button type="button" class="${p.s === s ? 'on' : ''}" data-ps="${s}">${esc(FIGHT_WIN.sizes[s])}</button>`).join('')}`;
      return `<div class="fwp-b fwp-${key} ${cls} ${p.bg ? 'bg' : ''}" data-pk="${key}" style="left:${Math.round(x * k)}px;top:${Math.round(y * k)}px;width:${Math.round(w * k)}px;height:${Math.max(14, Math.round(h * k))}px"><b>${esc(FIGHT_WIN.names[key])}</b><span class="fwp-t">${tools}</span></div>`;
    };
    let html = blk('map', mx, my, ms, ms, 'map');
    let y = my - 6;
    for (const key of ['band', 'hp']) {
      const p = v.p[key]; if (!p) continue;
      const z = ZOOM[p.s] || 1, h = PREV_H[key] * z;
      if (p.auto) { y -= h; html += blk(key, mx + ms / 2 - Math.max(ms, 420) / 2, y, Math.max(ms, 420), h); y -= 4; }
      else html += blk(key, p.x * innerWidth, p.y * innerHeight, (p.w || 420) * z, h);
    }
    for (const key of ['party', 'meter', 'vit', 'bar', 'chat']) {
      const p = v.p[key]; if (!p) continue;
      const z = ZOOM[p.s] || 1;
      html += blk(key, p.x * innerWidth, p.y * innerHeight, p.w * z, (p.h || PREV_H[key]) * z);
    }
    area.innerHTML = html;
  };
  const commit = () => { setFightWin(cur); };
  const own = () => { if (!cur) cur = DEF(); return cur; };
  area.addEventListener('click', e => {
    const b = e.target.closest('.fwp-b'); if (!b || !e.target.closest('button')) return;
    const v = own(), key = b.dataset.pk, p = v.p[key], t = e.target.closest('button');
    if (t.dataset.pmz) v.map = t.dataset.pmz; else if (t.dataset.pmc != null) { p.dx = 0; p.dy = 0; }
    else if (t.dataset.ps) p.s = t.dataset.ps; else if (t.dataset.pbg != null) p.bg = p.bg ? 0 : 1;
    else if (t.dataset.pauto != null) { p.auto = 1; delete p.x; delete p.y; }
    commit(); draw();
  });
  area.addEventListener('pointerdown', e => {
    const b = e.target.closest('.fwp-b'); if (!b || e.target.closest('button')) return;
    e.preventDefault(); b.setPointerCapture(e.pointerId);
    const v = own(), key = b.dataset.pk, p = v.p[key], k = area.clientWidth / innerWidth;
    const x0 = e.clientX, y0 = e.clientY, l0 = b.offsetLeft, t0 = b.offsetTop;
    const move = ev => { b.style.left = (l0 + ev.clientX - x0) + 'px'; b.style.top = (t0 + ev.clientY - y0) + 'px'; };
    const up = ev => {
      b.removeEventListener('pointermove', move); b.removeEventListener('pointerup', up);
      const dx = (ev.clientX - x0) / k, dy = (ev.clientY - y0) / k;
      if (key === 'map') { p.dx = (p.dx || 0) + dx / innerWidth; p.dy = (p.dy || 0) + dy / innerHeight; }
      else {
        if (p.auto) { delete p.auto; p.w = b.offsetWidth / k / (ZOOM[p.s] || 1); }
        p.x = (l0 / k + dx) / innerWidth; p.y = (t0 / k + dy) / innerHeight;
      }
      commit(); draw();
    };
    b.addEventListener('pointermove', move); b.addEventListener('pointerup', up);
  });
  box.querySelector('[data-fwp-reset]')?.addEventListener('click', () => { cur = null; setFightWin(null); draw(); });
  let lastW = 0;
  const ro = new ResizeObserver(() => { if (!area.isConnected) { ro.disconnect(); return; } if (area.clientWidth && area.clientWidth !== lastW) { lastW = area.clientWidth; draw(); } });
  ro.observe(area);
}
