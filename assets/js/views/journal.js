import { store, on, act, rpc, ask, nameOf, esc, icon, guard, $, $$, fmt, empty, segmented, bindSegmented, bar, RAID_ON, openModal, closeModal, MARKET_ONLY, toast, userScrolledSince } from '../core.js';
import { openRegular, regularListHtml } from './regular.js';
import { loreBundle, refreshLore } from '../lore.js';
import { load, loadPrices, isFresh, panel, chip, loading, errorBox, currentRegion, foldOpen, rarRow } from './common.js';
import { focusRegion } from './map.js';
import { showResult } from './expedition.js';
import { taskLine, giveLine, atLine, report, storyCombine } from '../quests.js';
import { sourcesMore, nearTag, nearH, regionBtn } from '../sources.js';
import { pickRows, pickerHtml, bindPicker, bindSearch } from './itempick.js';
import { isHq } from '../hq.js';
import { hit } from '../changes.js';
import { UCOMM_PAST, UCOMM_NOTE, WEAK_NAMES, QUEST_REPLAY, QUEST_CAP, ARC_NAME, storyChapterNo, REALM_NAMES, CX_NONE } from '../rules.js';
import { GAMEDATA } from '../gamedata.js';
import { helpLine } from '../tips.js';
import { loadTradeRecord, tradeRecordHtml } from './traderec.js';

const SUBS = [['story', '주 이야기', 'scroll'], ['side', '보조 퀘스트', 'flag'], ['commission', '의뢰', 'letter'], ['record', '기록', 'map']];
const REC = [['survey', '답사', 'map'], ...(RAID_ON ? [['lore', '지역', 'scroll']] : []), ['history', '원정', 'flame'], ['monster', '요괴', 'sword'], ['gather', '채집', 'leaf'], ['fish', '어종', 'eye'], ['trade', '교역', 'ship']];
let el, sub = 'story', rec = 'survey', off = [], findQ = '';
const QSUBS = ['story', 'side'], CXS = ['monster', 'gather', 'fish'];
const findOn = () => QSUBS.includes(sub) || (sub === 'record' && CXS.includes(rec));
const findTip = () => QSUBS.includes(sub) ? '퀘스트 찾기 (이름·지역·내용)' : '도감 찾기 (이름·지역·설명)';
function paintFind() { const b = $('.log-find', el); if (!b) return; b.hidden = !findOn(); const qi = $('#log-q', b); qi.placeholder = findTip(); qi.setAttribute('aria-label', findTip()); }

export async function render(root, s) {
  if (!store.character) return;
  el = root;
  if (REC.some(x => x[0] === s)) { sub = 'record'; rec = s; }
  else if (s === 'codex') { sub = 'record'; rec = 'monster'; }
  else sub = SUBS.some(x => x[0] === s) ? s : 'story';
  el.innerHTML = `<div class="view-head"><div><p class="eyebrow">${icon('scroll', 14)} 조사원 일지</p><h1>일지</h1></div></div>
    ${segmented('log-sub', SUBS, sub)}<div class="log-find"><input type="search" class="mk-q" id="log-q" value="${esc(findQ)}"></div><div id="log-body"></div>`;
  paintFind();
  bindSegmented(el, 'log-sub', k => { sub = k; paintFind(); window.history.replaceState(null, '', `#/log/${k}`); draw(); });
  const qi = $('#log-q', el);
  const apply = () => { if (qi.value === findQ) return; findQ = qi.value; if (QSUBS.includes(sub)) draw(true); else { const b = $('#rec-body', el); if (b) cxFilter(b); } };
  bindSearch(qi, apply);
  off.forEach(f => f()); off = [on('changed', ({ name } = {}) => { if (hit('journalView', name) && !(QSUBS.includes(sub) && journalFresh())) draw(true); })];
  await draw();
}
export function destroy() { off.forEach(f => f()); off = []; }

async function draw(soft) {
  const body = $('#log-body', el); if (!body) return;
  if (!soft) body.innerHTML = loading(); else body.style.minHeight = body.offsetHeight + 'px';
  try { await (findQ.trim() && QSUBS.includes(sub) ? findView : ({ story, side, commission, record })[sub])(body, sub === 'record' && soft); }
  catch (e) { body.innerHTML = errorBox(e.message); }
  finally { body.style.minHeight = ''; }
}

function goButton(regionId, map) {
  const r = (map?.regions || []).find(x => x.region_id === regionId);
  const here = currentRegion(map);
  if (!r) return '';
  if (here?.region_id === regionId) return chip('현재 위치', 'ok');
  if (!r.level_locked) return `<span class="btn-row"><button class="btn small primary" data-travel="${esc(regionId)}">${icon('route', 14)}<span>${esc(r.region_name + '(으)로')} 출발</span></button><button class="btn small ghost" data-route="${esc(regionId)}">${icon('map', 14)}</button></span>`;
  return `<button class="btn small" data-route="${esc(regionId)}">${icon('map', 14)}<span>${esc(r.region_name)} · Lv.${r.min_level}</span></button>`;
}
function bindGo(body) {
  $$('[data-travel]', body).forEach(b => b.onclick = () => guard(b, () => act('world_travel_route', { p_region_id: b.dataset.travel })));
  $$('[data-route]', body).forEach(b => b.onclick = () => { focusRegion(b.dataset.route); window.yahangGo('map', 'world'); });
}

let capNow = null;
const J_AGE = 300000;
const journalFresh = () => isFresh('world_quest_journal', J_AGE);
const journal = () => load('world_quest_journal', undefined, { maxAge: J_AGE }).then(j => { capNow = j?.side_cap || null; return j; }).catch(() => null);
const sceneMemo = new Map(), sceneWait = new Map();
const sceneKey = q => `${q.quest_id}:${q.status}:${q.step}`;
function sceneList(q, map) {
  if (!q.scenes) { const k = sceneKey(q), got = sceneMemo.get(k); if (!got) { sceneWait.set(k, { q, map }); return `<div class="scene-wait muted small" data-scenes="${esc(k)}">${icon('scroll', 12)} 장면을 불러오는 중…</div>`; } q = { ...q, scenes: got }; }
  const cur = q.cur, next = q.status === 'done' ? null : (q.scenes || []).find(x => !x.done);
  return `<ol class="scene-line">${(q.scenes || []).map(x => {
    if (x.done) return `<li class="done">${icon('check', 12)}<div><b>장면 ${x.step} · ${esc(x.title)}</b><small>${esc(x.goal || '')}</small></div>
      <button class="btn small ghost" data-scene="${esc(q.quest_id)}:${x.step}">${icon('scroll', 12)}<span>다시 보기</span></button></li>`;
    if (x === next) return `<li class="now">${icon('chevron', 12)}<div><b>장면 ${x.step} · ${esc(x.title)}</b><small>${esc(x.goal || '')}</small>
      ${cur && ((cur.tasks || []).length || (cur.give || []).length) ? `<ul class="q-tasks">${(cur.tasks || []).map(taskLine).join('')}${(cur.give || []).map(giveLine).join('')}</ul>` : ''}
      ${cur ? atLine(cur) : ''}
      ${q.status === 'locked' ? '' : q.status === 'available' && QUEST_CAP.blocked(q, capNow) ? `<p class="muted small q-cap">${esc(QUEST_CAP.full(capNow))}</p>` : `<div class="btn-row">${cur?.ready ? `<button class="btn small primary" data-here="퀘스트 받기·보고" data-q-report="${esc(q.quest_id)}">${icon('scroll', 14)}<span>${q.status === 'available' ? '이야기 듣기' : '보고하기'}</span></button>`
        : (cur?.at || [])[0] && !cur.here_ok ? goButton(cur.at[0], map) : ''}</div>`}</div></li>`;
    return `<li class="later">${icon('help', 12)}<div><b>장면 ${x.step}</b><small>앞 장면을 마치면 열립니다</small></div></li>`;
  }).join('')}${q.has_epilogue ? `<li class="done">${icon('moon', 12)}<div><b>결말</b><small>단서를 맞춰 세운 결론</small></div>
      <button class="btn small ghost" data-scene="${esc(q.quest_id)}:0">${icon('scroll', 12)}<span>다시 보기</span></button></li>` : ''}</ol>`;
}
function bindSceneBits(body) {
  $$('[data-scene]', body).forEach(b => b.onclick = () => guard(b, async () => {
    const [qid, step] = b.dataset.scene.split(':');
    const r = await rpc('world_quest_scene', { p_quest: qid, p_step: Number(step) });
    (await import('../factionquest.js')).playDialogue({ title: `${r.quest_title} · ${r.title}`, lines: r.lines, cast: r.cast }, null);
    return null;
  }));
  $$('[data-q-report]', body).forEach(x => x.onclick = () => report(x));
  bindGo(body);
}
async function fillScene(el) {
  const k = el.dataset.scenes, w = sceneWait.get(k); if (!w || el.dataset.f) return;
  el.dataset.f = '1';
  try {
    if (!sceneMemo.has(k)) { const got = await rpc('world_quest_scenes', { p_quest: w.q.quest_id }); if (sceneMemo.size > 200) sceneMemo.clear(); sceneMemo.set(k, Array.isArray(got) ? got : []); }
    if (!el.isConnected) return;
    const t = document.createElement('template'); t.innerHTML = sceneList(w.q, w.map).trim();
    const n = t.content.firstElementChild; if (!n) return;
    el.replaceWith(n); bindSceneBits(n.parentElement || n);
  } catch { delete el.dataset.f; el.textContent = '장면을 불러오지 못했습니다. 다시 펼쳐 보세요.'; }
}
function fillScenes(body) {
  $$('[data-scenes]', body).forEach(el => {
    const d = el.closest('details');
    if (!d || d.open) { fillScene(el); return; }
    if (!d.dataset.sw) { d.dataset.sw = '1'; d.addEventListener('toggle', () => { if (d.open) $$('[data-scenes]', d).forEach(fillScene); }); }
  });
}
function bindQuests(body) {
  bindSceneBits(body);
  fillScenes(body);
  $$('[data-q-jump]', body).forEach(x => x.onclick = e => {
    e.preventDefault(); e.stopPropagation();
    const qid = x.dataset.qJump;
    const li = body.querySelector(`[data-qid="${CSS.escape(qid)}"]`);
    const inSide = sub === 'side' && !findQ.trim() && (lastSide?.[0]?.quests || []).some(q => q.quest_id === qid && q.kind === 'side' && !arcOf(q));
    if ((!li || li.offsetParent === null) && inSide && (sField || sStatus)) {
      sField = ''; sStatus = '';
      const t0 = Date.now();
      side(body, true).then(() => { if (userScrolledSince(t0)) return; const t = body.querySelector(`[data-qid="${CSS.escape(qid)}"]`); if (!t) return; t.closest('details:not([open])')?.setAttribute('open', ''); t.querySelector('details')?.setAttribute('open', ''); t.scrollIntoView({ block: 'center', behavior: 'smooth' }); });
      return;
    }
    if (!li || li.offsetParent === null) {
      const qi = $('#log-q', el);
      if (!qi) return toast('그 퀘스트는 다른 칸에 있습니다.');
      qi.value = x.textContent.replace(/[「」]/g, '').trim(); qi.dispatchEvent(new Event('yh-search')); qi.scrollIntoView({ block: 'start', behavior: 'smooth' });
      return;
    }
    li.closest('details:not([open])')?.setAttribute('open', '');
    li.querySelector('details')?.setAttribute('open', '');
    li.scrollIntoView({ block: 'center', behavior: 'smooth' });
  });
  $$('[data-q-abandon]', body).forEach(x => x.onclick = async () => {
    if (!(await ask(`「${x.dataset.qTitle}」을(를) 포기할까요?\n진행이 처음으로 돌아가고, 다시 받아 처음부터 할 수 있습니다.\n이미 보상을 받은 장면은 다시 보고해도 보상이 없습니다.`, { title: '퀘스트 포기', ok: '포기하기', danger: true }))) return;
    guard(x, () => act('world_quest_abandon', { p_quest: x.dataset.qAbandon }));
  });
  $$('[data-q-replay]', body).forEach(x => x.onclick = async () => {
    if (!(await ask(`「${x.dataset.qTitle}」을(를) 처음부터 다시 할까요?\n${QUEST_REPLAY.ask}`, { title: '퀘스트 다시하기', ok: '다시하기' }))) return;
    guard(x, () => act('world_quest_replay_start', { p_quest: x.dataset.qReplay }));
  });
  $$('[data-q-unreplay]', body).forEach(x => x.onclick = async () => {
    if (!(await ask(`「${x.dataset.qTitle}」 다시하기를 그만둘까요?\n처음 마친 기록은 그대로 남습니다.`, { title: '다시하기 그만두기', ok: '그만두기' }))) return;
    guard(x, () => act('world_quest_replay_abandon', { p_quest: x.dataset.qUnreplay }));
  });
}

