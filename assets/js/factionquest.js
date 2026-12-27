import { act, rpc, esc, icon, guard, $, $$, fmt, openModal, openLayer, closeModal, ask, nameOf, store, josa, particle, JOBS } from './core.js';
import { brokenName, FACTION_DONATE, MERIT } from './rules.js';
import { helpQ } from './tips.js';
import { openItemInfo } from './views/item.js';
import { chip, invalidate, rarRow, MAJOR_FACTIONS } from './views/common.js';
import { ownSlot, fillOwned } from './owned.js';
import { factionColor } from './geo.js';
import { replayLog } from './replay.js';
import { logRow } from './spar.js';
import { pickRows, openItemPick, bundleChips, listRowAttrs, listFilterHtml, bindListFilter, bindSearch, qtyHtml, bindQty, qtyOf, actBox } from './views/itempick.js';
const cutHome = c => c[0] === '다시' || /조사원/.test(c[2] || '');

const RANK_PERK = {
  night_office: r => `단서 발견 +${(r - 1) * 2}%`, red_moon_cult: r => `주는 피해 +${r - 1}%`, black_lotus: r => `희귀품 +${r - 1}% · 그림자 장부(상점 하루 판매 한도 +${(r - 1) * 300}전)`,
  north_league: r => `받는 피해 −${r - 1}%`, river_alliance: r => `이동 시간 −${(r - 1) * 2}% · 세금 −${(r - 1) * 20}% · 뱃길(배 탈것 속도 ×${(1.05 + 0.05 * r).toFixed(2)}·운임 없음)`, southern_remnant: r => `채집량 +${(r - 1) * 2}%`,
  mandate_court: r => `예언 · 요괴 조우 −${(r - 1) * 2}% · 날씨·시간대 불이익 −${(r - 1) * 10}%`,
};

const jobWord = body => { const mine = (JOBS[store.character?.job_key]?.name || '').slice(0, 2), opts = Object.fromEntries(body.split('/').map(p => p.split('=')).filter(p => p.length === 2)); return opts[mine] ?? opts['*'] ?? Object.values(opts)[0] ?? ''; };
const fillLine = t => { const nm = store.character?.character_name || '조사원'; return josa(String(t || '').replace(/\{깨진이름\}(을\(를\)|이\(가\)|은\(는\)|과\(와\)|\(으\)로|\(이\))?/g, (m, form) => '\u0001' + brokenName(nm) + '\u0002' + (form ? particle(nm, form) : '')).replaceAll('{이름}', nm).replace(/\{직업:([^}]*)\}/g, (m, body) => jobWord(body))); };
const DLG_ARROW = back => `<svg viewBox="0 0 24 24" aria-hidden="true"${back ? ' style="transform:scaleX(-1)"' : ''}><path fill="currentColor" d="M6.2 2.6c1.6-.5 2.9.1 3.9 1.3l7.6 7.2c.6.5.6 1.3 0 1.8l-7.6 7.2c-1 1.2-2.3 1.8-3.9 1.3 2.4-2.6 5-5.8 7.6-9.4-2.6-3.6-5.2-6.8-7.6-9.4z"/><circle fill="currentColor" cx="19.6" cy="12" r="1.3"/></svg>`;

