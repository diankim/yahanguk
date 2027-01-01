import { rpc, emit, esc, icon, fmt, $, $$, toast, store, spOf, myWeaponStyle } from '../core.js';
import { loading, errorBox, chip } from './common.js';
import { byRole, bindTips, hideTip, memberLi, showSelected, fightNums, vitHtml, itemSectionsHtml, itemTray, resultBox, settleFight, tickUntil, serverClock,
  mobileLog, newestFirst, keepLogScroll, logRow, jobName, fightCol, logBox, fitFight, unfitFight, drawLater } from './fightui.js';
import { INTENT, SKILL, trayList, weakNote, foeTitle, foeMini, intentHtml } from './battle.js';
import { spearRing, spearInner, spearTitle, hudClear } from './fightui.js';
import { mountMeter } from './meter.js';
import { clearFightNotes } from '../settings.js';
import { fightFx } from '../inkfx.js';
import { WELL, PF_ALLY } from '../rules.js';
import { GAMEDATA } from '../gamedata.js';
import { toolCard, handGroups, boundOf, boundLine, wellFx, roomHtml, monsterPic } from './wellroom.js';
import { bgroup, bclear } from '../rtb.js';
import { sceneBg } from '../scenery.js';
import { mountHotbar, unmountHotbar } from '../hotbar.js';
import { fightWinEdit } from './fightwin.js';

const PC = () => window.matchMedia('(min-width: 900px)').matches;
const LS = () => window.matchMedia('(orientation: landscape) and (max-height: 500px)').matches;
window.matchMedia('(min-width: 900px)').addEventListener?.('change', () => { if (el && snap) draw(); });
window.matchMedia('(orientation: landscape) and (max-height: 500px)').addEventListener?.('change', () => { if (el && snap) draw(); });
let demo = null, demoOn = false;
const PF_DEMO = '배치 예시 화면입니다. 행동은 보내지 않습니다.';
function demoSnap() {
  const c = store.character || {}, me = c.owner_id || 'me', t = Date.now(), iso = s => new Date(t + s * 1000).toISOString();
  const members = [
    { id: me, name: c.character_name || '나', job: c.job_key || 'medic', health: 72, mental: 80, sp: 55, spd: 14, dmg: 320, taken: 140, heal: 210 },
    { id: 'd2', name: '방패', job: 'artificer', health: 58, mental: 90, sp: 40, spd: 9, dmg: 410, taken: 380, heal: 0 },
    { id: 'd3', name: '활잡이', job: 'scout', health: 31, mental: 70, sp: 60, spd: 18, dmg: 880, taken: 90, heal: 0 },
    { id: 'd4', name: '단검', job: 'analyst', health: 64, mental: 60, sp: 30, spd: 16, dmg: 520, taken: 200, heal: 0 }];
  const well = demo === 'well' ? { run: 'demo', floor: 7, aura: 3, curse_cap: 3, cursed: 1, grow: 1, stance: { name: '굳센 걸음' }, mechs: [{ name: '물안개', desc: '' }, { name: '밀물', desc: '' }], tangles: [], due: [],
    hand: ['ebb', 'fan', 'bell', 'lamp', 'rope', 'cake', 'echo', 'steel'].map(k => ({ k })), arm: {}, cur: [], mates: {},
    sp: [{ k: 'call', name: '이름 부르기' }, { k: 'back', name: '물러서기' }, { k: 'hold', name: '버텨 서기' }, { k: 'counter', name: '맞받아치기' }],
    gm: { round: 4, at: 3, due: 5, limit: 12, cur: { k: 'tide', name: '밀물 그림자', tell: '물이 차오른다', tgt: '방패', do: '버텨 서기를 누르세요' }, list: [], kname: '우물 파수꾼' },
    adds: [{ id: 1, name: '물귀신', h: 40, hp: 90 }, { id: 2, name: '물귀신', h: 70, hp: 90 }], adds_left: 3, fight_name: '우물 파수꾼' } : null;
  const reg = store.snaps?.['world_field_snapshotnull']?.region?.region_id || null;
  return { now: new Date(t).toISOString(), status: 'fight', round: 4, turn_id: me, order: ['d3', me, 'd4', 'd2'], target_id: 'd2', my_turn: true, mon_done: false,
    hp: 1840, max_hp: 3600, monster: demo === 'well' ? '먹비 늪지기' : '들판 요괴', level: 30, rank: demo === 'well' ? 'guardian' : 'elite', kind: 'sugwi', region_id: reg, intent: 'strike',
    battle: { pfx: {}, turn: 3 }, me: { id: me, action: null }, members, ally: true, well, turn_len: 30, turn_ends: iso(22), leader_id: me, log: ['— 4라운드', '활잡이 · 요괴에게: 188 피해'] };
}
function demoEdit() {
  if (demoOn) return; demoOn = true;
  setTimeout(() => { if (el) fightWinEdit(() => { demoOn = false; location.hash = '#/settings/theme'; }); }, 300);
}
const OUT = { won: '이김', down: '쓰러짐', fled: '달아남', gone: '빠짐', done: '끝' };
const trayIds = () => trayList({}, Infinity).map(([k]) => k);

