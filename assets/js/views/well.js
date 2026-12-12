import { rpc, act, esc, icon, fmt, $, $$, store, guard, ask } from '../core.js';
import { loading, errorBox, chip } from './common.js';
import { resultBox, settleFight, jobName, logRow } from './fightui.js';
import { helpQ } from '../tips.js';
import { WELL } from '../rules.js';

const R = WELL.rules;
let el = null, rid = null, snap = null, timer = null, sending = false, pickTools = [];
const openSets = new Set();

export async function render(root, sub) {
  el = root; rid = sub || null; snap = null; pickTools = [];
  el.innerHTML = `${head()}${loading()}`;
  await refresh();
}
export function destroy() { clearTimeout(timer); el = null; }
document.addEventListener('visibilitychange', () => { if (el && !document.hidden) refresh(); });

const head = (s = null) => `<div class="view-head"><div><p class="eyebrow">${icon('compass', 14)} 깊은 우물${s && !s.lobby ? ` · ${s.size || 1}명` : ''}</p><h1>${s && !s.lobby && s.floor ? `${s.floor}층${s.boss ? ' · 우두머리 방' : s.rest ? ' · 쉬는 방' : ''}` : '밤울림골 마른 우물'}</h1></div>
  <div class="head-actions">${s && !s.lobby ? chip(WELL.phase[s.phase] || '', s.phase === 'fight' ? 'bad' : s.phase === 'end' ? '' : 'warn') : ''}</div></div>`;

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
  snap = next;
  if (!snap.lobby && rid !== snap.run_id) { rid = snap.run_id; history.replaceState(null, '', `#/well/${rid}`); }
  if (snap.lobby && rid) { rid = null; history.replaceState(null, '', '#/well'); }
  if (prev && !prev.lobby && prev.status !== snap.status) settleFight('world_well_view');
  draw(); plan();
  if (prev && !prev.lobby && prev.phase !== 'fight' && snap.phase === 'fight' && snap.fight?.mine) window.yahangGo('pfight', snap.fight.id);
}
function plan() {
  if (!snap || document.hidden || !el) return;
  if (snap.lobby) { if (snap.party_run) timer = setTimeout(refresh, 4000); return; }
  if (snap.status === 'end') return;
  timer = setTimeout(refresh, snap.phase === 'gather' || snap.phase === 'trap' ? 2000 : snap.phase === 'fight' ? 3000 : 4000);
}
const left = t => t ? Math.max(0, Math.ceil((new Date(t) - Date.now()) / 1000)) : null;

function toolChips(list, opts = {}) {
  return (list || []).map(t => `<button type="button" class="wl-tool ${opts.pick?.includes(t.k ?? t) ? 'on' : ''} ${t.used ? 'used' : ''}" data-${opts.key || 'tool'}="${esc(t.k ?? t)}" ${opts.off ? 'disabled' : ''}
      title="${esc(WELL.tool(t.k ?? t).desc || '')}"><b>${esc(WELL.tool(t.k ?? t).name)}<i class="wl-ti" data-tip="${esc(WELL.tool(t.k ?? t).desc || '')}">?</i></b><small>${WELL.tool(t.k ?? t).use === 'floor' ? (t.used ? '이 층에 씀' : '층마다') : '한 번'}</small></button>`).join('');
}
const mechChip = m => `<span class="wl-mech ${m.off ? 'off' : ''} ${m.week ? 'week' : ''}" data-tip="${esc([m.desc, m.solve ? `대처 · ${m.solve}` : ''].filter(Boolean).join('\n'))}">${esc(m.name)}${m.off ? ' · 꺼짐' : ''}${m.week ? ' · 이번 주' : ''}</span>`;

