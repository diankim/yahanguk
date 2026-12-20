import { rpc, act, esc, icon, fmt, $, $$, store, guard, ask, toast, openLayer } from '../core.js';
import { loading, errorBox, chip, itemDesc } from './common.js';
import { picOf, openPreview } from '../ultimate.js';
import { resultBox, settleFight, jobName, logRow } from './fightui.js';
import { helpQ } from '../tips.js';
import { WELL } from '../rules.js';
import { bgroup, bclear } from '../rtb.js';
import { roomHtml, roomKey, handHtml, handGroups, toolCard, WELL_TOP, seen, markSeen, crumbleStone, dirText, wellFx } from './wellroom.js';

const R = WELL.rules;
let lastAct = null;
function logToasts(prev, next) {
  if (!prev || prev.lobby || next.lobby || prev.run_id !== next.run_id) return;
  const a = prev.log || [], b = next.log || [];
  if (!b.length || (a.length === b.length && a[a.length - 1] === b[b.length - 1])) return;
  let from = 0;
  if (a.length) { const last = a[a.length - 1]; let k = -1; for (let x = b.length - 1; x >= 0; x--) if (b[x] === last) { k = x; break; } if (k < 0) return; from = k + 1; }
  const fresh = b.slice(from);
  fresh.slice(-3).forEach((l, n) => setTimeout(() => toast(l, WELL.toastKind(l)), n * 350));
}
let el = null, rid = null, snap = null, timer = null, sending = false, pickTools = [], pickStance = null, pickDeep = false;
let shopTab = 'top';
let rtRun = null, rtLive = false, sigT = null;

export async function render(root, sub) {
  el = root; rid = sub || null; snap = null; pickTools = [];
  el.innerHTML = `${head()}${loading()}`;
  await refresh();
}
export function destroy() { clearTimeout(timer); clearTimeout(sigT); rtWatch(true); el = null; }
document.addEventListener('visibilitychange', () => { if (el && !document.hidden) refresh(); });

const head = (s = null) => `<div class="view-head"><div><p class="eyebrow">${icon('compass', 14)} 깊은 우물${s && !s.lobby ? ` · ${s.size || 1}명` : ''}</p><h1>${s && !s.lobby && s.floor ? `${s.floor}층${s.boss ? ' · 우두머리 방' : s.rest ? ' · 쉬는 방' : ''}` : '밤울림골 마른 우물'}</h1></div>
  <div class="head-actions">${s && !s.lobby ? chip(s.phase === 'fight' ? WELL.fightChip(s.fight?.kname, s.boss) : WELL.phase[s.phase] || '', s.phase === 'fight' ? 'bad' : s.phase === 'end' ? '' : 'warn') : ''}</div></div>`;

async function refresh() {
  if (!el) return;
  clearTimeout(timer);
  try {
    const prev = snap;
    const next = await rpc('world_well_view', { p_run: rid });
    if (!el) return;
    show(next, prev);
  } catch (e) { if (el) el.innerHTML = `${head()}${errorBox(e.message)}<a class="btn" href="#/home">현장으로</a>`; }
}
function show(next, prev) {
  if (prev && el?.childElementCount && JSON.stringify(prev) === JSON.stringify(next)) { snap = next; plan(); return; }
  logToasts(prev, next); lastAct = null;
  snap = next;
  if (!snap.lobby && rid !== snap.run_id) { rid = snap.run_id; history.replaceState(null, '', `#/well/${rid}`); }
  if (snap.lobby && rid) { rid = null; history.replaceState(null, '', '#/well'); }
  if (prev && !prev.lobby && prev.status !== snap.status) settleFight('world_well_view');
  draw(); plan();
  if (prev && !prev.lobby && prev.phase !== 'fight' && snap.phase === 'fight' && snap.fight?.mine) window.yahangGo('pfight', snap.fight.id);
}
function rtWatch(off) {
  const id = !off && el && snap ? (snap.lobby ? snap.party_run?.run_id : snap.status !== 'end' ? snap.run_id : null) || null : null;
  if (id === rtRun) return;
  rtRun = id; rtLive = false;
  if (!id) { bclear('well'); return; }
  bgroup('well', [`well:${id}`], 'change', onSignal, live => { const was = rtLive; rtLive = live; if (live && !was && el) refresh(); else if (!live && was) plan(); });
}
function onSignal(p) {
  if (!el || !p || p.run !== rtRun) return;
  if (p.who && p.who === store.character?.owner_id) return;
  clearTimeout(sigT); sigT = setTimeout(() => { if (sending) { sigT = setTimeout(refresh, 600); return; } refresh(); }, 250);
}
let secT = null;
function secTick() {
  clearInterval(secT); secT = null;
  if (!el || !$('[data-wend]', el)) return;
  secT = setInterval(() => {
    const bs = el ? $$('[data-wend]', el) : [];
    if (!bs.length) { clearInterval(secT); secT = null; return; }
    bs.forEach(b => { b.textContent = `${left(b.dataset.wend)}초`; });
  }, 1000);
}
function plan() {
  secTick();
  rtWatch();
  if (!snap || document.hidden || !el) return;
  if (snap.lobby && !snap.party_run) return;
  if (snap.status === 'end') return;
  if (rtLive) { timer = setTimeout(refresh, 90000); return; }
  if (snap.lobby) { timer = setTimeout(refresh, 4000); return; }
  timer = setTimeout(refresh, snap.phase === 'gather' || snap.phase === 'trap' ? 2000 : snap.phase === 'fight' || snap.pz ? 3000 : 4000);
}
const left = t => t ? Math.max(0, Math.ceil((new Date(t) - Date.now()) / 1000)) : null;

const mechChip = m => `<span class="wr-chip ${m.off ? 'off' : ''} ${m.week ? 'week' : ''}" data-tip="${esc(m.desc || '')}">${esc(m.name)}</span>`;