export function playDialogue(r, fid) {
  const lines = r?.lines || [];
  if (!lines.length) return;
  const hue = factionColor(fid);
  let i = 0;
  const m = openModal({ title: r.title || '세력', sticky: true, body: `<div class="dlg-box" tabindex="0">
      <p class="dlg-band" hidden></p><div class="dlg-plate" style="--fc:${hue}"></div><p class="dlg-text"></p>
      <div class="dlg-foot"><button type="button" class="dlg-arrow dlg-prev" aria-label="이전 줄" title="이전 줄">${DLG_ARROW(true)}</button><small class="dlg-count"></small><button type="button" class="dlg-arrow dlg-next" aria-label="다음 줄" title="다음 줄">${DLG_ARROW(false)}</button></div></div>
      <div class="dlg-end">${r.extra || ''}${r.rank_name ? `<p class="hint good">${icon('flag', 14)} 지금 등급 · <b>${esc(r.rank_name)}</b></p>` : ''}${r.reward ? `<p class="hint">${icon('bag', 14)} 받은 것 · ${esc(r.reward)}</p>` : ''}${r.again ? `<p class="muted small">${esc(r.again)}</p>` : ''}<button class="btn primary" data-dlg-close>닫기</button></div>` });
  const box = $('.dlg-box', m), band = $('.dlg-band', m), plate = $('.dlg-plate', m), text = $('.dlg-text', m), cnt = $('.dlg-count', m), end = $('.dlg-end', m), prev = $('.dlg-prev', m), nextBtn = $('.dlg-next', m);
  const show = () => {
    const l = lines[i], cut = Array.isArray(l.cut) ? l.cut : null, who = l.s ? (r.cast?.[l.s]?.name || '') + (l.via ? ` · ${l.via}` : '') : '';
    plate.textContent = who; plate.hidden = !who || !!cut;
    const fill = t => esc(fillLine(t)).replace(/\u0001([^\u0002]*)\u0002/g, '<s class="name-broken">$1</s>');
    text.innerHTML = cut ? `<span class="dlg-cut${cutHome(cut) ? ' back' : ''}"><small>${fill(cut[0])}</small><b>${fill(cut[1] || '')}</b><span>${fill(cut[2] || '')}</span></span>` : fill(l.t);
    text.classList.toggle('narr', !l.s && !cut); text.classList.toggle('cutline', !!cut);
    let k = i; while (k >= 0 && !Array.isArray(lines[k].cut)) k--;
    const away = k >= 0 && !cutHome(lines[k].cut) ? lines[k].cut : null;
    box.classList.toggle('away', !!away); band.hidden = !away || !!cut; band.textContent = away ? [away[1], away[2]].filter(Boolean).join(' · ') : '';
    cnt.textContent = `${i + 1} / ${lines.length}`; prev.disabled = i === 0; nextBtn.disabled = i === lines.length - 1;
    if (i === lines.length - 1) end.classList.add('on');
  };
  const next = () => { if (i < lines.length - 1) { i++; show(); } };
  const back = () => { if (i > 0) { i--; show(); } };
  prev.onclick = back;
  nextBtn.onclick = next;
  box.onkeydown = e => { if (e.key === 'Enter' || e.key === ' ' || e.key === 'ArrowRight') { e.preventDefault(); next(); } else if (e.key === 'ArrowLeft') { e.preventDefault(); back(); } };
  $('[data-dlg-close]', m).onclick = () => closeModal();
  show(); try { box.focus({ preventScroll: true }); } catch { box.focus(); }
}

const KIND = { title: ['칭호', 'flag'], frame: ['테두리', 'spark'], name_style: ['이름 색', 'chat'], mount: ['탈것', 'route'] };
const VAULT_CATS = [['all', '전체'], ['item', '물품'], ...Object.entries(KIND).map(([k, [t]]) => [k, t])];
const vaultFilt = { cat: 'all', q: '' };
const kindChip = v => KIND[v.kind] ? chip(KIND[v.kind][0]) : v.slot && v.slot !== 'consumable' && v.slot !== 'material' && v.tier ? chip(`${nameOf(v.slot)} ${v.tier}단계`) : '';
const PRECIOUS = new Set(['rare', 'epic', 'legendary']);
let donPicks = {};
const donateHtml = (s, open) => {
  const d = s.donate || {}, rate = d.rate || FACTION_DONATE.rate, cap = d.cap || FACTION_DONATE.cap, items = d.items || [];
  const full = (d.merit || 0) >= cap;
  return `<p class="small">필요 없는 물품(거래할 수 없는 것도)을 세력에 넘기면 기준 시세 ${rate}전마다 공훈 1을 받습니다. 하루 공훈 ${cap}까지.</p>
    <div class="chips">${chip(`오늘 ${fmt.num(d.merit || 0)}/${cap}`, full ? 'ok' : '')}${chip(`넘긴 시세 ${fmt.num(d.value || 0)}전`)}</div>
    ${!open ? '' : full ? `<p class="hint good">${icon('check', 14)} 오늘은 상한에 닿았습니다. 내일(한국 시각 0시) 다시 받습니다.</p>` : items.length ? `
    <div class="chips fq-don-picked">${bundleChips(donPicks, 'data-don-rm')}</div>
    <div class="btn-row"><button class="btn small" type="button" id="fq-don-pick" data-here="세력 기부">${icon('bag', 15)}<span>가방에서 고르기</span></button>
      <button class="btn primary" id="fq-donate" data-here="세력 기부" disabled>${icon('bag', 16)}<span>기부하기</span></button></div>
    <p class="small" id="fq-don-sum"></p>`
    : `<p class="muted small">넘길 수 있는 물품이 없습니다.</p>`}
    <p class="muted small">장착 중인 마지막 하나·잠가 지키는 몫·강화한 장비·임무 물품은 넘길 수 없고, 넘긴 물품은 돌려받지 못합니다. 진품 이상은 한 번 더 묻습니다.</p>`;
};