let seenLog = -1, seenFid = null;
let el = null, fid = null, snap = null, timer = null, tick = null, sending = false, sel = null;
let queued = null;
let rtFid = null, rtLive = false, sigT = null;
const clock = serverClock();

export async function render(root, sub) {
  el = root; fid = sub || null; snap = null; sel = null; bindTips(el);
  demo = /^layout/.test(sub || '') ? (sub === 'layout-well' ? 'well' : 'field') : null; demoOn = false;
  el.innerHTML = `<div class="view-head"><div><p class="eyebrow">${icon('users', 14)} 파티 토벌</p><h1>함께 싸우기</h1></div></div>${loading()}`;
  if (!fid && !demo) { try { fid = await rpc('world_pfight_mine'); } catch {} }
  if (!fid) { el.innerHTML = `<div class="view-head"><div><p class="eyebrow">${icon('users', 14)} 파티 토벌</p><h1>함께 싸우기</h1></div></div>${errorBox('지금 든 파티 토벌이 없습니다.')}<a class="btn" href="#/home">현장으로</a>`; return; }
  clearInterval(tick); tick = setInterval(countdown, 250);
  await refresh();
}
export function destroy() { unmountHotbar(el); rtWatch(true); clearTimeout(sigT); hudClear(); document.body.classList.remove('fight-wide', 'hud-peek'); unfitFight(); clearTimeout(timer); clearInterval(tick); hideTip(); tray.close(); el = null; }
window.addEventListener('yh-battle-item', e => {
  if (!el?.isConnected || !fid || snap?.status !== 'fight' || !snap?.me) return;
  e.detail.handled = true;
  if (!snap.my_turn) { toast('아직 내 차례가 아닙니다. 차례가 오면 물품을 쓸 수 있습니다.', 'warn'); return; }
  const id = e.detail.id;
  if (!trayList({ [id]: 1 }).some(([k]) => k === id)) { toast('싸우는 동안에는 이 물품을 쓸 수 없습니다. 회복약·정화 부적·영력약만 「물품」으로 고릅니다.', 'warn'); return; }
  run({ disabled: false, dataset: { pf: 'item' }, id: '' }, () => rpc('world_pfight_act', { p_fight: fid, p_action: 'item', p_item: id }));
});

const now = clock.now;
const ended = () => ['won', 'lost', 'fled', 'cancelled'].includes(snap?.status);
async function refresh() {
  if (!el) return;
  clearTimeout(timer);
  if (demo) { snap = demoSnap(); draw(); demoEdit(); return; }
  try {
    const prev = snap?.status, prevRound = snap?.round, prevTurn = snap?.turn_id, before = snap ? fxOf(snap) : null, logN = snap?.log?.length || 0, meOut = myOut();
    snap = await rpc('world_pfight_snapshot', { p_fight: fid });
    clock.sync(snap);
    if (prev && prev !== snap.status && ended()) await settle();
    else if ((prevRound && prevRound !== snap.round) || (prevTurn && prevTurn !== snap.turn_id)) await patchMe(meOut);
    draw(); plan();
    inkAfter(before, logN);
  } catch (e) { if (el) el.innerHTML = errorBox(e.message); }
}
function inkAfter(before, logN, act) {
  const myName = `${store.character?.character_name} · `;
  const mine = (snap?.log || []).slice(logN).filter(l => l.startsWith(myName));
  const dealt = mine.reduce((n, l) => { const m = l.slice(myName.length).match(/^[^:의]+: (\d+) 피해/); return n + (m ? +m[1] : 0); }, 0);
  if (before && snap && (snap.status === 'fight' || ended())) fightFx(el, before, fxOf(snap), { me: store.character?.owner_id, style: myWeaponStyle(), others: true, selfHeal: true, guard: act === 'guard', item: act === 'item', sfx: store.character?.job_key,
    crit: mine.some(l => /치명/.test(l)), dealt });
}
const fxOf = s => s && { boss: s.hp, mem: Object.fromEntries((s.members || []).map(m => [m.id, { hp: m.health, sp: m.sp, dmg: m.dmg, heal: m.heal, out: !!m.out }])) };
const settle = () => settleFight('world_pfight_act');
const myRow = () => (snap?.members || []).find(m => m.id === store.character?.owner_id);
const myOut = () => myRow()?.out || null;
function patchMe(outBefore) {
  const c = store.character, m = myRow();
  if (!c || !m || (m.out || null) !== outBefore) return settle();
  const next = { health: m.health, mental: m.mental, spiritual_power: m.sp };
  if (Object.entries(next).some(([k, v]) => v == null || !Number.isFinite(Number(v)))) return settle();
  if (Object.entries(next).every(([k, v]) => c[k] === v)) return Promise.resolve();
  Object.assign(c, next); store.charAt = Date.now(); emit('character', c);
  return Promise.resolve();
}