function lobbyHtml(s) {
  const st = s.state || {}, box = st.box || [], saved = st.saved;
  const stones = []; for (let f = 0; f <= (st.stone || 0); f += R.stone) stones.push(f);
  const best = Object.entries(st.best || {}).map(([k, v]) => `${k}명 ${v}층`).join(' · ');
  const board = (s.board?.week || {});
  const sizes = Object.keys(board).sort();
  const stat = (ic, label, v, tip) => `<div ${tip ? `data-tip="${esc(tip)}"` : ''}>${icon(ic, 14)}<dt>${label}</dt><dd>${v}</dd></div>`;
  return `<div class="wl-wrap wl-lobby"><div class="wl-col">
    <section class="panel wl-main"><header class="panel-head"><h2>${icon('compass', 16)} 마른 우물 어귀 ${helpQ([WELL.rule, WELL.floor, WELL.depth, (WELL.depthGuide || []).map(([a, b]) => `${a}: ${b}`).join('\n'), WELL.playtime, WELL.danger, WELL.tools, WELL.save, ...(WELL.party || []), WELL.restore].join('\n\n'), '깊은 우물')}</h2></header><div class="panel-body">
      <div class="wr-lobby">
        <div class="wr-lobby-art">${WELL_TOP}</div>
        <div class="wr-lobby-side">
          <p class="wl-week" data-tip="${esc(`이번 주 물살 수법이 걸린 층을 넘기면 징표를 더 받습니다\n\n${WELL.token}`)}">${icon('flame', 14)} 이번 주 물살</p>
          <div class="wr-chips static">${(s.week || []).map(w => mechChip({ ...WELL.mech(w.k), week: true })).join('')}</div>

        </div></div>
      <dl class="wl-stats">${stat('flag', '쉼돌', st.stone ? `${st.stone}층` : '—', WELL.save)}${stat('refresh', '바퀴', st.laps || 0)}${stat('down', '최고', `${st.deep || 0}층`, best ? `인원별 기록 · ${best}` : '')}
            ${stat('token', '징표', fmt.num(st.tokens || 0), WELL.token)}${stat('spark', '기운', `${st.aura || 0}${st.aura_next ? `+${st.aura_next}` : ''}`, WELL.aura)}${stat('chest', '유물', `${(st.relics || []).length}/${(R.relics || []).length}`, WELL.relicBook)}</dl>
      <div class="wr-carry"><p class="small">${icon('bag', 14)} ${saved ? `저장된 손 <span class="muted">· ${esc(WELL.savedHand)}</span>` : `들고 갈 도구 ${pickTools.length} / ${R.carry}`} ${helpQ(WELL.tools, '우물 도구')}</p>
        <div class="wr-hand-row">${saved ? (handGroups(st.hand).map(({ t, n }) => toolCard(t, 'held', { n, noUse: true, still: true })).join('') || '<span class="muted small">빈손</span>')
          : box.length ? box.map(t => toolCard(t, 'pick', { on: pickTools.includes(t.k ?? t), noUse: true })).join('') : '<span class="wr-tool empty wide" data-tip="상자에서 고른 도구는 나올 때 도구함에 넣어 둡니다">도구함이 비어 있음</span>'}</div></div>
      <div class="wl-temper"><p class="small">${icon('sword', 14)} 우물 벼림 ${helpQ(WELL.temper, '우물 날·우물 갑')}</p>
        ${['blade', 'armor'].map(k => { const n = st[k] || 0, max = R.temper?.max ?? 99, c = WELL.temperCost(n), full = n >= max;
          return `<div class="wl-trow"><b>${esc(WELL.temperLine(k, n))}</b><small class="muted">${esc(WELL.temperFx(k, n))}</small>
            <button type="button" class="btn small" data-wtemper="${k}" ${full || (st.tokens || 0) < c ? 'disabled' : ''}>${full ? '다 벼림' : `벼리기 · 징표 ${fmt.num(c)}`}</button></div>`; }).join('')}</div>
      ${(st.deep || 0) >= (R.deep_start?.need ?? 100) ? `<label class="wl-deep"><input type="checkbox" id="wl-deep" ${pickDeep ? 'checked' : ''}> ${icon('down', 14)} ${R.deep_start?.floor ?? 101}층부터 시작 ${helpQ(WELL.deepStart, '깊은 곳부터')}</label>` : ''}
      ${stones.length > 1 ? `<label class="wl-from">${icon('flag', 14)} 시작할 층 <select id="wl-from">${stones.map(f => `<option value="${f}" ${f === st.stone ? 'selected' : ''}>${f + 1}층${f ? ` (${f}층 쉼돌)` : ''}</option>`).join('')}</select></label>` : ''}
      ${stanceHtml(s.stance, pickStance, 'lstance')}
      ${s.why ? `<p class="hint warn small">${esc(s.why)}</p>` : ''}
      <div class="wr-go">
        ${s.party_run ? `<button class="btn primary big" id="wl-join" data-here="우물 길에 함께하기" ${s.can_enter ? '' : 'disabled'}>${icon('users', 18)}<span>${esc(s.party_run.leader)}의 길에 함께</span></button>` : ''}
        <button class="btn ${s.party_run ? '' : 'primary'} big" id="wl-enter" data-here="우물로 내려가기" ${s.can_enter ? '' : 'disabled'} title="파티원과 함께 내려갑니다(어귀에서 모임)">${icon('down', 18)}<span>내려가기</span></button>
        <button class="btn big" id="wl-solo" data-here="우물로 내려가기" ${s.can_enter ? '' : 'disabled'}>${icon('user', 18)}<span>혼자 내려가기</span></button>
        ${saved ? `<button class="btn danger small" id="wl-reset" title="저장된 쉼돌·손·기운을 지우고 1층부터">${icon('refresh', 14)}<span>새로 시작</span></button>` : ''}</div>
    </div></section>
    ${relicHtml(st)}</div><div class="wl-col">
    <section class="panel wl-board"><header class="panel-head"><h2>${icon('star', 16)} 이번 주 기록 ${helpQ(`${WELL.aura}\n\n${WELL.mark}`, '기록과 표시')}</h2></header><div class="panel-body">
      ${sizes.length ? sizes.map(k => `<p class="small"><b>${k}명</b> · ${board[k].slice(0, 5).map(x => `<span class="${x.me ? 'accent' : ''}">${esc(x.name)} ${x.floor}층</span>`).join(' · ')}</p>`).join('') : '<p class="muted small">아직 기록이 없습니다.</p>'}
      ${(s.marks || []).length ? `<p class="small muted">내가 남긴 표시</p><ul class="wl-marks">${s.marks.map(m => `<li>${m.floor}층 · ${esc(m.words)} <small class="muted">도움 ${m.votes}</small></li>`).join('')}</ul>` : ''}</div></section>
    ${shopHtml(s)}</div></div>`;
}