function lobbyHtml(s) {
  const st = s.state || {}, box = st.box || [], saved = st.saved;
  const stones = []; for (let f = 0; f <= (st.stone || 0); f += R.stone) stones.push(f);
  const best = Object.entries(st.best || {}).map(([k, v]) => `${k}명 ${v}층`).join(' · ');
  const board = (s.board?.week || {});
  const sizes = Object.keys(board).sort();
  return `<div class="wl-wrap">
    <section class="panel wl-main"><header class="panel-head"><h2>${icon('compass', 16)} 우물로 내려가기 ${helpQ([WELL.rule, WELL.floor, WELL.tools, WELL.save].join('\n\n'), '깊은 우물')}</h2></header><div class="panel-body">
      <p class="wl-week">${icon('flame', 14)} 이번 주 물살 ${(s.week || []).map(w => mechChip({ ...WELL.mech(w.k), week: false })).join('')}</p>
      <p class="muted small">${esc(WELL.token)}</p>
      <dl class="wl-stats"><div><dt>닿은 쉼돌</dt><dd>${st.stone ? `${st.stone}층` : '없음'}</dd></div><div><dt>바퀴</dt><dd>${st.laps || 0}</dd></div>
        <div><dt>가장 깊이</dt><dd>${st.deep || 0}층</dd></div><div><dt>우물 징표</dt><dd>${fmt.num(st.tokens || 0)}</dd></div>
        <div><dt>우물 기운</dt><dd>${st.aura || 0}겹${st.aura_next ? ` (+${st.aura_next} 안고 들어감)` : ''}</dd></div><div><dt>유물첩</dt><dd>${(st.relics || []).length} / ${(R.relics || []).length}</dd></div></dl>
      ${best ? `<p class="small">인원별 기록 · ${esc(best)}</p>` : ''}
      ${saved ? `<p class="small">${icon('bag', 14)} 저장된 손 · ${(st.hand || []).map(k => esc(WELL.tool(k).name)).join(', ') || '빈손'}</p>`
        : `<p class="small">${icon('bag', 14)} 도구함에서 ${R.carry}개 고르기 (${pickTools.length}/${R.carry})</p><div class="wl-tools">${box.length ? toolChips(box, { key: 'pick', pick: pickTools }) : '<span class="muted small">도구함이 비어 있습니다. 상자에서 고른 도구를 나올 때 도구함에 넣어 둡니다.</span>'}</div>`}
      ${stones.length > 1 ? `<label class="wl-from">시작할 층 <select id="wl-from">${stones.map(f => `<option value="${f}" ${f === st.stone ? 'selected' : ''}>${f + 1}층${f ? ` (${f}층 쉼돌)` : ''}</option>`).join('')}</select></label>` : ''}
      <p class="wl-entry ${s.entries_left ? '' : 'none'}">오늘 들어가기 <b>${s.entries_left ?? 0}</b> / ${s.entry_day}번 남음</p>
      ${s.why ? `<p class="hint warn small">${esc(s.why)}</p>` : ''}
      <div class="btn-row">
        ${s.party_run ? `<button class="btn primary" id="wl-join" data-here="우물 길에 함께하기" ${s.can_enter ? '' : 'disabled'}>${icon('users', 16)}<span>${esc(s.party_run.leader)}의 우물 길에 함께하기</span></button>` : ''}
        <button class="btn ${s.party_run ? '' : 'primary'}" id="wl-enter" data-here="우물로 내려가기" ${s.can_enter ? '' : 'disabled'}>${icon('compass', 16)}<span>내려가기</span></button>
        <button class="btn" id="wl-solo" data-here="우물로 내려가기" ${s.can_enter ? '' : 'disabled'}>혼자 내려가기</button>
        ${saved ? '<button class="btn danger" id="wl-reset">새로 시작</button>' : ''}</div>
    </div></section>
    <section class="panel"><header class="panel-head"><h2>${icon('star', 16)} 이번 주 기록</h2></header><div class="panel-body">
      ${sizes.length ? sizes.map(k => `<p class="small"><b>${k}명</b> · ${board[k].slice(0, 5).map(x => `<span class="${x.me ? 'accent' : ''}">${esc(x.name)} ${x.floor}층</span>`).join(' · ')}</p>`).join('') : '<p class="muted small">아직 이번 주 기록이 없습니다.</p>'}
      ${(s.marks || []).length ? `<p class="small muted">내가 남긴 표시</p><ul class="wl-marks">${s.marks.map(m => `<li>${m.floor}층 · ${esc(m.words)} <small class="muted">도움 ${m.votes}</small></li>`).join('')}</ul>` : ''}
      <p class="muted small">${esc(WELL.aura)}</p><p class="muted small">${esc(WELL.mark)}</p></div></section>
    ${relicHtml(st)}${shopHtml(s)}</div>`;
}

