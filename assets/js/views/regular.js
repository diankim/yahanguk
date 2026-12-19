import { $, $$, esc, icon, fmt, act, rpc, ask, guard, openModal, bar } from '../core.js';
import { REGULAR } from '../rules.js';
import { rarRow } from './common.js';
import { helpQ } from '../tips.js';
import { kinSectionHtml, bindKinSection } from '../kin.js';
import { regionBtn } from '../sources.js';

const hearts = n => `<span class="rg-hearts" aria-label="친밀도 ${n}단계">${[1, 2, 3, 4, 5].map(i => `<i class="${i <= n ? 'on' : ''}">${icon('heart', 13)}</i>`).join('')}</span>`;
const haveOf = o => (o.have || 0) + (o.have_st || 0);
const haveHqOf = o => (o.hq_have || 0) + (o.hq_st || 0);

const dayFull = v => (v.today?.cap || 0) > 0 && (v.today?.n || 0) >= v.today.cap;
const leftText = (left, today, cap) => cap > 0 && today >= cap ? '오늘 납품 다 함' : `오늘 주문 ${left}개 남음`;

function taskCard(o, v) {
  const n = Math.min(o.prog || 0, o.qty), ready = n >= o.qty, off = o.done || !v.can?.give || !ready;
  return `<li class="rg-order task ${o.done ? 'done' : ready && !dayFull(v) ? 'ready' : ''}">
    <header><b>${esc(REGULAR.taskName(o))}</b>${o.type === 'act' && REGULAR.actHelp?.[o.act] ? helpQ(REGULAR.actHelp[o.act](), o.name) : ''}<span class="chip">${o.qty}${REGULAR.taskUnit(o)}</span>${o.done ? `<span class="chip ok">${icon('check', 12)}보고함</span>` : ''}</header>
    <small class="muted">${esc(REGULAR.taskWhere)}${helpQ(REGULAR.taskTip(o), '탐사 주문')}</small>
    <div class="rg-bar">${bar(n, o.qty, 'gold')}<small class="muted">${fmt.num(n)} / ${fmt.num(o.qty)}${ready || o.done ? '' : ` · ${fmt.num(o.qty - n)}${REGULAR.taskUnit(o)} 남음`}</small></div>
    <small class="rg-pay">${esc(v.line_name)} 경험 +${fmt.num(v.xp)} · ${fmt.jeon(o.gil)} · 친밀도 +${REGULAR.aff.give}</small>
    <div class="btn-row">${o.type === 'kill' && o.region_name ? regionBtn(o.region_name, true) : ''}${o.done ? '' : `<button type="button" class="btn small primary" data-here="연담 납품" data-rg-give="${o.i}" ${off ? 'disabled' : ''}>보고</button>`}</div></li>`;
}

function orderCard(o, v) {
  if (o.type === 'act' || o.type === 'kill') return taskCard(o, v);
  const h = haveOf(o), hq = haveHqOf(o), off = o.done || !v.can?.give;
  return `<li class="rg-order ${rarRow(o.id)} ${o.done ? 'done' : h + hq >= o.qty && !dayFull(v) ? 'ready' : ''}">
    <header><button type="button" class="linkish" data-rg-info="${esc(o.id)}"><b>${esc(o.name)}</b></button><span class="chip">${o.qty}개</span>${o.done ? `<span class="chip ok">${icon('check', 12)}넘김</span>` : ''}</header>
    ${REGULAR.isMeat(o.id) ? `<small class="rg-hunt">${icon('sword', 12)}${esc(REGULAR.huntLine(o.name))}</small>` : ''}
    <small class="muted">${o.tier}단계 · 가방 ${fmt.num(o.have || 0)}${o.have_st ? ` · 창고 ${fmt.num(o.have_st)}` : ''}${o.hq_ok ? ` · 우수 ${fmt.num(hq)}` : ''}</small>
    <small class="rg-pay">${esc(v.line_name)} 경험 +${fmt.num(v.xp)} · ${fmt.jeon(o.gil)} · 친밀도 +${REGULAR.aff.give}${o.hq_ok ? ` <span class="muted">(우수품 경험 +${fmt.num(v.xp_fine)} · ${fmt.jeon(o.gil_fine ?? o.gil)} · 친밀도 +${REGULAR.aff.hq})</span>` : ''}</small>
    <div class="btn-row"><button type="button" class="q-link" data-rg-src="${esc(o.id)}">${icon('pin', 12)}얻는 곳</button>
      ${o.done ? '' : `${o.hq_ok && hq >= o.qty ? `<button type="button" class="btn small" data-here="연담 납품" data-rg-give="${o.i}" data-hq="1" ${off ? 'disabled' : ''}>우수품 넘기기</button>` : ''}
      <button type="button" class="btn small primary" data-here="연담 납품" data-rg-give="${o.i}" ${off || h + hq < o.qty ? 'disabled' : ''}>넘기기</button>`}</div></li>`;
}