function rtWatch(off) {
  const id = !off && el && fid && /^[0-9a-f-]{36}$/i.test(fid) && snap && !ended() ? fid : null;
  if (id === rtFid) return;
  rtFid = id; rtLive = false;
  if (!id) { bclear('pfight'); return; }
  bgroup('pfight', [`pfight:${id}`], 'change', p => {
    if (!el || !p || p.fight !== rtFid || (p.who && p.who === store.character?.owner_id)) return;
    clearTimeout(sigT); sigT = setTimeout(() => { if (sending) { sigT = setTimeout(refresh, 500); return; } refresh(); }, 150);
  }, live => { const was = rtLive; rtLive = live; if (live !== was && el) { clearTimeout(timer); plan(); } });
}
function plan() {
  if (demo) return;
  rtWatch();
  if (!snap || ended() || document.hidden || !el) return;
  const wait = snap.status === 'gather' ? Math.min(rtLive ? 30000 : 3000, Math.max(400, new Date(snap.gather_ends) - now() + 300)) : rtLive ? 31000 : snap.my_turn ? 10000 : 2000;
  timer = setTimeout(refresh, wait);
}
document.addEventListener('visibilitychange', () => { if (el && !document.hidden && !demo) refresh(); });

function countdown() {
  if (!el || !snap) return;
  tickUntil(el, now(), true);
  $$('[data-tend]', el).forEach(b => {
    const len = Number(b.dataset.tlen) || 30, left = Math.max(0, (new Date(b.dataset.tend) - now()) / 1000);
    b.querySelector('em').style.width = `${Math.min(100, left / len * 100)}%`;
    b.querySelector('small').textContent = `${Math.ceil(left)}초`;
    b.classList.toggle('low', left <= Math.min(5, len / 3));
  });
}

function stateOf(m) {
  const s = snap, order = (s.order || []), curIdx = order.indexOf(s.turn_id), oi = order.indexOf(m.id);
  return m.out ? (OUT[m.out] || m.out) : s.status !== 'fight' ? '' : m.id === s.turn_id ? '차례' : oi >= 0 && oi < curIdx ? '행동함' : '기다림';
}
function memDetail() {
  return showSelected(el && $('#pf-memdetail', el), (snap?.members || []).map(m => ({ ...m, hp: m.health })), sel, m => ({
    state: stateOf(m) || '', nums: [['정신', m.mental], ['영력·기력', m.sp], ['속도', m.spd ?? '-'], ...fightNums(m)] }),
    () => { sel = null; selPaint(); });
}
function allyTarget() {
  const s = snap, c = store.character || {};
  if (!s?.ally || s.status !== 'fight' || !s.me || s.me.out) return null;
  const m = (s.members || []).find(x => x.id === sel);
  return m && !m.out && m.health > 0 ? m : (s.members || []).find(x => x.id === c.owner_id) || null;
}
const allyTag = `<em class="pf-ally-tag">${esc(PF_ALLY.pick)}</em>`;
function selPaint() {
  if (!el) return;
  const t = allyTarget();
  $$('[data-pick]', el).forEach(b => { const li = b.closest('li'); if (!li) return; const on = !!t && b.dataset.pick === t.id; li.classList.toggle('sel', b.dataset.pick === sel); li.classList.toggle('ally', on);
    const tag = b.querySelector('.pf-ally-tag'); if (on && !tag) b.querySelector('.mem-top b')?.insertAdjacentHTML('beforeend', allyTag); else if (!on) tag?.remove(); });
  const lb = $('#pf-tgt', el); if (lb && t) lb.textContent = t.id === store.character?.owner_id ? '나' : t.name;
  memDetail();
}

