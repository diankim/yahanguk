import { rpc, esc, toast, ask, nameOf, $, $$, icon } from './core.js';
import { load, invalidate } from './views/common.js';
import { baseOf, hqOf } from './hq.js';
import { openItemPick } from './views/itempick.js';
import { HOTBAR } from './rules.js';

const ORDER_KEY = 'yh-hotbar', KEYS_KEY = 'yh-keys';
export const SLOT_GROUPS = [
  { g: 'a', n: 12, name: '행동·기술 칸' },
  { g: 'g', n: 6, name: '판 전용 칸' },
  { g: 'i', n: 8, name: '물품 칸' },
];
export const KEY_DEFAULT = (() => {
  const d = {};
  ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0', '-', '='].forEach((k, i) => { d[`a${i + 1}`] = k; });
  ['Z', 'X', 'C', 'V', 'B', 'N'].forEach((k, i) => { d[`g${i + 1}`] = k; });
  for (let i = 1; i <= 8; i++) d[`i${i}`] = `Shift+${i}`;
  return d;
})();
const SPECIAL = { Minus: '-', Equal: '=', BracketLeft: '[', BracketRight: ']', Semicolon: ';', Quote: "'", Comma: ',', Period: '.', Slash: '/', Backslash: '\\', Backquote: '`', Space: 'Space', ArrowUp: '↑', ArrowDown: '↓', ArrowLeft: '←', ArrowRight: '→', Insert: 'Insert', Delete: 'Delete', Home: 'Home', End: 'End', PageUp: 'PageUp', PageDown: 'PageDown' };
const BLOCKED = new Set(['F5', 'F11', 'F12', 'Ctrl+W', 'Ctrl+T', 'Ctrl+N', 'Ctrl+R', 'Ctrl+Shift+W', 'Ctrl+Shift+T', 'Ctrl+Shift+N', 'Ctrl+Shift+R', 'Ctrl+Shift+I', 'Ctrl+Shift+J', 'Ctrl+Shift+C', 'Alt+F4', 'Ctrl+F5', 'Shift+F5', 'Ctrl+Tab', 'Ctrl+L', 'Ctrl+P', 'Ctrl+F']);
const BLOCKED_CODE = new Set(['Escape', 'Enter', 'NumpadEnter', 'Tab', 'CapsLock', 'ContextMenu', 'MetaLeft', 'MetaRight', 'OSLeft', 'OSRight']);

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
export const comboBlocked = c => !c || BLOCKED.has(c);
const read = (k, fb) => { try { const v = JSON.parse(localStorage.getItem(k) || 'null'); return v && typeof v === 'object' ? v : fb; } catch { return fb; } };
const write = (k, v, save) => {
  try { if (v == null || !Object.keys(v).length) localStorage.removeItem(k); else localStorage.setItem(k, JSON.stringify(v)); } catch {}
  if (save) window.dispatchEvent(new Event('yh-prefs-changed'));
};
export const hotbarSaved = () => { const v = read(ORDER_KEY, null); return v && Object.keys(v).length ? v : null; };
export const keysSaved = () => { const v = read(KEYS_KEY, null); return v && Object.keys(v).length ? v : null; };
export function setHotbar(v, save = true) { write(ORDER_KEY, v && typeof v === 'object' ? v : null, save); repaint(); }
export function setKeys(v, save = true) {
  const out = {};
  if (v && typeof v === 'object') for (const [s, c] of Object.entries(v)) if (s in KEY_DEFAULT && (c === '' || (typeof c === 'string' && c.length < 24 && !comboBlocked(c)))) out[s] = c;
  write(KEYS_KEY, Object.keys(out).length ? out : null, save); repaint();
}
export function keyMap() {
  const s = keysSaved() || {}, out = {};
  for (const k of Object.keys(KEY_DEFAULT)) out[k] = k in s ? s[k] : KEY_DEFAULT[k];
  return out;
}
export const keyLabel = c => c ? c.replace(/^Num/, '숫자판 ').replace('Space', '스페이스') : '';

let cur = null, editing = false, picked = null, qs = null, qsBusy = false;
const orderOf = job => (hotbarSaved() || {})[job || '-'] || null;
function saveOrder(job, ids) { const all = { ...(hotbarSaved() || {}) }; all[job || '-'] = ids; setHotbar(all); }

