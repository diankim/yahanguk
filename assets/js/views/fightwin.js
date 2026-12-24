import { icon, esc } from '../core.js';
import { FIGHT_WIN } from '../rules.js';

const KEY = 'yh-fight-win';
const SNAP = 10;
const W = () => document.querySelector('.raid-wrap.playing.gw-wrap, .raid-wrap.playing:not(.pf-wrap)');
const PANELS = [
  { k: 'time', sel: () => W()?.querySelector('.raid-boss .raid-time'), map: 0.5 },
  { k: 'hp', sel: () => W()?.querySelector('.raid-boss .raid-hp'), map: 1 },
  { k: 'band', sel: () => W()?.querySelector('.raid-boss .gw-side, .raid-boss #raid-says'), map: 2 },
  { k: 'party', sel: () => W()?.querySelector('.raid-members') },
  { k: 'meter', sel: () => W()?.querySelector('.hud-meter'), bg: 1 },
  { k: 'vit', sel: () => W()?.querySelector('.raid-act .raid-me') },
  { k: 'bar', sel: () => W()?.querySelector('.raid-act .hb-grid') },
  { k: 'chat', sel: () => document.querySelector('body.fight-full:not(.chat-out) #chat-col'), bg: 1 },
  { k: 'myfx', sel: () => W()?.querySelector('.raid-act .raid-me .raid-mine'), sub: 1 },
  { k: 'bossfx', sel: () => W()?.querySelector('.raid-boss .raid-bfx'), sub: 1 },
  { k: 'out', sel: () => W()?.querySelector('.raid-act #raid-out'), sub: 1 },

];
const GHOST = { time: 1, out: 1, myfx: 1, bossfx: 1 };
const ghosts = {};
const GHOST_AT = { x: 0.40, y: 0.09, w: 300, h: 0 };
function ghostEl(k) {
  let g = ghosts[k];
  if (g && g.isConnected) return g;
  g = ghosts[k] = document.createElement('div'); g.className = 'fw-ghost fw-g-' + k; g.dataset.gk = k;
  g.innerHTML = `<span class="fw-gtag">${esc(FIGHT_WIN.ghost)}</span>${FIGHT_WIN.ghostBody[k] || esc(FIGHT_WIN.names[k])}`;
  (W() || document.body).appendChild(g); return g;
}
function dropGhosts() { for (const k in ghosts) { ghosts[k]?.remove(); delete ghosts[k]; } }
const EMPTY = { myfx: e => !e.querySelector('.rm-fx > *'), bossfx: e => !e.children.length };
for (const pn of PANELS) if (GHOST[pn.k]) { const s0 = pn.sel; pn.sel = () => { const e = s0(); if (e && (e.getClientRects().length || e.classList.contains('fwin')) && !(editing && EMPTY[pn.k]?.(e))) { ghosts[pn.k]?.remove(); return e; } return editing ? ghostEl(pn.k) : null; }; }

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
    p[pn.k] = pn.map ? { auto: 1, s: 'm', bg: 0 } : { x: r.left / innerWidth, y: r.top / innerHeight, w: pn.k === 'out' ? Math.min(r.width, 520) : pn.sub ? Math.max(r.width, 200) : r.width, h: pn.k === 'chat' ? r.height : 0, s: 'm', bg: pn.bg ? 1 : 0 };
  }
  p.map = { dx: 0, dy: 0 };
  st = { on: 1, map: 'm', p };
}