function stanceHtml(st, sel, key) {
  const list = WELL.stances().filter(x => st?.opts?.[x.k]);
  if (!list.length) return '';
  const why = list.filter(x => !st.opts[x.k].can && st.opts[x.k].why).map(x => `「${x.name}」 ${st.opts[x.k].why}`);
  return `<div class="wl-stance"><p class="small">${icon('shield', 14)} 태세 ${helpQ(WELL.stanceRule(jobName), '태세')} <span class="muted">${esc(WELL.stancePick)}</span></p>
    <div class="btn-row">${list.map(x => { const o = st.opts[x.k], on = sel === x.k, off = !o.can && !on;
      return `<button type="button" class="btn small ${on ? 'primary' : ''}" data-${key}="${esc(x.k)}" ${off ? 'disabled' : ''} title="${esc(on ? '다시 누르면 풉니다' : o.why || '')}"><b>${esc(x.name)}</b> <small>${esc(WELL.stanceFx(x))}</small></button>`; }).join('')}</div>
    ${why.length ? `<p class="small muted">${why.map(esc).join('<br>')}</p>` : ''}</div>`;
}

function relicHtml(st) {
  const got = new Set((st.relics || []).map(x => x?.k ?? x));
  return `<section class="panel wl-relic"><header class="panel-head"><h2>${icon('chest', 16)} 유물첩 ${got.size} / ${(R.relics || []).length} ${helpQ(`${WELL.relicBook}\n\n처음 닿으면 받는 것\n${WELL.firsts().map(f => WELL.firstLine(f)).join('\n')}`, '유물첩')}</h2></header><div class="panel-body">
    <ul class="wl-relics">${(R.relics || []).map(r => `<li class="${got.has(r.k) ? 'on' : ''}">${got.has(r.k) ? esc(r.name) : '?'}</li>`).join('')}</ul></div></section>`;
}

const list = t => (R.shop || []).filter(x => WELL.shopTab(x) === t);
function shopHtml(s) {
  const st = s.state || {}, bought = new Set(st.bought || []), owned = new Set(st.owned || []), tk = st.tokens || 0;
  const tabs = WELL.shopTabs.filter(t => list(t.k).length);
  if (!tabs.some(t => t.k === shopTab)) shopTab = tabs[0]?.k || 'top';
  const why = x => bought.has(x.k) || owned.has(x.k) ? '바꿈' : x.need === 'bottom' && !(st.laps > 0) ? '바닥을 본 뒤' : !s.shop_here ? '' : tk < x.price ? '모자람' : '';
  const row = x => { const w = why(x); return `<li><button type="button" class="ug-thumb" data-wpic="${esc(x.k)}" aria-label="${esc(x.name)} 크게 보기"></button><button type="button" class="wl-iname" data-wsee="${esc(x.k)}">${esc(x.name)}<small class="muted wl-setname">${esc(x.set)}</small></button><small class="muted">${fmt.num(x.price)}개</small>
    <button class="btn small" data-wbuy="${esc(x.k)}" data-here="우물 징표 교환" ${!w && s.shop_here ? '' : 'disabled'}>${esc(w || '바꾸기')}</button></li>`; };
  const dyeBase = (R.dye?.pieces || []).filter(k => owned.has(k));
  const shopName = k => WELL.shopItem(k)?.name || k;
  return `<section class="panel wl-shop"><header class="panel-head"><h2>${icon('star', 16)} 우물 징표 교환 ${helpQ(WELL.shopRule, '우물 징표 교환')}</h2></header><div class="panel-body">
    <p class="small">가진 징표 <b>${fmt.num(tk)}</b>${s.shop_here ? '' : ' · <span class="muted">밤울림골에 있을 때 바꿀 수 있습니다</span>'}</p>
    <div class="chips kind-chips wl-tabs">${tabs.map(t => { const l = list(t.k), d = l.filter(x => bought.has(x.k) || owned.has(x.k)).length; return `<button class="chip ${shopTab === t.k ? 'on' : ''}" data-wtab="${t.k}">${esc(t.name)} <small>${d} / ${l.length}</small></button>`; }).join('')}</div>
    <ul class="wl-shoplist">${list(shopTab).map(row).join('')}</ul>
    <div class="wl-dye"><p class="small">${icon('flame', 14)} 물빛 들이기 · 징표 ${fmt.num(R.dye?.price || 0)}개</p>
      ${dyeBase.length ? `<select id="wl-dye-k">${dyeBase.map(k => `<option value="${esc(k)}">${esc(shopName(k))}</option>`).join('')}</select>
      <select id="wl-dye-c">${dyeOpts(dyeBase[0], owned)}</select>
      <button class="btn small" id="wl-dye" data-here="우물 징표 교환" ${s.shop_here && tk >= (R.dye?.price || 0) ? '' : 'disabled'}>들이기</button>`
        : '<span class="muted small">우물 옷을 하나 바꾸면 물빛을 들일 수 있습니다.</span>'}</div></div></section>`;
}

const dyeOpts = (k, owned) => { const cs = R.dye?.colors || [], has = c => owned.has(`${k}_dy_${c.k}`), first = cs.find(c => !has(c)); return cs.map(c => `<option value="${esc(c.k)}" ${has(c) ? 'disabled' : ''} ${c === first ? 'selected' : ''}>${esc(c.name)}${has(c) ? ' · 들임' : ''}</option>`).join(''); };

