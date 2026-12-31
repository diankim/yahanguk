import { rpc, esc, icon, nameOf, toast, openLayer, closeLayers, closeModal, store, dbVersion } from './core.js';
import { NEAR, SPOT_SRC, SRC_SHUT } from './rules.js';

export const SRC_KINDS = [['gather', '채집'], ['meisho', '명소'], ['sites', '조사'], ['monsters', '요괴'], ['fish', '낚시']];
const srcCache = new Map();
let distKey = '', distP = null;
const distNow = () => { const key = `${store.character?.location || ''}|${store.character?.level || 0}`; if (key !== distKey || !distP) { distKey = key; distP = rpc('world_region_dist_me').then(r => r?.d || {}).catch(() => { distP = null; return {}; }); } return distP; };
let spotGen = 0;
const SRC_KEY = 'yh-src-v1', SRC_MAX = 120, SRC_BYTES = 300000, SRC_TTL = 12 * 3600000;
let keepP = null;
const keepOf = () => keepP ||= dbVersion().then(v => {
  const uid = store.user?.id || '', box = { k: `${uid}|${v || ''}`, m: {} };
  if (!uid || !v) { keepP = null; return box; }
  try { const j = JSON.parse(localStorage.getItem(SRC_KEY) || 'null'); if (j?.k === box.k && j.m) for (const [id, x] of Object.entries(j.m)) if (Date.now() - x.t < SRC_TTL) box.m[id] = x; } catch {}
  return box;
});
const keepSave = box => { try { let e = Object.entries(box.m).sort((a, b) => b[1].t - a[1].t).slice(0, SRC_MAX), t = JSON.stringify({ k: box.k, m: Object.fromEntries(e) }); while (t.length > SRC_BYTES && e.length > 1) { e = e.slice(0, Math.ceil(e.length * 0.7)); t = JSON.stringify({ k: box.k, m: Object.fromEntries(e) }); } box.m = Object.fromEntries(e); localStorage.setItem(SRC_KEY, t); } catch {} };
const plainOf = (id, spots) => {
  const c = srcCache.get(id); if (c && !(spots && c.g < spotGen)) return c.p;
  const g = spotGen, p = keepOf().then(box => {
    if (box.k.startsWith(`${store.user?.id || ''}|`) && box.m[id] && g === spotGen) return box.m[id].d;
    return rpc('world_item_sources_plain', { p_item: id }).then(d => { if (g === spotGen && box.k.startsWith(`${store.user?.id || ''}|`)) { box.m[id] = { t: Date.now(), d }; keepSave(box); } return d; });
  }).catch(e => { if (srcCache.get(id)?.p === p) srcCache.delete(id); throw e; });
  srcCache.set(id, { p, g }); return p;
};
const withNear = (s, d) => {
  if (!s) return s;
  const out = { ...s, near: {} };
  for (const [k] of SRC_KINDS) {
    const list = s[k] || []; let best = null;
    for (const r of list) { const x = d[r]; if (x && (!best || x[1] < best.c)) best = { r, h: x[0], c: x[1] }; }
    if (best) { out.near[k] = best; out[k] = [best.r, ...list.filter(r => r !== best.r)]; }
  }
  const w = r => d[r]?.[1] ?? Infinity;
  out.spots = (s.spots || []).map((g, i) => [g, i]).sort((a, b) => w(a[0].r) - w(b[0].r) || a[1] - b[1]).map(([g]) => g).slice(0, 10);
  return out;
};
export const itemSources = (id, { spots = true } = {}) => Promise.all([plainOf(id, spots), distNow()]).then(([s, d]) => withNear(s, d));
export const itemSourcesAll = itemSources;
export const dropSources = () => { spotGen++; keepOf().then(box => { box.m = {}; try { localStorage.removeItem(SRC_KEY); } catch {} }); };
const nowCache = new Map();
export function shopNow(id) {
  const c = nowCache.get(id); if (c && Date.now() < c.until) return c.p;
  const p = rpc('world_item_shop_now', { p_item: id }).then(r => { nowCache.set(id, { p, until: Math.min(new Date(r?.next_at).getTime() || 0, Date.now() + 600000) }); return r; }).catch(e => { nowCache.delete(id); throw e; });
  nowCache.set(id, { p, until: Date.now() + 600000 }); return p;
}
export function shopNowHtml(r, label) {
  if (!r?.sold) return '';
  const list = r.shops || [], hh = (new Date(r.next_at).getUTCHours() + 9) % 24;
  const body = list.length ? `${list.slice(0, 4).map(x => regionBtn(x, true)).join('')}${regionsMore('지금 파는 상점', list.map(nameOf), 4)}` : `<small class="muted">이번 회차엔 진열한 곳 없음 · ${hh}시에 바뀜</small>`;
  return `${label(r.always ? '늘 파는 상점' : '지금 파는 상점')}${body}`;
}