let selCh = '', lastStory = null, lastSide = null, arc = null;
const arcSel = {};
const MAIN_ARC = '홍인사';
const ARCS = [['귀허도', '10장 「구중 봉연」을 마치면 열립니다.'], ['묵적록', '10장을 마치고 Lv37부터 실마리가 보입니다.'], ['명등기', '묵적록 5장 「아홉 칸 명부」를 마치고 Lv45부터 시작합니다.'], ['도해록', '명등기 17장을 마치고 Lv50부터 시작합니다.'], ['수결전', '도해록 15장을 마치면 시작합니다.']];
const arcName = n => ARC_NAME[n] || n;
const arcOf = q => fieldOf(q) === '외전' ? ((q.cat || '').split('·')[1] || '') : '';
async function story(body, keep) {
  const [b, j, map] = keep && lastStory ? lastStory : (lastStory = await Promise.all([load('world_story_board', undefined, { maxAge: 60000 }), journal(), load('world_map_snapshot', undefined, { maxAge: 30000 })]));
  const ext = (j?.quests || []).filter(q => q.kind === 'side' && arcOf(q));
  const arcs = [...ARCS.map(([n]) => n), ...new Set(ext.map(arcOf).filter(n => !ARCS.some(([a]) => a === n)))];
  if (arc === null) { const on = ext.filter(q => q.status === 'active').sort((x, y) => arcs.indexOf(arcOf(y)) - arcs.indexOf(arcOf(x)))[0]; arc = on && !(j?.quests || []).some(q => q.kind === 'main' && q.status === 'active') ? arcOf(on) : ''; }
  if (arc && !arcs.includes(arc)) arc = '';
  const arcBar = `<div class="chips kind-chips arc-chips" role="group" aria-label="이야기"><button class="chip ${arc ? '' : 'on'}" data-arc="">${MAIN_ARC}</button>${arcs.map(n => { const l = ext.filter(q => arcOf(q) === n); return `<button class="chip ${arc === n ? 'on' : ''}" data-arc="${esc(n)}">${esc(arcName(n))}${l.length ? ` <small>마침 ${l.filter(q => q.status === 'done').length}</small>` : ''}</button>`; }).join('')}</div>`;
  if (arc) { arcView(body, arcBar, ext.filter(q => arcOf(q) === arc), map); return; }
  const chapters = b?.chapters || [];
  const mains = new Map((j?.quests || []).filter(q => q.kind === 'main').map(q => [q.chapter_id, q]));
  if (!chapters.some(c => c.chapter_id === selCh && c.status !== 'locked'))
    selCh = (chapters.find(c => c.status === 'active') || [...chapters].reverse().find(c => c.status === 'done') || chapters[0])?.chapter_id || '';
  const ch = chapters.find(c => c.chapter_id === selCh);
  const doneN = chapters.filter(c => c.status === 'done').length;
  body.innerHTML = `${arcBar}
    ${b?.all_done ? `<div class="notice safe">${icon('moon', 18)}<div><b>${MAIN_ARC}의 이야기를 모두 마쳤습니다</b><span>장을 눌러 지난 장면과 결말을 다시 읽을 수 있습니다. 보조 퀘스트와 의뢰도 계속 받을 수 있습니다.</span></div><button class="btn small" data-sub="side">보조 퀘스트</button></div>` : ''}
    <div class="chips">${chip(`마친 장 ${doneN}/${chapters.length}`, 'accent')}<span class="muted small">장을 누르면 아래에 펼쳐집니다</span></div>
    <ol class="chapter-line">${chapters.map(c => `<li class="${c.status} ${c.chapter_id === selCh ? 'sel' : ''}"><button data-ch="${esc(c.chapter_id)}" ${c.status === 'locked' ? 'disabled' : ''} aria-pressed="${c.chapter_id === selCh}">
      <b>${c.seq}장</b><span>${c.status === 'locked' ? `Lv.${c.min_level}` : esc(c.title)}</span></button></li>`).join('')}</ol>
    ${ch ? chapterView(ch, mains.get(ch.chapter_id), map) : ''}
    ${chapters.filter(c => c.status === 'locked').length ? `<p class="muted small">잠긴 장 ${chapters.filter(c => c.status === 'locked').length}개 — 앞 장을 마치고 레벨이 되면 열립니다.</p>` : ''}
    ${regional(b?.regional)}`;
  $$('[data-ch]', body).forEach(x => x.onclick = () => { selCh = x.dataset.ch; story(body, true); });
  bindArcs(body);
  $$('[data-combo]', body).forEach(x => x.onclick = () => storyCombine(x));
  const rs = $('#reg-submit', body); if (rs) rs.onclick = () => guard(rs, () => act('world_case_combine_regional'));
  $$('[data-sub]', body).forEach(x => x.onclick = () => { sub = x.dataset.sub; window.yahangGo('log', sub); });
  bindQuests(body);
}
function bindArcs(body) { $$('[data-arc]', body).forEach(x => x.onclick = () => { arc = x.dataset.arc; story(body, true); }); }
function arcView(body, bar, list, map) {
  const lock = (ARCS.find(([n]) => n === arc) || [])[1] || '';
  const order = (a, b) => (b.status === 'active') - (a.status === 'active') || a.min_level - b.min_level || a.title.localeCompare(b.title, 'ko');
  const chNo = q => storyChapterNo(q.quest_id);
  const chs = list.filter(chNo).sort((a, b) => chNo(a) - chNo(b));
  const rest = list.filter(q => !chNo(q)).sort(order);
  if (!chs.some(q => q.quest_id === arcSel[arc] && q.status !== 'locked'))
    arcSel[arc] = (chs.find(q => q.status === 'active') || chs.find(q => q.status === 'available') || [...chs].reverse().find(q => q.status === 'done') || chs[0])?.quest_id || '';
  const sel = chs.find(q => q.quest_id === arcSel[arc]);
  const doneN = chs.filter(q => q.status === 'done').length;
  const allDone = chs.length && doneN === chs.length;
  const top = chs.length ? `${allDone ? `<div class="notice safe">${icon('moon', 18)}<div><b>${esc(arcName(arc))}의 이야기를 모두 마쳤습니다</b><span>장을 눌러 지난 장면을 다시 읽거나 다시할 수 있습니다.</span></div></div>` : ''}
    <div class="chips">${chip(`마친 장 ${doneN}/${chs.length}`, 'accent')}<span class="muted small">장을 누르면 아래에 펼쳐집니다</span></div>
    <ol class="chapter-line">${chs.map(q => `<li class="${q.status === 'available' ? 'active' : q.status} ${q.quest_id === arcSel[arc] ? 'sel' : ''}"><button data-arc-ch="${esc(q.quest_id)}" ${q.status === 'locked' ? 'disabled' : ''} aria-pressed="${q.quest_id === arcSel[arc]}">
      <b>${chNo(q)}장</b><span>${q.status === 'locked' ? `Lv.${q.min_level}` : esc(q.title)}</span></button></li>`).join('')}</ol>
    ${sel ? `<ul class="q-list">${sideItem(sel, map, true).replace('<details ', '<details open ')}</ul>` : ''}
    ${chs.some(q => q.status === 'locked') ? `<p class="muted small">잠긴 장 ${chs.filter(q => q.status === 'locked').length}개 — 앞 장을 마치고 레벨이 되면 열립니다.</p>` : ''}` : '';
  const others = rest.length ? `${chs.length ? '<h3 class="sub-h">이어지는 이야기</h3>' : ''}<div class="chips">${chip(`마침 ${rest.filter(q => q.status === 'done').length}/${rest.length}`)}${rest.every(q => q.status === 'done') ? '' : '<span class="muted small">앞 이야기를 마치면 다음 이야기가 이어서 열립니다</span>'}</div>
      <ul class="q-list">${rest.map(q => sideItem(q, map, true)).join('')}</ul>` : '';
  body.innerHTML = `${bar}
    ${list.length ? top + others : empty(lock || '아직 열린 이야기가 없습니다.', 'scroll')}`;
  $$('[data-arc-ch]', body).forEach(x => x.onclick = () => { arcSel[arc] = x.dataset.arcCh; story(body, true); });
  bindArcs(body);
  bindQuests(body);
}
function chapterView(ch, q, map) {
  const done = ch.status === 'done';
  const scenesDone = done || !q || q.step >= q.steps;
  const head = `<p class="desc">${esc(ch.intro)}</p>${ch.rewards?.text ? `<p class="muted small">마치면: ${esc(ch.rewards.text)}</p>` : ''}
    ${q ? `<div class="chips">${chip(`장면 ${q.step}/${q.steps}`, scenesDone ? 'ok' : 'accent')}${chip(`단서 ${(ch.clues || []).filter(c => c.found).length}/${(ch.clues || []).length}`)}${chip(`가설 ${(ch.combos || []).filter(x => x.done).length}/${(ch.combos || []).length}`)}${q.region_name ? chip(q.region_name) : ''}</div>` : ''}`;
  const scenes = q ? `<h3 class="sub-h">장면</h3>${q.status === 'available' && !q.cur?.here_ok ? `<p class="hint">${icon('pin', 14)} ${esc(firstAt(q).name || '')}에서 이 장의 이야기를 들을 수 있습니다.</p>` : ''}${sceneList(q, map)}` : '';
  const clues = done ? `<h3 class="sub-h">결론</h3><p class="desc">${esc(ch.outro)}</p>${(ch.combos || []).map(x => `<p class="muted small"><b>${esc(x.name)}</b> — ${esc(x.conclusion)}</p>`).join('')}`
    : scenesDone ? clueBlock(ch, map)
    : `<h3 class="sub-h">단서와 가설</h3><p class="muted small">장면을 모두 마치면 이 장의 단서 ${(ch.clues || []).length}개를 탐색에서 찾을 수 있고, 모은 단서로 가설을 세웁니다.</p>`;
  return panel(`${ch.seq}장 · ${ch.title}`, head + scenes + clues, { ico: done ? 'check' : 'scroll' });
}
function clueBlock(ch, map) {
  return `<h3 class="sub-h">단서</h3>
    <div class="clue-grid">${(ch.clues || []).map(k => `<article class="clue ${k.found ? 'on' : ''}"><header><b>${k.found ? esc(k.name) : '찾지 못한 단서'}</b>${chip(k.tag)}</header>
        <p>${k.found ? esc(k.description) : `${esc(k.region_name)} 어딘가에 있습니다. 그곳을 탐색하세요. 깊이 들어갈수록 찾기 쉽습니다.`}</p>
        ${k.found ? chip('확보', 'ok') : goButton(k.region_id, map)}</article>`).join('')}</div>
    <h3 class="sub-h">가설 세우기</h3>
    <div class="combo-grid">${(ch.combos || []).map(x => {
      const ready = (x.needs || []).every(n => (ch.clues || []).find(k => k.clue_id === n)?.found);
      return `<article class="combo ${x.done ? 'on' : ''}"><b>${esc(x.name)}</b><p>${esc(x.done ? x.conclusion : x.description)}</p>
        <div class="combo-need">${(x.needs || []).map(n => { const k = (ch.clues || []).find(y => y.clue_id === n); return `<span class="${k?.found ? 'ok' : ''}">${k?.found ? esc(k.name) : '?'}</span>`; }).join(icon('plus', 12))}</div>
        ${x.done ? chip('결론 확정', 'ok') : `<button class="btn small ${ready ? 'primary' : ''}" data-here="가설 확정" data-combo="${esc(x.combo_id)}" ${ready ? '' : 'disabled'}>${ready ? '가설 확정' : '단서 부족'}</button>`}</article>`; }).join('')}</div>`;
}
function regional(r) {
  const n = r?.regions || 0;
  return panel('지역 답사 보고서', `
    <p class="desc">탐색하다 보면 지역만의 흔적을 기록할 때가 있습니다. 서로 다른 3개 지역의 기록을 모아 보고서를 내면 보상과 함께 <b>가방 +4칸</b>을 받습니다.</p>
    <div class="chips">${chip(`기록 ${r?.clues || 0}개`)}${chip(`지역 ${Math.min(n, 3)}/3`, n >= 3 ? 'ok' : '')}${r?.submitted ? chip('제출 완료', 'ok') : ''}</div>
    ${r?.submitted ? '' : `<button class="btn ${n >= 3 ? 'primary' : ''}" id="reg-submit" data-here="사건 보고" ${n >= 3 ? '' : 'disabled'}>${icon('scroll', 16)}<span>보고서 제출</span></button>`}`, { ico: 'map' });
}