function ancZ(el) { const a = el.parentElement?.closest('.fwin'); if (!a) return null; const z = parseFloat(a.style.getPropertyValue('--fw-z')) || 1; return z === 1 ? null : [a, z]; }
function setPos(el, x, y) {
  const az = ancZ(el);
  if (az) { const r = az[0].getBoundingClientRect(); el.style.left = Math.round((x - r.left) / az[1]) + 'px'; el.style.top = Math.round((y - r.top) / az[1]) + 'px'; }
  else { el.style.left = Math.round(x) + 'px'; el.style.top = Math.round(y) + 'px'; }
}
function setBox(el, p, x, y, w) {
  el.classList.add('fwin');
  el.classList.toggle('fw-bg', !!p.bg);
  el.style.setProperty('--fw-z', ZOOM[p.s] || 1);
  el.style.setProperty('--fw-tf', (ZOOM[p.s] || 1) === 1 ? 'none' : `scale(${ZOOM[p.s]})`);
  el.classList.toggle('fw-col', p.col === 'v');
  const nw = Math.min(p.n && p.n !== 8 ? w * p.n / 8 : w, (innerWidth - 16) / (ZOOM[p.s] || 1));
  if (p.n) el.style.setProperty('--hb-n', p.n); else el.style.removeProperty('--hb-n');
  el.style.setProperty('--fw-w', Math.round(p.col === 'v' ? Math.min(nw, COL_W) : nw) + 'px');
  if (p.h) el.style.setProperty('--fw-h', Math.round(p.h) + 'px'); else el.style.removeProperty('--fw-h');
  setPos(el, Math.max(0, x), Math.max(0, y));
  const r = el.getBoundingClientRect();
  setPos(el, Math.max(0, Math.min(innerWidth - Math.min(r.width || w, innerWidth), x)), Math.max(editing ? 34 : 0, Math.min(innerHeight - Math.min(r.height || 30, innerHeight), y)));
}
let zTop = 50, pinned = null, toolPos = null;
const hMax = {};
function pinW(k) { pinned = k; document.querySelectorAll('.fw-pin').forEach(x => x.classList.remove('fw-pin')); const el = k === 'map' ? MAP_SEL() : PANELS.find(x => x.k === k)?.sel(); if (el) { el.classList.add('fw-pin'); el.style.zIndex = String(++zTop); } }
const COL_W = 260;
const COLS = k => k === 'vit';
function unplace(el) { el.classList.remove('fwin', 'fw-edit', 'fw-bg', 'fw-col'); ['--fw-z', '--fw-tf', '--fw-w', '--fw-h', '--hb-n'].forEach(v => el.style.removeProperty(v)); el.style.left = el.style.top = ''; el.querySelector(':scope > .fw-bar')?.remove(); }