function mainSlotId(b) {
  if (b.dataset.gwSkill) return `s:${b.dataset.gwSkill}`;
  if (b.dataset.skill) return `s:${b.dataset.skill}`;
  if (b.id === 'gw-items' || b.id === 'raid-items') return 'items';
  return b.dataset.gw || b.dataset.act || b.id || '';
}
function mainSlots(panel) {
  return $$(':scope .raid-buttons > button, :scope .coop-grid > button', panel).filter(b => !b.classList.contains('raid-coop-open'));
}
const gimSlots = panel => $$(':scope .gw-gim button, :scope .mk-gim button', panel).filter(b => !b.closest('.hb-items'));

async function loadQs() {
  if (qsBusy) return; qsBusy = true;
  try { const r = await load('world_quickslots_get', undefined, { maxAge: 600000 }); qs = Array.isArray(r?.slots) ? r.slots : []; }
  catch { qs = qs || []; }
  qsBusy = false; repaint();
}
window.addEventListener('yh-qs-changed', () => { qs = null; loadQs(); });

function itemsHtml(o) {
  if (!qs) { loadQs(); return ''; }
  const inv = o.inv?.() || {}, ok = new Set((o.items?.() || []).map(baseOf)), keys = keyMap();
  let out = '';
  for (let i = 0; i < 8; i++) {
    const id = qs[i] ? baseOf(qs[i]) : '', n = id ? Number(inv[id] || 0) + Number(inv[hqOf(id)] || 0) : 0;
    const can = !!id && ok.has(id) && n > 0 && !o.off?.();
    const why = !id ? HOTBAR.emptySlot : !ok.has(id) ? HOTBAR.notHere : n <= 0 ? HOTBAR.noneLeft : '';
    out += `<button type="button" class="hb-item ${id ? '' : 'empty'} ${can ? '' : 'off'}" data-hb-item="${i}" title="${esc(id ? `${nameOf(id)}${why ? ` · ${why}` : ''}` : HOTBAR.emptySlot)}">${keys[`i${i + 1}`] ? `<kbd class="hb-k">${esc(keyLabel(keys[`i${i + 1}`]))}</kbd>` : ''}<b>${id ? esc(nameOf(id)) : '—'}</b>${id ? `<small>×${n}</small>` : ''}</button>`;
  }
  return out;
}

function paintKey(b, combo) {
  b.querySelector(':scope > kbd.hb-k')?.remove();
  if (combo) b.insertAdjacentHTML('afterbegin', `<kbd class="hb-k">${esc(keyLabel(combo))}</kbd>`);
}

function apply() {
  const o = cur; if (!o?.root?.isConnected) return;
  const panel = o.root.querySelector('.raid-act .panel-body'); if (!panel) return;
  panel.classList.add('hb');
  panel.classList.toggle('hb-edit', editing);
  const keys = keyMap(), main = mainSlots(panel), byId = new Map(main.map(b => [mainSlotId(b), b]));
  const saved = orderOf(o.job) || [], ids = [...saved.filter(x => byId.has(x)), ...main.map(mainSlotId).filter(x => !saved.includes(x))];
  ids.forEach((id, i) => { const b = byId.get(id); b.style.order = String(10 + i); b.dataset.hbSlot = `a${i + 1}`; b.classList.toggle('hb-pick', editing && picked === id); paintKey(b, keys[`a${i + 1}`]); });
  gimSlots(panel).forEach((b, i) => { b.dataset.hbSlot = `g${i + 1}`; paintKey(b, i < 6 ? keys[`g${i + 1}`] : ''); });
  let row = panel.querySelector(':scope > .hb-items');
  if (!row) { row = document.createElement('div'); row.className = 'hb-items'; panel.appendChild(row); }
  row.innerHTML = itemsHtml(o);
  let bar = panel.querySelector(':scope > .hb-tools');
  if (!bar) { bar = document.createElement('div'); bar.className = 'hb-tools'; panel.appendChild(bar); }
  bar.innerHTML = editing
    ? `<span class="hb-tip">${esc(HOTBAR.editTip)}</span><button type="button" class="btn small" data-hb="reset">${icon('back', 13)}<span>기본 배치로</span></button><button type="button" class="btn small primary" data-hb="done">${icon('check', 13)}<span>다 됐습니다</span></button>`
    : `<button type="button" class="btn small ghost hb-edit-btn" data-hb="edit" title="${esc(HOTBAR.editTitle)}">${icon('gear', 13)}<span>배치</span></button>`;
}
export function repaint() { if (cur) apply(); }