function capHtml(s) {
  const me = s.me || {}, lead = me.id === s.leader_id, ph = s.phase, t = left(s.ends);
  const sec = e => left(e) != null ? `<b class="wr-sec" data-wend="${esc(e)}">${left(e)}초</b>` : '';
  if (ph === 'gather') return `${icon('users', 14)} 어귀에 모이는 중 ${sec(s.ends)} ${lead ? '<small>문을 누르면 바로 내려갑니다</small>' : ''}`;
  if (ph === 'fight') return `${icon('sword', 14)} ${esc(`${s.fight?.kname || (s.boss ? '우두머리' : '파수꾼')}와(과)`)} 싸우는 중 ${s.fight?.mine ? '<small>요괴를 누르면 싸움으로</small>' : ''}`;
  if (ph === 'trap') { const tr = s.trap || {}; return `${icon('flame', 14)} 디딜 돌 고르기 ${sec(tr.ends)} <small>고른 사람 ${tr.picked || 0}</small>`; }
  if (ph === 'lock') { const l = s.lock || {}; return `${icon('chest', 14)} 열쇠 <b>${l.found || 0}/${l.need}</b> · 뒤진 곳 ${l.tries || 0}/${l.max} ${left(l.ends) != null ? `· 숨 막힘 ${sec(l.ends)}` : ''}`; }
  if (s.pz && ph === s.pz.k) return `${pzCap(s)}<span class="wr-tap t">${esc(WELL.tapHint.touch)}</span><span class="wr-tap m">${esc(WELL.tapHint.mouse)}</span>`;
  if (ph === 'mimic') { const m = s.mimic || {}; return `${icon('chest', 14)} 수상한 상자${m.known === true ? ' · <b class="bad">흉내 상자!</b>' : m.known === false ? ' · 그냥 상자' : ''}`; }
  if (ph === 'pick') return `${icon('sword', 14)} 계단 앞 파수꾼 ${(s.pick || []).length} 중 하나 고르기 <small>누구든 파수꾼을 눌러 고를 수 있음</small>`;
  if (ph === 'chest' && s.chest && !s.chest.open) return `${icon('chest', 14)} ${esc(s.chest.name || '상자')} <small>누구든 상자를 눌러 열 수 있음</small>`;
  if (ph === 'chest') return me.offer ? `${icon('chest', 14)} 상자를 열어 도구 고르기` : `${icon('down', 14)} 문을 눌러 내려가기`;
  if (ph === 'rest') return `${icon('heart', 14)} 쉬는 방 · 문을 눌러 내려가기`;
  return '';
}

function pzCap(s) {
  const z = s.pz, i = icon('compass', 14);
  if (z.k === 'sluice') return `${i} 수문을 차례대로 · 연 수문 <b>${z.step}/${z.gates}</b> · 물 ${z.rise}/${z.rise_max}단 ${z.heard ? `<small>들린 수문 ${z.heard}번</small>` : ''}`;
  if (z.k === 'tablet') return `${i} 돌판의 이름 ${(z.names || []).map((n, k) => (z.gone || []).includes(k + 1) ? `<s>${esc(n)}</s>` : esc(n)).join(' · ')} ${z.true ? `<small>바른 이름 ${esc(z.names[z.true - 1])}</small>` : ''}`;
  if (z.k === 'plates') return `${i} 발판 무게 ${(z.need || []).join(' · ')} 맞추기 <small>사람 하나·도구 하나가 무게 하나</small>`;
  if (z.k === 'bridge') return `${i} 디딤돌 건너기 · 건넌 사람 ${Object.keys(z.done || {}).length} <small>먼저 건넌 동료가 끌어 줄 수 있음</small>`;
  if (z.k === 'dark') return `${i} 어둠 속 손잡이 ${z.n}개 · 당긴 것 ${(z.pulled || []).length} <small>더듬기 ${z.felt_me}/${z.feels}</small>`;
  if (z.k === 'mirror') return `${i} 물거울 걸음 ${(z.shown || []).map(dirText).join(' ')} · <b>${z.step}/${(z.shown || []).length}</b> <small>좌우를 바꿔 디디기</small>`;
  return '';
}

function endHtml(s) {
  const me = s.me || {};
  const mark = me.down_floor && !me.marked;
  const mid = s.status !== 'end';
  const title = mid ? (me.out === 'exit' ? WELL.result.exit : `우물 길에서 빠졌습니다 · ${WELL.out[me.out] || me.out}`) : WELL.result[s.result] || '우물 길이 끝났습니다';
  return `${resultBox(!mid && (s.result === 'bottom' || s.result === 'exit'), esc(title), `<div class="wr-endstats"><span>${icon('down', 14)} ${me.down_floor || s.floor}층</span><span>${icon('token', 14)} 징표 +${me.tk || 0}</span>${mid ? '<span class="muted">함께 간 이들은 계속 내려가는 중</span>' : ''}</div>${me.out ? `<p class="small ${me.out === 'down' ? 'warn' : 'muted'}">${esc(me.out === 'down' ? WELL.downEnd : WELL.backEnd)}</p>` : ''}<a class="btn small" href="#/well">우물 어귀로</a> <a class="btn small" href="#/home">현장으로</a>`)}
    ${mark ? `<div class="wl-markform"><p class="small">${icon('scroll', 14)} ${me.down_floor}층에 한마디 ${helpQ(WELL.mark, '한마디 남기기')}</p>
      <select id="wl-lead">${(R.words || []).map(w => `<option>${esc(w)}</option>`).join('')}</select>
      <select id="wl-mmech"><option value="">수법 없음</option>${Object.entries(R.mechs || {}).map(([k, m]) => `<option value="${k}">${esc(m.name)}</option>`).join('')}</select>
      <select id="wl-mtool"><option value="">도구 없음</option>${Object.entries(R.tools || {}).map(([k, t]) => `<option value="${k}">${esc(t.name)}</option>`).join('')}</select>
      <button class="btn small primary" id="wl-mark">남기기</button></div>` : ''}`;
}

const openKey = s => `open:${s.floor}:${s.phase === 'rest' ? 'rest' : 'b' + (s.boxes || []).filter(x => x.open).length}`;
let roomNode = null, roomStr = '';

function uiOf(s) {
  const me = s.me || {};
  return { lead: me.id === s.leader_id, open: s.run_id ? seen(s.run_id, openKey(s)) : false };
}