const taskRows = tasks => (tasks || []).map(t => `<li class="${t.cur >= t.n ? 'done' : ''}">${icon(t.cur >= t.n ? 'check' : 'chevron', 13)}<span>${esc(t.label)}</span><small>${fmt.num(t.cur)}/${fmt.num(t.n)}${t.unit || ''}</small></li>`).join('');

export function fqPops(s) {
  const kp = s.keepers || {}, q = s.quest;
  const reqReady = (s.requests || []).filter(r => r.ready && !r.claimed).length;
  return [
    ['rank', s.join_done ? '등급·퀘스트' : '가입 퀘스트', 'flag', !!(s.rejoin_pending || q?.ready)],
    ['reqs', '의뢰판', 'scroll', reqReady > 0],
    ['vault', kp.vault?.title || '비고', 'bag', false],
    ['donate', '세력 기부', 'coin', false],
    ['hall', kp.hall?.title || '수련장', 'sword', !!(s.join_done && s.at_home && !s.hall?.done_today)],
    ['npcs', '세력 인물', 'users', false],
  ];
}

export function fqPopHtml(key, s) {
  const fid = s.faction_id, rk = s.rank || 1, ranks = s.ranks || [], q = s.quest;
  const kp = s.keepers || {};
  const vaultOpen = s.join_done && s.at_home;
  if (key === 'rank') {
    const ladder = `<ol class="rank-ladder" style="--fc:${factionColor(fid)}">${ranks.map((n, i) => `<li class="${i + 1 < rk ? 'past' : i + 1 === rk ? 'now' : ''}"><b>${i + 1}</b><span>${esc(n)}</span></li>`).join('')}</ol>`;
    const perk = RANK_PERK[fid];
    const questHtml = s.rejoin_pending
      ? `<div class="fq-card"><b>${icon('scroll', 14)} 돌아온 이에게</b><p class="muted small">다시 돌아온 조사원을 세력 사람들이 맞이합니다.</p><button class="btn primary" data-here="세력 퀘스트 보고" data-fq-report>대화 보기</button></div>`
      : q ? `<div class="fq-card ${q.ready ? 'ready' : ''}">
          <p class="eyebrow">${q.kind === 'join' ? `가입 퀘스트 ${q.step}/3` : `등급 퀘스트 · ${esc(ranks[q.step - 1] || '')}`}</p>
          <b>${esc(q.title)}</b><p class="small">${esc(q.goal)}</p>
          ${(q.tasks || []).length ? `<ul class="fq-tasks">${taskRows(q.tasks)}</ul>` : ''}
          ${q.locked ? `<p class="hint warn">${icon('shield', 14)} ${esc(q.locked)}</p>` : ''}
          ${!q.locked && (q.at_names || []).length && !q.here_ok ? `<p class="hint">${icon('pin', 14)} ${esc(q.at_names.join('·'))}에서 보고합니다.</p>` : ''}
          ${q.cost ? `<p class="hint">${icon('coin', 14)} ${fmt.num(q.cost)}전이 듭니다.</p>` : ''}
          <button class="btn ${q.ready ? 'primary' : ''}" data-here="세력 퀘스트 보고" data-fq-report ${q.ready ? '' : 'disabled'}>${icon('scroll', 16)}<span>${q.ready ? (q.tasks?.length ? '보고하기' : '대화하기') : '아직 할 일이 남았습니다'}</span></button>
          ${q.tasks?.length ? `<p class="muted small">할 일은 이 장면이 열린 뒤부터 셉니다.</p>` : ''}</div>`
        : `<p class="desc">${icon('check', 14)} 모든 등급 퀘스트를 마쳤습니다.</p>`;
    const jd = s.join_done ? 3 : Math.max(0, Math.min(3, Number(s.join_step) || 0)), rd = s.join_done ? rk : 1;
    const past = [...Array.from({ length: jd }, (_, i) => ['join', i + 1, `가입 ${i + 1}/3`]), ...Array.from({ length: Math.max(0, rd - 1) }, (_, i) => ['rank', i + 2, ranks[i + 1] || `${i + 2}등급`])];
    const pastHtml = past.length ? `<details class="fq-past"><summary>${icon('scroll', 14)} 지난 장면 다시 보기 <small class="muted">${past.length}</small></summary>
      <div class="btn-row">${past.map(([k, n, t]) => `<button class="btn small ghost" type="button" data-fq-past="${k}:${n}">${esc(t)}</button>`).join('')}</div></details>` : '';
    return `${ladder}
      <div class="chips">${chip(`평판 ${fmt.num(s.rep)}`, 'accent')}${chip(`공훈 ${fmt.num(s.merit)}`, 'ok')}${s.next ? chip(`다음 등급 · 평판 ${fmt.num(s.next.rep)} · Lv${s.next.level}`) : chip('최고 등급')}</div>
      <p class="small">${perk ? (rk > 1 ? `등급 효과 · 지금 ${esc(perk(rk))}${rk < 5 ? ` (최고 등급 ${esc(perk(5))})` : ''}` : `등급 효과는 2등급부터 붙습니다(최고 등급 ${esc(perk(5))})`) : ''} · 등급이 오를수록 비고 품목이 늘어납니다.</p>
      <label class="check"><input type="checkbox" id="fq-show" ${s.show_rank ? 'checked' : ''} ${s.join_done ? '' : 'disabled'}><span>프로필·조사원 카드에 세력 등급 보이기</span></label>
      <h3 class="sub-h">${s.join_done ? '등급 퀘스트' : '가입 퀘스트'}</h3>${questHtml}${pastHtml}
      <p class="muted small">평판은 그 세력 일로 쌓이는 누적 값(등급 기준)이고, 공훈은 의뢰판·퀘스트로 모아 비고에서 쓰는 몫입니다. 공훈을 써도 평판은 줄지 않습니다.</p>`;
  }
  if (key === 'reqs') {
    return `<p class="muted small">매일(한국 시각 0시) 세 가지 의뢰가 바뀝니다. 오늘 한 일을 세고, 다 되면 받습니다.</p>
      <ul class="fq-reqs">${(s.requests || []).map(r => `<li><div><b>${esc(r.title)}</b><ul class="fq-tasks">${taskRows(r.tasks)}</ul><small class="muted">평판 +${r.rep} · 공훈 +${r.merit}</small></div>
        ${r.claimed ? chip('받음', 'ok') : `<button class="btn small ${r.ready ? 'primary' : ''}" data-here="세력 의뢰 보고" data-fq-req="${esc(r.key)}" ${r.ready ? '' : 'disabled'}>${r.ready ? '받기' : '진행 중'}</button>`}</li>`).join('')}</ul>`;
  }
  if (key === 'vault') {
    return `${kp.vault ? `<p class="fq-keeper"><b>${esc(kp.vault.who || '')}</b> “${esc(kp.vault.line || '')}”</p>` : ''}
      <div class="chips">${chip(`공훈 ${fmt.num(s.merit)}`, 'ok')}</div>
      ${!s.join_done ? `<p class="hint">${icon('shield', 14)} 가입 퀘스트를 마치면 열립니다.</p>` : !s.at_home ? `<p class="hint">${icon('pin', 14)} ${esc((s.home_names || []).join('·'))}에서 열 수 있습니다.</p>` : ''}
      ${rareHtml(s, vaultOpen)}
      ${listFilterHtml(vaultFilt, { cats: VAULT_CATS, have: new Set((s.vault || []).map(v => v.kind)), label: '비고 물품 찾기' })}
      <ul class="fq-vault">${(s.vault || []).map(v => `<li class="${v.kind === 'item' ? rarRow(v.item_id) : ''} ${v.locked ? 'locked' : ''} ${v.owned ? 'owned' : ''}" ${listRowAttrs(v.kind, v.name)}><div>
          <b>${v.kind === 'item' ? `<button type="button" class="linkish" data-fq-info="${esc(v.item_id)}">${esc(v.name)}</button>` : v.kind === 'name_style' ? `<span class="fq-ns ns-${esc(v.item_id.slice(3))}">${esc(v.name)}</span>` : esc(v.name)} ${kindChip(v)}</b>
          <small class="muted">공훈 ${fmt.num(v.price)}${v.locked ? ` · ${esc(ranks[v.rank_need - 1] || '')}부터` : ''}</small>${v.kind === 'item' ? ownSlot(v.item_id) : ''}</div>
        ${v.owned ? chip('가짐', 'ok') : v.kind === 'item' ? actBox({ key: v.item_id, max: 99, value: 1, all: false, off: !vaultOpen || v.locked, btns: [`<button class="btn small primary" data-here="비고 교환" data-fq-buy="${esc(v.item_id)}" ${vaultOpen && !v.locked ? '' : 'disabled'}>사기</button>`] })
          : actBox({ qty: false, btns: [`<button class="btn small primary" data-here="비고 교환" data-fq-buy="${esc(v.item_id)}" ${vaultOpen && !v.locked ? '' : 'disabled'}>받기</button>`] })}</li>`).join('')}</ul>
      <p class="muted small">공훈으로만 사고, 비고는 물건을 사들이지 않습니다. 칭호·테두리·이름 색·탈것은 하나만 받고, 세력을 떠나도 남습니다. 세력 장비는 거래할 수 없습니다.</p>`;
  }
  if (key === 'donate') {
    return `${!s.join_done ? `<p class="hint">${icon('shield', 14)} 가입 퀘스트를 마치면 열립니다.</p>` : !s.at_home ? `<p class="hint">${icon('pin', 14)} ${esc((s.home_names || []).join('·'))}에서 기부할 수 있습니다.</p>` : ''}
      <div id="fq-don-box">${donateHtml(s, vaultOpen)}</div>`;
  }
  if (key === 'hall') {
    const hall = s.hall || {};
    return `${kp.hall ? `<p class="fq-keeper"><b>${esc(kp.hall.who || '')}</b> “${esc(kp.hall.line || '')}”</p>` : ''}
      <p class="small">지금 등급(${rk}등급) 시련 · 상대 Lv${hall.foe_level ?? '-'} · 하루 한 번 · 내 전투 능력치(공격력·방어·치명타·회피)로 12합까지 겨룹니다. 이기면 공훈 +${10 * rk}, 3·5등급 시련을 처음 넘으면 세력 칭호(5등급은 세력 낙관도)를 받습니다.</p>
      <button class="btn ${hall.done_today ? '' : 'primary'}" id="fq-trial" data-here="수련장 도전" ${s.join_done && s.at_home && !hall.done_today ? '' : 'disabled'}>${icon('sword', 16)}<span>${hall.done_today ? '오늘은 이미 치렀습니다' : !s.join_done ? '가입 퀘스트를 마치면 열립니다' : !s.at_home ? '세력 안전지대에서 열립니다' : '시련 치르기'}</span></button>`;
  }
  if (key === 'npcs') {
    return (s.npcs || []).length ? `<ul class="fq-npcs">${s.npcs.map(n => `<li><button type="button" class="fq-npc" data-npc="${esc(n.key)}"><b>${esc(n.name)}</b>${n.quote ? `<q>${esc(n.quote)}</q>` : ''}<small>${esc(n.bio)}</small></button></li>`).join('')}</ul>
      <p class="muted small">만난 인물 ${s.npcs.length}/${s.npc_total || s.npcs.length} · 이름을 누르면 인물 기록을 펼칩니다. 퀘스트에서 처음 대화하면 여기에 남습니다.</p>` : `<p class="muted small">아직 만난 인물이 없습니다. 퀘스트에서 대화하면 인물 정보가 여기에 남습니다.</p>`;
  }
  return '';
}