function onPanelClick(e) {
  const o = cur; if (!o) return;
  const t = e.target.closest('[data-hb]');
  if (t) {
    e.preventDefault(); e.stopPropagation();
    const a = t.dataset.hb;
    if (a === 'edit') { editing = true; picked = null; }
    else if (a === 'done') { editing = false; picked = null; }
    else if (a === 'reset') { const all = { ...(hotbarSaved() || {}) }; delete all[o.job || '-']; setHotbar(all); picked = null; resetItems(); }
    apply(); return;
  }
  const it = e.target.closest('[data-hb-item]');
  if (it) {
    e.preventDefault(); e.stopPropagation();
    const i = Number(it.dataset.hbItem);
    if (editing) { pickItem(i); return; }
    const id = qs?.[i] ? baseOf(qs[i]) : '';
    if (!id || it.classList.contains('off')) { if (it.title) toast(it.title, 'warn'); return; }
    const inv = o.inv?.() || {};
    o.useItem?.(Number(inv[id] || 0) > 0 ? id : hqOf(id));
    return;
  }
  if (!editing) return;
  const b = e.target.closest('[data-hb-slot^="a"]');
  if (!b) { if (e.target.closest('button')) { e.preventDefault(); e.stopPropagation(); toast(HOTBAR.gimFixed, 'info'); } return; }
  e.preventDefault(); e.stopPropagation();
  const id = mainSlotId(b);
  if (!picked) { picked = id; apply(); return; }
  if (picked !== id) {
    const panel = o.root.querySelector('.raid-act .panel-body');
    const ids = mainSlots(panel).sort((x, y) => Number(x.style.order) - Number(y.style.order)).map(mainSlotId);
    const a = ids.indexOf(picked), c = ids.indexOf(id);
    if (a >= 0 && c >= 0) { [ids[a], ids[c]] = [ids[c], ids[a]]; saveOrder(o.job, ids); }
  }
  picked = null; apply();
}

async function saveQs(next) {
  try { await rpc('world_quickslots_set', { p_slots: next }); qs = next; invalidate('world_quickslots_get'); window.dispatchEvent(new Event('yh-qs-changed')); }
  catch (e) { toast(e.message || String(e), 'error'); }
}
async function resetItems() {
  if (!(await ask(HOTBAR.resetItemsAsk, { title: '물품 칸도 처음으로', ok: '처음으로', cancel: '물품 칸은 그대로' }))) return;
  const { QS_DEFAULT } = await import('./views/character.js');
  await saveQs(QS_DEFAULT.slice(0, 8));
}
function pickItem(i) {
  const o = cur; if (!o) return;
  const inv = o.inv?.() || {}, ids = [...new Set((o.items?.() || []).map(baseOf))];
  const rows = ids.map(id => ({ id, name: nameOf(id), have: Number(inv[id] || 0) + Number(inv[hqOf(id)] || 0), cat: 'all' }))
    .sort((a, b) => (b.have > 0) - (a.have > 0) || a.name.localeCompare(b.name, 'ko'));
  const layer = openItemPick({ title: `물품 ${i + 1}번 칸`, rows, note: `<p class="muted small">${esc(HOTBAR.pickNote)}</p><button type="button" class="btn small" data-hb-clear>${icon('close', 13)}<span>이 칸 비우기</span></button>`,
    onDone: async id => { const next = Array.from({ length: 8 }, (_, k) => qs?.[k] || ''); next[i] = id; await saveQs(next); apply(); } });
  const clr = layer && $('[data-hb-clear]', layer);
  if (clr) clr.onclick = async () => { const next = Array.from({ length: 8 }, (_, k) => qs?.[k] || ''); next[i] = ''; await saveQs(next); layer.close?.(); apply(); };
}

