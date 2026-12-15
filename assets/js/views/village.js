import { $, $$, esc, icon, fmt, act, rpc, ask, guard, bar, store, toast } from '../core.js';
import { loading, errorBox, catItem, rarRow, foldOpen } from './common.js';
import { VILLAGE } from '../rules.js';
import '../sources.js';
import { helpQ } from '../tips.js';
import { hqOf, baseOf } from '../hq.js';
import { openItemPick, pickRows } from './itempick.js';
import { giveable, untradeNote } from './services.js';
import { folkImage } from '../village/folk.js';
import { villageArt } from '../village/scene.js';
import { playDialogue } from '../factionquest.js';

let el = null, snap = null, sel = null;

export async function render(root, sub) {
  el = root; snap = null; sel = sub || null;
  el.innerHTML = head() + loading();
  el.addEventListener('click', onClick);
  await reload();
}
export function destroy() { el?.removeEventListener('click', onClick); el = null; snap = null; }

const head = () => `<div class="view-head"><div><p class="eyebrow">${icon('home', 14)} 건넛누리</p><h1>${esc(VILLAGE.title)}${helpQ(VILLAGE.tip(), VILLAGE.title)}</h1></div></div>`;

async function reload() {
  try { draw(await rpc('world_village_view', { p_village: sel })); }
  catch (e) { if (el) el.innerHTML = head() + errorBox(e); }
}

const portrait = (f, scale = 4) => {
  const art = VILLAGE.kinds?.[f.kind]?.art, prop = VILLAGE.jobs?.[f.job]?.prop;
  const url = art ? folkImage(art, { v: Number(f.look) || 0, prop, scale }) : '';
  return url ? `<img class="vg-face" src="${url}" alt="" width="${30 * scale}" height="${36 * scale}">` : '';
};
const who = f => `${esc(VILLAGE.kindName(f.kind))} · ${esc(VILLAGE.natureName(f.nature))} · ${esc(VILLAGE.jobName(f.job))}`;

function tabs(v) {
  return `<div class="vg-tabs" role="tablist">${(v.villages || []).map(x => `<button type="button" role="tab" class="vg-tab${x.key === v.sel ? ' on' : ''}${x.open ? '' : ' shut'}" data-vg-tab="${esc(x.key)}" aria-selected="${x.key === v.sel}">
    <b>${esc(x.name)}${x.cur ? `<i class="vg-dot" title="지금 짓는 집이 있는 마을"></i>` : ''}</b><small>${x.stage}/${x.stages}단계 · 주민 ${x.n}/${x.cap}</small></button>`).join('')}</div>`;
}

function slotRow(s, w) {
  const done = s.got >= s.need, can = w.full || s.g === 'ship';
  const label = s.item ? `<button type="button" class="q-link" data-vg-info="${esc(s.item)}">${esc(s.name || s.item)}</button>`
    : esc(VILLAGE.actName(s.act));
  const have = s.item ? `<small class="muted">가진 것 ${fmt.num(s.have || 0)}${s.have_st ? ` · 창고 ${fmt.num(s.have_st)}` : ''}</small>`
    : (s.avail != null ? `<small class="muted">알릴 수 있는 것 ${fmt.num(s.avail)}</small>` : '');
  return `<li class="vg-slot ${s.item ? rarRow(s.item) : ''}${done ? ' done' : ''}${can ? '' : ' far'}">
    <div class="vg-slot-top"><span class="vg-g">${esc(VILLAGE.groupName(s.g))}</span><b>${label}</b><span class="vg-n">${fmt.num(s.got)} / ${fmt.num(s.need)}</span></div>
    ${bar(s.got, s.need, done ? 'ok' : '')}
    <div class="vg-slot-sub"><small>${esc(VILLAGE.todayLine(s.today, s.cap))}${s.mine ? ` · 내가 보탠 것 ${fmt.num(s.mine)}` : ''}</small>${have}</div></li>`;
}