function relicHtml(st) {
  const got = new Set((st.relics || []).map(x => x?.k ?? x));
  return `<section class="panel"><header class="panel-head"><h2>${icon('chest', 16)} 유물첩 ${got.size} / ${(R.relics || []).length} ${helpQ(WELL.relicBook, '유물첩')}</h2></header><div class="panel-body">
    <ul class="wl-relics">${(R.relics || []).map(r => `<li class="${got.has(r.k) ? 'on' : ''}">${got.has(r.k) ? esc(r.name) : '?'}</li>`).join('')}</ul>
    <p class="muted small">${WELL.firsts().map(f => esc(WELL.firstLine(f))).join(' · ')}</p></div></section>`;
}

function shopHtml(s) {
  const st = s.state || {}, bought = new Set(st.bought || []), owned = new Set(st.owned || []), tk = st.tokens || 0;
  const sets = [];
  for (const x of R.shop || []) { let g = sets.find(a => a.name === x.set); if (!g) sets.push(g = { name: x.set, list: [] }); g.list.push(x); }
  const why = x => bought.has(x.k) || owned.has(x.k) ? '바꿈' : x.need === 'bottom' && !(st.laps > 0) ? '바닥을 본 뒤' : !s.shop_here ? '' : tk < x.price ? '징표 모자람' : '';
  const row = x => { const w = why(x); return `<li><span>${esc(x.name)}</span><small class="muted">${fmt.num(x.price)}개</small>
    <button class="btn small" data-wbuy="${esc(x.k)}" data-here="우물 징표 교환" ${!w && s.shop_here ? '' : 'disabled'}>${esc(w || '바꾸기')}</button></li>`; };
  const dyeBase = (R.dye?.pieces || []).filter(k => owned.has(k));
  const shopName = k => WELL.shopItem(k)?.name || k;
  return `<section class="panel wl-shop"><header class="panel-head"><h2>${icon('star', 16)} 우물 징표 교환 ${helpQ(WELL.shopRule, '우물 징표 교환')}</h2></header><div class="panel-body">
    <p class="small">가진 징표 <b>${fmt.num(tk)}</b>${s.shop_here ? '' : ' · <span class="muted">밤울림골에 있을 때 바꿀 수 있습니다</span>'}</p>
    ${sets.map(g => `<details class="wl-set" data-set="${esc(g.name)}" ${openSets.has(g.name) ? 'open' : ''}><summary>${esc(g.name)} <small class="muted">${g.list.filter(x => bought.has(x.k) || owned.has(x.k)).length} / ${g.list.length}</small></summary><ul class="wl-shoplist">${g.list.map(row).join('')}</ul></details>`).join('')}
    <div class="wl-dye"><p class="small">${icon('flame', 14)} 물빛 들이기 · 징표 ${fmt.num(R.dye?.price || 0)}개</p>
      ${dyeBase.length ? `<select id="wl-dye-k">${dyeBase.map(k => `<option value="${esc(k)}">${esc(shopName(k))}</option>`).join('')}</select>
      <select id="wl-dye-c">${dyeOpts(dyeBase[0], owned)}</select>
      <button class="btn small" id="wl-dye" data-here="우물 징표 교환" ${s.shop_here && tk >= (R.dye?.price || 0) ? '' : 'disabled'}>들이기</button>`
        : '<span class="muted small">우물 옷을 하나 바꾸면 물빛을 들일 수 있습니다.</span>'}</div></div></section>`;
}

const dyeOpts = (k, owned) => { const cs = R.dye?.colors || [], has = c => owned.has(`${k}_dy_${c.k}`), first = cs.find(c => !has(c)); return cs.map(c => `<option value="${esc(c.k)}" ${has(c) ? 'disabled' : ''} ${c === first ? 'selected' : ''}>${esc(c.name)}${has(c) ? ' · 들임' : ''}</option>`).join(''); };