const FIELDS = [['직업', 'user'], ['소속', 'flag'], ['전투', 'sword'], ['채집', 'leaf'], ['제작', 'hammer'], ['조사', 'search'], ['낚시', 'eye'], ['생활', 'home'], ['뒷이야기', 'scroll']];
const STATUS = [['', '전체'], ['active', '진행 중'], ['available', '받을 수 있음'], ['done', '마침'], ['locked', '잠김']];
const STATUS_N = { active: ['진행 중', 'accent'], available: ['받을 수 있음', 'ok'], done: ['마침', ''], locked: ['잠김', 'bad'] };
const SORTS = { level: (a, b) => a.min_level - b.min_level || a.title.localeCompare(b.title, 'ko'),
  region: (a, b) => (a.region_name || '').localeCompare(b.region_name || '', 'ko') || a.min_level - b.min_level,
  name: (a, b) => a.title.localeCompare(b.title, 'ko') };
const ORDER = { active: 0, available: 1, locked: 2, done: 3 };
const fieldOf = q => (q.cat || '').split('·')[0] || '기타';
let sField = '', sStatus = '', sSort = 'level';
async function side(body, keep) {
  const [j, map] = keep && lastSide ? lastSide : (lastSide = await Promise.all([journal(), load('world_map_snapshot', undefined, { maxAge: 30000 })]));
  if (!j) { body.innerHTML = empty('보조 퀘스트 목록은 다음 서버 갱신 뒤에 열립니다. 지금은 현장의 퀘스트 칸에서 볼 수 있습니다.', 'flag'); return; }
  const all = (j.quests || []).filter(q => q.kind === 'side' && !arcOf(q));
  const fields = [...FIELDS.filter(([f]) => all.some(q => fieldOf(q) === f)), ...[...new Set(all.map(fieldOf))].filter(f => !FIELDS.some(x => x[0] === f)).map(f => [f, 'flag'])];
  if (sField && !fields.some(([f]) => f === sField)) sField = '';
  const pass = q => (!sField || fieldOf(q) === sField) && (!sStatus || q.status === sStatus);
  const sorted = list => [...list].sort((a, b) => (sStatus ? 0 : ORDER[a.status] - ORDER[b.status]) || SORTS[sSort](a, b));
  const cnt = (list, st) => list.filter(q => q.status === st).length;
  const group = ([f, ic]) => {
    const list = sorted(all.filter(q => fieldOf(q) === f && pass(q))); if (!list.length) return '';
    const mine = all.filter(q => fieldOf(q) === f);
    return `<details class="panel fold q-field" ${sField || cnt(list, 'active') || sStatus ? 'open' : ''}><summary class="panel-head"><h2>${icon(ic, 16)}${esc(f)} <small class="muted">마침 ${cnt(mine, 'done')}/${mine.length}${cnt(mine, 'active') ? ` · 진행 ${cnt(mine, 'active')}` : ''}</small></h2></summary>
      <div class="panel-body"><ul class="q-list">${list.map(q => sideItem(q, map)).join('')}</ul></div></details>`;
  };
  const shown = all.filter(pass).length;
  body.innerHTML = `
    ${helpLine(`보조 퀘스트는 지역의 인물에게서 받습니다. 받은 퀘스트의 할 일을 마치고 보고 장소에서 보고하면 보상과 다음 장면이 나옵니다. 마친 퀘스트도 장면을 다시 읽을 수 있습니다.`, '보조 퀘스트 안내')}
    <div class="chips">${chip(`마침 ${cnt(all, 'done')}/${all.length + (j.hidden || 0)}`, 'accent')}${chip(`진행 ${cnt(all, 'active')}`)}${chip(`받을 수 있음 ${cnt(all, 'available')}`, 'ok')}${j.side_cap ? `<span class="chip ${j.side_cap.full ? 'bad' : ''}" data-tip="${esc(QUEST_CAP.tip(j.side_cap))}">${esc(QUEST_CAP.line(j.side_cap))}</span>` : ''}</div>
    <div class="q-filter">
      <div class="chips kind-chips" role="group" aria-label="분야"><button class="chip ${sField ? '' : 'on'}" data-f="">전체</button>${fields.map(([f]) => `<button class="chip ${sField === f ? 'on' : ''}" data-f="${esc(f)}">${esc(f)} <small>${cnt(all.filter(q => fieldOf(q) === f), 'done')}/${all.filter(q => fieldOf(q) === f).length}</small></button>`).join('')}</div>
      <div class="chips kind-chips" role="group" aria-label="상태">${STATUS.map(([k, n]) => `<button class="chip ${sStatus === k ? 'on' : ''}" data-st="${k}">${n}</button>`).join('')}</div>
      <label class="q-sort"><span class="muted small">정렬</span><select id="q-sort"><option value="level" ${sSort === 'level' ? 'selected' : ''}>레벨순</option><option value="region" ${sSort === 'region' ? 'selected' : ''}>지역순</option><option value="name" ${sSort === 'name' ? 'selected' : ''}>이름순</option></select></label>
    </div>
    ${shown ? (sField ? group(fields.find(([f]) => f === sField)) : fields.map(group).join('')) : empty('조건에 맞는 퀘스트가 없습니다.', 'flag')}
    ${j.hidden ? ((j.hidden_by || []).length
      ? `<details class="fold f-fold q-hidden-by" data-fold="q-hidden-by" ${foldOpen('q-hidden-by', false) ? 'open' : ''}><summary>앞 퀘스트를 마치면 열리는 퀘스트 ${j.hidden}개 <small class="muted">지금 받거나 하는 중인 퀘스트로 열리는 것만 보입니다</small></summary><ul class="q-hb">${j.hidden_by.map(h => `<li><span>「${esc(h.title)}」 뒤</span> <b>${esc((h.cats || []).slice(0, 3).join(' · '))}${(h.cats || []).length > 3 ? ` 외 ${h.cats.length - 3}갈래` : ''}</b> <span class="muted">${h.n}편</span></li>`).join('')}</ul></details>`
      : `<p class="muted small">앞 퀘스트를 마치면 열리는 퀘스트가 ${j.hidden}개 더 있습니다.</p>`) : ''}`;
  $$('[data-f]', body).forEach(b => b.onclick = () => { sField = b.dataset.f; side(body, true); });
  $$('[data-st]', body).forEach(b => b.onclick = () => { sStatus = b.dataset.st; side(body, true); });
  $('#q-sort', body).onchange = e => { sSort = e.target.value; side(body, true); };
  bindQuests(body);
}
const norm = t => String(t || '').toLowerCase().replace(/\s+/g, '');
const kindOf = q => q.kind === 'main' ? MAIN_ARC : arcOf(q) ? arcName(arcOf(q)) : fieldOf(q);
let stP = null, stAt = 0;
const sceneText = () => { if (!stP || Date.now() - stAt > J_AGE) { stAt = Date.now(); stP = rpc('world_quest_scenes', {}).then(r => r || {}).catch(() => { stP = null; return {}; }); } return stP; };
async function findView(body) {
  const [j, map] = await Promise.all([journal(), load('world_map_snapshot', undefined, { maxAge: 30000 })]);
  const words = findQ.trim().toLowerCase().split(/\s+/).filter(Boolean).map(norm);
  const st = await sceneText();
  const textOf = q => norm([q.title, q.summary, q.region_name, q.cat, kindOf(q), ...(q.cur?.at_names || []), q.status === 'done' ? st[q.quest_id] || '' : ''].join(' '));
  const list = (j?.quests || []).filter(q => { const t = textOf(q); return words.every(w => t.includes(w)); })
    .sort((a, b) => ORDER[a.status] - ORDER[b.status] || a.min_level - b.min_level || a.title.localeCompare(b.title, 'ko'));
  body.innerHTML = `<div class="chips">${chip(`찾은 퀘스트 ${list.length}`, 'accent')}<span class="muted small">주 이야기·본편·보조 퀘스트를 함께 찾습니다</span></div>
    ${list.length ? `<ul class="q-list">${list.map(q => sideItem(q, map, true).replace('<header>', `<header>${chip(kindOf(q))}`)).join('')}</ul>` : empty('찾는 퀘스트가 없습니다.', 'search')}`;
  bindQuests(body);
}
function cxFilter(box) {
  const words = findQ.trim().toLowerCase().split(/\s+/).filter(Boolean).map(norm);
  const cards = $$('.mon-card, .fish-card', box);
  let shown = 0;
  cards.forEach(c => { const t = norm(c.textContent + ' ' + ($('.panel-head', c.closest('.panel') || c)?.textContent || '')); const ok = words.every(w => t.includes(w)); c.hidden = !ok; if (ok) shown++; });
  $$('.panel', box).forEach(p => { const cs = $$('.mon-card, .fish-card', p); if (cs.length) p.hidden = words.length > 0 && cs.every(c => c.hidden); });
  box.classList.toggle('cx-on', words.length > 0);
  const note = $('.cx-find', box) || box.insertBefore(Object.assign(document.createElement('div'), { className: 'cx-find' }), box.firstChild);
  note.hidden = !words.length;
  if (words.length) note.innerHTML = `${icon('search', 14)}<span><b>‘${esc(findQ.trim())}’</b> 찾은 것 <b>${shown}</b>${shown ? '' : `<small>${esc(CX_NONE[rec] || CX_NONE.fish)}</small>`}</span>`;
}
function nowLine(q) {
  if (!q.cur || !(q.status === 'active' || autoAct(q))) return '';
  const left = (q.cur.tasks || []).filter(t => t.cur < t.n), regs = [...new Set(left.flatMap(t => t.regions || []))].map(nameOf);
  const where = q.cur.ready ? `보고: ${(q.cur.at_names || []).join('·') || '의뢰인에게'}` : regs.length ? `할 곳: ${regs.slice(0, 3).join('·')}` : (q.cur.at_names || []).length ? `보고: ${q.cur.at_names.join('·')}` : '';
  return `<p class="q-now">${icon('chevron', 12)}<span><b>${q.cur.ready ? `장면 ${q.cur.step} · 보고만 남음` : `장면 ${q.cur.step}`}</b> · ${esc(q.cur.goal || q.cur.title || '')}${where ? ` <small class="muted">(${esc(where)})</small>` : ''}</span></p>`;
}
const autoAct = q => q.status === 'available' && (q.cur?.tasks || []).length > 0;
const firstAt = q => q.status === 'available' && q.cur?.at?.length ? { id: q.cur.at[0], name: (q.cur.at_names || [])[0] || q.region_name, here: !!q.cur.here_ok } : { id: q.region_id, name: q.region_name, here: q.here };
function sideItem(q, map, inArc) {
  const [sn, tone] = STATUS_N[autoAct(q) ? 'active' : q.status] || ['', ''], at = firstAt(q);
  const subCat = inArc ? '' : (q.cat || '').split('·')[1] || '';
  const where = `${icon('pin', 12)} ${esc(at.name || '')} · Lv.${q.min_level}${at.here ? ' · 지금 여기' : ''}`;
  const aq = q.status === 'locked' && q.after_q ? q.after_q : null;
  const afterLine = aq ? `<p class="q-after muted small">${icon('scroll', 12)} 먼저 마칠 퀘스트: <button class="linkish" data-q-jump="${esc(aq.id)}">「${esc(aq.title)}」</button> <span>${esc(aq.region || '')} · Lv.${aq.lv}</span></p>` : '';
  if (aq) return `<li class="q-item locked" data-qid="${esc(q.quest_id)}"><div class="q-lock"><header>${chip(sn, tone)}${subCat ? chip(subCat) : ''}<b>${esc(q.title)}</b></header>${afterLine}</div></li>`;
  return `<li class="q-item ${q.status} ${q.cur?.ready ? 'ready' : ''}" data-qid="${esc(q.quest_id)}"><details ${q.status === 'active' || autoAct(q) ? 'open' : ''}>
    <summary><header>${q.replay ? chip('다시하는 중', 'ok') : chip(sn, tone)}${subCat ? chip(subCat) : ''}<b>${esc(q.title)}</b>${q.steps ? `<small class="muted">${q.step}/${q.steps}</small>` : ''}</header>
      <p class="q-at ${at.here ? 'ok' : ''}">${where}</p>${afterLine}${nowLine(q)}</summary>
    <p class="q-goal">${esc(q.summary || '')}</p>
    ${q.status === 'locked' ? `<p class="muted small">${q.locked_reason === 'project' && q.open_text ? esc(q.open_text) : aq ? esc(`「${aq.title}」을(를) 마치면${q.locked_reason === 'level' ? ` 레벨 ${q.min_level}부터` : ''} 받을 수 있습니다.`) : `레벨 ${q.min_level}부터 받을 수 있습니다.`}</p>`
      : q.status === 'available' && !autoAct(q) && !at.here ? `<div class="btn-row">${goButton(at.id, map)}</div>` : sceneList(q, map)}
    ${q.status === 'active' ? `<div class="btn-row q-abandon"><button class="btn small ghost" data-here="퀘스트 포기" data-q-abandon="${esc(q.quest_id)}" data-q-title="${esc(q.title)}">${icon('close', 14)}<span>포기하기</span></button></div>` : ''}
    ${replayBox(q)}
  </details></li>`;
}
function replayBox(q) {
  if (q.status !== 'done') return '';
  if (!q.replay) return `<div class="btn-row q-abandon"><button class="btn small" data-here="퀘스트 다시하기" data-q-replay="${esc(q.quest_id)}" data-q-title="${esc(q.title)}">${icon('refresh', 14)}<span>다시하기</span></button></div>`;
  const cur = q.replay.cur || {};
  return `<p class="q-now">${icon('chevron', 12)}<span>${chip('다시하기', 'ok')} <b>장면 ${cur.step || (q.replay.step || 0) + 1}/${q.steps}</b> · ${esc(cur.goal || '')}</span></p>
    <div class="btn-row q-abandon"><button class="btn small ghost" data-q-unreplay="${esc(q.quest_id)}" data-q-title="${esc(q.title)}">${icon('close', 14)}<span>다시하기 그만두기</span></button></div>`;
}
async function commission(body) {
  const b = await load('world_commission_board');
  const list = b?.items || [];
  body.innerHTML = `
    <p class="desc">의뢰는 날마다 세 가지씩 새로 붙습니다. 이야기를 다 마친 뒤에도 계속 받을 수 있는 소소한 일거리입니다.</p>
    <p class="muted small">다음 갱신: ${b?.resets_at ? resetWhen(b.resets_at) : '자정'}</p>
    <div class="commission-grid">${list.map(x => `<article class="commission ${x.claimed ? 'done' : x.progress >= x.need ? 'ready' : ''}">
      <header>${icon(x.kind === 'hunt' ? 'sword' : x.kind === 'gather' ? 'leaf' : x.kind === 'deliver' ? 'bag' : 'search', 18)}<b>${esc(x.title)}</b></header>
      <p>${esc(x.description)}</p>${bar(Math.min(x.progress, x.need), x.need, 'xp')}
      <small class="muted">${Math.min(x.progress, x.need)}/${x.need} · 보상 ${fmt.jeon(x.reward_gil)} · 경험치 ${x.reward_xp}${x.reward_item ? ` · ${esc(nameOf(x.reward_item))}` : ''}</small>
      ${x.claimed ? chip('완료', 'ok') : `<button class="btn small ${x.progress >= x.need ? 'primary' : ''}" data-here="의뢰 보고" data-claim="${x.slot}" ${x.progress >= x.need ? '' : 'disabled'}>${x.kind === 'deliver' ? '납품하기' : '보상 받기'}</button>`}
    </article>`).join('') || empty('오늘의 의뢰가 없습니다.', 'scroll')}</div>`;
  $$('[data-claim]', body).forEach(x => x.onclick = () => guard(x, () => act('world_commission_claim', { p_slot: Number(x.dataset.claim) })));
  const rb = document.createElement('section'); rb.className = 'rg-sec'; rb.innerHTML = `<h3>${icon('heart', 16)} 연담</h3>${loading()}`; body.append(rb);
  const p1 = rpc('world_regular_list').then(d => {
    rb.innerHTML = `<h3>${icon('heart', 16)} 연담</h3>${regularListHtml(d)}`;
    $$('[data-rg-open]', rb).forEach(b => b.onclick = () => openRegular(b.dataset.rgOpen));
  }).catch(e => { rb.innerHTML = errorBox(e.message); });
  const ub = document.createElement('div'); ub.className = 'ucomm'; body.append(ub);
  ub.innerHTML = loading();
  const p2 = userCommissions(ub).catch(e => { ub.innerHTML = errorBox(e.message); });
  await Promise.allSettled([p1, p2]);
}