function typing(t) {
  if (!t) return false;
  if (t.isContentEditable) return true;
  const n = t.tagName;
  return n === 'TEXTAREA' || n === 'SELECT' || (n === 'INPUT' && !['button', 'checkbox', 'radio', 'range', 'color'].includes(t.type));
}
function onKey(e) {
  const o = cur; if (!o?.root?.isConnected || e.repeat || typing(e.target) || capturing) return;
  if (document.querySelector('.modal-backdrop, .ask-layer')) return;
  const c = comboOf(e); if (!c) return;
  const keys = keyMap(), slot = Object.keys(keys).find(k => keys[k] === c); if (!slot) return;
  const panel = o.root.querySelector('.raid-act .panel-body'); if (!panel) return;
  const b = slot[0] === 'i' ? panel.querySelector(`[data-hb-item="${Number(slot.slice(1)) - 1}"]`) : panel.querySelector(`[data-hb-slot="${slot}"]`);
  if (!b) return;
  e.preventDefault();
  if (b.disabled) return;
  b.classList.add('hb-hit'); setTimeout(() => b.classList.remove('hb-hit'), 160);
  b.click();
}
document.addEventListener('keydown', onKey);

export function mountHotbar(root, o) {
  const fresh = !cur || cur.root !== root;
  cur = { ...o, root };
  if (fresh) { editing = false; picked = null; }
  if (!root._hbBound) { root._hbBound = true; root.addEventListener('click', e => { if (e.target.closest('.raid-act .panel-body')) onPanelClick(e); }, true); }
  apply();
}
export function unmountHotbar(root) { if (!cur || cur.root === root) { cur = null; editing = false; picked = null; } }

let capturing = false;
export function keysPanelHtml() {
  const keys = keyMap();
  return `<div class="hk-panel">${SLOT_GROUPS.map(gr => `<div class="hk-group"><h4>${esc(gr.name)}</h4><div class="hk-grid">${Array.from({ length: gr.n }, (_, i) => {
    const s = `${gr.g}${i + 1}`;
    return `<button type="button" class="hk-slot" data-hk="${s}"><span>${i + 1}</span><kbd>${keys[s] ? esc(keyLabel(keys[s])) : '없음'}</kbd></button>`;
  }).join('')}</div></div>`).join('')}
    <p class="muted small">${esc(HOTBAR.keysNote)}</p>
    <div class="row-btns"><button type="button" class="btn small" data-hk-reset>${icon('back', 13)}<span>기본 키로</span></button></div></div>`;
}
export function bindKeysPanel(box, redraw) {
  $$('[data-hk]', box).forEach(b => b.onclick = () => {
    if (capturing) return;
    const s = b.dataset.hk; capturing = true;
    $$('.hk-slot', box).forEach(x => x.classList.toggle('wait', x === b));
    b.querySelector('kbd').textContent = HOTBAR.pressKey;
    const done = () => { capturing = false; document.removeEventListener('keydown', grab, true); };
    const grab = async e => {
      if (['Shift', 'Control', 'Alt', 'Meta'].includes(e.key)) return;
      e.preventDefault(); e.stopPropagation();
      if (e.code === 'Escape') { done(); redraw(); return; }
      if (e.code === 'Backspace' || e.code === 'Delete') { done(); const k = { ...keyMap(), [s]: '' }; setKeys(k); redraw(); return; }
      const c = comboOf(e);
      if (comboBlocked(c)) { toast(HOTBAR.blocked(c || e.key), 'warn'); return; }
      done();
      const k = keyMap(), other = Object.keys(k).find(x => x !== s && k[x] === c);
      if (other) {
        const ok = await ask(HOTBAR.swapAsk(keyLabel(c), slotName(other), slotName(s)), { title: '이미 쓰는 키', ok: '서로 바꾸기', cancel: '그만두기' });
        if (!ok) { redraw(); return; }
        k[other] = k[s];
      }
      k[s] = c; setKeys(k); redraw();
    };
    document.addEventListener('keydown', grab, true);
  });
  const r = $('[data-hk-reset]', box); if (r) r.onclick = async () => { if (await ask(HOTBAR.resetKeysAsk, { title: '기본 키로', ok: '기본 키로' })) { setKeys(null); redraw(); } };
}
function slotName(s) { const g = SLOT_GROUPS.find(x => x.g === s[0]); return `${g?.name || ''} ${s.slice(1)}번`; }
