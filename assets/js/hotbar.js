import { esc, toast, ask, nameOf, $, $$, icon, openLayer, store, JOBS } from './core.js';
import { load } from './views/common.js';
import { baseOf, hqOf } from './hq.js';
import { openItemPick, pickRows } from './views/itempick.js';
import { battleItems, SKILL_ICON, openFightOrder } from './views/fightui.js';
import { GW_HEAL } from './views/item.js';
import { catalogList, catItem } from './views/common.js';
import { HOTBAR, MEM_ORDER } from './rules.js';
import { helpQ } from './tips.js';
import { GAMEDATA as GD } from './gamedata.js';

const potKind = id => { const f = catItem(baseOf(id))?.fx || {}; return f.hp > 0 ? 'hp' : f.sp > 0 ? 'sp' : f.er > 0 ? 'er' : f.mn > 0 ? 'mn' : (f.cures || []).length ? 'cure' : 'etc'; };
const ORDER_KEY = 'yh-hotbar', KEYS_KEY = 'yh-keys', N = 16;
export const KEY_DEFAULT = Object.fromEntries(['1', '2', '3', '4', '5', '6', '7', '8', 'Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I'].map((k, i) => [`k${i + 1}`, k]))
Object.assign(KEY_DEFAULT, Object.fromEntries(Array.from({ length: 8 }, (_, i) => [`p${i + 1}`, `F${i + 1}`])));
const slotName = x => x[0] === 'p' ? `파티원 ${x.slice(1)}번` : `${x.slice(1)}번 칸`;
export const LAYOUT_DEFAULT = ['attack', 'guard', 'brace', 'sk1', 'sk2', 'sk3', 'sk4', 'g1', 'g2', 'g3', 'g4', 'q1', 'q2', 'q3', 'q4', 'q5'];
export const LAYOUT_DEFAULT_M = ['attack', 'guard', 'brace', 'sk1', 'sk2', 'sk3', 'sk4', 'q1', 'q2', 'q3', 'q4', 'q5', 'g1', 'g2', 'g3', 'g4'];
const mobile = () => matchMedia('(max-width: 1099px)').matches;
const defOf = m => (m ? LAYOUT_DEFAULT_M : LAYOUT_DEFAULT);
const SPECIAL = { Minus: '-', Equal: '=', BracketLeft: '[', BracketRight: ']', Semicolon: ';', Quote: "'", Comma: ',', Period: '.', Slash: '/', Backslash: '\\', Backquote: '`', Space: 'Space', ArrowUp: '↑', ArrowDown: '↓', ArrowLeft: '←', ArrowRight: '→', Insert: 'Insert', Delete: 'Delete', Home: 'Home', End: 'End', PageUp: 'PageUp', PageDown: 'PageDown' };
const BLOCKED = new Set(['F5', 'F11', 'F12', 'Ctrl+W', 'Ctrl+T', 'Ctrl+N', 'Ctrl+R', 'Ctrl+Shift+W', 'Ctrl+Shift+T', 'Ctrl+Shift+N', 'Ctrl+Shift+R', 'Ctrl+Shift+I', 'Ctrl+Shift+J', 'Ctrl+Shift+C', 'Alt+F4', 'Ctrl+F5', 'Shift+F5', 'Ctrl+Tab', 'Ctrl+L', 'Ctrl+P', 'Ctrl+F']);
const BLOCKED_CODE = new Set(['Escape', 'Enter', 'NumpadEnter', 'Tab', 'CapsLock', 'ContextMenu', 'MetaLeft', 'MetaRight', 'OSLeft', 'OSRight']);
const TOKEN_OK = t => t === '' || ['attack', 'guard', 'brace', 'items'].includes(t) || /^(sk[1-4]|q[1-8]|g[1-4])$/.test(t) || /^i:[\w-]{1,48}$/.test(t);