function rareHtml(s, open) {
  const r = s.rare || {}; if (!(r.items || []).length) return '';
  const until = r.until ? new Date(r.until).toLocaleString('ko-KR', { timeZone: 'Asia/Seoul', month: 'numeric', day: 'numeric', weekday: 'short', hour: '2-digit', minute: '2-digit', hour12: false }) : '';
  return `<section class="fq-rare"><h4>이번 주 귀한 진열${helpQ(MERIT.rare, '귀한 진열')}<small class="muted">${until ? ` · ${esc(until)}에 바뀜` : ''}</small></h4>
    <ul class="fq-vault">${r.items.map(v => `<li class="${rarRow(v.item_id)} ${v.bought ? 'owned' : ''}"><div><b><button type="button" class="linkish" data-fq-info="${esc(v.item_id)}">${esc(v.name || nameOf(v.item_id))}</button></b>
      <small class="muted">공훈 ${fmt.num(v.price)} · 한 주에 하나</small></div>
      ${v.bought ? chip('이번 주 삼', 'ok') : actBox({ qty: false, btns: [`<button class="btn small primary" data-here="비고 교환" data-fq-rare="${esc(v.item_id)}" ${open && (s.merit || 0) >= v.price ? '' : 'disabled'}>사기</button>`] })}</li>`).join('')}</ul>
    <div class="btn-row fq-rite"><span class="muted small">돌봄 의식 · 공훈 ${MERIT.rite_cost}로 한 지역 돌봄 +${MERIT.rite_pts}몫${helpQ(MERIT.rite, '돌봄 의식')}</span>
      <button class="btn small" type="button" data-here="돌봄 의식" data-fq-rite ${open ? '' : 'disabled'}><span>의식 올리기</span></button></div></section>`;
}