const leftText = t => { const ms = new Date(t).getTime() - Date.now(); if (ms <= 0) return '마감'; const h = Math.floor(ms / 3600e3); return h >= 24 ? `${Math.floor(h / 24)}일 ${h % 24}시간 남음` : h >= 1 ? `${h}시간 남음` : `${Math.max(1, Math.round(ms / 60e3))}분 남음`; };
async function userCommissions(box) {
  const b = await rpc('world_ucomm_board');
  const here = b?.here || {}, feePct = b?.fee_pct ?? 10;
  const open = b?.open || [], mine = b?.mine || [];
  const getLabel = id => esc(nameOf(id));
  const noteLine = x => x.note ? `<p class="uc-note">${esc(x.note)}</p>` : x.note_removed ? `<p class="uc-note gone">${esc(UCOMM_NOTE.removed)}</p>` : '';
  const mineCard = m => {
    const st = m.status === 'done' ? (m.settled ? ['받음', ''] : ['완료 · 물품을 받으세요', 'ok']) : m.status === 'open' ? [leftText(m.expires_at), 'accent'] : m.status === 'expired' ? [m.settled ? '마감 · 돌려받음' : '마감 · 보수를 돌려받으세요', 'warn'] : ['거둠', ''];
    const act2 = m.status === 'done' && !m.settled ? `<button class="btn small primary" data-here="조사원 의뢰" data-uc-collect="${m.id}" ${here.safe ? '' : 'disabled title="안전지대에서 받습니다"'}>${icon('bag', 14)}<span>물품 받기</span></button>`
      : m.status === 'open' ? `<button class="btn small ghost" data-here="의뢰 거두기" data-uc-cancel="${m.id}">${icon('close', 14)}<span>거두기</span></button>`
      : m.status === 'expired' && !m.settled ? `<button class="btn small primary" data-here="의뢰 거두기" data-uc-cancel="${m.id}">${icon('coin', 14)}<span>보수 돌려받기</span></button>` : '';
    return `<article class="commission uc mine ${rarRow(m.item)} ${m.status === 'done' && !m.settled ? 'ready' : m.settled || m.status === 'cancelled' ? 'done' : ''}">
      <header>${icon('scroll', 18)}<b><button class="linkish" data-uc-info="${esc(m.item)}">${getLabel(m.item)}</button> ×${m.qty}</b></header>
      ${noteLine(m)}<small class="muted">보수 ${fmt.jeon(m.reward)} · 등록처 ${esc(m.region || '-')}${m.faction ? `(${esc(m.faction)})` : ''}${m.fulfiller ? ` · 넘긴 이 ${esc(m.fulfiller)}` : ''}</small>
      <div class="uc-foot">${chip(st[0], st[1])}${act2}</div></article>`;
  };
  const openCard = o => {
    const enough = o.have >= o.qty, pay = o.reward - Math.max(1, Math.floor(o.reward * feePct / 100));
    return `<article class="commission uc ${rarRow(o.item)} ${enough ? 'ready' : ''}">
      <header>${icon('bag', 18)}<b><button class="linkish" data-uc-info="${esc(o.item)}">${getLabel(o.item)}</button> ×${o.qty}</b></header>
      <small class="muted">의뢰인 ${esc(o.owner)} · 등록처 ${esc(o.region || '-')}${o.faction ? `(${esc(o.faction)})` : ''} · ${leftText(o.expires_at)}</small>
      ${noteLine(o)}${b.staff && o.note ? `<button class="btn small ghost" data-uc-unnote="${o.id}">${icon('close', 14)}<span>글 내리기</span></button>` : ''}
      ${bar(Math.min(o.have, o.qty), o.qty, 'xp')}
      <small class="muted">가진 수 ${Math.min(o.have, o.qty)}/${o.qty} · 보수 ${fmt.jeon(o.reward)} → 받는 몫 약 ${fmt.jeon(pay)}${b.xp_left > 0 ? ` · 경험치 ${b.xp}` : ''}</small>
      <button class="btn small ${enough ? 'primary' : ''}" data-here="조사원 의뢰" data-uc-give="${o.id}" ${enough && here.safe ? '' : 'disabled'} title="${esc(!here.safe ? '안전지대에서 넘깁니다' : enough ? '' : '물품이 모자랍니다')}">${icon('check', 14)}<span>넘기기</span></button></article>`;
  };
  const openMine = mine.filter(m => m.status === 'open').length;
  const isPast = m => m.status === 'cancelled' || m.settled, live = mine.filter(m => !isPast(m)), past = mine.filter(isPast);
  box.innerHTML = `<div class="sub-head"><h3 class="sub-h">${icon('scroll', 15)} 조사원 의뢰</h3>
      <button class="btn small primary" id="uc-post" ${here.safe && openMine < (b?.max_open || 5) ? '' : 'disabled'}>${icon('plus', 14)}<span>의뢰 올리기</span></button></div>
    ${helpLine(`조사원이 보수를 걸고 구하는 물품입니다. 안전지대에서 물품을 넘기면 보수(등록처 세력 수수료 ${feePct}% 뗌)와 경험치를 받습니다. 경험치는 하루 세 번까지(오늘 ${b?.xp_left ?? 0}번 남음).
      ${here.safe ? `지금 여기서 올리면 등록처는 <b>${esc(here.region)}</b>${here.faction ? `(${esc(here.faction)})` : ''}입니다.` : `의뢰를 올리고 넘기고 받는 일은 안전지대(${WEAK_NAMES} 제외)에서 합니다.`}${openMine >= (b?.max_open || 5) ? ' 의뢰는 한 번에 다섯 건까지 올릴 수 있습니다.' : ''}`, '조사원 의뢰 안내', `경험치 오늘 ${b?.xp_left ?? 0}번 남음`)}
    ${live.length ? `<h4 class="sub-h small">내가 올린 의뢰</h4><div class="commission-grid">${live.map(mineCard).join('')}</div>` : ''}
    ${past.length ? `<details class="fold f-fold uc-past" data-fold="ucomm-past" ${foldOpen('ucomm-past', false) ? 'open' : ''}><summary>지난 의뢰 ${past.length} <small class="muted">${esc(UCOMM_PAST)}</small></summary><div class="commission-grid">${past.map(mineCard).join('')}</div></details>` : ''}
    <h4 class="sub-h small">들어온 의뢰 ${open.length}</h4>
    ${open.length ? `<div class="commission-grid">${open.map(openCard).join('')}</div>` : empty('지금 올라온 조사원 의뢰가 없습니다.', 'scroll')}`;
  const doAct = (btn, fn, args) => guard(btn, () => act(fn, args));
  $$('[data-uc-info]', box).forEach(x => x.onclick = () => import('./item.js').then(m => m.openItemInfo(x.dataset.ucInfo)));
  $$('[data-uc-give]', box).forEach(x => x.onclick = async () => {
    const o = open.find(v => String(v.id) === x.dataset.ucGive); if (!o) return;
    if (!(await ask(`${nameOf(o.item)} ×${o.qty}을(를) ${o.owner}에게 넘기고 보수를 받을까요? 보통 물품을 먼저 넘기고 모자라면 우수품을 넘깁니다.`, { title: '의뢰 수행', ok: '넘기기' }))) return;
    doAct(x, 'world_ucomm_fulfill', { p_id: o.id });
  });
  $$('[data-uc-cancel]', box).forEach(x => x.onclick = async () => {
    if (!(await ask('이 의뢰를 거두고 맡긴 보수를 돌려받을까요?', { title: '의뢰 거두기', ok: '거두기' }))) return;
    doAct(x, 'world_ucomm_cancel', { p_id: Number(x.dataset.ucCancel) });
  });
  $$('[data-uc-unnote]', box).forEach(x => x.onclick = async () => {
    if (!(await ask(UCOMM_NOTE.ask, { title: '의뢰 글 내리기', ok: '내리기' }))) return;
    doAct(x, 'world_ucomm_note_remove', { p_id: Number(x.dataset.ucUnnote) });
  });
  $$('[data-uc-collect]', box).forEach(x => x.onclick = () => doAct(x, 'world_ucomm_collect', { p_id: Number(x.dataset.ucCollect) }));
  $('#uc-post', box)?.addEventListener('click', () => openUcommPost(here, feePct, b?.note_max || 60));
}