function houseCard(v) {
  const h = v.cur, w = v.where || {}, vil = VILLAGE.village(h.village) || {};
  const hand = (h.slots || []).some(s => s.task && (s.avail || 0) > 0 && s.got < s.need && s.today < s.cap);
  const giveRows = (h.slots || []).some(s => s.item && (w.full || s.g === 'ship') && s.got < s.need && s.today < s.cap && (s.have || 0) + (w.storage ? s.have_st || 0 : 0) > 0);
  return `<section class="card vg-house"><div class="vg-house-head">${portrait(h, 3)}<div>
      <p class="eyebrow">${esc(vil.name || '')} · ${h.seq}번째 집 · ${esc(VILLAGE.tile)}</p>
      <h2>${esc(h.name)}의 집${helpQ(VILLAGE.handTip, '손 보태기')}</h2>
      <p class="muted small">${who(h)} · ${esc(VILLAGE.givers(h.givers || 0))}${Number(h.share) > 0 ? ` · <b>${esc(VILLAGE.share(h.share))}</b>` : ''}</p>
      ${h.story ? `<p class="vg-story">${esc(h.story)}</p>` : ''}</div></div>
    ${w.why ? `<p class="hint">${icon('pin', 14)} ${esc(w.why)} ${vil.name ? `<button type="button" class="q-link src-go" data-src-go="${esc(vil.name)}" title="지도에서 보기">${icon('map', 12)}<span>${esc(vil.name)}</span></button>` : ''}</p>` : ''}
    <ul class="vg-slots">${(h.slots || []).map(s => slotRow(s, w)).join('')}</ul>
    <div class="vg-acts">
      <button type="button" class="btn primary" data-here="마을 일감" data-vg-give ${w.ship && giveRows ? '' : 'disabled'}>${icon('bag', 16)}<span>물품 보태기</span></button>
      ${w.full ? `<button type="button" class="btn" data-here="마을 일감" data-vg-report ${hand ? '' : 'disabled'}>${icon('check', 16)}<span>손 보태기 알리기</span></button>` : ''}
    </div></section>`;
}

function folkCard(f, v) {
  const st = VILLAGE.aff?.stages || [0, 50, 150, 300], top = st[st.length - 1], next = st.find(x => x > f.aff) ?? top;
  const t = v.today, other = t && t.house !== f.id, here = v.sel_here;
  const why = !here ? VILLAGE.farFolk : other ? VILLAGE.dayUsed(t.name || '다른 주민') : '';
  const off = !!why;
  return `<li class="vg-folk">${portrait(f, 2)}<div class="vg-folk-body">
      <b>${esc(f.name)}</b> <small class="muted">${who(f)}</small>
      <div class="vg-aff"><small>${esc(VILLAGE.affName(f.stage))} · 친밀도 ${fmt.num(f.aff)}${f.aff < top ? ` / ${next}` : ''}</small>${bar(Math.min(f.aff, top), top, 'gold')}</div>
      ${f.ask ? `<small class="vg-ask">${icon('chest', 12)} ${esc(VILLAGE.askLine(f.ask))}${f.ask.line ? ` — ${esc(f.ask.line)}` : ''}</small>` : ''}
      <div class="vg-folk-acts" ${off ? `title="${esc(why)}"` : ''}>
        <button type="button" class="btn small" data-here="마을 주민" data-vg-act="talk" data-id="${f.id}" ${off || f.talked ? 'disabled' : ''}>${icon('chat', 14)}<span>이야기</span></button>
        <button type="button" class="btn small" data-here="마을 주민" data-vg-act="gift" data-id="${f.id}" ${off || f.gifted ? 'disabled' : ''}>${icon('heart', 14)}<span>선물</span></button>
        ${f.ask ? `<button type="button" class="btn small" data-here="마을 주민" data-vg-act="ask" data-id="${f.id}" ${off || f.asked ? 'disabled' : ''}>${icon('check', 14)}<span>부탁 들어주기</span></button>` : ''}
      </div></div></li>`;
}

function draw(v) {
  if (!el) return;
  snap = v; sel = v.sel;
  const s = (v.villages || []).find(x => x.key === v.sel) || {};
  const folks = v.folks || [], album = v.album || [];
  el.innerHTML = `${head()}${tabs(v)}
    <div class="vg-scene${s.stage ? '' : ' off'}">${villageArt(s.name, s.stage, true)}<div class="vg-scene-cap"><b>${esc(s.name || '')}</b><small>${esc(VILLAGE.stageName(s.stage || 0))} · ${s.stage || 0}/${s.stages || 0}단계</small></div></div>
    ${s.open === false ? `<p class="hint">${esc(VILLAGE.closed)}</p>` : s.why && !s.stage ? `<p class="muted small vg-why">${esc(s.why)}</p>` : ''}
    <div class="vg-wrap">${houseCard(v)}
      <section class="card vg-folks"><h2>${esc(s.name || '')} 주민 <small class="muted">${folks.length}/${s.cap || 0}</small>${helpQ(VILLAGE.folkTip(), '주민')}</h2>
        ${folks.length ? `<ul class="vg-folk-list">${folks.map(f => folkCard(f, v)).join('')}</ul>` : '<p class="muted small">아직 이사 온 주민이 없습니다.</p>'}
        ${album.length ? `<details class="vg-album" data-fold="vg-album" ${foldOpen('vg-album', false) ? 'open' : ''}><summary>떠난 오랜 벗 ${album.length}</summary><ul>${album.map(a => `<li>${portrait(a, 1)}<span><b>${esc(a.name)}</b><small class="muted">${esc(VILLAGE.village(a.village)?.name || '')} · ${who(a)}</small></span></li>`).join('')}</ul></details>` : ''}
      </section></div>`;
}

