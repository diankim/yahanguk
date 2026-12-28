import { esc, icon, openLayer, toast, friendlyError, rpc, $, $$ } from './core.js';
import { catalogList, catItem } from './views/common.js';
import { ITEM_LINK } from './rules.js';

let byName = null, seenLen = 0;
function names() {
  const list = catalogList() || [];
  if (byName && seenLen === list.length) return byName;
  byName = new Map(); seenLen = list.length;
  for (const it of list) if (it?.name && it.id && (!byName.has(it.name) || /^of_/.test(byName.get(it.name)))) byName.set(it.name, it.id);
  return byName;
}
export const itemIdByName = n => names().get(String(n || '').trim()) || null;

const LINK_RE = /\/"([^"\n]{1,40})"/g;
export function linkItems(raw, escFn = esc) {
  const s = String(raw ?? ''); let out = '', last = 0;
  for (const m of s.matchAll(LINK_RE)) {
    const id = itemIdByName(m[1]); if (!id) continue;
    out += escFn(s.slice(last, m.index)) + `<a class="item-link r-${esc(catItem(id)?.rarity || 'common')}" data-itemlink="${esc(id)}" href="#">${esc(m[1].trim())}</a>`;
    last = m.index + m[0].length;
  }
  return last ? out + escFn(s.slice(last)) : escFn(s);
}

let bound = false;
export function bindItemLinks() {
  if (bound) return; bound = true;
  document.addEventListener('click', async e => {
    const a = e.target.closest?.('[data-itemlink]'); if (!a) return;
    e.preventDefault();
    const { openItemInfo } = await import('./views/item.js');
    openItemInfo(a.dataset.itemlink);
  });
}

export function searchItems(q, n = 8) {
  const k = String(q || '').trim(); if (!k) return [];
  const hits = [];
  for (const [nm, id] of names()) { const i = nm.indexOf(k); if (i >= 0) hits.push([i, nm.length, nm, id]); }
  hits.sort((a, b) => a[0] - b[0] || a[1] - b[1] || a[2].localeCompare(b[2], 'ko'));
  return hits.slice(0, n).map(([, , nm, id]) => ({ name: nm, id }));
}

export function linkQuery(text, caret) {
  const before = String(text).slice(0, caret);
  const cm = /^\/아이템(?:\s+검색)?\s*"([^"\n]*)$/.exec(before);
  if (cm) return cm[1].trim() ? { start: before.length - cm[1].length - 1, q: cm[1], cmd: true } : null;
  const i = before.lastIndexOf('/"');
  if (i < 0) return null;
  const q = before.slice(i + 2);
  if (q.includes('"') || q.includes('\n') || !q.trim()) return null;
  return { start: i, q };
}

export function suggestHtml(list) {
  return list.length ? list.map(x => `<button type="button" class="il-opt r-${esc(catItem(x.id)?.rarity || 'common')}" data-ilpick="${esc(x.name)}">${esc(x.name)}</button>`).join('') : `<span class="muted small">${esc(ITEM_LINK.none)}</span>`;
}

export function insertLink(textarea, name, at = null) {
  const v = textarea.value, caret = textarea.selectionStart ?? v.length;
  const q = at || linkQuery(v, caret);
  const ins = q?.cmd ? `"${name}"` : `/"${name}" `;
  const nv = q ? v.slice(0, q.start) + ins + v.slice(caret) : v.slice(0, caret) + (caret && !/\s$/.test(v.slice(0, caret)) ? ' ' : '') + ins + v.slice(caret);
  textarea.value = nv.slice(0, Number(textarea.maxLength) > 0 ? textarea.maxLength : nv.length);
  const pos = Math.min(textarea.value.length, (q ? q.start : caret + (caret && !/\s$/.test(v.slice(0, caret)) ? 1 : 0)) + ins.length);
  textarea.setSelectionRange?.(pos, pos);
  textarea.dispatchEvent(new Event('input', { bubbles: true }));
}

const WHERE = [['bag', '가방'], ['storage', '창고'], ['market', '거래소 등록'], ['overflow', '짐 보따리'], ['letter', '받지 않은 서신'], ['house', '별채 곳간'], ['placed', '별채에 놓음']];
export async function openWhere(id) {
  let r;
  try { r = await rpc('world_item_where', { p_item: id }); } catch (e) { toast(friendlyError(e), 'error'); return; }
  const rows = r?.rows || [];
  const body = rows.map(x => {
    const nm = catItem(x.id)?.name || x.id;
    const cells = WHERE.filter(([k]) => x[k] != null).map(([k, l]) => `<tr><th>${l}</th><td>${(x[k] || 0).toLocaleString()}${k === 'bag' && x.worn ? ` <small class="muted">${esc(ITEM_LINK.worn)}</small>` : ''}</td></tr>`).join('');
    const total = WHERE.reduce((s, [k]) => s + (k === 'placed' ? 0 : x[k] || 0), 0) + (x.placed || 0);
    const ward = x.wardrobe == null ? '' : `<tr><th>옷장</th><td>${x.wardrobe ? '있음' : '없음'}</td></tr>`;
    return `<h4 class="iw-h r-${esc(catItem(x.id)?.rarity || 'common')}">${esc(nm)}</h4><table class="iw-t">${cells}${ward}<tr class="iw-sum"><th>합계</th><td><b>${total.toLocaleString()}</b></td></tr></table>`;
  }).join('');
  const el = openLayer({ title: ITEM_LINK.whereTitle, narrow: true, body: `<div class="iw">${body}<p class="muted small">${esc(ITEM_LINK.whereNote)}</p><div class="btn-row"><button class="btn" data-itemlink="${esc(id)}">${icon('scroll', 14)} 물품 정보 보기</button></div></div>` });
  return el;
}

export async function itemCommand(q) {
  const k = String(q || '').trim();
  if (!k) { toast(ITEM_LINK.cmdUsage, 'error'); return; }
  const exact = itemIdByName(k);
  if (exact) return openWhere(exact);
  const hits = searchItems(k, 30);
  if (!hits.length) { toast(ITEM_LINK.none, 'error'); return; }
  if (hits.length === 1) return openWhere(hits[0].id);
  const el = openLayer({ title: ITEM_LINK.pickTitle(k), narrow: true, body: `<div class="il-pick">${hits.map(x => `<button type="button" class="il-opt r-${esc(catItem(x.id)?.rarity || 'common')}" data-wherepick="${esc(x.id)}">${esc(x.name)}</button>`).join('')}</div>` });
  $$('[data-wherepick]', el).forEach(b => b.onclick = () => { el.close?.(); openWhere(b.dataset.wherepick); });
}