function draw() {
  if (!el || !snap) return;
  const s = snap, c = store.character || {};
  if (s.lobby) { roomNode = null; roomStr = ''; el.innerHTML = `${head(s)}${lobbyHtml(s)}`; bind(); return; }
  const me = s.me || {}, ended = s.status === 'end', active = me.entered && !me.out && !ended;
  const showRoom = !ended && (!me.out || me.out === 'fallen');
  const ui = uiOf(s), key = showRoom ? roomKey(s, ui) : '';
  const stat = (ic, txt, tip) => `<span ${tip ? `data-tip="${esc(tip)}"` : ''}>${icon(ic, 13)}${txt}</span>`;
  const ol0 = $('.bj-log', el), stick = !ol0 || ol0.scrollHeight - ol0.scrollTop - ol0.clientHeight < 8, top0 = ol0?.scrollTop || 0;
  el.innerHTML = `${head(s)}<div class="wl-wrap">
    <section class="panel wl-main"><div class="panel-body">
      <div class="wr-stats">${stat('down', `${s.floor || 0}<small>/${s.bottom}층</small>`, `${s.start || 1}층에서 내려옴 · 바닥 ${s.bottom}층\n${WELL.floor}`)}${stat('flag', `쉼돌 ${s.state?.stone || 0}`, WELL.save)}${stat('token', fmt.num(s.state?.tokens || 0), WELL.token)}${active ? `<span class="${s.cursed >= (s.curse_cap || 3) - 1 ? 'bad' : ''}" data-tip="${esc(`${WELL.curseCap}\n${WELL.curseClear}`)}">${icon('bolt', 13)}${esc(WELL.curseLine(s.cursed || 0, s.curse_cap || 3))}</span>` : ''}${active && s.grow ? `<span class="bad" data-tip="${esc(WELL.grow)}">${icon('flame', 13)}${esc(WELL.growLine(s.grow))}</span>` : ''}${s.stance?.mine ? `<span data-tip="${esc(WELL.stanceFx(WELL.stances().find(x => x.k === s.stance.mine) || {}))}">${icon('shield', 13)}${esc(WELL.stanceLine(WELL.stances().find(x => x.k === s.stance.mine)))}</span>` : ''}
        ${active ? `<button type="button" class="wr-exit" id="wl-exit" title="우물을 나서기 · 쉼돌·도구·기운은 저장">${icon('logout', 14)}<span>나서기</span></button>` : ''}</div>
      ${me.out === 'fallen' ? `<p class="hint warn">${icon('heart', 14)} ${esc(WELL.fallenMe)}</p>` : ''}
      ${showRoom ? `<div id="wr-slot"></div><p class="wr-cap">${capHtml(s)}</p>` : endHtml(s)}
      ${active && s.phase !== 'gather' ? handHtml(me, s, { flame: icon('flame', 14) }) : ''}
      ${(s.marks || []).length ? `<div class="wl-floor-marks"><p class="small muted">${icon('scroll', 13)} 이 층에 남은 표시 ${helpQ(WELL.mark, '남은 표시')}</p><ul class="wl-marks">${s.marks.map(m => `<li><span>${esc(m.words)}</span> <small class="muted">${esc(m.name)} · ${icon('heart', 11)}${m.votes}</small>
        ${m.mine || m.voted ? '' : `<button class="btn small" data-vote="${m.id}" title="도움이 됐다">${icon('heart', 13)}</button>`}</li>`).join('')}</ul></div>` : ''}
    </div></section>
    <section class="panel"><header class="panel-head"><h2>${icon('users', 16)} 함께 내려간 이 ${(s.members || []).length}명</h2></header><div class="panel-body">
      <ul class="bj-mem wr-mem">${(s.members || []).map(m => `<li class="${m.id === c.owner_id ? 'me' : ''} ${m.out ? 'out' : ''}">
        <span class="bj-mn"><b>${esc(m.name)}</b>${m.leader ? `<small data-tip="길잡이 · 어귀에서 출발을 정합니다">${icon('crown', 12)}</small>` : ''}${wellFx(m, s.floor)}</span>
        <small class="wr-mstat"><span>${esc(jobName(m.job))}</span><span data-tip="체력">${icon('heart', 11)}${m.hp}</span><span data-tip="우물 기운">${icon('spark', 11)}${m.aura}</span><span data-tip="손에 든 도구">${icon('bag', 11)}${m.tools}</span>${(m.cur || []).map(cc => `${active && m.id !== c.owner_id && !me.untied && WELL.curse(cc.k).mate && !(me.cur || []).some(x => x.k === 'toad' || x.k === 'bound') ? `<button type="button" class="btn small" data-untie="${esc(`${m.id}|${cc.k}`)}" data-tip="${esc(`${WELL.curse(cc.k).name} 풀어 주기 · 층마다 한 사람`)}">${esc(WELL.curse(cc.k).name)} 풀기</button>` : ''}`).join('')}${m.out ? `<span class="bad">${esc(WELL.out[m.out] || m.out)}</span>` : ''}${active && m.out === 'fallen' ? `<button type="button" class="btn small primary" data-raise="${esc(m.id)}" ${s.phase === 'fight' ? `disabled title="${esc(WELL.raiseFight)}"` : `data-tip="${esc(WELL.raise)}"`}>일으키기</button>` : ''}${m.here ? '' : '<span class="muted">자리 비움</span>'}</small></li>`).join('')}</ul></div></section>
    <section class="panel"><header class="panel-head"><h2>${icon('scroll', 16)} 기록</h2></header><div class="panel-body">
      <ol class="raid-log bj-log">${(s.log || []).map(l => logRow('no-time', esc(l))).join('') || '<li class="muted">아직 기록이 없습니다.</li>'}</ol></div></section></div>`;
  const slot = $('#wr-slot', el);
  if (slot) {
    if (roomNode && roomStr === key) slot.replaceWith(roomNode);
    else { const t = document.createElement('template'); t.innerHTML = roomHtml(s, ui).trim(); roomNode = t.content.firstElementChild; roomStr = key; slot.replaceWith(roomNode); playFx(s); }
  } else { roomNode = null; roomStr = ''; }
  const ol = $('.bj-log', el); if (ol) ol.scrollTop = stick ? ol.scrollHeight : top0;
  bind();
}

