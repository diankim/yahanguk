import { icon, esc } from '../core.js';
import { FIGHT_WIN } from '../rules.js';

const KEY = 'yh-fight-win';
const SNAP = 10;
const W = () => document.querySelector('.raid-wrap.playing');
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
    const hk = pn.k + ':' + (p.s || 'm') + ':' + Math.round(w) + ':' + innerHeight, h0 = el.getBoundingClientRect().height;
    const h = hMax[hk] = Math.max(hMax[hk] || 0, h0);
    y -= h; setPos(el, left, Math.max(0, y)); y -= 4;
  }
}
export function mapRoom() {
  if (!st || !document.body.classList.contains('fight-free')) return 0;
  return PANELS.filter(pn => pn.map && st.p[pn.k]?.auto).reduce((a, pn) => { const e = pn.sel(); if (!e) return a; const c = Object.keys(hMax).filter(k => k.startsWith(pn.k + ':' + (st.p[pn.k].s || 'm') + ':') && k.endsWith(':' + innerHeight)).reduce((m, k) => Math.max(m, hMax[k]), 0); return a + Math.max(c, e.getBoundingClientRect().height) + 4; }, 6);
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
      if (!editing || e.target.closest('button')) return;
      e.preventDefault(); t.setPointerCapture(e.pointerId);
      const r = t.getBoundingClientRect(), ox = e.clientX - r.left, oy = e.clientY - r.top;
      const move = ev => { toolPos = [Math.max(0, Math.min(innerWidth - r.width, ev.clientX - ox)), Math.max(0, Math.min(innerHeight - r.height, ev.clientY - oy))]; t.style.left = toolPos[0] + 'px'; t.style.top = toolPos[1] + 'px'; t.style.transform = 'none'; };
      const up = () => { t.removeEventListener('pointermove', move); t.removeEventListener('pointerup', up); };
      t.addEventListener('pointermove', move); t.addEventListener('pointerup', up);
    });
    t.addEventListener('click', e => {
      const pk = e.target.closest('[data-fwpick]');
      if (pk) { pinW(pk.dataset.fwpick); tools(); return; }
      const b = e.target.closest('[data-fwa]'); if (!b) return;
      const a = b.dataset.fwa;
      if (a === 'one') { const d = DEF().p[pinned]; if (d && st?.p) { st.p[pinned] = { ...d, s: st.p[pinned]?.s || d.s }; saveNow(); } onChange?.(); return; }
      if (a === 'edit') { if (!st) start(); editing = true; saveNow(); }
      else if (a === 'done') { editing = false; pinned = null; dropGhosts(); }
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
    ? `<span class="fw-hint">${esc(FIGHT_WIN.hint)}</span><span class="fw-picks">${MAP_SEL() ? `<button type="button" class="${pinned === 'map' ? 'on' : ''}" data-fwpick="map">${esc(FIGHT_WIN.names.map)}</button>` : ''}${PANELS.filter(pn => pn.sel()).map(pn => `<button type="button" class="${pinned === pn.k ? 'on' : ''}" data-fwpick="${pn.k}">${esc(FIGHT_WIN.names[pn.k])}</button>`).join('')}${pinned && pinned !== 'map' ? `<button type="button" class="fw-one" data-fwa="one">${esc(FIGHT_WIN.one)}</button>` : ''}</span><button type="button" class="btn small ghost" data-fwa="reset">${icon('refresh', 13)}<span>${esc(FIGHT_WIN.reset)}</span></button><button type="button" class="btn small primary" data-fwa="done">${icon('pin', 13)}<span>${esc(FIGHT_WIN.done)}</span></button>`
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
export function fightWinLate() { if (!st || !document.body.classList.contains('fight-free')) return; fightWinAfter(); gear(); clearTimeout(mT); mT = setTimeout(fightWinMeasure, 400); }
let mT = 0;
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
const PREV_H = { time: 20, party: 140, meter: 150, vit: 24, bar: 150, hp: 22, band: 90, myfx: 26, bossfx: 26 };
const RKEY = 'yh-fight-win-r2';
const EX = ['gw', 'shadow', 'neol'];
function readAll() { try { const r = JSON.parse(localStorage.getItem(RKEY) || 'null'); return r && typeof r === 'object' ? r : {}; } catch { return {}; } }
function readR(k) { const r = readAll()[k]; return r && r.vw ? r : null; }
function kindNow() { const svg = W()?.querySelector('.raid-boss .raid-ring .rr-svg'); return svg ? (svg.classList.contains('sq') ? 'shadow' : 'neol') : 'gw'; }
export function fightWinMeasure() {
  if (!st || !document.body.classList.contains('fight-free')) return;
  const box = {}, f = r => r && r.width ? [r.left / innerWidth, r.top / innerHeight, r.width / innerWidth, r.height / innerHeight].map(v => Math.round(v * 10000) / 10000) : null;
  for (const pn of PANELS) { const e = pn.sel(); const v = f(e?.getBoundingClientRect()); if (v) box[pn.k] = v; }
  const m = f(MAP_SEL()?.getBoundingClientRect()); if (m) box.map = m;
  if (!box.map) return;
  const all = readAll(), k = kindNow(); all[k] = { vw: innerWidth, vh: innerHeight, map: st.map || 'm', box, at: Date.now() }; all.last = k;
  try { localStorage.setItem(RKEY, JSON.stringify(all)); } catch {}
}
function guessBoxes(v, ex) {
  const W0 = innerWidth, H0 = innerHeight, b = {}, F = (x, y, w, h) => [x / W0, y / H0, w / W0, h / H0];
  const ms = Math.min(H0 * 0.62, W0 * 0.36) * (MAPZ[v.map] || 1), mq = v.p.map || {};
  const mx = W0 / 2 - ms / 2 + (mq.dx || 0) * W0, my = H0 * 0.27 + (mq.dy || 0) * H0;
  b.map = F(mx, my, ms, ms);
  if (ex !== 'gw') b.time = F(mx, my - 150, 200, 20);
  for (const k of ['party', 'meter', 'vit', 'bar', 'chat', 'hp', 'band', 'myfx', 'bossfx']) {
    const p = v.p[k]; if (!p || p.auto) continue; const z = ZOOM[p.s] || 1;
    b[k] = F(p.x * W0, p.y * H0, (p.w || 420) * z, (p.h || PREV_H[k]) * z);
  }
  return b;
}
function stackAuto(v, b) {
  const m = b.map; if (!m) return;
  const w = Math.max(m[2], 420 / innerWidth), left = m[0] + m[2] / 2 - w / 2;
  let y = m[1] - 6 / innerHeight;
  for (const k of ['band', 'hp', 'time']) {
    const p = v.p[k] || (k === 'time' ? { auto: 1, s: 'm' } : null); if (!p?.auto) continue;
    if (k === 'time' && !b.time) continue;
    const h = b[k] ? b[k][3] : PREV_H[k] * (ZOOM[p.s] || 1) / innerHeight;
    y -= h; b[k] = [left, y, w, h]; y -= 4 / innerHeight;
  }
}
export function fwPrevHtml() {
  return `<p class="muted small">${esc(FIGHT_WIN.prevHelp)}</p>
    <div class="fwp-ex" id="fwp-ex">${EX.map(k => `<button type="button" data-fwex="${k}">${esc(FIGHT_WIN.ex[k])}</button>`).join('')}</div>
    <div class="fwp-tools" id="fwp-tools"></div>
    <div class="fwp-wrap"><div class="fwp" id="fwp"></div></div>
    <div class="row-btns"><button class="btn small ghost" type="button" data-fwp-reset>${icon('refresh', 13)}<span>${esc(FIGHT_WIN.reset)}</span></button></div>`;
}
export function bindFwPrev(box) {
  const area = box.querySelector('#fwp'), tools = box.querySelector('#fwp-tools'); if (!area) return;
  let cur = st || read(), sel = null, boxes = null, ex = readAll().last || 'gw';
  const exBox = box.querySelector('#fwp-ex');
  const paintEx = () => exBox?.querySelectorAll('[data-fwex]').forEach(b => { b.classList.toggle('on', b.dataset.fwex === ex); b.title = readR(b.dataset.fwex) ? '' : FIGHT_WIN.exGuess; });
  exBox?.addEventListener('click', e => { const b = e.target.closest('[data-fwex]'); if (!b) return; ex = b.dataset.fwex; sel = null; boxes = null; paintEx(); draw(); });
  const own = () => { if (!cur) cur = DEF(); return cur; };
  const fresh = () => {
    const v = cur || DEF(), r = readR(ex);
    boxes = r ? JSON.parse(JSON.stringify(r.box)) : guessBoxes(v, ex);
    if (ex === 'gw') delete boxes.time; else if (!boxes.time && boxes.map) boxes.time = [boxes.map[0], boxes.map[1], 200 / innerWidth, 20 / innerHeight];
    delete boxes.out;
    if (r && r.map !== (v.map || 'm') && boxes.map) { const k = (MAPZ[v.map] || 1) / (MAPZ[r.map] || 1), m = boxes.map, cx = m[0] + m[2] / 2; m[2] *= k; m[3] *= k; m[0] = cx - m[2] / 2; }
    for (const k of Object.keys(v.p)) { const p = v.p[k]; if (k !== 'map' && !p.auto && p.x != null && boxes[k]) { boxes[k][0] = p.x; boxes[k][1] = p.y; } }
    stackAuto(v, boxes);
  };
  const aspect = () => { const r = readR(ex); return r ? r.vh / r.vw : innerHeight / innerWidth; };
  const drawTools = () => {
    const v = cur || DEF();
    if (!sel) { tools.innerHTML = `<span class="muted small">${esc(FIGHT_WIN.prevPick)}</span>`; return; }
    const p = v.p[sel] || {};
    const bt = (attr, on, txt) => `<button type="button" class="btn small ${on ? '' : 'ghost'}" ${attr}>${esc(txt)}</button>`;
    tools.innerHTML = `<b>${esc(FIGHT_WIN.names[sel])}</b>` + (sel === 'map'
      ? bt('data-pmc', false, FIGHT_WIN.center) + ['s', 'm', 'l'].map(s => bt(`data-pmz="${s}"`, (v.map || 'm') === s, FIGHT_WIN.sizes[s])).join('')
      : (sel === 'bar' ? [16, 8, 4].map(n => bt(`data-pn="${n}"`, (p.n || 8) === n, FIGHT_WIN.cells(n))).join('') : '') + (COLS(sel) ? ['h', 'v'].map(c => bt(`data-pcol="${c}"`, (p.col || 'h') === c, FIGHT_WIN.cols[c])).join('') : '') + (PANELS.find(x => x.k === sel)?.map ? bt('data-pauto', p.auto, FIGHT_WIN.onMap) : '') + bt('data-pbg', p.bg, FIGHT_WIN.bg) + ['s', 'm', 'l'].map(s => bt(`data-ps="${s}"`, (p.s || 'm') === s, FIGHT_WIN.sizes[s])).join(''));
  };
  const draw = () => {
    if (!boxes) fresh();
    const v = cur || DEF(), W0 = area.clientWidth, H0 = Math.round(W0 * aspect());
    area.style.height = H0 + 'px';
    const order = ['map', 'band', 'hp', 'time', 'party', 'meter', 'chat', 'vit', 'bar', 'myfx', 'bossfx'];
    area.innerHTML = order.filter(k => boxes[k]).map(k => {
      const [x, y, w, h] = boxes[k], p = v.p[k] || {};
      return `<div class="fwp-b fwp-${k} ${k === 'map' ? 'map ex-' + ex : ''} ${p.bg ? 'bg' : ''} ${sel === k ? 'sel' : ''}" data-pk="${k}" style="left:${Math.round(x * W0)}px;top:${Math.round(y * H0)}px;width:${Math.round(w * W0)}px;height:${Math.max(14, Math.round(h * H0))}px">${k === 'map' ? '<i class="fwp-shape"></i>' : ''}<b>${esc(FIGHT_WIN.names[k])}</b></div>`;
    }).join('');
    drawTools();
  };
  const commit = () => setFightWin(cur);
  tools.addEventListener('click', e => {
    const t = e.target.closest('button'); if (!t || !sel) return;
    const v = own(), p = v.p[sel] || (v.p[sel] = {});
    if (t.dataset.pmz) v.map = t.dataset.pmz;
    else if (t.dataset.pmc != null) { const m = boxes.map; if (m) { m[0] -= (p.dx || 0); m[1] -= (p.dy || 0); } p.dx = 0; p.dy = 0; }
    else if (t.dataset.ps) { const k = (ZOOM[t.dataset.ps] || 1) / (ZOOM[p.s] || 1); p.s = t.dataset.ps; const b = boxes[sel]; if (b) { b[2] *= k; b[3] *= k; } }
    else if (t.dataset.pbg != null) p.bg = p.bg ? 0 : 1;
    else if (t.dataset.pn) { const b = boxes[sel], was = p.n || 8; p.n = +t.dataset.pn; if (b) { const k = p.n / was; b[2] *= k; b[3] /= k; } }
    else if (t.dataset.pcol) { const b = boxes[sel], was = p.col || 'h'; p.col = t.dataset.pcol; if (b && was !== p.col) { const n = 3; if (p.col === 'v') { b[2] = Math.min(b[2], COL_W * (ZOOM[p.s] || 1) / innerWidth); b[3] *= n; } else { b[2] = (p.w || 890) * (ZOOM[p.s] || 1) / innerWidth; b[3] /= n; } } }
    else if (t.dataset.pauto != null) { p.auto = 1; delete p.x; delete p.y; }
    commit(); if (t.dataset.pmz) fresh(); else stackAuto(v, boxes); draw();
  });
  area.addEventListener('pointerdown', e => {
    const b = e.target.closest('.fwp-b'); if (!b) { sel = null; draw(); return; }
    e.preventDefault(); b.setPointerCapture(e.pointerId);
    const key = b.dataset.pk; if (sel !== key) { sel = key; drawTools(); area.querySelectorAll('.fwp-b').forEach(x => x.classList.toggle('sel', x === b)); }
    const W0 = area.clientWidth, H0 = area.clientHeight, x0 = e.clientX, y0 = e.clientY, l0 = b.offsetLeft, t0 = b.offsetTop;
    let moved = false;
    const move = ev => { if (Math.abs(ev.clientX - x0) + Math.abs(ev.clientY - y0) > 3) moved = true; b.style.left = (l0 + ev.clientX - x0) + 'px'; b.style.top = (t0 + ev.clientY - y0) + 'px'; };
    const up = ev => {
      b.removeEventListener('pointermove', move); b.removeEventListener('pointerup', up);
      if (!moved) return;
      const v = own(), p = v.p[key] || (v.p[key] = {}), dx = (ev.clientX - x0) / W0, dy = (ev.clientY - y0) / H0, bx = boxes[key];
      bx[0] += dx; bx[1] += dy;
      if (key === 'map') { p.dx = (p.dx || 0) + dx; p.dy = (p.dy || 0) + dy; }
      else { if (p.auto) { delete p.auto; p.w = bx[2] * innerWidth / (ZOOM[p.s] || 1); } p.x = bx[0]; p.y = bx[1]; }
      stackAuto(v, boxes); commit(); draw();
    };
    b.addEventListener('pointermove', move); b.addEventListener('pointerup', up);
  });
  box.querySelector('[data-fwp-reset]')?.addEventListener('click', () => { cur = null; sel = null; setFightWin(null); try { localStorage.removeItem(RKEY); } catch {} boxes = null; draw(); });
  let lastW = 0;
  const ro = new ResizeObserver(() => { if (!area.isConnected) { ro.disconnect(); return; } if (area.clientWidth && area.clientWidth !== lastW) { lastW = area.clientWidth; draw(); } });
  ro.observe(area);
  paintEx();
}