async function openRite() {
  const m = openLayer({ title: '돌봄 의식', body: '<div class="rite-host"><div class="loading"><span class="spinner"></span>불러오는 중…</div></div>' });
  let v;
  try { v = await rpc('world_faction_rite_list'); } catch (e) { $('.rite-host', m).innerHTML = `<p class="hint warn">${esc(e.message || '불러오지 못했습니다.')}</p>`; return; }
  let fac = '';
  const draw = q => {
    const list = (v.regions || []).filter(r => (!q || r.name.includes(q)) && (!fac || (fac === '-' ? !r.home : r.home === fac)));
    $('.rite-list', m).innerHTML = list.slice(0, 200).map(r => {
      const full = r.used >= v.region_day;
      return `<li><div><b>${esc(r.name)}</b> <small class="muted">Lv${r.lv}${r.home ? ` · ${esc(MAJOR_FACTIONS[r.home]?.name || '')}` : ''} · 돌봄 ${Math.round(r.care)}% · 오늘 의식 ${r.used}/${v.region_day}</small></div>
        <button class="btn small primary" data-rite="${esc(r.id)}" data-rite-name="${esc(r.name)}" ${v.left > 0 && !full ? '' : 'disabled'}>올리기</button></li>`;
    }).join('') || '<li class="muted">찾는 지역이 없습니다.</li>';
    $$('[data-rite]', m).forEach(b => b.onclick = async () => {
      if (!(await ask(`${b.dataset.riteName}에 공훈 ${fmt.num(v.cost)}을(를) 내고 돌봄 의식을 올릴까요?`, { title: '돌봄 의식', ok: '올리기' }))) return;
      const r = await guard(b, () => act('world_faction_rite', { p_region: b.dataset.rite }));
      if (r && m.close) m.close();
    });
  };
  $('.rite-host', m).innerHTML = `<p class="small">${esc(MERIT.rite)}.</p><p class="chips">${chip(`오늘 남은 의식 ${v.left}/${v.person_day}`, v.left ? 'ok' : '')}</p>
    <div class="pick-cats rite-fac">${[['', '전체'], ...Object.entries(MAJOR_FACTIONS).filter(([k]) => (v.regions || []).some(r => r.home === k)).map(([k, f]) => [k, f.name]), ...((v.regions || []).some(r => !r.home) ? [['-', '중립']] : [])]
      .map(([k, n]) => `<button type="button" class="chip ${k ? '' : 'accent'}" data-rite-fac="${esc(k)}">${esc(n)}</button>`).join('')}</div>
    <input class="rite-q" type="search" placeholder="지역 찾기" aria-label="지역 찾기"><ul class="fq-vault rite-list"></ul>`;
  const qi = $('.rite-q', m);
  bindSearch(qi, v => draw(v.trim()));
  $$('[data-rite-fac]', m).forEach(b => b.onclick = () => { fac = b.dataset.riteFac; $$('[data-rite-fac]', m).forEach(x => x.classList.toggle('accent', x === b)); draw(qi.value.trim()); });
  draw('');
}

