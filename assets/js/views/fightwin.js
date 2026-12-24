import { icon, esc } from '../core.js';
import { FIGHT_WIN } from '../rules.js';

const KEY = 'yh-fight-win';
const SNAP = 12;
const PANELS = [
  { k: 'party', sel: () => document.querySelector('.raid-wrap.playing .raid-members') },
  { k: 'meter', sel: () => document.querySelector('.raid-wrap.playing .hud-meter') },
  { k: 'act', sel: () => document.querySelector('.raid-wrap.playing .raid-act') },
  { k: 'chat', sel: () => document.querySelector('body.fight-full:not(.chat-out) #chat-col') },
];
const ZOOM = { s: 0.85, m: 1, l: 1.18 };
let st = null, editing = false, onChange = null;

const read = () => { try { const v = JSON.parse(localStorage.getItem(KEY) || 'null'); return v && typeof v === 'object' ? v : null; } catch { return null; } };
const write = () => { try { localStorage.setItem(KEY, JSON.stringify(st)); } catch { } window.dispatchEvent(new Event('yh-prefs-changed')); };
export const fightWinSaved = () => read();
export function setFightWin(v, save = true) { st = v && typeof v === 'object' && v.on ? v : null; try { if (st) localStorage.setItem(KEY, JSON.stringify(st)); else localStorage.removeItem(KEY); } catch { } if (save) window.dispatchEvent(new Event('yh-prefs-changed')); onChange?.(); }
const pcOn = () => document.body.classList.contains('fight-full') && window.matchMedia('(min-width: 1100px) and (hover: hover)').matches;

function clamp(p, el) {
  const r = el.getBoundingClientRect(), W = window.innerWidth, H = window.innerHeight;
  const x = Math.max(0, Math.min(W - Math.min(r.width, W), p.x * W)), y = Math.max(0, Math.min(H - 40, p.y * H));
  return [x, y];
}
function place(pn, el) {
  const p = st.p[pn.k]; if (!p) return;
  el.classList.add('fwin');
  el.style.setProperty("--fw-z", ZOOM[p.s] || 1);
  el.style.setProperty('--fw-w', Math.round(p.w) + 'px');
  if (p.h) el.style.setProperty('--fw-h', Math.round(p.h) + 'px'); else el.style.removeProperty('--fw-h');
  const [x, y] = clamp(p, el);
  el.style.left = Math.round(x) + 'px'; el.style.top = Math.round(y) + 'px';
}
function unplace(el) { el.classList.remove('fwin', 'fw-edit'); ['--fw-z', '--fw-w', '--fw-h'].forEach(v => el.style.removeProperty(v)); el.style.left = el.style.top = ''; el.querySelector(':scope > .fw-bar')?.remove(); }

function start() {
  const p = {};
  for (const pn of PANELS) {
    const el = pn.sel(); if (!el) continue;
    const r = el.getBoundingClientRect(); if (!r.width) continue;
    p[pn.k] = { x: r.left / window.innerWidth, y: r.top / window.innerHeight, w: r.width, h: pn.k === 'chat' ? r.height : 0, s: 'm' };
  }
  st = { on: 1, p };
}

function others(me) { return PANELS.map(pn => pn.sel()).filter(e => e && e !== me && e.classList.contains('fwin')).map(e => e.getBoundingClientRect()); }
function snap(el, x, y) {
  const r = el.getBoundingClientRect(), w = r.width, h = r.height, W = window.innerWidth, H = window.innerHeight;
  const xs = [0, W], ys = [0, H];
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
      const r = el.getBoundingClientRect(), ox = e.clientX - r.left, oy = e.clientY - r.top;
      const move = ev => { const [x, y] = snap(el, ev.clientX - ox, ev.clientY - oy); el.style.left = Math.round(x) + 'px'; el.style.top = Math.round(y) + 'px'; };
      const up = () => {
        b.removeEventListener('pointermove', move); b.removeEventListener('pointerup', up);
        const q = el.getBoundingClientRect(); st.p[pn.k].x = q.left / window.innerWidth; st.p[pn.k].y = q.top / window.innerHeight; write(); onChange?.();
      };
      b.addEventListener('pointermove', move); b.addEventListener('pointerup', up);
    });
    b.addEventListener('click', e => {
      const s = e.target.closest('[data-fws]')?.dataset.fws; if (!s) return;
      st.p[pn.k].s = s; write(); place(pn, el); bar(pn, el); onChange?.();
    });
  }
  b.innerHTML = `<span class="fw-name">${icon('updown', 12)} ${esc(FIGHT_WIN.names[pn.k] || pn.k)}</span><span class="fw-size">${['s', 'm', 'l'].map(s => `<button type="button" class="${p.s === s ? 'on' : ''}" data-fws="${s}">${esc(FIGHT_WIN.sizes[s])}</button>`).join('')}</span>`;
}