function body(v) {
  const top = v.next == null, from = REGULAR.stageAt(v.stage), to = v.next ?? v.cap;
  return `<div class="rg">
    <p class="eyebrow">${esc(v.place || '')} · ${esc(v.line_label ? `${v.line_label}(${v.line_name})` : v.line_name)} 연담${helpQ(REGULAR.tip(), '연담 안내')}</p>
    ${(v.others || []).length ? `<div class="btn-row rg-others"><small class="muted">${esc(REGULAR.othersLine)}</small>${v.others.map(x => `<button type="button" class="btn small" data-rg-other="${esc(x.npc)}">${icon('heart', 12)}${esc(x.short)}</button>`).join('')}</div>` : ''}
    <div class="rg-head">${hearts(v.stage)}<b>친밀도 ${v.stage}단계</b>
      ${top ? `<small class="ok">가장 높은 단계</small>` : `<div class="rg-bar">${bar(v.aff - from, to - from || 1, 'gold')}<small class="muted">${fmt.num(v.aff)} / ${fmt.num(to)} · 다음 단계까지 ${fmt.num(to - v.aff)}</small></div>`}</div>
    <ol class="rg-quests">${(v.quests || []).map(q => `<li class="${q.done ? 'done' : q.open ? 'now' : ''}" title="${esc(q.done ? '마침' : q.open ? '열림 — 일지 › 보조 퀘스트' : `친밀도 ${q.n}단계에 열림`)}"><b>${q.n}</b>${q.done ? icon('check', 12) : q.open ? icon('scroll', 12) : icon('knot', 12)}</li>`).join('')}
      <li class="rg-title" title="${esc(REGULAR.titleTip(v.short))}">${icon('spark', 13)}<small>${esc(v.title || '')}</small></li></ol>
    <p class="muted small">오늘 납품 ${fmt.num(v.today?.n || 0)} / ${fmt.num(v.today?.cap || 0)} <span>· 모든 연담 합쳐</span> · 내 ${esc(v.line_name)} ${v.rank}단계</p>
    <ul class="rg-orders">${(v.orders || []).map(o => orderCard(o, v)).join('')}</ul>
    ${v.can?.give ? '' : `<p class="hint">${icon('pin', 14)} ${esc(v.can?.why || '')}</p>`}
    <p class="muted small">${v.storage ? '가방에 모자란 것은 창고에서 꺼내 넘깁니다.' : '가방에 든 것만 넘깁니다.'} 장착 중·잠금·강화한 장비는 빠집니다.</p>
    <div class="kin-host"></div>
  </div>`;
}

function drawKin(m, k) {
  const box = $('.kin-host', m); if (!box) return;
  if (k) m._kin = k; else k = m._kin;
  box.innerHTML = kinSectionHtml(k);
  bindKinSection(box, k, nv => drawKin(m, nv));
}

function loadKin(m, npc) {
  if (m._kin && m._kin.npc === npc) { drawKin(m); return; }
  rpc('world_kin_view', { p_npc: npc }).then(k => drawKin(m, k)).catch(() => {});
}

function draw(m, v) {
  const box = $('.rg-host', m); if (!box) return;
  box.innerHTML = body(v);
  loadKin(m, v.npc);
  $$('[data-rg-info]', box).forEach(b => b.onclick = () => import('./item.js').then(x => x.openItemInfo(b.dataset.rgInfo)));
  $$('[data-rg-src]', box).forEach(b => b.onclick = () => import('../sources.js').then(x => x.openAllSources(b.dataset.rgSrc)));
  $$('[data-rg-other]', box).forEach(b => b.onclick = () => guard(b, () => loadInto(m, b.dataset.rgOther)));
  $$('[data-rg-give]', box).forEach(b => b.onclick = async () => {
    const o = (v.orders || []).find(x => x.i === Number(b.dataset.rgGive)); if (!o) return;
    if (o.type === 'act' || o.type === 'kill') {
      const r = await guard(b, () => act('world_regular_give', { p_npc: v.npc, p_order: o.i, p_fine: false }));
      if (r?.view) { draw(m, r.view); if (r.stage_up) window.dispatchEvent(new CustomEvent('yh-regular-stage', { detail: r })); }
      return;
    }
    const hq = b.dataset.hq === '1';
    const mix = !hq && haveOf(o) < o.qty ? ` (보통 ${fmt.num(haveOf(o))}개 + 우수품 ${fmt.num(o.qty - haveOf(o))}개)` : '';
    if (!(await ask(`「${o.name}${hq ? ' (우수)' : ''}」 ${o.qty}개${mix}를 ${v.short}에게 넘길까요?`, { title: '연담 납품', ok: '넘기기' }))) return;
    const r = await guard(b, () => act('world_regular_give', { p_npc: v.npc, p_order: o.i, p_fine: hq }));
    if (r?.view) { draw(m, r.view); if (r.stage_up) window.dispatchEvent(new CustomEvent('yh-regular-stage', { detail: r })); }
  });
}