function phaseHtml(s) {
  const me = s.me || {}, lead = me.id === s.leader_id, ph = s.phase;
  if (ph === 'gather') {
    const t = left(s.ends);
    return `<p>${icon('users', 14)} 어귀에 모이는 중${t != null ? ` · ${t}초 뒤 내려감` : ''}</p>
      ${lead ? '<div class="btn-row"><button class="btn primary" id="wl-go">지금 내려가기</button></div>' : '<p class="muted small">길잡이가 내려가기를 정합니다.</p>'}`;
  }
  if (ph === 'fight') {
    const f = s.fight || {}, pct = f.max_hp ? Math.max(0, Math.min(100, f.hp / f.max_hp * 100)) : 100;
    return `<div class="bj-guard">${icon('flame', 18)}<div><b>${esc(f.monster || '파수꾼')}</b><span>${s.boss ? '우두머리 방의 주인' : f.rank === 'elite' ? '층을 지키는 정예' : '층을 지키는 파수꾼'}</span>
      <div class="raid-hp"><div class="bar boss"><span style="width:${pct}%"></span></div><b>${fmt.num(f.hp || 0)} / ${fmt.num(f.max_hp || 0)}</b></div></div></div>
      <div class="btn-row">${f.mine ? `<a class="btn primary" href="#/pfight/${esc(f.id)}">${icon('sword', 16)}<span>싸움으로</span></a>` : '<span class="muted small">함께 내려간 이들이 싸우고 있습니다.</span>'}
      ${(s.mechs || []).some(m => m.k === 'blur') ? '<button class="btn" id="wl-call">이름 부르기</button>' : ''}</div>`;
  }
  if (ph === 'trap') {
    const t = s.trap || {}, lit = t.lit || [], n = t.n || R.num.trap_cells;
    return `<p>${icon('flame', 14)} 숨은 덫 · 디딜 칸을 고르세요${left(t.ends) != null ? ` (${left(t.ends)}초)` : ''} · 고른 사람 ${t.picked || 0}명</p>
      ${t.hint ? `<p class="small accent">발밑의 기척 · ${esc(`${t.hint}번 칸 아래가 비어 있는 듯하다`)}</p>` : ''}
      <div class="wl-cells">${Array.from({ length: n }, (_, i) => i + 1).map(c => `<button class="wl-cell ${t.mine === c ? 'on' : ''} ${lit.includes(c) ? 'trap' : ''}" data-cell="${c}" ${t.mine ? 'disabled' : ''}>${c}${lit.includes(c) ? '<small>덫</small>' : ''}</button>`).join('')}</div>`;
  }
  if (ph === 'lock') {
    const l = s.lock || {};
    return `<p>${icon('chest', 14)} 잠긴 문 · 열쇠 조각 ${l.found || 0} / ${l.need} · 찾아본 곳 ${l.tries || 0} / ${l.max}${left(l.ends) != null ? ` · 숨 막힘까지 ${left(l.ends)}초` : ''}</p>
      <div class="btn-row"><button class="btn primary" id="wl-key" ${l.tries >= l.max ? 'disabled' : ''}>열쇠 찾기</button><button class="btn" id="wl-force">문 부수기(문지기와 싸움)</button></div>`;
  }
  if (ph === 'mimic') {
    const m = s.mimic || {};
    return `<p>${icon('chest', 14)} 수상한 상자${m.known === true ? ' · 미믹이다!' : m.known === false ? ' · 그냥 상자다' : ''}</p>
      <div class="btn-row"><button class="btn" id="wl-peek" ${m.peeked || !m.peek_ok ? 'disabled' : ''}>살펴보기</button>
      ${lead ? '<button class="btn primary" id="wl-open">열기</button><button class="btn" id="wl-skip">지나가기</button>' : '<span class="muted small">상자는 길잡이가 정합니다.</span>'}</div>`;
  }
  if (ph === 'chest' || ph === 'rest') {
    const nx = s.next, offer = me.offer;
    return `${ph === 'rest' ? `<p>${icon('heart', 14)} 쉬는 방 · 숨을 고르고 도구함의 도구 하나와 바꿀 수 있습니다.</p>${!me.swapped && (me.box || []).length ? `<div class="wl-tools">${toolChips(me.box, { key: 'take' })}</div>` : ''}` : ''}
      ${offer ? `<p>${icon('chest', 14)} 상자에서 하나 고르기${(me.hand || []).length >= R.slots ? ` · 손이 차 있어 하나를 버립니다` : ''}</p><div class="wl-tools">${toolChips(offer, { key: 'offer' })}</div><button class="btn small" id="wl-pass">고르지 않기</button>` : ''}
      ${nx ? `<p class="small">${icon('compass', 14)} 다음 ${nx.floor}층${nx.boss ? ' · 우두머리 방' : nx.rest ? ' · 쉬는 방' : ''} · ${(nx.mechs || []).map(esc).join(', ') || '수법 없음'}${nx.alt ? ` / 어려운 길 · ${nx.alt.map(esc).join(', ')}` : ''}</p>` : ''}
      ${lead ? `<div class="btn-row"><button class="btn primary" id="wl-down">내려가기</button>${nx?.alt ? '<button class="btn" id="wl-hard">어려운 길로</button>' : ''}${nx?.slide ? '<button class="btn" id="wl-slide">물결 타고 한 층 더</button>' : ''}</div>` : '<p class="muted small">길잡이가 이끄는 대로 내려갑니다.</p>'}`;
  }
  return '';
}