export const FQ_PATCHED = /^world_faction_(vault_buy|vault_rare|request_claim|donate)$/;
function setMerit(body, s, n) {
  if (n == null || !Number.isFinite(Number(n))) return;
  s.merit = Number(n);
  for (const c of $$('.chip', body)) if (/^공훈 [\d,]+$/.test(c.textContent)) c.textContent = `공훈 ${fmt.num(s.merit)}`;
  for (const b of $$('[data-fq-rare]', body)) {
    const v = (s.rare?.items || []).find(x => x.item_id === b.dataset.fqRare);
    if (v && s.join_done && s.at_home) b.disabled = s.merit < v.price;
  }
}
function doneChip(btn, text, own = true) {
  const li = btn.closest('li'), box = btn.closest('.act-box') || btn;
  if (li && own) li.classList.add('owned');
  box.outerHTML = chip(text, 'ok');
}

export function bindFaction(body, s) {
  $$('[data-fq-rare]', body).forEach(b => b.onclick = async () => {
    const v = (s.rare?.items || []).find(x => x.item_id === b.dataset.fqRare); if (!v) return;
    if (!(await ask(`${v.name}을(를) 공훈 ${fmt.num(v.price)}(으)로 살까요?\n오늘은 어느 세력 비고에서도 다시 살 수 없습니다.`, { title: '귀한 진열', ok: '사기' }))) return;
    guard(b, async () => {
      const r = await act('world_faction_vault_rare', { p_item: v.item_id });
      if (r) { v.bought = true; doneChip(b, '이번 주 삼'); setMerit(body, s, r.merit); }
      return r;
    });
  });
  $$('[data-fq-rite]', body).forEach(b => b.onclick = () => openRite());

  $$('[data-fq-report]', body).forEach(b => b.onclick = () => guard(b, async () => {
    const r = await act('world_faction_report');
    playDialogue(r, s.faction_id); return null;
  }));
  $$('[data-fq-past]', body).forEach(b => b.onclick = () => guard(b, async () => {
    const [k, n] = b.dataset.fqPast.split(':');
    const r = await rpc('world_faction_scene_view', { p_kind: k, p_step: Number(n) });
    playDialogue(r, s.faction_id); return null;
  }));
  $$('[data-fq-req]', body).forEach(b => b.onclick = () => guard(b, async () => {
    const r = await act('world_faction_request_claim', { p_req: b.dataset.fqReq });
    const q = (s.requests || []).find(x => x.key === b.dataset.fqReq);
    if (r && q) { q.claimed = true; s.rep = (s.rep || 0) + (r.rep || 0); doneChip(b, '받음', false); setMerit(body, s, (s.merit || 0) + (r.merit || 0)); }
    return r;
  }));
  $$('[data-fq-buy]', body).forEach(b => b.onclick = async () => {
    const id = b.dataset.fqBuy, v = (s.vault || []).find(x => x.item_id === id), one = v && v.kind !== 'item';
    const qty = one ? 1 : Math.max(1, qtyOf(body, id));
    if (!(await ask(one ? `${v.name}을(를) 공훈 ${fmt.num(v.price)}(으)로 받을까요?` : `${v?.name || nameOf(id)} ×${qty}을(를) 공훈 ${fmt.num((v?.price || 0) * qty)}(으)로 살까요?`, { title: '비고', ok: one ? '받기' : '사기' }))) return;
    guard(b, async () => {
      const r = await act('world_faction_vault_buy', { p_item: id, p_qty: one ? 1 : qty });
      if (r) {
        const li = b.closest('li');
        if (one && v) { v.owned = true; doneChip(b, '가짐'); } else if (li) fillOwned(li);
        setMerit(body, s, r.merit);
      }
      return r;
    });
  });
  $$('[data-fq-info]', body).forEach(b => b.onclick = () => openItemInfo(b.dataset.fqInfo));
  if ($('.fq-vault', body)) { bindListFilter(body, vaultFilt, () => $$('.fq-vault > li', body)); fillOwned(body); }
  bindQty(body);
  bindDonate(body, s);
  const tr = $('#fq-trial', body);
  if (tr) tr.onclick = () => guard(tr, async () => {
    const r = await act('world_faction_trial');
    const m = openLayer({ title: `${s.keepers?.hall?.title || '수련장'} · ${r.tier}등급 시련`, body: `<div class="spar-result">
      <ol class="spar-log replay"></ol><button class="btn small ghost" data-skip>건너뛰기</button>
      <div class="spar-end" hidden><p class="lead ${r.won ? 'ok' : 'bad'}">${r.won ? '시련을 넘었습니다' : '시련에 졌습니다'}</p><p class="small">${esc(r.content || '')}</p></div></div>` });
    replayLog($('.spar-log', m), r.log || [], logRow, { skipBtn: $('[data-skip]', m), onDone: () => { $('.spar-end', m).hidden = false; } });
    return null;
  });
  $$('[data-npc]', body).forEach(b => b.onclick = () => {
    const n = (s.npcs || []).find(x => x.key === b.dataset.npc); if (!n) return;
    const cut = n.name.lastIndexOf(' '), title = cut > 0 ? n.name.slice(0, cut) : '', who = cut > 0 ? n.name.slice(cut + 1) : n.name;
    openLayer({ title: '세력 인물', body: `<article class="npc-card" style="--fc:${factionColor(s.faction_id)}">
      <header><small>${esc(title)}</small><h3>${esc(who)}</h3></header>
      ${n.quote ? `<blockquote>“${esc(n.quote)}”</blockquote>` : ''}
      <p class="npc-bio">${esc(n.bio)}</p>
      ${n.detail ? n.detail.split(/(?<=다\.)\s+/).reduce((acc, t, i) => { const k = Math.floor(i / 2); (acc[k] = acc[k] || []).push(t); return acc; }, []).map(p => `<p>${esc(p.join(' '))}</p>`).join('') : ''}</article>` });
  });
  const sh = $('#fq-show', body);
  if (sh) sh.onchange = () => guard(sh, async () => { const r = await act('world_faction_show_rank', { p_show: sh.checked }); return r; });
}