async function loadInto(m, npc) {
  const v = await rpc('world_regular_view', { p_npc: npc });
  const t = $('.modal-head h2, .modal-title', m); if (t) t.textContent = `연담 · ${v.name}`;
  draw(m, v);
  m.dataset.rgNpc = v.npc || npc || '';
}
const RG_BACK = 'yh-rg-back', viewOf = h => (h || '').split('/')[1] || '';
window.addEventListener('yh-leave-for-craft', () => {
  const m = [...document.querySelectorAll('[data-rg-npc]')].pop(); if (!m?.isConnected) return;
  const mb = m.querySelector('.modal-body') || m;
  try { sessionStorage.setItem(RG_BACK, JSON.stringify({ npc: m.dataset.rgNpc || null, view: viewOf(location.hash), hash: location.hash, y: window.scrollY, my: mb.scrollTop, at: Date.now() })); } catch {}
});
window.addEventListener('hashchange', () => {
  let b = null; try { b = JSON.parse(sessionStorage.getItem(RG_BACK) || 'null'); } catch {}
  if (!b) return;
  if (viewOf(location.hash) !== b.view) { if (viewOf(location.hash) !== 'bag') try { sessionStorage.removeItem(RG_BACK); } catch {} return; }
  if (Date.now() - b.at > 30 * 60e3) { try { sessionStorage.removeItem(RG_BACK); } catch {} return; }
  if (b.hash && location.hash !== b.hash) { location.hash = b.hash; return; }
  try { sessionStorage.removeItem(RG_BACK); } catch {}
  const t0 = Date.now(), here = location.hash;
  const back = () => {
    if (location.hash !== here) return;
    const max = document.documentElement.scrollHeight - innerHeight;
    if ((b.y || 0) > max + 1 && Date.now() - t0 < 2500) return setTimeout(back, 120);
    window.scrollTo(0, b.y || 0);
    openRegular(b.npc).then(m => { const mb = m?.querySelector('.modal-body'), t1 = Date.now(); if (!mb || !b.my) return; const fit = () => { if (!mb.isConnected) return; mb.scrollTop = b.my; if (Math.abs(mb.scrollTop - b.my) > 2 && Date.now() - t1 < 2000) setTimeout(fit, 120); }; fit(); });
  };
  setTimeout(back, 400);
});

export async function openRegular(npc = null) {
  const m = openModal({ title: '연담', wide: true, body: '<div class="rg-host"><div class="loading"><span class="spinner"></span>불러오는 중…</div></div>' });
  try {
    await loadInto(m, npc);
  } catch (e) {
    const box = $('.rg-host', m); if (box) box.innerHTML = `<p class="hint warn">${esc(e.message || '불러오지 못했습니다.')}</p>`;
  }
  return m;
}

export function regularListHtml(d) {
  const list = d?.list || [];
  if (!list.length) return `<p class="muted small">${esc(REGULAR.none)}</p>`;
  return `<p class="muted small">오늘 납품 ${fmt.num(d.today || 0)} / ${fmt.num(d.cap || 0)} · 모든 연담 합쳐${helpQ(REGULAR.tip(), '연담 안내')}</p>
    <ul class="rg-list">${list.map(x => `<li><button type="button" class="rg-row" data-rg-open="${esc(x.npc)}" data-rg-region="${esc(x.region)}">
      ${hearts(x.stage)}<b>${esc(x.name)}</b><small class="muted">${esc(x.line_name)} · ${esc(x.place)}</small>
      <small class="${x.left > 0 && !(d.cap > 0 && d.today >= d.cap) ? '' : 'muted'}">${leftText(x.left, d.today || 0, d.cap || 0)}</small></button></li>`).join('')}</ul>`;
}

export const regularTiles = b => (b ? b.all || [b] : []).map(x => [`regular:${x.npc}`, 'heart', `연담 · ${x.short}`, `${x.line_name} · 친밀도 ${x.stage}단계 · ${leftText(x.left, x.today || 0, x.cap || 0)}`]);