function playFx(s) {
  if (!roomNode || !s.run_id) return;
  const t = s.trap;
  if (t?.lit?.length && !seen(s.run_id, `trap:${s.floor}`)) {
    for (const c of t.lit) { const b = $(`[data-cell="${c}"]`, roomNode); if (b) crumbleStone(b); }
    markSeen(s.run_id, `trap:${s.floor}`);
  } else if (t?.lit?.length) t.lit.forEach(c => $(`[data-cell="${c}"]`, roomNode)?.classList.add('wr-gone'));
  if (s.mimic?.known === true && !seen(s.run_id, `mimic:${s.floor}`)) { $('.wr-chest.mimic', roomNode)?.classList.add('wr-bite'); markSeen(s.run_id, `mimic:${s.floor}`); }
  if (!seen(s.run_id, `in:${s.floor}`)) { const n = roomNode; n.classList.add('wr-enter'); const f = e => { if (e.target !== n) return; n.classList.remove('wr-enter'); n.removeEventListener('animationend', f); }; n.addEventListener('animationend', f); markSeen(s.run_id, `in:${s.floor}`); }
}

function popMenu(anchor, items, title = '', note = '') {
  return new Promise(res => {
    const acts = items.filter(it => !it.tool), tools = items.filter(it => it.tool);
    const body = document.createElement('div');
    body.className = 'wr-pick';
    body.innerHTML = `${note ? `<p class="small muted">${esc(note)}</p>` : ''}${acts.length ? `<div class="wr-pick-acts">${acts.map(it => `<button type="button" class="btn ${it.primary ? 'primary' : ''}" data-wrm="${esc(it.k)}" ${it.off ? 'disabled' : ''}>${it.html || (it.icon ? icon(it.icon, 16) : '')}<span>${esc(it.label)}</span></button>`).join('')}</div>` : ''}
      ${tools.length ? `<p class="small muted">${esc(tools[0].head || '도구')}</p><div class="wr-pick-tools">${tools.map(it => toolCard(it.tool, 'wrm', { n: it.n, noUse: true, off: it.off }).replace(`data-wrm="${esc(it.tool.k ?? it.tool)}"`, `data-wrm="${esc(it.k)}"`)).join('')}</div>` : ''}`;
    let picked = null;
    const lay = openLayer({ title: title || anchor?.getAttribute('aria-label') || '고르기', body, narrow: !tools.length });
    const obs = new MutationObserver(() => { if (!lay.isConnected) { obs.disconnect(); res(picked); } });
    obs.observe(document.body, { childList: true });
    body.onclick = e => { const b = e.target.closest('[data-wrm]'); if (b && !b.disabled && !e.target.closest('.wr-tq')) { picked = b.dataset.wrm; lay.close(); } };
  });
}
const wait = ms => new Promise(r => setTimeout(r, ms));

async function chooseDrop(anchor, add) {
  const hand = handGroups(snap.me?.hand);
  const same = hand.find(g => g.t.k === add);
  if (same && same.n >= (R.stack || 3)) return null;
  if (same || hand.length < R.slots) return undefined;
  return popMenu(anchor, hand.map(({ t, n }) => ({ k: t.k, tool: t, n, head: '버릴 도구를 누르세요' })), '손이 차 있습니다 · 버릴 도구');
}