function keyName(code) {
  if (!code) return null;
  if (code.startsWith('Digit')) return code.slice(5);
  if (code.startsWith('Key')) return code.slice(3);
  if (/^Numpad\d$/.test(code)) return `Num${code.slice(6)}`;
  if (/^F([1-9]|1[0-9]|2[0-4])$/.test(code)) return code;
  return SPECIAL[code] || null;
}
export function comboOf(e) {
  if (!e || e.metaKey || BLOCKED_CODE.has(e.code)) return null;
  const k = keyName(e.code); if (!k) return null;
  return [e.ctrlKey && 'Ctrl', e.altKey && 'Alt', e.shiftKey && 'Shift', k].filter(Boolean).join('+');
}
export const comboBlocked = c => !c || (BLOCKED.has(c) && !/^F[1-8]$/.test(c));
const read = k => { try { const v = JSON.parse(localStorage.getItem(k) || 'null'); return v && typeof v === 'object' && Object.keys(v).length ? v : null; } catch { return null; } };
const write = (k, v, save) => {
  try { if (!v || !Object.keys(v).length) localStorage.removeItem(k); else localStorage.setItem(k, JSON.stringify(v)); } catch {}
  if (save) window.dispatchEvent(new Event('yh-prefs-changed'));
};
export const hotbarSaved = () => read(ORDER_KEY);
export const keysSaved = () => read(KEYS_KEY);
export function setHotbar(v, save = true) {
  const out = {};
  if (v && typeof v === 'object') for (const [j, a] of Object.entries(v)) if (/^[a-z_-]{1,24}(@m)?$/.test(j) && Array.isArray(a) && a.length === N && a.every(TOKEN_OK)) out[j] = a;
  write(ORDER_KEY, out, save); repaint();
}
export function setKeys(v, save = true) {
  const out = {};
  if (v && typeof v === 'object') for (const [s, c] of Object.entries(v)) if (s in KEY_DEFAULT && (c === '' || (typeof c === 'string' && c.length < 24 && !comboBlocked(c)))) if (c !== KEY_DEFAULT[s]) out[s] = c;
  write(KEYS_KEY, out, save); repaint();
}
export function keyMap() { const s = keysSaved() || {}; return Object.fromEntries(Object.keys(KEY_DEFAULT).map(k => [k, k in s ? s[k] : KEY_DEFAULT[k]])); }
export const keyLabel = c => c ? c.replace(/^Num/, '숫자판 ').replace('Space', '스페이스') : '';
const slotKey = (job, m) => `${job || '-'}${m ? '@m' : ''}`;
const layoutOf = (job, m = mobile()) => { const a = (hotbarSaved() || {})[slotKey(job, m)]; return Array.isArray(a) && a.length === N ? a.slice() : defOf(m).slice(); };
function saveLayout(job, a, m = mobile()) { const all = { ...(hotbarSaved() || {}) }; if (a.join() === defOf(m).join()) delete all[slotKey(job, m)]; else all[slotKey(job, m)] = a; setHotbar(all); }

let cur = null, editing = false, picked = null, qs = null, qsBusy = false, capturing = false;
async function loadQs() {
  if (qsBusy) return; qsBusy = true;
  try { const r = await load('world_quickslots_get', undefined, { maxAge: 600000 }); qs = Array.isArray(r?.slots) ? r.slots : []; }
  catch { qs = qs || []; }
  qsBusy = false; repaint();
}
window.addEventListener('yh-qs-changed', () => { qs = null; loadQs(); });