async function openUcommPost(here, feePct, noteMax) {
  const m = openModal({ title: '조사원 의뢰 올리기', wide: true, body: `<div class="uc-post">${loading()}</div>` });
  const box = $('.uc-post', m);
  let inv, prices;
  try { [inv, prices] = await Promise.all([load('world_inventory_snapshot'), loadPrices()]); }
  catch (e) { box.innerHTML = errorBox(e.message); return; }
  const pmap = new Map((prices || []).map(p => [p.item_id, p]));
  const items = pickRows((inv.catalog || []).filter(i => !isHq(i.id) && i.category !== 'quest' && pmap.get(i.id)?.tradeable !== false && !MARKET_ONLY.has(i.id))
    .map(i => { const ref = Number(pmap.get(i.id)?.reference_price || 0); return { id: i.id, ref, sub: `기준 ${fmt.jeon(ref)}` }; }), inv.catalog);
  let pick = null;
  const minOf = (it, n) => Math.max(10, Math.ceil((it?.ref || 0) * n * 0.5));
  box.innerHTML = `
    <div class="uc-form">
      <div class="field"><span>구할 물품</span>${pickerHtml('ucItem', '물품 고르기')}</div>
      <p class="uc-picked" id="uc-picked">구할 물품을 고르세요.</p>
      <div class="uc-nums">
        <label class="field"><span>수량</span><input type="number" id="uc-qty" min="1" max="999" value="1" inputmode="numeric"></label>
        <label class="field"><span>보수(전)</span><input type="number" id="uc-reward" min="10" value="" inputmode="numeric"></label>
      </div>
      <label class="field"><span>남길 글 <small class="muted" id="uc-note-n">0/${noteMax}</small></span><input type="text" id="uc-note" maxlength="${noteMax}" placeholder="${esc(UCOMM_NOTE.ph)}" enterkeyhint="done"></label>
      <p class="muted small">${esc(UCOMM_NOTE.hint)}</p>
      <p class="muted small" id="uc-hint">보수는 지금 바로 게시판에 맡기고, 3일 안에 아무도 맡지 않으면 돌려받습니다. 수행한 사람은 보수의 ${100 - feePct}%를 받고 ${feePct}%는 등록처 ${esc(`${here.region || ''}${here.faction ? `(${here.faction})` : ''}이(가)`)} 수수료로 뗍니다.</p>
      <div class="modal-actions"><button class="btn primary" id="uc-go" data-here="조사원 의뢰" disabled>${icon('check', 15)}<span>등록</span></button></div>
    </div>`;
  const qtyI = $('#uc-qty', box), rewI = $('#uc-reward', box), go = $('#uc-go', box), picked = $('#uc-picked', box);
  const sync = () => {
    const n = Math.max(1, Math.min(999, Math.floor(Number(qtyI.value) || 1)));
    if (!pick) { go.disabled = true; return; }
    const min = minOf(pick, n);
    if (!rewI.dataset.touched) rewI.value = Math.max(min, Math.round(pick.ref * n));
    rewI.min = min;
    const r = Math.floor(Number(rewI.value) || 0), gil = Number(store.character?.gil || 0);
    picked.innerHTML = `<b>${esc(pick.name)}</b> ×${n} · 보수는 ${fmt.jeon(min)} 이상${r > gil ? ` · <span class="bad">가진 전(${fmt.jeon(gil)})이 모자랍니다</span>` : ''}`;
    go.disabled = !(r >= min && r <= gil && r <= 1000000);
  };
  bindPicker(box, 'ucItem', items, id => { pick = items.find(i => i.id === id); delete rewI.dataset.touched; sync(); }, { title: '구할 물품', placeholder: '물품 고르기' });
  const noteI = $('#uc-note', box), noteN = $('#uc-note-n', box);
  noteI.addEventListener('input', () => { noteN.textContent = `${noteI.value.length}/${noteMax}`; });
  noteI.addEventListener('keydown', e => { if (e.key === 'Enter' && !e.isComposing) { e.preventDefault(); noteI.blur(); } });
  qtyI.addEventListener('input', sync);
  rewI.addEventListener('input', () => { rewI.dataset.touched = '1'; sync(); });
  go.onclick = () => guard(go, async () => {
    const n = Math.max(1, Math.min(999, Math.floor(Number(qtyI.value) || 1))), r = Math.floor(Number(rewI.value) || 0);
    const out = await act('world_ucomm_post', { p_item: pick.id, p_qty: n, p_reward: r, p_note: noteI.value.trim() || null });
    closeModal(); return out;
  });
}