export const shutHtml = s => Number(s?.shut_n) > 0 ? `<small class="muted src-shut" data-tip="${esc(SRC_SHUT.tip)}">${esc(SRC_SHUT.line(Number(s.shut_n)))}</small>` : '';
export const nearTag = h => h == null ? '' : `<small class="src-near" data-tip="${esc(NEAR.tip)}">${esc(NEAR.tag(h))}</small>`;
export const regionBtn = (r, withIcon = false, near = null) => `<button type="button" class="q-link src-go${near == null ? '' : ' near'}" data-src-go="${esc(r)}" title="지도에서 보기">${withIcon ? icon('map', 12) : ''}<span>${esc(nameOf(r))}</span>${nearTag(near)}</button>`;
export const nearOf = (s, k) => s?.near?.[k] || null;
export const nearAny = s => Object.values(s?.near || {}).reduce((a, x) => !a || Number(x.c) < Number(a.c) ? x : a, null);
export const nearH = (near, r) => near && near.r === r ? near.h : null;
export const moreBtn = (n, attrs) => n > 0 ? `<button type="button" class="q-link src-more" ${attrs}>외 ${n}곳</button>` : '';
export const sourcesMore = (id, n) => moreBtn(n, `data-src-more="${esc(id)}"`);
export const regionsMore = (title, names, shown) => moreBtn(names.length - shown, `data-region-list="${esc(JSON.stringify({ t: title, r: names }))}"`);
export const sourcePlaces = s => { const all = [...new Set(SRC_KINDS.flatMap(([k]) => s?.[k] || []))], a = nearAny(s); return a && all.includes(a.r) ? [a.r, ...all.filter(x => x !== a.r)] : all; };
export const sourceTotal = s => Math.max(sourcePlaces(s).length, ...SRC_KINDS.map(([k]) => Number(s?.[`${k}_n`]) || 0));

export async function goRegion(name) {
  const { focusRegion } = await import('./views/map.js');
  closeLayers(); closeModal(); focusRegion(name); window.yahangGo('map', 'world');
}

export function openRegionList(title, sections) {
  const body = sections.filter(x => x.html || (x.names || []).length).map(x => x.html || `${x.label ? `<h3 class="sub-h">${esc(x.label)} <small class="muted">${x.names.length}곳 · ${x.near ? NEAR.head : '낮은 레벨부터'}</small></h3>` : ''}
    <div class="src-all">${x.names.map(r => regionBtn(r, false, nearH(x.near, r))).join('')}</div>`).join('') || '<p class="muted">-</p>';
  openLayer({ title, body: `<p class="muted small">지역 이름을 누르면 지도에서 짚어 줍니다.</p>${body}` });
}

function spotsHtml(s) {
  const groups = (s.spots || []).filter(g => (g.list || []).length);
  if (!groups.length) return '';
  const n = Math.max(Number(s.spots_n) || 0, 1), shown = groups.reduce((a, g) => a + Number(g.k || 0), 0);
  return `<h3 class="sub-h">${esc(SPOT_SRC.label)} <small class="muted">${esc(SPOT_SRC.count(n))} · ${esc(NEAR.head)}</small></h3>
    <div class="src-spots-all">${groups.map(g => `<div class="src-spot-g">${regionBtn(g.r, false, nearH(s.near?.gather, g.r))}<ul>${g.list.map(x => `<li>${esc(x.n)} › ${esc(x.s)}</li>`).join('')}${g.k > g.list.length ? `<li class="muted">${esc(SPOT_SRC.more(g.k - g.list.length))}</li>` : ''}</ul></div>`).join('')}</div>
    ${n > shown ? `<p class="muted small">${esc(SPOT_SRC.cut(groups.length, n - shown))}</p>` : ''}`;
}

export async function openAllSources(id) {
  let s;
  try { s = await itemSourcesAll(id) || {}; } catch (e) { toast(e.message, 'error'); return; }
  openRegionList(`${nameOf(id)} · 얻는 곳`, [{ html: spotsHtml(s) }, ...SRC_KINDS.map(([k, label]) => ({ label, names: s[k] || [], near: nearOf(s, k) })), { html: shutHtml(s) }]);
}

document.addEventListener('click', e => {
  const go = e.target.closest?.('[data-src-go]'), more = e.target.closest?.('[data-src-more]'), list = e.target.closest?.('[data-region-list]');
  if (!go && !more && !list) return;
  e.preventDefault(); e.stopPropagation();
  if (go) goRegion(go.dataset.srcGo);
  else if (more) openAllSources(more.dataset.srcMore);
  else { let v; try { v = JSON.parse(list.dataset.regionList); } catch { return; } openRegionList(v.t, [{ label: '', names: v.r || [] }]); }
});