function giveRowsOf(v) {
  const h = v.cur, w = v.where || {}, inv = store.character?.inventory || {}, rows = [];
  for (const s of h.slots || []) {
    if (!s.item || !(w.full || s.g === 'ship') || s.got >= s.need) continue;
    const room = Math.max(0, Math.min(s.cap - s.today, s.need - s.got)); if (!room) continue;
    const it = catItem(s.item) || {};
    const n = Number(inv[s.item]) || 0, nh = Number(inv[hqOf(s.item)]) || 0, st = w.storage ? Math.max(0, (s.have_st || 0)) : 0;
    const sub = `${VILLAGE.groupName(s.g)} · ${VILLAGE.todayLine(s.today, s.cap)}`;
    if (n + st > 0) rows.push({ id: s.item, name: s.name, have: n + st, max: Math.min(room, n + st), sub });
    if (nh > 0) rows.push({ id: hqOf(s.item), name: `${s.name} (우수)`, have: nh, max: Math.min(room, nh), sub, tier: it.tier });
  }
  return pickRows(rows, rows.map(r => catItem(r.id)).filter(Boolean));
}

async function give(btn) {
  const rows = giveRowsOf(snap);
  openItemPick({ title: `${snap.cur.name}의 집에 보탤 물품`, rows, many: true, okText: '보태기',
    note: `<p class="muted small">칸마다 하루에 그 칸 목표의 1/${VILLAGE.day_div}까지 보탭니다.${snap.where?.storage ? ' 가방에 모자라면 창고에서 꺼내 씁니다.' : ''}</p>`,
    onDone: async p => {
      const items = Object.fromEntries(Object.entries(p || {}).filter(([, n]) => n > 0));
      if (!Object.keys(items).length) return;
      const r = await guard(btn, () => act('world_village_give', { p_items: items, p_report: false }));
      after(r);
    } });
}

function after(r) {
  if (!r) return;
  if (r.moved) toast(`${r.moved.moved}의 집이 다 지어졌습니다.`, 'ok');
  if (r.view) draw(r.view);
}

async function folkAct(kind, id, btn) {
  const f = (snap.folks || []).find(x => String(x.id) === String(id)); if (!f) return;
  if (kind === 'ask') {
    if (!(await ask(`${f.ask.name} ${f.ask.n}개를 ${f.name}에게 건넵니다.`, { title: '부탁 들어주기', ok: '건네기' }))) return;
    return show(f, await guard(btn, () => act('world_village_act', { p_house: f.id, p_act: 'ask', p_item: null })));
  }
  if (kind === 'gift') {
    const have = store.character?.inventory || {}, ref = new Map();
    for (const id2 of Object.keys(have)) { const c = catItem(id2); if (c) ref.set(id2, c); }
    const likes = new Set(f.likes || []);
    const rows = pickRows(giveable(have, ref, false).map(([i, n]) => ({ id: i, have: n, max: 1, ...(likes.has(baseOf(i)) ? { tag: VILLAGE.likeTag, like: 1 } : {}) })), [...ref.values()])
      .sort((a, b) => (b.like || 0) - (a.like || 0));
    const head = `<p class="vg-like">${icon('heart', 14)} ${esc(VILLAGE.likeHead(f.like_name, rows.filter(r => r.like).length))}</p>`;
    return openItemPick({ title: `${f.name}에게 건넬 물품`, head, rows, note: untradeNote(have, ref, false),
      onDone: async item => show(f, await guard(btn, () => act('world_village_act', { p_house: f.id, p_act: 'gift', p_item: item }))) });
  }
  return show(f, await guard(btn, () => act('world_village_act', { p_house: f.id, p_act: 'talk', p_item: null })));
}

function show(f, r) {
  if (!r) return;
  if (r.view) draw(r.view);
  if (r.line) playDialogue({ title: f.name, cast: { f: { name: f.name } }, lines: [{ s: 'f', t: r.line }] });
}

function onClick(e) {
  const t = e.target.closest('[data-vg-tab],[data-vg-give],[data-vg-report],[data-vg-act],[data-vg-info]'); if (!t || !snap) return;
  if (t.closest('.here-locked')) return;
  if (t.dataset.vgTab) { sel = t.dataset.vgTab; history.replaceState(null, '', `#/village/${sel}`); return reload(); }
  if (t.dataset.vgInfo) return import('./item.js').then(x => x.openItemInfo(t.dataset.vgInfo));
  if (t.hasAttribute('data-vg-give')) return give(t);
  if (t.hasAttribute('data-vg-report')) return guard(t, () => act('world_village_give', { p_items: {}, p_report: true })).then(after);
  if (t.dataset.vgAct) return folkAct(t.dataset.vgAct, t.dataset.id, t);
}