async function record(body, soft) {
  let box = soft && body.dataset.rec === rec ? $('#rec-body', body) : null;
  if (!box) {
    body.innerHTML = `${segmented('rec-sub', REC, rec)}<div id="rec-body">${loading()}</div>`; body.dataset.rec = rec;
    bindSegmented(body, 'rec-sub', k => { rec = k; paintFind(); window.history.replaceState(null, '', `#/log/${k}`); record(body); });
    box = $('#rec-body', body);
  }
  try { await ({ survey, lore: regionLore, history: expHistory, monster: monsterCodex, gather: gatherCodex, fish: fishCodex, trade: tradeLog })[rec](box); if (CXS.includes(rec)) cxFilter(box); }
  catch (e) { box.innerHTML = errorBox(e.message); }
}

async function tradeLog(body) {
  const r = await loadTradeRecord();
  body.innerHTML = `${helpLine('교역선으로 장사하고 뱃길을 다닌 기록입니다. 항구 화면의 「장부」 칸과 같은 내용이고, 항구 이름을 누르면 지도에서 짚습니다.', '교역 기록 안내')}${tradeRecordHtml(r)}`;
}

async function survey(body) {
  const [o, map] = await Promise.all([load('world_survey_overview'), load('world_map_snapshot', undefined, { maxAge: 30000 })]);
  const groups = {};
  (o.regions || []).forEach(r => (groups[r.territory_name || '기타'] ||= []).push(r));
  const done = (o.regions || []).filter(r => r.progress >= 100).length;
  body.innerHTML = `
    ${helpLine(`지역마다 숨은 장소와 채집터를 찾아낸 만큼 답사가 오릅니다. 탐색과 원정으로 찾을 수 있습니다. 한 지역을 100% 답사하면 가방이 1칸 넓어지고, 다섯 지역을 완전히 답사하면 특별한 동행이 나타난다고 합니다.`, '답사 안내')}
    <div class="chips">${chip(`완전 답사 ${done}곳`, 'accent')}</div>
    ${Object.entries(groups).map(([t, list]) => panel(t, `<ul class="survey-list">${list.map(r => `<li class="${r.safe_zone ? 'safe' : ''}">
        <div><b>${esc(r.region_name)}</b><small>${r.safe_zone ? '안전지대' : `위험 ${r.danger} · Lv.${r.min_level}+ · 장소 ${r.nodes_found}/${r.nodes_total} · 채집터 ${r.spots_found}/${r.spots_total}`}</small></div>
        ${r.safe_zone ? chip('상점·거래소', 'ok') : `<div class="sv-bar">${bar(r.progress, 100, 'xp')}<span>${r.progress}%</span></div>`}
        ${goButton(r.region_id, map)}</li>`).join('')}</ul>`, { cls: 'compact' })).join('')}`;
  bindGo(body);
}