function draw() {
  if (drawLater(draw)) return;
  if (!el || !snap) return;
  const s = snap, b = s.battle || {}, me = s.me, c = store.character || {};
  if (me || ended()) clearFightNotes(['pfight_invite', 'trade_raid'], 'fight_id', fid);
  const lg = s.log || [];
  if (seenFid !== fid) { seenFid = fid; seenLog = lg.length; }
  else if (lg.length > seenLog) { const mine = `${c.character_name} · `; if (lg.slice(seenLog).some(l => l.startsWith(mine))) weakNote((s.members || []).find(m => m.id === c.owner_id)?.weak); seenLog = lg.length; }
  const pct = s.max_hp ? Math.max(0, Math.min(100, s.hp / s.max_hp * 100)) : 100;
  const intent = b.gimmick ? [b.gimmick.name, b.gimmick.burst ? '모은 기운이 터지려 한다.' : b.gimmick.tell, b.gimmick.burst ? 3 : 2] : (INTENT[s.intent] || INTENT.strike);
  const members = s.members || [], byId = Object.fromEntries(members.map(m => [m.id, m]));
  const tgt = byId[s.target_id], cur = byId[s.turn_id];
  const fight = s.status === 'fight', playing = fight && me && !me.out;
  const ally = allyTarget(), pc = PC();
  document.body.classList.toggle('fight-wide', !!playing); if (!playing) document.body.classList.remove('hud-peek');
  const top = mobileLog(), restoreLog = keepLogScroll(el, top);
  const head = s.status === 'gather' ? '동료를 기다리는 중' : fight ? `${s.round}라운드` : s.status === 'won' ? '쓰러뜨림' : s.status === 'cancelled' ? '혼자 싸우기로' : '싸움이 끝남';
  const order = (s.order || []).filter(id => byId[id]);
  const curIdx = order.indexOf(s.turn_id);
  const turnLine0 = fight ? `<ol class="pf-order">${order.map((id, i) => {
      const m = byId[id], st = m.out ? 'out' : id === s.turn_id ? 'now' : i < curIdx ? 'done' : '';
      return `<li class="${st} ${id === c.owner_id ? 'me' : ''}">${esc(m.name)}</li>${id === s.target_id ? `<li class="foe ${s.mon_done ? 'done' : ''}">${icon('flame', 12)}요괴</li>` : ''}`; }).join('')}</ol>` : '';
  const turnHtml = fight ? `<div class="pf-turnbox"><div class="pf-turn ${s.my_turn ? 'mine' : ''}">${s.my_turn ? `${icon('sword', 15)}<b>내 차례입니다</b><span>행동을 고르면 바로 풀립니다</span>` : `${icon('hourglass', 15)}<b>${esc(cur?.name || '…')}의 차례</b><span>고르기를 기다리는 중</span>`}${s.turn_len && s.turn_ends ? `<i class="pf-tbar" data-tend="${esc(s.turn_ends)}" data-tlen="${s.turn_len}"><span class="pf-tb"><em style="width:${Math.min(100, Math.max(0, (new Date(s.turn_ends) - now()) / 1000) / s.turn_len * 100)}%"></em></span><small>${Math.ceil(Math.max(0, (new Date(s.turn_ends) - now()) / 1000))}초</small></i>` : ''}</div>${turnLine0}${s.well && pc && !ended() ? `<div class="wl-band wl-head">${wellHead(s.well)}</div>` : ''}</div>` : '';
  const pcTop = fight ? `<div class="pf-turnbox pf-ttop">${turnLine0}${s.well && !ended() ? `<div class="wl-band wl-head">${wellHead(s.well)}</div>` : ''}</div>` : '';
  const pcBar = fight ? `<div class="pf-turnbox pf-tbot"><div class="pf-turn ${s.my_turn ? 'mine' : ''}">${s.my_turn ? `${icon('sword', 15)}<b>내 차례입니다</b><span>행동을 고르면 바로 풀립니다</span>` : `${icon('hourglass', 15)}<b>${esc(cur?.name || '…')}의 차례</b><span>고르기를 기다리는 중</span>`}${s.turn_len && s.turn_ends ? `<i class="pf-tbar" data-tend="${esc(s.turn_ends)}" data-tlen="${s.turn_len}"><span class="pf-tb"><em style="width:${Math.min(100, Math.max(0, (new Date(s.turn_ends) - now()) / 1000) / s.turn_len * 100)}%"></em></span><small>${Math.ceil(Math.max(0, (new Date(s.turn_ends) - now()) / 1000))}초</small></i>` : ''}</div></div>` : '';
  const moves = fight ? `<div class="foe-moves ${s.well?.gm ? 'with-gm' : ''}">${intentHtml(intent, tgt?.name || '', s.mon_done ? '(이번 라운드에 침)' : '(그 차례 뒤에 반격)')}${s.well ? gmHtml(s.well) : ''}</div>` : '';
  const pic = fight ? `<div class="pf-bosspic ${s.well?.boss || s.rank === 'guardian' ? 'big' : ''}"><div class="raid-hp pf-hp"><div class="bar boss"><span style="width:${pct}%"></span><i class="bar-name">${fmt.num(s.hp)} / ${fmt.num(s.max_hp)}</i></div><b>${fmt.num(s.hp)} / ${fmt.num(s.max_hp)}</b></div><b class="foe-name">${foeTitle({ name: s.monster || '파수꾼', level: s.level, rank: s.rank, kindName: GAMEDATA.kinds?.[s.kind], type: myWeaponStyle(), job: c.job_key })}</b>${foeMini(s.monster || '파수꾼', s.rank)}${monsterPic(s.kind)}${s.well && (s.well.adds || []).length ? addsHtml(s.well, s.kind) : ''}</div>` : '';
  el.innerHTML = `<div class="view-head"><div><p class="eyebrow">${icon('users', 14)} 파티 토벌 · ${esc(head)}</p><h1>${foeTitle({ name: s.monster, level: s.level, rank: s.rank })}</h1></div>
      <div class="head-actions">${s.well?.gm?.kname ? chip(s.well.gm.kname, s.rank === 'guardian' ? 'bad' : 'warn') : ''}${playing && !ended() ? `<button class="btn sm ghost pf-flee" data-pf="flee" ${s.my_turn ? '' : 'disabled'} data-tip="${esc(s.well ? WELL.fleeTip : '달아나면 이 싸움에서 빠집니다.')}">${icon('back', 14)}<span>${s.well ? '나가기' : '달아나기'}</span></button>` : ''}</div></div>
    <div class="raid-wrap pf-wrap ${playing ? 'playing' : ''}">
      ${fightCol('l', `<section class="panel raid-boss ${fight ? 'has-wellbg' : ''}">${fight ? (s.well ? wellBg(s) : sceneBg(s.region_id)) : ''}<div class="panel-body">
        ${s.status === 'gather' ? `<p class="raid-time">${icon('hourglass', 14)} <b data-until="${esc(s.gather_ends)}">…</b> 뒤 시작 · 같은 곳의 파티원이 합류할 수 있습니다(4명까지 · 탐색력 1)</p>
            ${s.leader_id === c.owner_id ? `<button class="btn primary" id="pf-begin">${icon('sword', 16)}<span>지금 시작하기</span></button>` : ''}` : ''}
        ${s.can_join ? `<button class="btn primary" id="pf-join" data-here="함께 싸우기">${icon('flag', 16)}<span>합류하기 · 탐색력 1</span></button>` : ''}
        ${fight && !pc && !playing ? turnHtml : ''}
        ${fight ? '' : `<div class="raid-hp"><div class="bar boss"><span style="width:${pct}%"></span><i class="bar-name">${fmt.num(s.hp)} / ${fmt.num(s.max_hp)}</i></div><b>${fmt.num(s.hp)} / ${fmt.num(s.max_hp)}</b></div>`}
        ${fight && !pc && s.well && !ended() ? `<div class="wl-band wl-head">${wellHead(s.well)}</div>` : ''}${fight ? (pc ? `<div class="pf-stage">${pcTop}${pic}${pcBar}</div>${moves}${s.well && !ended() ? `<div class="wl-band wl-tools">${wellTools(s.well)}</div>` : ''}` : `${pic}${moves}`) : ''}
        ${!pc && s.well && !ended() && !playing ? wellBand(s.well) : ''}
        ${ended() ? resultHtml(s) : ''}
      </div></section>
      ${playing ? actHtml(s, b, c, pc ? '' : turnHtml, !pc && !LS()) : ''}
      ${logBox(`<h2>${icon('scroll', 16)} 전투 기록</h2>`, `<ol class="raid-log">${newestFirst(lg, top).map(l => logRow(`no-time${/^—/.test(l) ? ' k-round' : ''}${l.startsWith(`${c.character_name} · `) ? ' mine' : ''}`, esc(l))).join('') || '<li class="muted">아직 기록이 없습니다.</li>'}</ol>`)}`)}
      ${fightCol('r', `<section class="panel raid-members"><header class="panel-head"><h2>${icon('users', 16)} 함께 선 이 ${members.length}명</h2></header><div class="panel-body">
        <ul class="raid-mem pf-mem" id="pf-mem">${byRole(members, typeof me === 'object' ? me?.id : me).map(m => { const oi = order.indexOf(m.id);
          return memberLi({ ...m, hp: m.health }, { cls: ally && m.id === ally.id ? 'ally' : '', me: m.id === c.owner_id, turn: m.id === s.turn_id, tgt: m.id === s.target_id && fight, sel: m.id === sel, out: !!m.out,
            pre: oi >= 0 && fight ? `<i class="pf-no">${oi + 1}</i>` : '', post: ally && m.id === ally.id ? allyTag : '', tag: s.well ? wellFx(s.well.mates?.[m.id], s.well.floor) : '', state: stateOf(m), title: `${m.name} · ${jobName(m.job)}${m.spd != null ? ` · 속도 ${m.spd}` : ''}`,
            sub: `${esc(jobName(m.job))}${m.id === s.target_id && fight ? ' · <b class="bad">노림받음</b>' : ''}` }); }).join('')}</ul>
        <div class="mem-detail" id="pf-memdetail" hidden></div>
        <div class="dm-host" id="pf-meter"></div>
${LS() && s.well && playing && !ended() ? `<div class="pf-ls-tools">${wellBand(s.well)}</div>` : ''}
</div></section>`)}
    </div>`;
  const det = memDetail();
  if (s.status !== 'gather') mountMeter($('#pf-meter', el), members.map(m => ({ ...m, me: m.id === c.owner_id })), 0, det);
  tray.redraw();
  if (playing) { mountHotbar(el, hbOpts); if (!pc) { const g = $('.raid-act .panel-body > .hb-grid', el), at = $('.raid-act .panel-body > .wl-band, .raid-act .panel-body > .pf-skdesc', el); if (g && at) at.before(g); } } else unmountHotbar(el);
  fitFight(el); restoreLog();
  bind(); countdown();
}