function sources(panel) {
  const btn = s => panel.querySelector(s);
  const coop = $$(':scope .coop-grid > button', panel);
  const skills = coop.length ? coop : $$(':scope .pf-btns:not(.wl-sp) [data-pf="skill"]', panel);
  const gims = $$(':scope :is(.gw-gim, .wl-sp) button', panel);
  return {
    attack: btn(':scope .raid-buttons [data-gw="attack"], :scope .raid-buttons [data-act="attack"], :scope .raid-buttons [data-pf="attack"]'),
    guard: btn(':scope .raid-buttons [data-gw="guard"], :scope .raid-buttons [data-act="guard"], :scope .raid-buttons [data-pf="guard"]'),
    brace: btn(':scope .raid-buttons [data-gw="brace"]'),
    items: btn('#gw-items, #raid-items, #pf-items'),
    sk: skills, g: gims,
  };
}
function itemOf(tok) {
  if (tok.startsWith('i:')) return tok.slice(2);
  if (/^q\d$/.test(tok)) { if (!qs) { loadQs(); return ''; } const v = qs[Number(tok.slice(1)) - 1]; return v ? baseOf(v) : ''; }
  return null;
}
function cellFor(tok, src, o) {
  const it = itemOf(tok);
  if (it !== null) {
    if (!it) return { kind: 'empty' };
    const inv = o.inv?.() || {}, ok = new Set((o.items?.() || []).map(baseOf)), n = Number(inv[it] || 0) + Number(inv[hqOf(it)] || 0);
    const why = !ok.has(it) ? HOTBAR.notHere : n <= 0 ? HOTBAR.noneLeft : o.off?.() ? HOTBAR.noneLeft : '';
    return { kind: 'item', id: it, n, why };
  }
  if (/^sk\d$/.test(tok)) { const b = src.sk[Number(tok.slice(2)) - 1]; return b ? { kind: 'btn', b } : { kind: 'empty' }; }
  if (/^g\d$/.test(tok)) return { kind: 'gim', i: Number(tok.slice(1)) - 1 };
  const b = src[tok]; return b ? { kind: 'btn', b } : { kind: 'empty' };
}
function cloneBtn(b) {
  const c = b.cloneNode(true);
  for (const a of [...c.attributes]) if (a.name === 'id' || a.name.startsWith('data-')) c.removeAttribute(a.name);
  c.querySelectorAll('[id]').forEach(x => x.removeAttribute('id'));
  c.disabled = b.disabled; c.type = 'button';
  for (const n of [...c.childNodes]) if (n.nodeType === 3 && n.textContent.trim()) { const sp = document.createElement('span'); sp.textContent = n.textContent.trim(); n.replaceWith(sp); }
  for (const sp of c.querySelectorAll(':scope > span, :scope > b > span')) { const t = sp.textContent, i = t.indexOf(' · '); if (i > 0 && !sp.children.length && !sp.parentElement.querySelector(':scope > small')) { const sm = document.createElement('small'); sm.textContent = t.slice(i + 3); sp.textContent = t.slice(0, i); sp.after(sm); } }
  if (!c.title) c.title = b.textContent.replace(/\s+/g, ' ').trim();
  return c;
}