async function regionLore(body) {
  const list = await load('world_region_lore_seen');
  const groups = {};
  (list || []).forEach(r => (groups[r.territory || '기타'] ||= []).push(r));
  body.innerHTML = (list || []).length ? `<p class="desc">처음 들어간 지역의 내력이 여기에 남습니다. 아직 가 보지 않은 곳은 비어 있습니다.</p>
    ${Object.entries(groups).map(([t, l]) => panel(`${t} · ${l.length}곳`, `<ul class="lore-list">${l.map(r => `<li><b>${esc(r.region_name)}</b>${(r.lines || []).map(x => `<p>${esc(x.t)}</p>`).join('')}</li>`).join('')}</ul>`, { ico: 'map', cls: 'compact' })).join('')}`
    : empty('아직 남긴 지역 기록이 없습니다. 새 지역에 들어가면 그곳의 내력이 적힙니다.', 'scroll');
}

const ENDED = { complete: '무사 귀환', recalled: '조기 귀환', downed: '쓰러짐', exhausted: '탈진' };
async function expHistory(body) {
  const o = await load('world_expedition_overview');
  const list = o.recent || [];
  body.innerHTML = list.length ? `<ul class="spot-list">${list.map((h, i) => `<li><div><b>${esc(h.place_name || h.ground_name)}</b>
      <small>${[new Date(h.finished_at || h.started_at).toLocaleString('ko-KR', { month: 'numeric', day: 'numeric', hour: '2-digit', minute: '2-digit' }), `${h.minutes}분`, nameOf(h.stance), ENDED[h.result?.ended] || '', `전투 ${h.result?.wins ?? 0}승`, `답사 ${h.result?.progress_after ?? '-'}%`].filter(Boolean).join(' · ')}</small></div>
      <button class="btn small ghost" data-h="${i}">자세히</button></li>`).join('')}</ul>` : empty('아직 다녀온 원정이 없습니다. 바깥 지역의 현장에서 원정을 보내 보세요.', 'flame');
  $$('[data-h]', body).forEach(b => b.onclick = () => { const h = list[Number(b.dataset.h)]; showResult({ place_name: h.place_name || h.ground_name, result: h.result }); });
}