const hbOpts = {
  get job() { return store.character?.job_key; },
  inv: () => store.character?.inventory || {},
  items: () => trayIds(),
  useItem: id => {
    if (!snap?.my_turn) { toast('아직 내 차례가 아닙니다. 차례가 오면 물품을 쓸 수 있습니다.', 'warn'); return; }
    const b = document.createElement('button'); b.dataset.pf = 'item';
    run(b, () => rpc('world_pfight_act', { p_fight: fid, p_action: 'item', p_item: id }));
  },
  fillSk: true,
};

function actHtml(s, b, c, turnHtml = '', band = false) {
  const a = s.me?.action, on = k => a === k ? 'on' : '';
  const skill = SKILL[c.job_key] || ['기술', ''], ally = allyTarget();
  const ready = Number(b.pfx?.skill_ready || 0), wait = Math.max(0, ready - (Number(b.turn || 0) + 1));
  const medUsed = c.job_key === 'medic' && !!b.pfx?.med_used;
  const off = s.my_turn ? '' : 'disabled';
  return `<section class="panel raid-act ${s.my_turn ? 'my-turn' : ''}"><div class="panel-body">${turnHtml}
    <div class="raid-me">${vitHtml('체력', c.health, 'hp', c.health < 35)}${vitHtml(spOf()[0], c.spiritual_power, spOf()[1])}${vitHtml('정신', c.mental, 'mp')}</div>
    <div class="raid-buttons pf-btns">
      ${c.job_key === 'spearman' ? `<button class="btn primary sp-atk ${on('attack')}" data-pf="attack" ${off} title="${esc(spearTitle(b.pfx?.chain))}">${spearRing(b.pfx?.chain, spearInner('공격', b.pfx?.chain))}</button>`
        : `<button class="btn primary ${on('attack')}" data-pf="attack" ${off}>${icon('sword', 16)}<span>공격</span></button>`}
      <button class="btn ${on('skill')}" data-pf="skill" ${medUsed || wait || off ? 'disabled' : ''} title="${esc(`${skill[0]}: ${skill[1]}`)}"${ally ? ` data-tip="${esc(PF_ALLY.tip)}"` : ''}>${icon('spark', 16)}<span>${esc(skill[0])}${medUsed ? ' (씀)' : wait ? ` (${wait}차례 뒤)` : ''}${ally ? `<small class="pf-tgt">${esc(PF_ALLY.pick)}: <b id="pf-tgt">${esc(ally.id === c.owner_id ? '나' : ally.name)}</b></small>` : ''}</span></button>
      <button class="btn ${on('guard')}" data-pf="guard" ${off}>${icon('shield', 16)}<span>방어</span></button>
      <button class="btn ${on('item')}" id="pf-items" type="button" ${off}>${icon('heart', 16)}<span>물품</span></button>
    </div>
    ${s.well && s.status === 'fight' && (s.well.sp || []).length ? `<div class="raid-buttons pf-btns wl-sp">${s.well.sp.map(x => `<button type="button" class="btn" data-wlsp="${esc(x.k)}" data-tip="${esc((s.well.cur || []).some(c => c.k === 'toad') ? WELL.toadSp : (x.tip || ''))}" ${(s.well.cur || []).some(c => c.k === 'toad') ? 'disabled' : ''}>${icon(SP_ICON[x.k] || 'spark', 16)}<span>${esc(x.name)}</span></button>`).join('')}</div>` : ''}
    ${band && s.well && s.status === 'fight' ? wellBand(s.well) : ''}
    <p class="muted small pf-skdesc">${esc(skill[0])}: ${esc(skill[1])}</p>
  </div></section>`;
}
const tray = itemTray({ title: '토벌에서 쓸 물품', bodyId: 'pf-items-body', fill: fillItems });
function fillItems(box) {
  const inv = store.character?.inventory || {};
  box.innerHTML = `<p class="muted small">${snap?.my_turn ? '물품을 고르면 내 차례의 행동이 됩니다.' : '내 차례가 오면 쓸 수 있습니다.'}</p>
    ${itemSectionsHtml(trayIds(), inv, '체력·정신 회복·치료')}`;
  $$('[data-use]', box).forEach(x => { x.disabled = !snap?.my_turn; x.onclick = () => { tray.close(); run(x, () => rpc('world_pfight_act', { p_fight: fid, p_action: 'item', p_item: x.dataset.use })); }; });
}