function bindDonate(body, s) {
  const box = $('#fq-don-box', body); if (!box) return;
  const d = s.donate || {}, rate = d.rate || FACTION_DONATE.rate, cap = d.cap || FACTION_DONATE.cap, items = d.items || [];
  for (const id of Object.keys(donPicks)) { const it = items.find(x => x.item_id === id); if (!it) delete donPicks[id]; else donPicks[id] = Math.min(donPicks[id], it.qty); }
  const picks = new Map(Object.entries(donPicks));
  const rows = pickRows(items.map(i => ({ id: i.item_id, name: i.name, have: i.qty, max: i.qty, rarity: i.rarity, sub: `시세 ${fmt.num(i.price)}전${i.tradeable ? '' : ' · 거래 불가'}` })), []);
  const meritOf = sel => {
    let val = 0, n = 0;
    for (const [id, q] of sel) { const it = items.find(x => x.item_id === id); if (it && q > 0) { val += it.price * q; n += q; } }
    const raw = Math.floor(((d.value || 0) + val) / rate);
    return { val, n, gain: Math.max(0, Math.min(cap, raw) - (d.merit || 0)), over: raw > cap };
  };
  const sum = () => {
    const { val, n, gain, over } = meritOf(picks);
    const el = $('#fq-don-sum', box), btn = $('#fq-donate', box);
    if (el) el.innerHTML = n ? `${fmt.num(n)}개 · 시세 ${fmt.num(val)}전 → 공훈 <b>+${gain}</b>${over ? ` <span class="warn">(오늘 상한 ${esc(`${cap}을(를)`)} 넘는 몫은 공훈이 되지 않습니다)</span>` : ''}` : '';
    if (btn) btn.disabled = !n;
  };
  const redraw = () => { box.innerHTML = donateHtml(s, true); bindDonate(body, s); };
  const bind = () => {
    $('#fq-don-pick', box)?.addEventListener('click', () => openItemPick({ title: '세력에 넘길 물품', rows, many: true, picked: donPicks, okText: '이대로 담기',
      sumText: sel => { const m = meritOf(sel); return m.n ? ` · 시세 ${fmt.num(m.val)}전 → 공훈 <b>+${m.gain}</b>${m.over ? ` <span class="warn">(오늘 상한 ${cap})</span>` : ''}` : ''; },
      onDone: p => { donPicks = p; redraw(); } }));
    $$('[data-don-rm]', box).forEach(b => b.onclick = e => { e.preventDefault(); delete donPicks[b.getAttribute('data-don-rm')]; redraw(); });
    const btn = $('#fq-donate', box);
    if (btn) btn.onclick = async () => {
      const chosen = [...picks].filter(([, q]) => q > 0).map(([id, q]) => ({ it: items.find(x => x.item_id === id), q })).filter(x => x.it);
      if (!chosen.length) return;
      const rare = chosen.filter(x => PRECIOUS.has(x.it.rarity));
      if (rare.length && !(await ask(`희귀한 물품이 들어 있습니다. 넘기면 돌려받을 수 없습니다.\n${rare.map(x => `· ${x.it.name} ×${x.q} (${nameOf(x.it.rarity)})`).join('\n')}`, { title: '희귀품 기부 확인', ok: '그래도 기부' }))) return;
      if (!rare.length && !(await ask(`${chosen.map(x => `${x.it.name} ×${x.q}`).join(', ')}을(를) 기부할까요?`, { title: '세력 기부', ok: '기부' }))) return;
      guard(btn, async () => {
        const r = await act('world_faction_donate', { p_items: Object.fromEntries(chosen.map(x => [x.it.item_id, x.q])) });
        donPicks = {};
        if (r) {
          d.value = (d.value || 0) + (r.value || 0); d.merit = r.today ?? (d.merit || 0) + (r.merit || 0);
          if (r.cap) d.cap = r.cap;
          d.items = items.map(it => { const c = chosen.find(x => x.it.item_id === it.item_id); return c ? { ...it, qty: it.qty - c.q } : it; }).filter(it => it.qty > 0);
          s.donate = d;
          setMerit(body, s, (s.merit || 0) + (r.merit || 0));
          redraw();
        }
        return r;
      });
    };
    sum();
  };
  bind();
}