function apply() {
  const o = cur; if (!o?.root?.isConnected) return;
  const panel = o.root.querySelector('.raid-act .panel-body'); if (!panel) return;
  panel.classList.add('hb'); panel.classList.toggle('hb-edit', editing);
  const src = sources(panel), lay = layoutOf(o.job), keys = keyMap();
  const cells = lay.map(t => cellFor(t, src, o));
  const gUsed = new Set(cells.filter(c => c.kind === 'gim').map(c => c.i));
  const extra = src.g.map((b, i) => i).filter(i => !gUsed.has(i) && i >= 4);
  for (let i = 0; i < N && extra.length; i++) if (cells[i].kind === 'empty' && !editing) cells[i] = { kind: 'gim', i: extra.shift(), spill: true };
  if (o.fillSk && !editing && mobile()) {
    const sk = ['sk1', 'sk2', 'sk3', 'sk4'].map(t => lay.indexOf(t)), gi = cells.map((c, i) => c.kind === 'gim' && src.g[c.i] ? i : -1).filter(i => i >= 0);
    const skUsed = sk.filter(i => i >= 0 && cells[i].kind !== 'empty');
    if (skUsed.length === 1 && sk.every(i => i >= 0)) {
      const skill = cells[skUsed[0]], gims = o.fillSk === 'gims' ? gi.map(i => cells[i]) : [];
      if (gims.length) gi.forEach(i => { cells[i] = { kind: 'empty' }; });
      sk.forEach(i => { cells[i] = { kind: 'empty' }; });
      const slots = sk.slice().sort((x, y) => x - y);
      cells[slots.shift()] = skill;
      const up = slots.slice(-gims.length).sort((x, y) => (Math.floor(y / 4) - Math.floor(x / 4)) || ((x % 4) - (y % 4)));
      up.forEach(i => { if (gims.length) cells[i] = gims.shift(); });
      gims.forEach((c, k) => { cells[gi[k]] = c; });
    } else if (o.fillSk === 'gims') {
      const free = lay.map((t, i) => /^sk\d$/.test(t) && cells[i].kind === 'empty' ? i : -1).filter(i => i >= 0);
      cells.forEach((c, i) => { if (free.length && c.kind === 'gim' && src.g[c.i]) { cells[free.shift()] = c; cells[i] = { kind: 'empty' }; } });
    }
  }
  let grid = panel.querySelector(':scope > .hb-grid');
  if (!grid) { grid = document.createElement('div'); grid.className = 'hb-grid'; panel.appendChild(grid); }
  grid.replaceChildren(...cells.map((c, i) => {
    const k = keys[`k${i + 1}`], kb = k ? `<kbd class="hb-k">${esc(keyLabel(k))}</kbd>` : '';
    let el;
    if (c.kind === 'btn' || (c.kind === 'gim' && src.g[c.i])) {
      const real = c.kind === 'btn' ? c.b : src.g[c.i];
      el = cloneBtn(real); el.classList.add('hb-cell', c.kind === 'gim' ? 'hb-gim' : 'hb-act');
      el._real = real;
    } else if (c.kind === 'item') {
      el = document.createElement('button'); el.type = 'button';
      el.className = `hb-cell hb-item ${c.why ? 'off' : ''}`;
      el.title = `${nameOf(c.id)}${c.why ? ` · ${c.why}` : ''}`;
      el.innerHTML = `<b>${icon('potion', 20)}<span>${esc(nameOf(c.id))}</span></b><small>×${c.n}</small>`; el.classList.add(`pot-${potKind(c.id)}`);
      el._item = c.id; el._why = c.why;
    } else {
      el = document.createElement('div');
      el.className = `hb-cell hb-empty ${c.kind === 'gim' ? 'hb-gslot' : ''}`;
      el.innerHTML = c.kind === 'gim' ? `<small>${esc(HOTBAR.specialName(c.i + 1))}</small>` : '';
      el.title = c.kind === 'gim' ? HOTBAR.specialTip : '';
    }
    el.dataset.hbI = String(i);
    if (editing && picked === i) el.classList.add('hb-pick');
    el.insertAdjacentHTML('afterbegin', kb);
    return el;
  }));
  mirrorWatch(grid);
  const cols = Math.max(1, (getComputedStyle(grid).gridTemplateColumns || '').split(' ').filter(Boolean).length), kids = [...grid.children];
  if (mobile()) {
    const shown = x => !x.classList.contains('hb-empty') && !(x.classList.contains('hb-item') && x.classList.contains('off'));
    let last = editing ? N - 1 : -1; if (!editing) kids.forEach((x, i) => { if (shown(x)) last = i; });
    const rows = Math.ceil((last + 1) / cols);
    kids.forEach((x, i) => { x.classList.toggle('hb-gone', i > last); x.style.setProperty('--hr', rows - Math.floor(i / cols)); x.style.setProperty('--hc', cols - (i % cols)); });
  } else {
    const vis = editing ? [] : kids.filter(x => !x.classList.contains('hb-empty') && !(x.classList.contains('hb-item') && x.classList.contains('off')));
    const rows = Math.ceil(vis.length / cols), base = rows ? Math.floor(vis.length / rows) : 0, more = rows ? vis.length % rows : 0;
    for (let r = 0, k = 0; r < rows; r++) { const n = base + (r < more ? 1 : 0); for (let j = 0; j < n; j++, k++) { vis[k].style.setProperty('--hr', r + 1); vis[k].style.setProperty('--hc', cols - n + 1 + j); } }
  }
  let gear = panel.querySelector(':scope > .hb-gear');
  if (!gear) { gear = document.createElement('button'); gear.type = 'button'; gear.className = 'hb-gear'; panel.appendChild(gear); }
  gear.innerHTML = icon(editing ? 'check' : 'gear', 15); gear.title = editing ? '배치 바꾸기 마치기' : HOTBAR.editTitle; gear.classList.toggle('on', editing);
  let bar = panel.querySelector(':scope > .hb-tools');
  if (editing) {
    if (!bar) { bar = document.createElement('div'); bar.className = 'hb-tools'; panel.appendChild(bar); }
    bar.innerHTML = `<span class="hb-tip">${esc(HOTBAR.editTip)}</span>${mobile() && cur?.root?.querySelector('.raid-mem > li + li') ? `<button type="button" class="btn small" data-hb="order">${icon('updown', 13)}<span>${esc(MEM_ORDER.title)}</span></button>` : ''}<button type="button" class="btn small" data-hb="reset">${icon('back', 13)}<span>기본 배치로</span></button><button type="button" class="btn small primary" data-hb="done">${icon('check', 13)}<span>다 됐습니다</span></button>`;
  } else bar?.remove();
}
export function repaint() { if (cur) apply(); }
let mirrorMO = null;
function mirrorSync(cell) {
  const real = cell._real; if (!real?.isConnected) return;
  const fresh = cloneBtn(real), kb = cell.querySelector(':scope > .hb-k');
  cell.disabled = real.disabled;
  cell.replaceChildren(...fresh.childNodes);
  if (kb) cell.prepend(kb);
  for (const c of ['on', 'busy', 'locked', 'off']) cell.classList.toggle(c, real.classList.contains(c));
  if (fresh.title) cell.title = fresh.title;
}
function mirrorWatch(grid) {
  mirrorMO?.disconnect();
  const cells = [...grid.children].filter(c => c._real);
  if (!cells.length) { mirrorMO = null; return; }
  mirrorMO = new MutationObserver(list => {
    const hit = new Set();
    for (const m of list) for (const c of cells) if (c._real === m.target || c._real.contains(m.target)) hit.add(c);
    hit.forEach(c => { if (c.isConnected) mirrorSync(c); });
  });
  for (const c of cells) mirrorMO.observe(c._real, { attributes: true, attributeFilter: ['disabled', 'class', 'title', 'data-sp'], subtree: true, childList: true, characterData: true });
}