function tools() {
  let t = document.querySelector('.fw-tools');
  if (!pcOn() || !document.querySelector('.raid-wrap.playing')) { t?.remove(); return; }
  if (!t) {
    t = document.createElement('div'); t.className = 'fw-tools';
    t.addEventListener('click', e => {
      const a = e.target.closest('[data-fwa]')?.dataset.fwa; if (!a) return;
      if (a === 'edit') { if (!st) start(); editing = true; write(); }
      else if (a === 'done') { editing = false; }
      else if (a === 'reset') { editing = false; st = null; try { localStorage.removeItem(KEY); } catch { } window.dispatchEvent(new Event('yh-prefs-changed')); }
      onChange?.();
    });
    document.body.appendChild(t);
  }
  const ha = document.querySelector('.view-host > .view-head .head-actions');
  if (!editing && ha) { if (t.parentElement !== ha) ha.prepend(t); } else if (t.parentElement !== document.body) document.body.appendChild(t);
  t.classList.toggle('on', editing);
  t.innerHTML = editing
    ? `<span class="fw-hint">${esc(FIGHT_WIN.hint)}</span><button type="button" class="btn small ghost" data-fwa="reset">${icon('refresh', 13)}<span>${esc(FIGHT_WIN.reset)}</span></button><button type="button" class="btn small primary" data-fwa="done">${icon('pin', 13)}<span>${esc(FIGHT_WIN.done)}</span></button>`
    : `<button type="button" class="btn small ghost fw-open" data-fwa="edit" title="${esc(FIGHT_WIN.tip)}" aria-label="${esc(FIGHT_WIN.edit)}">${icon('gear', 13)}<span>${esc(FIGHT_WIN.edit)}</span></button>`;
}

export function fightWin(change) {
  onChange = change;
  if (st === null) st = read();
  const on = pcOn() && !!document.querySelector('.raid-wrap.playing');
  tools();
  document.body.classList.toggle('fight-free', on && !!st);
  for (const pn of PANELS) {
    const el = pn.sel(); if (!el) continue;
    if (!on || !st || !st.p[pn.k]) { unplace(el); continue; }
    place(pn, el); bar(pn, el);
  }
  return on && !!st;
}
export function unFightWin() {
  editing = false;
  document.querySelector('.fw-tools')?.remove();
  document.body.classList.remove('fight-free');
  document.querySelectorAll('.fwin').forEach(unplace);
}
export function freeBox(wrap) {
  const out = { l: 0, r: 0, t: 0, b: 0 };
  if (!document.body.classList.contains('fight-free') || !wrap) return out;
  const w = wrap.getBoundingClientRect(), W = window.innerWidth, H = window.innerHeight;
  for (const pn of PANELS) {
    const el = pn.sel(); if (!el || !el.classList.contains('fwin')) continue;
    const r = el.getBoundingClientRect(); if (!r.width) continue;
    const cx = (r.left + r.right) / 2, cy = (r.top + r.bottom) / 2, wide = r.width > W * 0.4;
    if (!wide && cx < W / 2 && r.right > w.left) out.l = Math.max(out.l, r.right - w.left + 8);
    else if (!wide && cx >= W / 2 && r.left < w.right) out.r = Math.max(out.r, w.right - r.left + 8);
    else if (cy >= H / 2) out.b = Math.max(out.b, H - r.top + 4);
    else out.t = Math.max(out.t, r.bottom - w.top + 8);
  }
  return out;
}