function resultHtml(s) {
  const ok = s.status === 'won', again = ok && s.well?.next_fight;
  if (again) return resultBox(false, esc(WELL.revivedTitle(s.monster || '요괴', s.well.revived)), `<p class="small">${esc(WELL.revivedText)}</p><a class="btn small primary" href="#/pfight/${esc(s.well.next_fight)}">${icon('sword', 14)}<span>다시 싸우기</span></a> <a class="btn small" href="#/well/${esc(s.well.run)}">우물 보기</a>`);
  return resultBox(ok, ok ? `${esc((s.monster || '요괴') + "을(를)")} 함께 쓰러뜨렸습니다` : s.status === 'cancelled' ? '합류한 동료가 없어 혼자 싸웁니다' : '싸움이 끝났습니다',
    `<p class="small">${s.well ? esc(WELL.noLoot) : ok ? '보상은 각자 받았습니다(기록에 적힘).' : ''}</p>${s.bijang ? `<a class="btn small primary" href="#/bijang/${esc(s.bijang)}">${icon('chest', 14)}<span>비장고로</span></a> ` : ''}${s.well ? `<a class="btn small primary" href="#/well/${esc(s.well.run)}">${icon('compass', 14)}<span>우물로</span></a> ` : ''}<a class="btn small" href="#/home">현장으로</a>`);
}