function onPanelClick(e) {
  const o = cur; if (!o) return;
  if (e.target.closest('.hb-gear')) { e.preventDefault(); e.stopPropagation(); editing = !editing; picked = null; apply(); return; }
  const t = e.target.closest('[data-hb]');
  if (t) {
    e.preventDefault(); e.stopPropagation();
    if (t.dataset.hb === 'order') { openFightOrder(o.root); return; }
    if (t.dataset.hb === 'done') editing = false;
    if (t.dataset.hb === 'reset') saveLayout(o.job, defOf(mobile()).slice());
    picked = null; apply(); return;
  }
  const c = e.target.closest('[data-hb-i]'); if (!c) return;
  e.preventDefault(); e.stopPropagation();
  const i = Number(c.dataset.hbI);
  if (editing) {
    if (picked == null) { picked = i; apply(); return; }
    if (picked === i) { picked = null; apply(); chooseFor(i); return; }
    const lay = layoutOf(o.job); [lay[picked], lay[i]] = [lay[i], lay[picked]]; saveLayout(o.job, lay); picked = null; apply(); return;
  }
  press(c);
}
function press(c) {
  const o = cur; if (!o) return;
  if (c._real) { if (!c._real.disabled && c._real.isConnected) c._real.click(); return; }
  if (c._item) { if (c._why) { toast(c._why, 'warn'); return; } const inv = o.inv?.() || {}; o.useItem?.(Number(inv[c._item] || 0) > 0 ? c._item : hqOf(c._item)); }
}

const CHOICES = () => [['attack', '공격'], ['guard', '방어'], ['brace', '버티기'], ['items', '물품 창'], ['sk1', '협동 기술 1'], ['sk2', '협동 기술 2'], ['sk3', '협동 기술 3'], ['sk4', '협동 기술 4'], ['g1', HOTBAR.specialName(1)], ['g2', HOTBAR.specialName(2)], ['g3', HOTBAR.specialName(3)], ['g4', HOTBAR.specialName(4)], ['q1', '물품 1'], ['q2', '물품 2'], ['q3', '물품 3'], ['q4', '물품 4'], ['q5', '물품 5'], ['q6', '물품 6'], ['item', '가방에서 물품 고르기…'], ['', '비우기']];
function chooseSlot(job, m, i, title, done) {
  const layer = openLayer({ title, body: `<p class="muted small">${esc(HOTBAR.chooseNote)}</p><div class="hb-choose">${CHOICES().map(([k, n]) => `<button type="button" class="btn small ${k === 'item' ? 'primary' : ''}" data-hbc="${k}">${esc(n)}</button>`).join('')}</div>` });
  $$('[data-hbc]', layer).forEach(b => b.onclick = () => {
    const k = b.dataset.hbc; layer.close?.();
    if (k === 'item') return pickBagItem(job, m, i, done);
    const lay = layoutOf(job, m), j = k ? lay.indexOf(k) : -1;
    if (j >= 0 && j !== i) lay[j] = lay[i];
    lay[i] = k; saveLayout(job, lay, m); done?.();
  });
}
function pickBagItem(job, m, i, done, inv0, list0) {
  const inv = inv0 || store.character?.inventory || {};
  const ids = [...new Set((list0 || [...battleItems(), ...GW_HEAL]).map(baseOf))];
  const rows = pickRows(ids.map(id => ({ id, have: Number(inv[id] || 0) + Number(inv[hqOf(id)] || 0) })), catalogList() || [])
    .sort((a, b) => (b.have > 0) - (a.have > 0));
  openItemPick({ title: '이 칸에 넣을 물품', rows, note: `<p class="muted small">${esc(HOTBAR.pickNote)}</p>`,
    onDone: id => { const lay = layoutOf(job, m); lay[i] = `i:${baseOf(id)}`; saveLayout(job, lay, m); done?.(); } });
}
function chooseFor(i) {
  const o = cur; if (!o) return;
  chooseSlot(o.job, mobile(), i, `${mobile() ? `${i + 1}번` : keyLabel(keyMap()[`k${i + 1}`]) || i + 1} 칸에 넣을 것`);
}