function mapRect() { const m = W()?.querySelector('.raid-boss .mk-duo :is(.gg-map, .by-map, .hx-map, .sea-map, .mk-board), .raid-boss .raid-ring .rr-svg'); return m?.getBoundingClientRect(); }
function placeMap() {
  const el = MAP_SEL(); if (!el) return;
  const q = st?.p?.map;
  if (!q || !document.body.classList.contains('fight-free')) { el.style.translate = ''; el.style.removeProperty('--ring-w'); el.classList.remove('fw-map', 'fw-edit'); el.querySelector(':scope > .fw-bar')?.remove(); return; }
  el.classList.add('fw-map');
  if (el.classList.contains('raid-ring')) {
    const ty = (q.dy || 0) * innerHeight, top = el.getBoundingClientRect().top - (parseFloat(el.style.translate?.split(' ')[1]) || 0), floor = mapFloor();
    const room = floor ? floor - top - 8 : innerHeight;
    el.style.setProperty('--ring-w', Math.round(Math.max(200, Math.min(innerHeight * 0.55, innerWidth * 0.34, room) * (MAPZ[st.map] || 1))) + 'px');
  }
  el.style.translate = `${Math.round((q.dx || 0) * innerWidth)}px ${Math.round((q.dy || 0) * innerHeight)}px`;
  let b = el.querySelector(':scope > .fw-bar');
  if (!editing) { b?.remove(); el.classList.remove('fw-edit'); return; }
  el.classList.add('fw-edit');
  el.classList.toggle('fw-pin', pinned === 'map'); if (pinned === 'map') el.style.zIndex = String(zTop); else el.style.zIndex = '';
  if (!el._fwd) {
    el._fwd = 1;
    el.addEventListener('click', e => { if (editing && el.classList.contains('fw-edit') && !e.target.closest('.fw-bar button')) { e.preventDefault(); e.stopPropagation(); } }, true);
    el.addEventListener('pointerdown', e => {
      if (!editing || !el.classList.contains('fw-edit') || e.target.closest('.fw-bar button')) return;
      const q = st.p.map; if (!q) return;
      e.preventDefault(); e.stopPropagation(); if (pinned !== 'map') { pinW('map'); tools(); } el.setPointerCapture(e.pointerId);
      const x0 = e.clientX, y0 = e.clientY, sx = (q.dx || 0) * innerWidth, sy = (q.dy || 0) * innerHeight;
      const move = ev => { el.style.translate = `${Math.round(sx + ev.clientX - x0)}px ${Math.round(sy + ev.clientY - y0)}px`; fightWinAfter(); };
      const up = ev => { el.removeEventListener('pointermove', move); el.removeEventListener('pointerup', up); q.dx = (sx + ev.clientX - x0) / innerWidth; q.dy = (sy + ev.clientY - y0) / innerHeight; saveNow(); onChange?.(); };
      el.addEventListener('pointermove', move); el.addEventListener('pointerup', up);
    }, true);
  }
  if (!b) {
    b = document.createElement('div'); b.className = 'fw-bar fw-mapbar'; el.prepend(b);
    b.addEventListener('click', e => { const t = e.target.closest('[data-fwmz], [data-fwmc]'); if (!t) return; if (t.dataset.fwmz) st.map = t.dataset.fwmz; else { q.dx = 0; q.dy = 0; } saveNow(); onChange?.(); });
  }
  b.innerHTML = `<span class="fw-name">${icon('updown', 12)} ${esc(FIGHT_WIN.names.map)}</span><span class="fw-size"><button type="button" data-fwmc>${esc(FIGHT_WIN.center)}</button>${['s', 'm', 'l'].map(s => `<button type="button" class="${(st.map || 'm') === s ? 'on' : ''}" data-fwmz="${s}">${esc(FIGHT_WIN.sizes[s])}</button>`).join('')}</span>`;
}
function placeAll() {
  for (const pn of PANELS) {
    const el = pn.sel(); if (!el) continue;
    let p = st.p[pn.k];
    if (!p && pn.map) p = st.p[pn.k] = { auto: 1, s: 'm', bg: 0 };
    if (!p && pn.sub && editing && el.classList.contains('fw-ghost')) { const d = DEF().p[pn.k]; if (d) p = st.p[pn.k] = { ...d }; }
    if (!p && pn.sub && editing) { const r = el.getBoundingClientRect(); if (r.width) { const w = pn.k === 'out' ? Math.min(r.width, 520) : Math.max(r.width, 200); p = st.p[pn.k] = { x: Math.min(r.left, innerWidth - w - 8) / innerWidth, y: r.top / innerHeight, w, h: 0, s: 'm', bg: pn.k === 'out' ? 1 : 0 }; } }
    if (!p) { unplace(el); continue; }
    if (p.auto && el.classList.contains('fw-ghost')) { const d = { ...GHOST_AT, s: p.s || 'm', bg: p.bg || 0 }; setBox(el, d, d.x * innerWidth, d.y * innerHeight, d.w); continue; }
    if (p.auto) continue;
    setBox(el, p, p.x * innerWidth, p.y * innerHeight, p.w);
  }
}
export function fightWinAfter() {
  if (!st || !document.body.classList.contains('fight-free')) return;
  const m = mapRect(); if (!m?.width) return;
  const auto = PANELS.filter(pn => pn.map && st.p[pn.k]?.auto).map(pn => [pn, pn.sel()]).filter(([, e]) => e && !e.classList.contains('fw-ghost'));
  const w = Math.max(m.width, 420), left = m.left + m.width / 2 - w / 2;
  let y = m.top - 6;
  for (const [pn, el] of auto.sort((a, b) => b[0].map - a[0].map)) {
    const p = st.p[pn.k], z = ZOOM[p.s] || 1;
    setBox(el, p, left, 0, w / z);
    const hk = pn.k + ':' + (p.s || 'm') + ':' + Math.round(w) + ':' + innerHeight, h0 = el.getBoundingClientRect().height;
    const h = hMax[hk] = Math.max(hMax[hk] || 0, h0);
    y -= h; setPos(el, left, Math.max(0, y)); y -= 4;
  }
}
export function mapRoom() {
  if (!st || !document.body.classList.contains('fight-free')) return 0;
  return PANELS.filter(pn => pn.map && st.p[pn.k]?.auto).reduce((a, pn) => { const e = pn.sel(); if (!e || e.classList.contains('fw-ghost')) return a; const c = Object.keys(hMax).filter(k => k.startsWith(pn.k + ':' + (st.p[pn.k].s || 'm') + ':') && k.endsWith(':' + innerHeight)).reduce((m, k) => Math.max(m, hMax[k]), 0); return a + Math.max(c, e.getBoundingClientRect().height) + 4; }, 6);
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
  if (pn.k === 'myfx' || pn.k === 'bossfx') el.dataset.fwempty = FIGHT_WIN.names[pn.k] + ' · ' + FIGHT_WIN.ghost;
  el.classList.toggle('fw-pin', pinned === pn.k);
  const p = st.p[pn.k];
  if (!b) {
    b = document.createElement('div'); b.className = 'fw-bar';
    el.prepend(b);
    b.addEventListener('click', e => {
      const t = e.target.closest('[data-fws], [data-fwbg], [data-fwmap], [data-fwcol], [data-fwn]'); if (!t) return;
      const q = st.p[pn.k];
      if (t.dataset.fws) q.s = t.dataset.fws;
      else if (t.dataset.fwbg != null) q.bg = q.bg ? 0 : 1;
      else if (t.dataset.fwcol) q.col = t.dataset.fwcol;
      else if (t.dataset.fwn) q.n = +t.dataset.fwn;
      else if (t.dataset.fwmap != null) { q.auto = 1; delete q.x; delete q.y; }
      saveNow(); onChange?.();
    });
  }
  if (!el._fwd) {
    el._fwd = 1;
    el.addEventListener('click', e => { if (editing && el.classList.contains('fw-edit') && !e.target.closest('.fw-bar button')) { e.preventDefault(); e.stopPropagation(); } }, true);
    el.addEventListener('pointerdown', e => {
      if (!editing || !el.classList.contains('fw-edit') || e.target.closest('.fw-bar button')) return;
      if (e.target.closest('.fwin, .fw-map') !== el) return;
      const k = PANELS.find(x => x.sel() === el)?.k; if (!k) return;
      e.preventDefault(); e.stopPropagation(); if (pinned !== k) { pinW(k); tools(); } el.setPointerCapture(e.pointerId);
      const r = el.getBoundingClientRect(), ox = e.clientX - r.left, oy = e.clientY - r.top, q = st.p[k];
      if (q.auto) { delete q.auto; q.w = r.width / (ZOOM[q.s] || 1); q.h = 0; }
      const move = ev => { const [x, y] = snap(el, ev.clientX - ox, ev.clientY - oy); setPos(el, x, y); };
      const up = () => {
        el.removeEventListener('pointermove', move); el.removeEventListener('pointerup', up);
        const z = el.getBoundingClientRect(); q.x = z.left / innerWidth; q.y = z.top / innerHeight; saveNow(); onChange?.();
      };
      el.addEventListener('pointermove', move); el.addEventListener('pointerup', up);
    }, true);
  }
  const pin = pn.map ? `<button type="button" class="${p.auto ? 'on' : ''}" data-fwmap title="${esc(FIGHT_WIN.mapTip)}">${esc(FIGHT_WIN.onMap)}</button>` : '';
  const nb = pn.k === 'bar' ? [16, 8, 4].map(n => `<button type="button" class="${(p.n || 8) === n ? 'on' : ''}" data-fwn="${n}">${esc(FIGHT_WIN.cells(n))}</button>`).join('') : '';
  const col = COLS(pn.k) ? ['h', 'v'].map(c => `<button type="button" class="${(p.col || 'h') === c ? 'on' : ''}" data-fwcol="${c}">${esc(FIGHT_WIN.cols[c])}</button>`).join('') : '';
  b.innerHTML = `<span class="fw-name">${icon('updown', 12)} ${esc(FIGHT_WIN.names[pn.k] || pn.k)}</span><span class="fw-size">${nb}${col}${pin}<button type="button" class="${p.bg ? 'on' : ''}" data-fwbg>${esc(FIGHT_WIN.bg)}</button>${['s', 'm', 'l'].map(s => `<button type="button" class="${p.s === s ? 'on' : ''}" data-fws="${s}">${esc(FIGHT_WIN.sizes[s])}</button>`).join('')}</span>`;
}