function endHtml(s) {
  const me = s.me || {};
  const mark = me.down_floor && !me.marked;
  const mid = s.status !== 'end';
  const title = mid ? (me.out === 'exit' ? WELL.result.exit : `우물 길에서 빠졌습니다 · ${WELL.out[me.out] || me.out}`) : WELL.result[s.result] || '우물 길이 끝났습니다';
  return `${resultBox(!mid && (s.result === 'bottom' || s.result === 'exit'), esc(title), `<p class="small">닿은 층 ${me.down_floor || s.floor} · 이번 길에서 받은 징표 ${me.tk || 0}${mid ? ' · 함께 간 이들은 계속 내려가는 중입니다' : ''}</p><a class="btn small" href="#/well">우물 어귀로</a> <a class="btn small" href="#/home">현장으로</a>`)}
    ${mark ? `<div class="wl-markform"><p class="small">${me.down_floor}층에 한마디를 남깁니다.</p>
      <select id="wl-lead">${(R.words || []).map(w => `<option>${esc(w)}</option>`).join('')}</select>
      <select id="wl-mmech"><option value="">수법 없음</option>${Object.entries(R.mechs || {}).map(([k, m]) => `<option value="${k}">${esc(m.name)}</option>`).join('')}</select>
      <select id="wl-mtool"><option value="">도구 없음</option>${Object.entries(R.tools || {}).map(([k, t]) => `<option value="${k}">${esc(t.name)}</option>`).join('')}</select>
      <button class="btn small primary" id="wl-mark">남기기</button></div>` : ''}`;
}