function typing(t) {
  if (!t) return false;
  if (t.isContentEditable) return true;
  const n = t.tagName;
  return n === 'TEXTAREA' || n === 'SELECT' || (n === 'INPUT' && !['button', 'checkbox', 'radio', 'range', 'color'].includes(t.type));
}
function onKey(e) {
  const o = cur; if (!o?.root?.isConnected || typing(e.target) || capturing || editing) return;
  if (e.repeat) { const rc = comboOf(e), km = keyMap(); if (rc && Object.keys(km).some(k => k[0] === 'p' && km[k] === rc)) e.preventDefault(); return; }
  if (document.querySelector('.modal-backdrop, .ask-layer')) return;
  const c = comboOf(e); if (!c) return;
  const keys = keyMap(), slot = Object.keys(keys).find(k => keys[k] === c);
  if (!slot) return;
  if (slot[0] === 'p') { e.preventDefault(); e.stopPropagation(); o.root.querySelectorAll('.raid-mem > li .mem-pick')[Number(slot.slice(1)) - 1]?.click(); return; }
  const cell = o.root.querySelector(`.raid-act .hb-grid [data-hb-i="${Number(slot.slice(1)) - 1}"]`); if (!cell || cell.classList.contains('hb-empty')) return;
  e.preventDefault();
  cell.classList.add('hb-hit'); setTimeout(() => cell.classList.remove('hb-hit'), 160);
  press(cell);
}
document.addEventListener('keydown', onKey, true);

export function mountHotbar(root, o) {
  if (!cur || cur.root !== root) { editing = false; picked = null; }
  cur = { ...o, root };
  if (!root._hbBound) { root._hbBound = true; root.addEventListener('click', e => { if (e.target.closest('.raid-act .panel-body') && (e.target.closest('.hb-grid, .hb-gear, .hb-tools'))) onPanelClick(e); }, true); }
  apply();
}
export function unmountHotbar(root) { if (!cur || cur.root === root) { cur = null; editing = false; picked = null; mirrorMO?.disconnect(); mirrorMO = null; } }