function tools() {
  let t = document.querySelector('.fw-tools');
  if (!pcOn() || !W()) { t?.remove(); return; }
  if (!t) {
    t = document.createElement('div'); t.className = 'fw-tools';
    t.addEventListener('pointerdown', e => {
      if (!editing || e.target.closest('button, select, .fw-q')) return;
      e.preventDefault(); t.setPointerCapture(e.pointerId);
      const r = t.getBoundingClientRect(), ox = e.clientX - r.left, oy = e.clientY - r.top;
      const move = ev => { toolPos = [Math.max(0, Math.min(innerWidth - r.width, ev.clientX - ox)), Math.max(0, Math.min(innerHeight - r.height, ev.clientY - oy))]; t.style.left = toolPos[0] + 'px'; t.style.top = toolPos[1] + 'px'; t.style.transform = 'none'; };
      const up = () => { t.removeEventListener('pointermove', move); t.removeEventListener('pointerup', up); };
      t.addEventListener('pointermove', move); t.addEventListener('pointerup', up);
    });
    t.addEventListener('change', e => { const v = e.target.closest('[data-fwsel]')?.value; if (v) { pinW(v); tools(); } });
    t.addEventListener('click', e => {
      const pk = e.target.closest('[data-fwpick]');
      if (pk) { pinW(pk.dataset.fwpick); tools(); return; }
      const b = e.target.closest('[data-fwa]'); if (!b) return;
      const a = b.dataset.fwa;
      if (a === 'one') { const d = DEF().p[pinned]; if (d && st?.p) { st.p[pinned] = { ...d, s: st.p[pinned]?.s || d.s }; saveNow(); } onChange?.(); return; }
      if (a === 'edit') { if (!st) start(); editing = true; saveNow(); }
      else if (a === 'done') { editing = false; pinned = null; dropGhosts(); const cb = doneCb; doneCb = null; if (cb) { saveNow(); cb(); return; } }
      else if (a === 'reset') { editing = false; dropGhosts(); st = null; try { localStorage.removeItem(KEY); } catch { } window.dispatchEvent(new Event('yh-prefs-changed')); }
      else if (a === 'map') { st.map = b.dataset.v; saveNow(); }
      onChange?.();
    });
  }
  const ha = document.querySelector('.view-host > .view-head .head-actions');
  if (!editing && ha) { if (t.parentElement !== ha) ha.prepend(t); } else if (t.parentElement !== document.body) document.body.appendChild(t);
  t.classList.toggle('on', editing);
  if (editing && toolPos) { t.style.left = toolPos[0] + 'px'; t.style.top = toolPos[1] + 'px'; t.style.transform = 'none'; } else { t.style.left = t.style.top = t.style.transform = ''; }
  t.innerHTML = editing
    ? `<span class="fw-grip" title="${esc(FIGHT_WIN.grip)}">${icon('updown', 13)}<b>${esc(FIGHT_WIN.editing)}</b></span><i class="fw-q" data-tip="${esc(FIGHT_WIN.hint)}">?</i><select class="fw-sel" data-fwsel aria-label="${esc(FIGHT_WIN.pick)}"><option value="">${esc(FIGHT_WIN.pick)}</option>${(MAP_SEL() ? [['map', FIGHT_WIN.names.map]] : []).concat(PANELS.filter(pn => pn.sel()).map(pn => [pn.k, FIGHT_WIN.names[pn.k]])).map(([k, n]) => `<option value="${k}" ${pinned === k ? 'selected' : ''}>${esc(n)}</option>`).join('')}</select>${pinned && pinned !== 'map' ? `<button type="button" class="btn small ghost" data-fwa="one">${esc(FIGHT_WIN.one)}</button>` : ''}<button type="button" class="btn small ghost" data-fwa="reset" title="${esc(FIGHT_WIN.reset)}">${icon('refresh', 13)}</button><button type="button" class="btn small primary" data-fwa="done">${icon('pin', 13)}<span>${esc(FIGHT_WIN.done)}</span></button>`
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
  editing = false; dropGhosts();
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
  myfx: { x: 0.21, y: 0.74, w: 300, h: 0, s: 'm', bg: 0 }, bossfx: { x: 0.63, y: 0.12, w: 220, h: 0, s: 'm', bg: 0 }, out: { x: 0.64, y: 0.62, w: 340, h: 0, s: 'm', bg: 1 },
} });
let doneCb = null;
export function fightWinEdit(cb) { if (!st) start(); editing = true; doneCb = cb || null; saveNow(); onChange?.(); }