function draw() {
  if (!el || !snap) return;
  const s = snap, c = store.character || {};
  if (s.lobby) { el.innerHTML = `${head(s)}${lobbyHtml(s)}`; bind(); return; }
  const me = s.me || {}, ended = s.status === 'end', active = me.entered && !me.out && !ended;
  el.innerHTML = `${head(s)}<div class="wl-wrap">
    <section class="panel wl-main"><div class="panel-body">
      <p class="wl-depth">${icon('compass', 14)} ${s.floor ? `${s.start || 1}층에서 내려와 ${s.floor}층 / ` : ''}바닥 ${s.bottom}층 · 쉼돌 ${s.state?.stone || 0}층 · 징표 ${fmt.num(s.state?.tokens || 0)}</p>
      ${(s.mechs || []).length ? `<div class="wl-mechs">${s.mechs.map(mechChip).join('')}</div>` : s.phase !== 'gather' && !ended ? '<p class="muted small">이 층에는 걸린 수법이 없습니다.</p>' : ''}
      ${(s.tangles || []).map(t => `<p class="wl-tangle small"><b>얽힘 · ${esc(t.name)}</b> ${esc(t.desc)}</p>`).join('')}
      ${ended || me.out ? endHtml(s) : phaseHtml(s)}
      ${active && s.phase !== 'gather' ? `<div class="wl-hand"><p class="small">${icon('bag', 14)} 손에 든 도구 ${(me.hand || []).length} / ${R.slots} · 우물 기운 ${me.aura}겹 ${helpQ(WELL.aura, '우물 기운')}</p>
        <div class="wl-tools">${toolChips(me.hand, { key: 'use' }) || '<span class="muted small">빈손</span>'}</div>
        ${me.can_burn && (s.mechs || []).some(m => !m.off && m.name !== '???') ? `<label class="small">기운 ${R.aura.burn}겹 태워 끄기 <select id="wl-burn-k">${s.mechs.filter(m => !m.off && m.name !== '???').map(m => `<option value="${esc(m.k)}">${esc(m.name)}</option>`).join('')}</select></label> <button class="btn small" id="wl-burn">태우기</button>` : ''}</div>` : ''}
      ${(s.marks || []).length ? `<div class="wl-floor-marks"><p class="small muted">이 층에 남은 표시</p><ul class="wl-marks">${s.marks.map(m => `<li><span>${esc(m.words)}</span> <small class="muted">${esc(m.name)} · 도움 ${m.votes}</small>
        ${m.mine || m.voted ? '' : `<button class="btn small" data-vote="${m.id}">도움이 됐다</button>`}</li>`).join('')}</ul></div>` : ''}
      ${active ? '<div class="btn-row"><button class="btn small danger" id="wl-exit">우물을 나서기</button></div>' : ''}
      <p class="wl-entry">오늘 들어가기 <b>${me.entries_left ?? 0}</b> / ${R.entry_day}번 남음</p>
    </div></section>
    <section class="panel"><header class="panel-head"><h2>${icon('users', 16)} 함께 내려간 이 ${(s.members || []).length}명</h2></header><div class="panel-body">
      <ul class="bj-mem">${(s.members || []).map(m => `<li class="${m.id === c.owner_id ? 'me' : ''} ${m.out ? 'out' : ''}">
        <span class="bj-mn"><b>${esc(m.name)}</b>${m.leader ? '<small>길잡이</small>' : ''}</span>
        <small class="muted">${esc(jobName(m.job))} · 체력 ${m.hp} · 기운 ${m.aura} · 도구 ${m.tools}${m.out ? ` · ${esc(WELL.out[m.out] || m.out)}` : ''}${m.here ? '' : ' · 자리 비움'}</small></li>`).join('')}</ul></div></section>
    <section class="panel"><header class="panel-head"><h2>${icon('scroll', 16)} 기록</h2></header><div class="panel-body">
      <ol class="raid-log bj-log">${[...(s.log || [])].reverse().map(l => logRow('no-time', esc(l))).join('') || '<li class="muted">아직 기록이 없습니다.</li>'}</ol></div></section></div>`;
  bind();
}

async function chooseDrop(title) {
  const hand = snap.me?.hand || [];
  if (hand.length < R.slots) return undefined;
  for (const t of hand) if (await ask(`손이 차 있습니다. ${WELL.tool(t.k).name}을(를) 버릴까요?`, { title, ok: '버리기', cancel: '다른 것' })) return t.k;
  return null;
}