const HABITAT = { river: '강', marsh: '늪', sea: '바다', lake: '호수', deep: '깊은 물', canal: '수로', abyss: '심연' };
let cxKind = '';
const mul = v => { const n = Number(v); return `<span class="eff ${n >= 1.2 ? 'ok' : n <= 0.85 ? 'bad' : ''}">×${n}</span>`; };
const codexTitles = list => (list || []).length ? panel('도감 칭호', `<ul class="spot-list">${list.map(t => `<li><div><b>${esc(t.name)}</b><small>${esc(t.condition)}${t.need && !t.earned ? ` · ${fmt.num(t.progress ?? 0)}/${fmt.num(t.need)}` : ''}</small></div>${t.earned ? chip('얻음', 'ok') : chip('아직', '')}</li>`).join('')}</ul>`, { ico: 'spark' }) : '';
function resetWhen(t) {
  const d = new Date(t), o = { timeZone: 'Asia/Seoul' };
  const hm = d.toLocaleTimeString('ko-KR', { ...o, hour: '2-digit', minute: '2-digit', hour12: false });
  return `${d.toLocaleDateString('ko-KR', { ...o, month: 'long', day: 'numeric' })} ${/^(00|24):00$/.test(hm) ? '0시' : d.toLocaleTimeString('ko-KR', { ...o, hour: '2-digit', minute: '2-digit' })}`;
}
function unseenLine(list, kinds) {
  const n = {}; list.forEach(m => { if (!m.known) n[m.kind] = (n[m.kind] || 0) + 1; });
  const rows = kinds.filter(k => n[k.key]).map(k => `<li><div><b>${esc(k.name)}</b><small>아직 만나지 못한 요괴 ${fmt.num(n[k.key])}</small></div></li>`);
  return rows.length ? `<ul class="spot-list mon-unseen">${rows.join('')}</ul>` : '';
}
async function monsterCodex(box) {
  const o = await load('world_monster_codex_snapshot', undefined, { maxAge: 20000 });
  const kinds = o.kinds || [], all = o.monsters || [];
  const got = all.filter(m => m.defeated > 0).length, seen = all.filter(m => m.known).length;
  if (!kinds.some(k => k.key === cxKind)) cxKind = '';
  const list = all.filter(m => !cxKind || m.kind === cxKind);
  const kname = Object.fromEntries(kinds.map(k => [k.key, k.name]));
  box.innerHTML = `
    <div class="codex-head">${helpLine(`요괴는 열세 갈래로 나뉘고, 갈래마다 잘 듣는 무기(근접·원거리·술법)와 유리한 직업이 있습니다. 만난 요괴는 기본 정보가, 한 번 쓰러뜨린 요괴는 상성·수법 대처법·전리품이 적힙니다.`, '요괴 도감 안내')}
      <div class="chips">${chip(`만남 ${seen}/${all.length}`, '')}${chip(`토벌 ${got}/${all.length}`, 'accent')}</div><div class="sv-bar">${bar(got, all.length || 1, 'xp')}<span>${got}/${all.length}</span></div></div>
    <div class="chips kind-chips"><button class="chip ${cxKind ? '' : 'on'}" data-kind="">전체</button>${kinds.map(k => `<button class="chip ${cxKind === k.key ? 'on' : ''}" data-kind="${esc(k.key)}">${esc(k.name)} <small>${k.defeated}/${k.total}</small></button>`).join('')}</div>
    ${cxKind ? `<p class="muted small">${esc(kinds.find(k => k.key === cxKind)?.desc || '')}</p><div class="witness" data-witness></div>` : ''}
    <ul class="mon-grid">${list.filter(m => m.known).map(m => `<li class="mon-card ${m.defeated > 0 ? 'done' : ''}">
        <div class="mon-top"><b>${esc(m.name)}</b>${m.role === 'guardian' ? chip('우두머리', 'bad') : ''}</div>
        <small>${esc(kname[m.kind] || '')} · ${esc(m.region)} · Lv.${m.level}–${m.max_level}</small>
        ${m.desc ? `<small class="muted">${esc(m.desc)}</small>` : ''}
        <small class="best">만남 ${fmt.num(m.seen)} · 토벌 ${fmt.num(m.defeated)}</small>
        ${m.counter ? `<details class="mon-counter"><summary>${icon('scroll', 12)} 파훼법</summary>
          <p class="small">상성: 근접 ${mul(m.counter.melee)} · 원거리 ${mul(m.counter.ranged)} · 술법 ${mul(m.counter.magic)}${(m.counter.jobs || (m.counter.job ? [m.counter.job] : [])).length ? ` · ${esc((m.counter.jobs || [m.counter.job]).map(j => nameOf(j)).join('·'))} +20%` : ''}</p>
          ${m.counter.habit ? `<p class="small muted">${esc(m.counter.habit)}</p>` : ''}
          <ul class="gim-list">${(m.counter.gimmicks || []).map(g => `<li><b>「${esc(g.name)}」</b><small>Lv.${g.from}부터 · ${esc(g.tell)}</small><small>${esc(g.tip)}</small></li>`).join('')}</ul>
          ${(m.counter.drops || []).length ? `<p class="small">전리품: ${m.counter.drops.map(d => esc(d.name)).join(', ')}</p>` : ''}</details>` : '<small class="muted">쓰러뜨리면 파훼법이 적힙니다</small>'}
      </li>`).join('')}</ul>
    ${unseenLine(list, kinds)}
    ${codexTitles(o.titles)}`;
  $$('[data-kind]', box).forEach(b => b.onclick = () => { cxKind = b.dataset.kind; monsterCodex(box).then(() => cxFilter(box)); });
  const wb = $('[data-witness]', box);
  const n = all.filter(m => m.kind === cxKind).reduce((s, m) => s + (Number(m.defeated) || 0), 0);
  const paint = l => { const arr = l.witness?.[cxKind] || [];
    wb.innerHTML = arr.map(w => w.open ? `<p class="w-line"><b>${esc(w.name)}</b> 「${esc(w.t)}」</p>` : `<p class="w-line locked">${icon('help', 12)} 이 갈래를 ${w.need}마리 쓰러뜨리면 열리는 목격담</p>`).join(''); return arr; };
  if (wb) loreBundle().then(l => { if (paint(l).some(w => !w.open && n >= w.need)) refreshLore().then(l2 => wb.isConnected && paint(l2)); });
}
const GCAT = GAMEDATA.names.gather;
const spotRow = (g, near) => {
  const s = (g.s || []).slice(0, 2), more = g.c - s.length;
  return `<p class="gx-line"><button type="button" class="q-link" data-q-map="${esc(g.r)}" title="지도에서 보기">${esc(g.r)}${nearTag(nearH(near, g.r))}</button> <span class="muted">Lv.${g.l}+ · 찾음 ${g.fc}/${g.c}</span>${s.length ? ` — ${s.map(t => `<span class="${t.f ? 'gx-f' : 'muted'}" title="${t.f ? '찾은 채집터' : '아직 찾지 못한 채집터'}">${esc(t.n)}(Lv.${t.lv})</span>`).join(', ')}${more > 0 ? ` <span class="muted">외 ${more}곳</span>` : ''}` : ''}</p>`;
};
function spotsHtml(x) {
  const sp = x.spots || [];
  if (!sp.length) return `<small class="muted">${esc((x.regions || []).join(', '))}</small>`;
  return `<div class="gx-spots">${sp.slice(0, 2).map(g => spotRow(g, x.near)).join('')}${sp.length > 2 ? `<p class="gx-line">${x.id ? sourcesMore(x.id, sp.length - 2) : `<span class="muted">외 지역 ${sp.length - 2}곳</span>`}</p>` : ''}</div>`;
}
async function gatherCodex(box) {
  const o = await load('world_gather_codex_snapshot', undefined, { maxAge: 20000 });
  const items = o.items || [], got = items.filter(x => x.known).length;
  box.innerHTML = `
    <div class="codex-head"><p class="desc">현장 채집터에서 거둔 재료가 적힙니다. 아직 거두지 못한 재료는 이름이 가려져 있고, 분류와 처음 나오는 레벨만 알려 줍니다.</p>
      <div class="chips">${chip(`도감 ${got}/${items.length}`, 'accent')}</div><div class="sv-bar">${bar(got, items.length || 1, 'xp')}<span>${got}/${items.length}</span></div></div>
    ${Object.entries(GCAT).map(([c, cn]) => { const list = items.filter(x => x.cat === c); if (!list.length) return '';
      return panel(`${cn} · ${list.filter(x => x.known).length}/${list.length}`, `<ul class="fish-grid">${list.map(x => x.known ? `<li class="fish-card">
        <b>${esc(x.name)}</b><small>Lv.${x.level}+ · ${fmt.num(x.count)}번 · ${fmt.num(x.qty)}개</small>${x.desc ? `<small>${esc(x.desc)}</small>` : ''}
        ${(x.cats || []).length > 1 ? `<small class="gx-cats">${(x.cats || []).map(c => esc(GCAT[c] || c)).join('·')} 채집터에서 나옴</small>` : ''}
        ${spotsHtml(x)}</li>` : `<li class="fish-card unknown"><b>???</b><small>${esc(cn)} · Lv.${x.level}+</small><small>아직 거두지 못했습니다</small></li>`).join('')}</ul>`, { ico: 'leaf', cls: 'compact' }); }).join('')}
    ${meishoCodex(o)}
    ${codexTitles(o.titles)}`;
}
function meishoCodex(o) {
  const list = o.meisho || [], items = o.meisho_items || [];
  if (!list.length) return '';
  const got = list.filter(x => x.found).length;
  return panel(`명소 · ${got}/${list.length}`, `<p class="desc">명소는 정해진 시간대·날씨가 겹칠 때 한 시간만 열립니다. 열려 있는 동안 그 답사 지점에서 탐색하면 찾을 수 있습니다.</p>
    <p class="gx-line">${items.map(i => `<span class="${i.got ? 'gx-f' : 'muted'}" title="${i.got ? '캐 본 재료' : '아직 캐지 못한 재료'}">${esc(i.got ? i.name : '???')}</span>`).join(' · ')}</p>
    <ul class="fish-grid">${list.map(x => x.found ? `<li class="fish-card"><b>${esc(x.name)}</b><small>${esc(x.kind_name)} · Lv.${x.level}+ · ${esc(nameOf(x.phase))} · ${[x.weather, x.weather2].filter(Boolean).map(w => esc(nameOf(w))).join('·')}</small>
      <small><button type="button" class="q-link" data-q-map="${esc(x.region)}" title="지도에서 보기">${esc(x.region)}</button> · ${fmt.num(x.digs)}번 캠</small></li>`
      : `<li class="fish-card unknown"><b>???</b><small>${esc(x.kind_name)} 명소 · ${esc(x.region)} · Lv.${x.level}+</small><small>아직 찾지 못했습니다</small></li>`).join('')}</ul>`, { ico: 'spark', cls: 'compact' });
}
let fishFocus = null;
async function fishCodex(body) {
  const o = await load('world_fish_codex');
  try { const v = sessionStorage.getItem('yh-fish-focus'); if (v) { fishFocus = JSON.parse(v); sessionStorage.removeItem('yh-fish-focus'); } } catch {}
  const ff = fishFocus, inFocus = x => !ff || (x.habitat === ff.h && (x.where || []).includes(ff.r));
  const sp = (o.species || []).filter(inFocus), got = sp.filter(x => x.caught).length;
  const grounds = (o.grounds || []).filter(g => !ff || (g.habitat === ff.h && g.region_name === ff.r));
  const when = x => [x.phase ? nameOf(x.phase) : '', x.weather ? nameOf(x.weather) : ''].filter(Boolean).join('·');
  body.innerHTML = `
    <div class="codex-head">${helpLine(`강·늪·바다·호수·깊은 물에서 낚은 물고기가 여기에 기록됩니다. 아직 낚지 못한 어종은 이름이 가려져 있고, 사는 곳과 잘 무는 때만 알려 줍니다. 낚싯대를 가방에 넣고 물가 지역의 현장에서 낚으세요.`, '어종 도감 안내')}
      ${ff ? `<div class="fish-focus">${icon('leaf', 14)}<span><b>${esc(ff.g || ff.r)}</b>에서 낚이는 어종만 보는 중 · ${got}/${sp.length}</span><button type="button" class="btn small ghost" id="fish-focus-off">전체 보기</button></div>` : ''}
      <div class="chips">${chip(`도감 ${got}/${sp.length}`, 'accent')}${chip(`낚은 물고기 ${fmt.num(o.total_caught)}마리`)}</div>
      <div class="sv-bar">${bar(got, sp.length || 1, 'xp')}<span>${got}/${sp.length}</span></div></div>
    ${Object.entries(REALM_NAMES).map(([rl, rn]) => {
      const rsp = sp.filter(x => (x.realm || 'main') === rl); if (!rsp.length) return '';
      return `<h3 class="sub-h">${esc(rn)} · ${rsp.filter(x => x.caught).length}/${rsp.length}</h3>` + Object.entries(HABITAT).map(([h, hn]) => {
      const list = rsp.filter(x => x.habitat === h); if (!list.length) return '';
      const gs = grounds.filter(g => g.habitat === h && (g.realm || 'main') === rl);
      return panel(`${esc(rn)} ${hn} · ${list.filter(x => x.caught).length}/${list.length}`, `
        <p class="muted small fish-where">낚시터: ${gs.map(g => `${regionBtn(g.region_id)}<span>(${esc(g.ground_name)}${g.safe ? ' · 안전지대' : ''} · Lv.${g.min_level}+)</span>`).join(', ') || '없음'}</p>
        <ul class="fish-grid">${list.map(x => `<li class="fish-card r-${esc(x.rarity)} ${x.caught ? '' : 'unknown'}">
          <b>${esc(x.name)}</b><small>${esc(x.rarity ? nameOf(x.rarity) : '')}${when(x) ? ` · ${esc(when(x))}에 잘 뭄` : ''}${x.min_level > 1 ? ` · Lv.${x.min_level}+` : ''}</small>
          ${x.where?.length ? `<small class="muted fish-where">사는 곳: ${x.where.slice(0, 3).map(r => regionBtn(r)).join('')}${x.where.length > 3 ? ` 외 ${x.where.length - 3}곳` : ''}</small>` : ''}
          ${x.caught ? `<small>${esc(x.description || '')}</small><small class="best">${fmt.num(x.count)}마리 · 가장 큰 것 ${x.best_size}cm</small>` : '<small>아직 낚지 못했습니다</small>'}</li>`).join('')}</ul>`, { ico: 'leaf', cls: 'compact' });
      }).join('');
    }).join('')}
    ${panel('낚시 칭호', `<ul class="spot-list">${(o.titles || []).map(t => `<li><div><b>${esc(t.name)}</b><small>${esc(t.condition)}</small></div>${t.earned ? chip('얻음', 'ok') : chip('아직', '')}</li>`).join('')}</ul>
      <p class="muted small">칭호는 캐릭터 › 칭호에서 장착하면 낚시 효과(입질·희귀 어종·크기)가 붙습니다.</p>`, { ico: 'spark' })}`;
  bindGo(body);
  $('#fish-focus-off', body)?.addEventListener('click', () => { fishFocus = null; fishCodex(body); });
}