function bind() {
  const on = (id, fn) => { const b = $(id, el); if (b) b.onclick = () => fn(b); };
  const a = (p_act, arg = {}) => { lastAct = p_act === 'pz' && arg.do === 'lay' ? 'use' : p_act; return act('world_well_act', { p_act, p_arg: { run: rid, ...arg } }); };
  if (snap.lobby) {
    $$('[data-pick]', el).forEach(b => b.onclick = () => {
      const k = b.dataset.pick;
      pickTools = pickTools.includes(k) ? pickTools.filter(x => x !== k) : pickTools.length < R.carry ? [...pickTools, k] : pickTools;
      draw();
    });
    const base = () => ({ tools: pickTools, from: $('#wl-from', el) ? Number($('#wl-from', el).value) : undefined, stance: pickStance || undefined, deep: pickDeep || undefined });
    const dp = $('#wl-deep', el); if (dp) dp.onchange = () => { pickDeep = dp.checked; };
    $$('[data-wtemper]', el).forEach(b => b.onclick = () => run(b, () => act('world_well_act', { p_act: 'temper', p_arg: { k: b.dataset.wtemper } })));
    $$('[data-lstance]', el).forEach(b => b.onclick = () => { pickStance = pickStance === b.dataset.lstance ? null : b.dataset.lstance; draw(); });
    on('#wl-enter', b => run(b, () => act('world_well_act', { p_act: 'enter', p_arg: base() })));
    on('#wl-solo', b => run(b, () => act('world_well_act', { p_act: 'enter', p_arg: { ...base(), solo: true } })));
    on('#wl-join', b => run(b, () => act('world_well_act', { p_act: 'join', p_arg: { run: snap.party_run.run_id, tools: pickTools } })));
    $$('[data-wbuy]', el).forEach(b => b.onclick = async () => { const x = WELL.shopItem(b.dataset.wbuy); if (x && await ask(`${x.name}을(를) 우물 징표 ${fmt.num(x.price)}개로 바꿉니다. 같은 것은 한 번만 바꿀 수 있습니다.`, { title: '우물 징표 교환', ok: '바꾸기' })) run(b, () => act('world_well_act', { p_act: 'buy', p_arg: { k: x.k } })); });
    const wx = k => { const x = WELL.shopItem(k); return x && { id: x.k, kind: x.kind === 'outfit' ? 'outfit' : '', name: x.name, x }; };
    const wsee = k => { const o = wx(k); if (o) openPreview(o, `<p class="small">${esc(o.x.set)} · 징표 ${fmt.num(o.x.price)}개</p>${itemDesc(o.id) ? `<p class="small">${esc(itemDesc(o.id))}</p>` : ''}`); };
    $$('[data-wpic]', el).forEach(b => { const o = wx(b.dataset.wpic); if (o) picOf(o, false).then(h => { if (b.isConnected) b.innerHTML = h; }).catch(() => {}); b.onclick = () => wsee(b.dataset.wpic); });
    $$('[data-wsee]', el).forEach(b => b.onclick = () => wsee(b.dataset.wsee));
    $$('[data-wtab]', el).forEach(b => b.onclick = () => { shopTab = b.dataset.wtab; draw(); });
    const dk = $('#wl-dye-k', el); if (dk) dk.onchange = () => { $('#wl-dye-c', el).innerHTML = dyeOpts(dk.value, new Set(snap.state?.owned || [])); };
    on('#wl-dye', async b => { const k = $('#wl-dye-k', el).value, c = $('#wl-dye-c', el).value; if (!c || $('#wl-dye-c', el).selectedOptions[0]?.disabled) return; if (await ask(`${WELL.shopItem(k)?.name || k}에 ${WELL.dyeName(c)}을(를) 들인 옷을 한 벌 더 받습니다. 징표 ${fmt.num(R.dye?.price || 0)}개.`, { title: '물빛 들이기', ok: '들이기' })) run(b, () => act('world_well_act', { p_act: 'dye', p_arg: { k, color: c } })); });
    on('#wl-reset', async b => { if (await ask('저장된 쉼돌·손에 든 도구·우물 기운을 지우고 다음에 1층부터 시작합니다. 되돌릴 수 없습니다.', { title: '새로 시작', ok: '지우기', danger: true })) run(b, () => act('world_well_act', { p_act: 'reset' })); });
    return;
  }
  const lead = snap.me?.id === snap.leader_id;
  const door = async (b, fn) => { b.classList.add('wr-opening'); await wait(450); await run(b, fn); b.classList.remove('wr-opening'); };
  const W = { 
    go: b => door(b, () => a('go')),
    down: b => door(b, () => a('descend')),
    hard: async b => { if (await ask('어려운 길은 수법이 더 겹치지만 넘기면 우물 기운이 한 겹 붙습니다.', { title: '갈림길', ok: '어려운 길로' })) door(b, () => a('descend', { hard: true })); },
    slide: b => run(b, () => a('slide')),
    rush: async b => { if (await ask(WELL.rushAsk(snap.next?.rush || 0), { title: '빠른 물길', ok: '물길 타기' })) run(b, () => a('rush')); },
    force: async b => { if (await ask('잠긴 문을 부숩니다. 문지기가 깨어나 싸움이 벌어집니다.', { title: '문 부수기', ok: '부수기', danger: true })) run(b, () => a('force')); },
    key: async b => { b.classList.add('wr-digging'); await run(b, () => a('key', { spot: +b.dataset.i })); b.classList.remove('wr-digging'); },
    fight: () => snap.fight?.mine && window.yahangGo('pfight', snap.fight.id),
    chest: async b => { const key = openKey(snap); if (seen(rid, key)) return; b.classList.add('open'); await wait(650); markSeen(rid, key); draw(); },
    wbox: async b => {
      const x = (snap.boxes || []).find(y => y.i === Number(b.dataset.i)); if (!x) return;
      const k = await popMenu(b, [{ k: 'box_peek', label: '살펴보기', icon: 'eye', off: x.peeked || x.known != null || snap.peek_fog, tip: snap.peek_fog ? '안개가 짙어 살펴서는 알 수 없습니다' : '' }, { k: 'box_open', label: '열기', icon: 'chest', primary: true }], x.name);
      if (k) { if (k === 'box_open') b.classList.add('open'); await run(b, () => a(k, { i: x.i })); if (k === 'box_open' && snap?.me?.offer && el) { markSeen(rid, openKey(snap)); draw(); } }
    },
    box: () => { markSeen(rid, openKey(snap)); draw(); },
    pzdoor: async b => {
      const z = snap.pz || {}, msg = { sluice: ['차오르는 물을 헤엄쳐 지나갑니다. 모두 우물 기운 한 겹을 잃습니다.', 'force'], tablet: ['돌판을 두고 돌아 지나갑니다. 다음 층에 수법이 하나 더 걸립니다.', 'skip'], plates: ['돌문을 부숩니다. 문지기가 깨어나 싸움이 벌어집니다.', 'force'], dark: ['어둠 속 문을 억지로 밀어젖힙니다. 문지기가 깨어나 싸움이 벌어집니다.', 'force'], mirror: ['물거울을 두고 돌아갑니다. 길을 잃어 같은 깊이를 한 번 더 지납니다.', 'skip'] }[z.k];
      if (msg && await ask(msg[0], { title: WELL.mech(z.k).name, ok: '그렇게 하기', danger: true })) run(b, () => a('pz', { do: msg[1] }));
    },
    sluice: async b => {
      const z = snap.pz || {}, n = Number(b.dataset.n);
      const k = await popMenu(b, [{ k: 'pull', label: `${n}번 수문 당기기`, icon: 'down', primary: true }, { k: 'listen', label: '귀 기울이기', icon: 'eye', off: z.listened }], `${n}번 수문`);
      if (k) run(b, () => a('pz', { do: k, n }));
    },
    tablet: async b => {
      const z = snap.pz || {};
      const k = await popMenu(b, [{ k: 'read', label: '살펴 읽기', icon: 'eye', off: z.read_me }, ...(z.names || []).map((nm, i) => ({ k: `call:${i + 1}`, label: `「${nm}」 부르기`, icon: 'scroll', off: (z.gone || []).includes(i + 1) }))], '돌판');
      if (!k) return;
      if (k === 'read') run(b, () => a('pz', { do: 'read' }));
      else if (await ask('틀린 이름을 부르면 두꺼비가 될 수 있습니다(의지로 버틸 수 있음).', { title: '이름 부르기', ok: '부르기' })) run(b, () => a('pz', { do: 'call', n: Number(k.split(':')[1]) }));
    },
    plate: async b => {
      const n = Number(b.dataset.n), mine = (snap.pz?.on || {})[snap.me?.id] === n;
      const hand = snap.me?.hand || [];
      const k = await popMenu(b, [{ k: mine ? 'off' : 'stand', label: mine ? '내려오기' : `${n}번 발판에 서기`, icon: 'down', primary: true }, ...handGroups(hand).map(({ t, n: c }) => ({ k: `lay:${t.k}`, tool: t, n: c, head: '도구 올려놓기 · 올려놓은 도구는 사라집니다(쇠말뚝은 무게 둘)' }))], `${n}번 발판`);
      if (!k) return;
      if (k.startsWith('lay:')) { const t = k.slice(4); if (t === 'stake' || await ask(`${WELL.tool(t).name}을(를) 발판에 올려놓습니다. 올려놓은 도구는 사라집니다.`, { title: '도구 올려놓기', ok: '올려놓기' })) run(b, () => a('pz', { do: 'lay', n, tool: t })); }
      else run(b, () => a('pz', { do: 'stand', n: k === 'off' ? 0 : n }));
    },
    press: b => run(b, () => a('pz', { do: 'press' })),
    bridge: async b => {
      const z = snap.pz || {}, d = z.done || {}, me = snap.me || {};
      const left = (snap.members || []).filter(m => m.entered && !m.out && !d[m.id] && m.id !== me.id);
      const k = await popMenu(b, [{ k: 'cross', label: '디딤돌 건너기', icon: 'chevron', primary: true, off: !!d[me.id] }, ...left.map(m => ({ k: `help:${m.id}`, label: `${m.name} 끌어 주기`, icon: 'users', off: d[me.id] !== 'ok' || z.helped_me }))], '디딤돌');
      if (!k) return;
      if (k === 'cross') run(b, () => a('pz', { do: 'cross' })); else run(b, () => a('pz', { do: 'help', target: k.slice(5) }));
    },
    lever: async b => {
      const z = snap.pz || {}, n = Number(b.dataset.n);
      const k = await popMenu(b, [{ k: 'feel', label: '더듬어 보기', icon: 'eye', off: (z.felt_me || 0) >= (z.feels || 2) }, { k: 'pull', label: `${n}번 손잡이 당기기`, icon: 'down', primary: true }], `${n}번 손잡이`);
      if (k) run(b, () => a('pz', { do: k, n }));
    },
    mirror: async b => {
      const k = await popMenu(b, ['left', 'up', 'down', 'right'].map(d => ({ k: d, label: `${dirText(d)} 디디기`, primary: false })), '다음 걸음(좌우를 바꿔서)');
      if (k) run(b, () => a('pz', { do: 'step', dir: k }));
    },
    guard: async b => {
      const g = (snap.pick || []).find(x => x.i === Number(b.dataset.i)); if (!g) return;
      if (await ask(`${g.name}와(과) 싸웁니다. 다른 파수꾼은 물러납니다.`, { title: '파수꾼 고르기', ok: '싸우기' })) run(b, () => a('guard', { i: g.i }));
    },
    tchest: async b => {
      const t = snap.chest?.tier;
      const k = await popMenu(b, [{ k: 'chest_open', label: '내가 열기', icon: 'chest', primary: true }, { k: 'chest_skip', label: '열지 않기', icon: 'chevron' }], '상자', WELL.chestTip(t));
      if (k) { if (k === 'chest_open') b.classList.add('open'); await run(b, () => a(k)); if (k === 'chest_open' && snap?.me?.offer && el) { markSeen(rid, openKey(snap)); draw(); } }
    },
    mimic: async b => {
      const m = snap.mimic || {};
      const k = await popMenu(b, [{ k: 'peek', label: '살펴보기', icon: 'eye', off: m.peeked || !m.peek_ok }, { k: 'open', label: '열기', icon: 'chest', primary: true }, { k: 'skip', label: '지나가기', icon: 'chevron' }]);
      if (k) run(b, () => a(k));
    },
  };
  $$('[data-wr]', el).forEach(b => b.onclick = () => W[b.dataset.wr]?.(b));
  on('#wl-call', b => run(b, () => a('call')));
  on('#wl-pass', b => run(b, () => a('pass')));
  on('#wl-shut', () => { try { const k = `yh-wl-seen:${rid}`, x = JSON.parse(sessionStorage.getItem(k) || '[]').filter(v => v !== openKey(snap)); sessionStorage.setItem(k, JSON.stringify(x)); } catch { } draw(); });
  on('#wl-burn', async b => {
    const list = (snap.mechs || []).filter(m => !m.off && m.name !== '???');
    const k = list.length === 1 ? (await ask(`우물 기운 ${R.aura.burn}겹을 태워 「${list[0].name}」을(를) 끕니다.`, { title: '기운 태우기', ok: '태우기' }) ? list[0].k : null) : await popMenu(b, list.map(m => ({ k: m.k, label: m.name, icon: 'flame' })));
    if (k) run(b, () => a('burn', { mech: k }));
  });
  on('#wl-exit', async b => { if (await ask('우물을 나섭니다. 쉼돌·손에 든 도구·우물 기운은 저장됩니다.', { title: '우물을 나서기', ok: '나서기' })) run(b, () => a('exit')); });
  on('#wl-mark', b => run(b, () => act('world_well_act', { p_act: 'mark', p_arg: { lead: $('#wl-lead', el).value, mech: $('#wl-mmech', el).value, tool: $('#wl-mtool', el).value } })));
  $$('[data-cell]', el).forEach(b => b.onclick = () => { b.classList.add('wr-step-on'); run(b, () => a('cell', { n: Number(b.dataset.cell) })); });
  $$('[data-use]', el).forEach(b => b.onclick = () => run(b, () => a('use', { tool: b.dataset.use })));
  $$('[data-offer]', el).forEach(b => b.onclick = async () => { const d = await chooseDrop(b, b.dataset.offer); if (d === null) return; run(b, () => a('pick', { tool: b.dataset.offer, ...(d ? { drop: d } : {}) })); });
  $$('[data-take]', el).forEach(b => b.onclick = async () => { const d = await chooseDrop(b, b.dataset.take); if (d === null) return; run(b, () => a('swap', { take: b.dataset.take, ...(d ? { drop: d } : {}) })); });
  $$('[data-untie]', el).forEach(b => b.onclick = () => { const [target, k] = b.dataset.untie.split('|'); run(b, () => a('untie', { target, k })); });
  $$('[data-raise]', el).forEach(b => b.onclick = () => run(b, () => a('raise', { uid: b.dataset.raise })));
  $$('[data-vote]', el).forEach(b => b.onclick = () => run(b, () => act('world_well_act', { p_act: 'vote', p_arg: { id: Number(b.dataset.vote), run: rid } })));
}

async function run(btn, fn) {
  if (sending) return;
  sending = true;
  try {
    const out = await guard(btn, fn, { success: '' });
    if (out && el) { clearTimeout(timer); show(out, snap); }
  } finally { sending = false; }
}