const SP_ICON = { call: 'chat', back: 'wind', hold: 'eye', counter: 'sword' };

function wellBg(s) {
  const w = s.well || {};
  const room = { phase: 'fight', floor: w.floor, boss: !!w.boss, mechs: w.mechs || [], tangles: [], me: {}, fight: { monster: s.monster, hp: s.hp, max_hp: s.max_hp, mine: false } };
  return `<div class="pf-wellbg" aria-hidden="true" inert>${roomHtml(room, {}).replace(/<div class="wr-chips[\s\S]*?<\/div>/, '')}</div>`;
}

let aimWant = null;
const aimOf = (w, x) => aimWant && Date.now() - aimWant.at < 4000 ? aimWant.id === x.id : !!x.aim;

function addsHtml(w, kind) {
  const lure = w.adds_kind === 'lure', list = w.adds || [];
  const tip = `${lure ? WELL.addsLure(list.length) : WELL.addsHead(list.length, w.adds_left)}\n${lure ? WELL.addsLureTip : WELL.addsTip}`;
  const one = x => `<button type="button" class="pf-add ${aimOf(w, x) ? 'aim' : ''}" data-wladd="${x.id}" aria-pressed="${aimOf(w, x)}" data-tip="${esc(tip)}">
    <span class="bar pf-add-hp"><span style="width:${Math.max(0, Math.min(100, x.h / Math.max(1, x.hp) * 100))}%"></span><em>${fmt.num(x.h)}/${fmt.num(x.hp)}</em></span>
    <b>${esc(x.name)}${!lure && w.adds_left != null ? `<i>${w.adds_left}R</i>` : ''}</b>${monsterPic(x.kind || kind)}</button>`;
  return `<div class="pf-adds l">${list.filter((x, i) => i % 2 === 0).map(one).join('')}</div><div class="pf-adds r">${list.filter((x, i) => i % 2 === 1).map(one).join('')}</div>`;
}

function wellHead(w) {
  const cap = w.curse_cap || 3, cn = w.cursed || 0;
  return `<div class="wl-bhead"><span data-tip="${esc(`${w.floor}층${w.boss ? ' · 우두머리' : ''}`)}">${icon(w.boss ? 'crown' : 'compass', 13)}${w.floor}층</span><span data-tip="우물 기운">${icon('spark', 12)}${w.aura}</span>${w.stance ? `<span class="ico-only" data-tip="${esc(`${w.stance.name} · ${WELL.stanceFx(w.stance)}\n${WELL.stancePick}`)}">${icon('shield', 13)}</span>` : ''}<span class="${cn >= cap - 1 ? 'bad' : ''}" data-tip="${esc(`${WELL.curseLine(cn, cap)}\n${WELL.curseCap}\n${WELL.curseClear}`)}">${icon('bolt', 12)}${cn}/${cap}</span>${w.grow ? `<span class="bad" data-tip="${esc(`${WELL.growLine(w.grow)}\n${WELL.grow}`)}">${icon('flame', 12)}+${w.grow}</span>` : ''}</div>
    ${(w.mechs || []).length || (w.tangles || []).length ? `<div class="wr-chips static">${(w.mechs || []).map(m => `<span class="wr-chip ${m.off ? 'off' : ''}" data-tip="${esc(m.desc || '')}">${esc(m.name)}</span>`).join('')}${(w.tangles || []).map(t => `<span class="wr-chip tangle" data-tip="${esc(`얽힘 · ${t.name}\n${t.desc}`)}">${esc(t.name)}</span>`).join('')}</div>` : ''}`;
}
function wellTools(w) {
  return `${boundOf(w.cur) ? boundLine(boundOf(w.cur)) : ''}<div class="wr-hand-row ${boundOf(w.cur) ? 'bound' : ''}">${handGroups(w.hand).map(({ t, n }) => toolCard(t, 'wlu', { n, off: t.used || !!boundOf(w.cur), tag: w.arm?.[t.k] ? '준비됨' : '' })).join('')}</div>`;
}
function wellBand(w) { return `<div class="wl-band">${wellTools(w)}</div>`; }