const TOK_NAME = { attack: '공격', guard: '방어', brace: '버티기', items: '물품 창', '': '빈칸' };
export function tokLabel(t) {
  if (t in TOK_NAME) return TOK_NAME[t];
  if (/^sk\d$/.test(t)) { const c = myCoop(Number(t.slice(2))); return c ? c.name : `협동 기술 ${t.slice(2)}`; }
  if (/^g\d$/.test(t)) return HOTBAR.specialName(Number(t.slice(1)));
  if (/^q\d$/.test(t)) { const v = qs?.[Number(t.slice(1)) - 1]; return v ? nameOf(baseOf(v)) : `물품 ${t.slice(1)}`; }
  if (t.startsWith('i:')) return nameOf(t.slice(2));
  return t;
}
const myJob = () => store.character?.job_key || '-';
const myCoop = n => (GD.coop || []).filter(x => x.job === myJob()).sort((a, b) => a.rank - b.rank)[n - 1];
const TOK_ICON = { attack: 'sword', guard: 'shield', brace: 'down', items: 'bag' };
function tokIco(t) {
  if (!t) return '';
  if (TOK_ICON[t]) return `<span class="hk-ico">${icon(TOK_ICON[t], 16)}</span>`;
  if (/^sk\d$/.test(t)) { const c = myCoop(Number(t.slice(2))); return `<span class="hk-ico">${icon(c && SKILL_ICON[c.id] || 'spark', 16)}</span>`; }
  const it = t.startsWith('i:') ? t.slice(2) : /^q\d$/.test(t) ? (qs?.[Number(t.slice(1)) - 1] ? baseOf(qs[Number(t.slice(1)) - 1]) : '') : '';
  return it ? `<span class="hk-ico pot-${potKind(it)}">${icon('potion', 16)}</span>` : '';
}
const savedJobs = m => Object.keys(hotbarSaved() || {}).filter(k => k.endsWith('@m') === m).map(k => k.replace(/@m$/, '')).filter(j => j !== myJob() && j !== '-');
const copyBtn = m => `<button type="button" class="btn small" data-hcopy-open="${m ? 'm' : 'p'}" ${savedJobs(m).length ? '' : `disabled title="${esc(HOTBAR.copyNone)}"`}>${icon('down', 13)}<span>${esc(HOTBAR.copyLabel)}</span></button>`;
const allBtn = m => `<button type="button" class="btn small" data-hall="${m ? 'm' : 'p'}" title="${esc(HOTBAR.allTip)}">${icon('up', 13)}<span>${esc(HOTBAR.allLabel)}</span></button>`;
export function keysPanelHtml() {
  const keys = keyMap(), pc = layoutOf(myJob(), false), mo = layoutOf(myJob(), true);
  const mCell = i => `<button type="button" class="hk-slot hm-slot ${mo[i] === 'attack' ? 'atk' : ''} ${mo[i] ? '' : 'nil'}" data-hm="${i}">${tokIco(mo[i])}<span>${esc(tokLabel(mo[i]))}</span></button>`;
  const mRows = [3, 2, 1, 0].map(r => [3, 2, 1, 0].map(c => mCell(r * 4 + c)).join('')).join('');
  return `<div class="hk-panel"><h4 class="hk-h">PC · 키와 칸 ${helpQ(`${HOTBAR.keysNote} ${HOTBAR.slotNote}`, 'PC 단축키 안내')}</h4>
    <div class="hk-grid">${Array.from({ length: N }, (_, i) => `<div class="hk-slot hk-pc ${pc[i] === 'attack' ? 'atk' : ''}"><button type="button" class="hk-key" data-hk="k${i + 1}" title="누르고 쓸 키를 누르세요"><kbd>${keys[`k${i + 1}`] ? esc(keyLabel(keys[`k${i + 1}`])) : '없음'}</kbd></button><button type="button" class="hk-what ${pc[i] ? '' : 'nil'}" data-hp="${i}" title="이 칸에 넣을 것 바꾸기">${tokIco(pc[i])}<span>${esc(tokLabel(pc[i]))}</span></button></div>`).join('')}</div>
    <div class="row-btns hk-btns"><button type="button" class="btn small" data-hk-reset>${icon('back', 13)}<span>기본 키</span></button><button type="button" class="btn small" data-hp-reset>${icon('back', 13)}<span>PC 기본 배치</span></button>${copyBtn(false)}${allBtn(false)}</div>
    <h4 class="hk-h">PC · 파티원 고르기 ${helpQ(HOTBAR.partyKeysNote, '파티원 고르기 안내')}</h4>
    <div class="hk-grid hk-party">${Array.from({ length: 8 }, (_, i) => `<div class="hk-slot hk-pc"><button type="button" class="hk-key" data-hk="p${i + 1}" title="누르고 쓸 키를 누르세요"><kbd>${keys[`p${i + 1}`] ? esc(keyLabel(keys[`p${i + 1}`])) : '없음'}</kbd></button><span class="hk-what nil">파티원 ${i + 1}번</span></div>`).join('')}</div>
    <h4 class="hk-h">휴대폰 · 칸 배치 ${helpQ(HOTBAR.mobileNote, '휴대폰 배치 안내')}</h4>
    <div class="hm-wrap"><div class="hm-grid">${mRows}</div></div>
    <div class="row-btns hk-btns"><button type="button" class="btn small" data-hm-reset>${icon('back', 13)}<span>휴대폰 기본 배치</span></button>${copyBtn(true)}${allBtn(true)}</div></div>`;
}
export function bindKeysPanel(box, redraw) {
  if (!qs && !qsBusy) loadQs().then(() => { if (box.isConnected && qs?.some(Boolean)) redraw(); });
  $$('[data-hk]', box).forEach(b => b.onclick = () => {
    if (capturing) return;
    const s = b.dataset.hk; capturing = true;
    $$('.hk-slot', box).forEach(x => x.classList.toggle('wait', x === b));
    b.querySelector('kbd').textContent = HOTBAR.pressKey;
    const done = () => { capturing = false; document.removeEventListener('keydown', grab, true); window.removeEventListener('hashchange', done); };
    const grab = async e => {
      if (!box.isConnected) { done(); return; }
      if (['Shift', 'Control', 'Alt', 'Meta'].includes(e.key)) return;
      e.preventDefault(); e.stopPropagation();
      if (e.code === 'Escape') { done(); redraw(); return; }
      if (e.code === 'Backspace' || e.code === 'Delete') { done(); setKeys({ ...keyMap(), [s]: '' }); redraw(); return; }
      const c = comboOf(e);
      if (comboBlocked(c)) { toast(HOTBAR.blocked(c || e.key), 'warn'); return; }
      done();
      const k = keyMap(), other = Object.keys(k).find(x => x !== s && k[x] === c);
      if (other) {
        if (!(await ask(HOTBAR.swapAsk(keyLabel(c), slotName(other), slotName(s)), { title: '이미 쓰는 키', ok: '서로 바꾸기', cancel: '그만두기' }))) { redraw(); return; }
        k[other] = k[s];
      }
      k[s] = c; setKeys(k); redraw();
    };
    document.addEventListener('keydown', grab, true);
    window.addEventListener('hashchange', done);
  });
  const pick = (attr, m) => {
    let first = null;
    $$(`[${attr}]`, box).forEach(b => b.onclick = () => {
      const i = Number(b.getAttribute(attr));
      if (first == null) { first = i; $$(`[${attr}]`, box).forEach(x => x.classList.toggle('wait', x === b)); return; }
      const a = first; first = null;
      if (a === i) { chooseSlot(myJob(), m, i, `${m ? '휴대폰' : 'PC'} ${i + 1}번 칸에 넣을 것`, redraw); redraw(); return; }
      const lay = layoutOf(myJob(), m); [lay[a], lay[i]] = [lay[i], lay[a]]; saveLayout(myJob(), lay, m); redraw();
    });
  };
  pick('data-hm', true); pick('data-hp', false);
  $$('[data-hcopy-open]', box).forEach(b => b.onclick = () => {
    const m = b.dataset.hcopyOpen === 'm', dev = m ? '휴대폰' : 'PC';
    const layer = openLayer({ title: `${dev} 배치 불러오기`, body: `<p class="muted small">${esc(HOTBAR.copyPick)}</p><div class="hb-choose">${savedJobs(m).map(j => `<button type="button" class="btn small" data-hcopy="${esc(j)}">${esc(JOBS[j]?.name || j)}</button>`).join('')}</div>` });
    $$('[data-hcopy]', layer).forEach(c => c.onclick = async () => {
      const j = c.dataset.hcopy, name = JOBS[j]?.name || j;
      if (!(await ask(HOTBAR.copyAsk(name, dev), { title: '배치 불러오기', ok: '불러오기' }))) return;
      saveLayout(myJob(), layoutOf(j, m), m); layer.close?.(); toast(HOTBAR.copied(name)); redraw();
    });
  });
  $$('[data-hall]', box).forEach(b => b.onclick = async () => {
    const m = b.dataset.hall === 'm', dev = m ? '휴대폰' : 'PC', me = myJob();
    if (!(await ask(HOTBAR.allAsk(JOBS[me]?.name || me, dev), { title: '일괄 적용', ok: '일괄 적용' }))) return;
    const lay = layoutOf(me, m), all = { ...(hotbarSaved() || {}) };
    Object.keys(JOBS).forEach(j => { if (lay.join() === defOf(m).join()) delete all[slotKey(j, m)]; else all[slotKey(j, m)] = lay.slice(); });
    setHotbar(all); toast(HOTBAR.allDone(dev)); redraw();
  });
  const mr = $('[data-hm-reset]', box); if (mr) mr.onclick = () => { saveLayout(myJob(), LAYOUT_DEFAULT_M.slice(), true); redraw(); };
  const pr = $('[data-hp-reset]', box); if (pr) pr.onclick = () => { saveLayout(myJob(), LAYOUT_DEFAULT.slice(), false); redraw(); };
  const r = $('[data-hk-reset]', box); if (r) r.onclick = async () => { if (await ask(HOTBAR.resetKeysAsk, { title: '기본 키로', ok: '기본 키로' })) { setKeys(null); redraw(); } };
}