function bind() {
  const on = (id, fn) => { const b = $(id, el); if (b) b.onclick = () => fn(b); };
  const a = (p_act, arg = {}) => act('world_well_act', { p_act, p_arg: { run: rid, ...arg } });
  if (snap.lobby) {
    $$('[data-pick]', el).forEach(b => b.onclick = () => {
      const k = b.dataset.pick;
      pickTools = pickTools.includes(k) ? pickTools.filter(x => x !== k) : pickTools.length < R.carry ? [...pickTools, k] : pickTools;
      draw();
    });
    const base = () => ({ tools: pickTools, from: $('#wl-from', el) ? Number($('#wl-from', el).value) : undefined });
    on('#wl-enter', b => run(b, () => act('world_well_act', { p_act: 'enter', p_arg: base() })));
    on('#wl-solo', b => run(b, () => act('world_well_act', { p_act: 'enter', p_arg: { ...base(), solo: true } })));
    on('#wl-join', b => run(b, () => act('world_well_act', { p_act: 'join', p_arg: { run: snap.party_run.run_id, tools: pickTools } })));
    $$('[data-wbuy]', el).forEach(b => b.onclick = async () => { const x = WELL.shopItem(b.dataset.wbuy); if (x && await ask(`${x.name}을(를) 우물 징표 ${fmt.num(x.price)}개로 바꿉니다. 같은 것은 한 번만 바꿀 수 있습니다.`, { title: '우물 징표 교환', ok: '바꾸기' })) run(b, () => act('world_well_act', { p_act: 'buy', p_arg: { k: x.k } })); });
    $$('details.wl-set', el).forEach(d => d.ontoggle = () => { if (d.open) openSets.add(d.dataset.set); else openSets.delete(d.dataset.set); });
    const dk = $('#wl-dye-k', el); if (dk) dk.onchange = () => { $('#wl-dye-c', el).innerHTML = dyeOpts(dk.value, new Set(snap.state?.owned || [])); };
    on('#wl-dye', async b => { const k = $('#wl-dye-k', el).value, c = $('#wl-dye-c', el).value; if (!c || $('#wl-dye-c', el).selectedOptions[0]?.disabled) return; if (await ask(`${WELL.shopItem(k)?.name || k}에 ${WELL.dyeName(c)}을(를) 들인 옷을 한 벌 더 받습니다. 징표 ${fmt.num(R.dye?.price || 0)}개.`, { title: '물빛 들이기', ok: '들이기' })) run(b, () => act('world_well_act', { p_act: 'dye', p_arg: { k, color: c } })); });
    on('#wl-reset', async b => { if (await ask('저장된 쉼돌·손에 든 도구·우물 기운을 지우고 다음에 1층부터 시작합니다. 되돌릴 수 없습니다.', { title: '새로 시작', ok: '지우기', danger: true })) run(b, () => act('world_well_act', { p_act: 'reset' })); });
    return;
  }
  on('#wl-go', b => run(b, () => a('go')));
  on('#wl-call', b => run(b, () => a('call')));
  on('#wl-key', b => run(b, () => a('key')));
  on('#wl-force', b => run(b, () => a('force')));
  on('#wl-peek', b => run(b, () => a('peek')));
  on('#wl-open', b => run(b, () => a('open')));
  on('#wl-skip', b => run(b, () => a('skip')));
  on('#wl-pass', b => run(b, () => a('pass')));
  on('#wl-down', b => run(b, () => a('descend')));
  on('#wl-hard', async b => { if (await ask('어려운 길은 수법이 더 겹치지만 넘기면 우물 기운이 한 겹 붙습니다.', { title: '갈림길', ok: '어려운 길로' })) run(b, () => a('descend', { hard: true })); });
  on('#wl-slide', b => run(b, () => a('slide')));
  on('#wl-burn', b => run(b, () => a('burn', { mech: $('#wl-burn-k', el).value })));
  on('#wl-exit', async b => { if (await ask('우물을 나섭니다. 쉼돌·손에 든 도구·우물 기운은 저장됩니다.', { title: '우물을 나서기', ok: '나서기' })) run(b, () => a('exit')); });
  on('#wl-mark', b => run(b, () => act('world_well_act', { p_act: 'mark', p_arg: { lead: $('#wl-lead', el).value, mech: $('#wl-mmech', el).value, tool: $('#wl-mtool', el).value } })));
  $$('[data-cell]', el).forEach(b => b.onclick = () => run(b, () => a('cell', { n: Number(b.dataset.cell) })));
  $$('[data-use]', el).forEach(b => b.onclick = () => run(b, () => a('use', { tool: b.dataset.use })));
  $$('[data-offer]', el).forEach(b => b.onclick = async () => { const d = await chooseDrop('상자 도구 고르기'); if (d === null) return; run(b, () => a('pick', { tool: b.dataset.offer, ...(d ? { drop: d } : {}) })); });
  $$('[data-take]', el).forEach(b => b.onclick = async () => { const d = await chooseDrop('도구 바꾸기'); if (d === null) return; run(b, () => a('swap', { take: b.dataset.take, ...(d ? { drop: d } : {}) })); });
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