function gmHtml(w) {
  const g = w.gm;
  if (!g) return '';
  const c = g.cur, done = c && (c.called || c.washed), hide = c && !c.k;
  const at = Number(g.at ?? g.round), span = Math.max(1, Number(g.due ?? g.round) - at + 1), cur = Math.min(span, Math.max(0, Number(g.round) - at + 1));
  const name = g.clear ? WELL.gmClear : !c ? '' : hide ? '???' : c.name;
  const pct = g.clear || done ? 100 : cur / span * 100;
  const tip = `${WELL.guard}\n${WELL.gmLimit(g.round, g.limit)}`;
  const who = c?.tgt ? `<span class="wl-gm-tgt">${c.tgt_me ? '<b class="bad">나</b>' : esc(c.tgt)}</span>` : '';
  const desc = g.clear ? '' : done ? `<p class="wl-gm-do ok">${icon('check', 15)}<b>${esc(WELL.gmDone)}</b></p>`
    : `${hide ? `<p class="wl-gm-desc">${esc(WELL.gmHidden)}</p>` : `<p class="wl-gm-desc">${esc(WELL.gmText(c?.tell, w.fight_name || g.kname || '파수꾼'))}${who}</p>`}
      ${c?.k && Number(w.floor) <= WELL.hintTo && WELL.gmHint[c.k] ? `<p class="wl-gm-hint">${icon('spark', 13)}${esc(WELL.gmHint[c.k])}</p>` : ''}
      ${c?.do ? `<p class="wl-gm-do" data-tip="${esc(c.solve || '')}"><b>${esc(c.do)}</b></p>` : ''}
`;
  const rest = (g.list || []).filter(x => x.state === 'next').map(x => x.name);
  return `<div class="wl-gm ${g.clear ? 'clear' : done ? 'done' : c?.now ? 'due' : ''}">
    <div class="wl-cast ${g.clear || done ? 'ok' : c?.now ? 'due' : ''}" data-tip="${esc(tip)}"><i style="width:${pct}%"></i><b>${g.clear ? '' : `<small>${esc(WELL.castLabel)}</small>`}${esc(name)}</b>${g.clear ? '' : `<span>${done ? WELL.gmDone : WELL.castLeft(span - cur, !!c?.now)}</span>`}</div>
    ${desc}
    ${rest.length ? `<p class="wl-gm-next">${esc(WELL.gmNext(rest))}</p>` : ''}
  </div>`;
}

function bind() {
  const wl = (k, arg = {}) => async () => { await rpc('world_well_act', { p_act: k, p_arg: { run: snap.well.run, ...arg } }); return rpc('world_pfight_snapshot', { p_fight: fid }); };
  $$('[data-wlu]', el).forEach(x => x.onclick = () => run(x, wl('use', { tool: x.dataset.wlu })));
  $$('[data-wlsp]', el).forEach(x => x.onclick = () => run(x, wl('call', { k: x.dataset.wlsp })));
  $$('[data-wladd]', el).forEach(x => x.onclick = async () => {
    const id = Number(x.dataset.wladd), on = !x.classList.contains('aim');
    aimWant = { id: on ? id : -1, at: Date.now() };
    $$('[data-wladd]', el).forEach(y => { const m = on && Number(y.dataset.wladd) === id; y.classList.toggle('aim', m); y.setAttribute('aria-pressed', m); });
    try { await rpc('world_well_act', { p_act: 'aim', p_arg: { run: snap.well.run, id: on ? id : null } }); }
    catch (e) { aimWant = null; toast(e.message || String(e), 'error'); }
  });
  const b = $('#pf-begin', el); if (b) b.onclick = () => run(b, () => rpc('world_pfight_begin', { p_fight: fid }));
  const j = $('#pf-join', el); if (j) j.onclick = () => run(j, async () => { const { staminaRetry } = await import('./item.js'); await staminaRetry(() => rpc('world_pfight_join', { p_fight: fid })); return rpc('world_pfight_snapshot', { p_fight: fid }); });
  $$('[data-pf]', el).forEach(x => x.onclick = () => run(x, () => rpc('world_pfight_act', { p_fight: fid, p_action: x.dataset.pf, p_item: null, p_target: x.dataset.pf === 'skill' ? allyTarget()?.id || null : null })));
  const ib = $('#pf-items', el); if (ib) ib.onclick = tray.open;
  $$('[data-pick]', el).forEach(x => x.onclick = () => { const id = x.dataset.pick; sel = sel === id ? null : id; selPaint(); });
}

async function run(btn, fn) {
  if (demo) { toast(PF_DEMO, 'info'); return; }
  if (sending) { queued = () => run(btn, fn); return; }
  sending = true; btn.disabled = true;
  try {
    const prev = snap?.status, prevRound = snap?.round, prevTurn = snap?.turn_id, before = snap ? fxOf(snap) : null, logN = snap?.log?.length || 0, meOut = myOut();
    const out = await fn();
    if (out) { snap = out; clock.sync(out); }
    if ((ended() && prev !== snap.status) || btn.id === 'pf-join' || btn.dataset?.use || btn.dataset?.pf === 'item') await settle();
    else if (prevRound !== snap.round || prevTurn !== snap.turn_id) await patchMe(meOut);
    draw(); plan();
    if (out) inkAfter(before, logN, btn.dataset?.use ? 'item' : btn.dataset?.pf);
  } catch (e) { toast(e.message || String(e), 'error'); btn.disabled = false; }
  finally { sending = false; if (queued) { const q = queued; queued = null; q(); } }
}
