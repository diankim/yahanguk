import { rpc, act, store, emit, esc, icon, fmt, $, $$, toast, ask, openModal, nameOf, RAID_ON, spOf, particle, xpGot, myWeaponStyle } from '../core.js';
import { setScene } from '../sound.js';
import { fightFx } from '../inkfx.js';
import { sceneHtml, mountScene } from '../scene.js';
import { feastBandRow, bindFeastBand } from '../feast.js';
import { snowfestBandRow, bindSnowfestBand } from '../snowfest.js';
import { SPAR_WATCH, NEOL, FINAL_PACE, RAID_MAP, ISLE, PASU, FIGHT_RATE } from '../rules.js';
import { load, invalidate, loading, errorBox, chip } from './common.js';
import { bgroup, bclear } from '../rtb.js';
import { mountMeter } from './meter.js';
import { spearRing, spearInner, spearTitle, spearSet, isSpear, cdSweep, devJob, devRing, devInner, devTitle, devCount, devSet } from './fightui.js';
import { hudMeter, hudClear, byRole, forfeitVoteHtml, askForfeit, askForfeitVote, fxChips, fxKeys, FX_NAME, bindTips, hideTip, memberLi, showSelected, fightNums, vitHtml, coopBtn, itemSectionsHtml, battleItems, itemTray,
  resultBox, reloadCharacter, ammoHtml, ammoWarn, settleFight, untilText, tickUntil, mobileLog, newestFirst, atLogEdge, logRow, fitLog, fightCol, logBox, fitFight, unfitFight, jobName, showResult, soloAidHtml, syncHtml, drawLater, tokFit, bandFit } from './fightui.js';
import { catItem } from './common.js';
import { mountHotbar, unmountHotbar } from '../hotbar.js';
import { ringSvg, pair, finalBoard } from './raidmap.js';
import { clearFightNotes } from '../settings.js';
import { baseOf } from '../hq.js';
const CREDIT = [['dmg', '피해'], ['guard', '막아 줌'], ['shield', '그중 보호막'], ['hit1', '받아 냄'], ['heal', '회복'], ['heal_self', '자기 회복'], ['boost', '북돋움']];
const creditLine = c => {
  const v = c || {};
  const parts = CREDIT.filter(([k]) => Number(v[k]) > 0).map(([k, n]) => `${n} ${fmt.num(Math.round(v[k]))}`);
  return parts.length ? `<small class="muted raid-credit">(${parts.join(' · ')})</small>` : '';
};

const BOSS_FX = ['expose', 'stagger', 'smoke', 'break', 'nopen'];
const STATUS = { announced: '예고', signup: '참가 신청 중', fight: '토벌 중', won: '토벌 성공', failed: '토벌 실패' };
const NL_STATUS = { fight: '흩어 보내는 중', won: '흩어 보냄', failed: '놓침' };

let fxPrev = null, fxLog = 0, guardFx = false;
let el = null, rid = null, snap = null, tick = null, timer = null, lastFetch = 0, target = null, sending = false, readyAt = 0, outUntil = 0, outEnds = {}, shownStatus = '', built = '', logCount = 0, away = false, resting = false, sel = null, chargeEnd = 0, chargeDur = 8000, chargeT = null, nlT = null;
let queued = null;

export async function render(root, sub) {
  el = root; rid = sub || null; snap = null; fxPrev = null; fxLog = 0; target = null; sel = null; built = ''; logCount = 0; shownStatus = '';
  el.innerHTML = `<div class="view-head"><div><p class="eyebrow">${icon('flag', 14)} 합동 토벌</p><h1>그림자</h1></div></div>${loading()}`;
  await refresh();
  bindTips(el);
  subscribe();
  clearInterval(tick); tick = setInterval(countdown, 1000);
}
export function destroy() { setScene({ fight: null }); hudClear(); unmountHotbar(el); document.body.classList.remove('fight-wide', 'hud-peek'); scene?.stop(); scene = null; unfitFight(); hideTip(); clearTimeout(chargeT); clearTimeout(nlT); bclear('raid'); clearInterval(tick); clearTimeout(timer); el = null; tray.close(); }

let scene = null;
async function refresh() {
  if (!el) return;
  lastFetch = Date.now();
  try {
    const prev = snap?.raid?.status;
    snap = await rpc('world_raid_snapshot', { p_raid: rid });
    if (snap?.raid?.id && rid !== snap.raid.id) { rid = snap.raid.id; subscribe(); }
    if (prev === 'fight' && settled(snap) && snap.me?.joined) settle();
    draw();
  } catch (e) { el.innerHTML = errorBox(e.message); }
}
const settled = s => s?.raid?.status === 'won' || s?.raid?.status === 'failed';
const settle = () => settleFight('world_raid_settle', () => invalidate('world_raid_brief'));
function onChange(p) {
  const n = p?.new, r = snap?.raid;
  if (n && r && Date.now() - lastFetch < 1200 && n.hp === r.hp && n.phase === r.phase && n.status === r.status && (n.intent ?? null) === (r.intent ?? null)) return;
  soon();
}
let hiddenDirty = false;
document.addEventListener('visibilitychange', () => { if (el && !document.hidden && hiddenDirty) { hiddenDirty = false; refresh(); } });
function soon() {
  clearTimeout(timer);
  if (document.hidden) { hiddenDirty = true; return; }
  const gap = snap?.me?.joined && snap?.raid?.status === 'fight' ? 1000 : 2000;
  timer = setTimeout(refresh, Math.max(250, lastFetch + gap - Date.now()));
}
function subscribe() {
  let ever = false, was = false;
  bgroup('raid', [rid ? `raid:${rid}` : 'raid:any'], 'change', onChange, l => { if (l && !was && ever && el) soon(); if (l) ever = true; was = l; });
}

const left = t => untilText(t);
function countdown() {
  if (!el) return;
  tickUntil(el); cdSweep(el);
  const cd = Math.max(0, readyAt - Date.now());
  const out = outUntil > Date.now() || away;
  $$('[data-act]', el).forEach(b => { if (!b.dataset.lock) b.disabled = cd > 0 || sending || out; });
  const os = $('#raid-out-sec', el); if (os) os.textContent = Math.max(0, Math.ceil((outUntil - Date.now()) / 1000));
  for (const [id, end] of Object.entries(outEnds)) {
    const st = $(`#raid-mem [data-pick="${CSS.escape(id)}"] .mem-top small`, el); if (!st) continue;
    const sec = Math.ceil((end - Date.now()) / 1000); st.textContent = sec > 0 ? `쉼 ${sec}초` : '쉬는 중';
  }
  if (outUntil && outUntil <= Date.now() && !resting && !away) { outUntil = 0; resting = true; outBox(); }
}

function draw() {
  if (drawLater(draw)) return;
  if (!el) return;
  const s = snap || {}, r = s.raid;
  if (!r) {
    built = '';
    el.innerHTML = `<div class="view-head"><div><p class="eyebrow">${icon('flag', 14)} 합동 토벌</p><h1>그림자</h1></div></div>
      <div class="panel"><div class="panel-body"><p class="desc">지금은 드러난 서버 보스(사슬 벗은 그림자·${esc(NEOL.name)})가 없습니다. 출현 하루 전부터 전체 채팅 「그림자 소식」·「${esc(NEOL.news)}」과 알림으로 후보 지역을 알려 드립니다.</p>${locksHtml(s.locks)}${flowsHtml(s.flows)}</div></div>`;
    return;
  }
  const me = s.me || {}, ended = settled(s);
  if (me.joined || ended) clearFightNotes(['raid_invite'], 'raid_id', r.id);
  if (s.vote?.mine || ended) clearFightNotes(['raid_vote'], 'raid_id', r.id);
  const t0 = Date.now();
  outEnds = r.status === 'fight' ? Object.fromEntries((s.members || []).filter(m => m.out && !m.away).map(m => [m.id, t0 + m.out * 1000])) : {};
  outUntil = me.out ? t0 + me.out * 1000 : 0;
  away = !!(me.joined && !me.left && me.away && r.status === 'fight');
  resting = !!(me.joined && !me.left && me.resting && !me.out && !away && r.status === 'fight');
  const key = `${r.id}:${r.status}:${!!me.joined}:${me.left ? 1 : 0}:${me.can_join ? 1 : 0}:${s.vote ? s.vote.until : ''}`;
  if (key !== built) { build(); built = key; } else patch();
  countdown();
  inkFight(s);
  const was = shownStatus; shownStatus = r.status;
  if (was && was !== r.status && ended) showResult(el);
}
function build() {
  const s = snap, r = s.raid, me = s.me || {}, fight = r.status === 'fight', ended = r.status === 'won' || r.status === 'failed';
  setScene({ fight: fight ? (r.kind === 'final' ? 'boss:sealed_lord' : r.boss_key === 'neol' ? 'raid:hanul' : 'raid:main') : null });
  const timeLine = r.status === 'announced' ? (r.spawn_at ? `${icon('hourglass', 14)} <b>${esc(r.region || '')}</b> · <span data-until="${esc(r.spawn_at)}">${left(r.spawn_at)}</span> 뒤 출현`
      : `${icon('hourglass', 14)} 후보 · ${esc((r.candidates || []).join(', '))} 가운데 한 곳`)
    : r.status === 'signup' ? `${icon('hourglass', 14)} 참가 신청 · <span data-until="${esc(r.signup_until)}">${left(r.signup_until)}</span> 남음`
    : fight ? `${icon('hourglass', 14)} 남은 시간 · <span data-until="${esc(r.ends_at)}">${left(r.ends_at)}</span>`
    : `${icon('check', 14)} ${r.ended_at ? new Date(r.ended_at).toLocaleString('ko-KR', { month: 'numeric', day: 'numeric', hour: '2-digit', minute: '2-digit' }) : ''} 끝남`;
  const playing = me.joined && !me.left && fight;
  document.body.classList.toggle('fight-wide', !!playing); if (!playing) document.body.classList.remove('hud-peek');
  el.innerHTML = `<div class="view-head raid-head"><div><p class="eyebrow">${icon('flag', 14)} ${r.kind === 'final' ? '10장 최종 결전' : '서버 토벌'}${r.region ? ` · ${esc(r.region)}` : ''}</p>
      <h1><span class="bn">${esc(r.boss)}</span>${me.solo ? soloAidHtml(me.solo.final_dmg ?? me.solo.solo_dmg, me.solo.final_guard ?? 0, me.solo.solo_falls) : ''}${syncHtml(me.sync)} <small>${esc((r.boss_key === 'neol' && NL_STATUS[r.status]) || STATUS[r.status] || '')}</small></h1></div>
      <div class="head-actions">${me.joined ? '' : chip('관전 중')}${me.joined && r.kind === 'final' && (fight || r.status === 'signup') ? `<button class="btn small danger raid-forfeit keep-label" id="raid-forfeit">${icon('back', 15)}<span>포기</span></button>` : ''}${me.joined && !me.left && r.kind === 'world' && (fight || r.status === 'signup') ? `<button class="btn small keep-label" id="raid-leave" title="${fight ? '토벌에서 나가기(기여도는 남음)' : '참가 신청 거두기'}" aria-label="${fight ? '토벌에서 퇴장' : '신청 거두기'}">${icon('back', 15)}<span>${fight ? '퇴장' : '신청 거두기'}</span></button>` : ''}${r.kind === 'world' ? `<a class="btn small ghost" href="#/guide">${icon('help', 15)}<span>도움말</span></a>` : ''}</div></div>
    <div class="raid-wrap ${playing ? 'playing' : ''}">
      ${fightCol('l', `<section class="panel raid-boss"><div class="panel-body">
        <p class="raid-time">${timeLine}</p>
        ${r.status === 'signup' && r.kind === 'world' ? sceneHtml() : ''}
        ${r.status === 'announced' ? '' : `<div class="boss-title">${esc(r.boss)}</div><div class="raid-hp"><div class="bar boss"><span id="raid-hpbar"></span><em class="hp-in"><b id="raid-hpnum"></b><i id="raid-phase"></i></em></div></div>`}
        ${r.status === 'announced' || ended ? '' : '<div class="raid-says" id="raid-says" aria-live="polite"></div>'}
        ${fight && (r.kind === 'world' || r.kind === 'final') ? `<div class="raid-ring ${r.kind === 'final' ? 'fin' : ''}" id="raid-ring"></div>` : ''}
        ${forfeitVoteHtml(s.vote)}
        ${joinHtml(r, me)}
        ${r.kind === 'final' && r.status === 'signup' ? `<p class="hint">${icon('hourglass', 14)}<span><b>${esc(FINAL_PACE.title)}</b> — ${esc(FINAL_PACE.text)}</span></p>` : ''}
        ${ended ? resultHtml(r, s.members) : ''}
      </div></section>
      ${playing ? actionsShell(me) : ''}
      ${logBox(`<h2>${icon('scroll', 16)} 전투 기록</h2><span class="raid-legend"><i class="lg-out"></i>내가 준 피해<i class="lg-in"></i>받은 피해</span>`, '<ol class="raid-log" id="raid-log"></ol>')}`)}
      ${fightCol('r', `<section class="panel raid-members"><header class="panel-head"><h2>${icon('users', 16)} 참가자 <span id="raid-mcount"></span></h2>${playing ? '<small class="muted">이름을 누르면 협동 기술 대상</small>' : ''}</header><div class="panel-body"><ul class="raid-mem" id="raid-mem"></ul><div class="mem-detail" id="raid-memdetail" hidden></div>${r.status === 'announced' ? '' : '<div class="dm-host" id="raid-meter"></div>'}</div></section>`)}
    </div>
    ${playing || r.kind !== 'world' ? '' : locksHtml(s.locks) + flowsHtml(s.flows)}`;
  logCount = 0;
  scene?.stop(); scene = null;
  const sb = $('.scene-box', el); if (sb) scene = mountScene(sb, r.boss_key === 'neol' ? 'raid_neol' : 'raid');
  patch();
  bind();
  fitFight(el);
}
function patch() {
  const s = snap, r = s.raid, me = s.me || {}, members = s.members || [];
  scene?.update(s.folks);
  const pct = r.max_hp ? Math.max(0, Math.min(100, r.hp / r.max_hp * 100)) : 100;
  const hb = $('#raid-hpbar', el); if (hb) hb.style.width = pct + '%';
  const hn = $('#raid-hpnum', el); if (hn) hn.textContent = r.max_hp ? `${fmt.num(r.hp)} / ${fmt.num(r.max_hp)}` : '모이는 중';
  $('.raid-hp .bar', el)?.toggleAttribute('hidden', !r.max_hp);
  const ph = $('#raid-phase', el); if (ph) ph.textContent = r.phase > 1 ? `${r.phase}단계` : '';
  const sy = $('#raid-says', el);
  if (sy) {
    const fx = fxChips((r.boss_fx || []).filter(k => BOSS_FX.includes(k)));
    sy.innerHTML = `<p class="raid-intent ${r.intent ? 'on' : ''}">${icon('flame', 14)}<span>${r.intent ? esc(r.intent) : '요괴가 숨을 고르는 중'}</span></p>
      <div class="raid-charge ${r.charge ? 'on' : ''} ${r.charge?.secs != null ? 'timed' : ''}">${r.charge ? `${r.charge.secs != null ? '<i class="ch-time"></i>' : ''}<span title="${fmt.num(r.charge.need)} 넘게 몰아치면 끊깁니다">${icon('flame', 14)} 기운 모으기 ${r.charge.secs != null ? '<span class="ch-left"><b class="ch-sec"></b>초 남음</span>' : `${r.charge.left}번 남음`} · 끊기까지 ${fmt.num(Math.max(0, r.charge.need - (r.charge.got || 0)))}</span><div class="bar"><span style="width:${Math.min(100, (r.charge.got || 0) / Math.max(1, r.charge.need) * 100)}%"></span></div>` : ''}</div>
      ${r.neol ? neolBand(r.neol, members, s.map) : ''}${r.isle ? isleBand(r.isle, members) : ''}${r.pasu ? pasuBand(r.pasu) : ''}
      <div class="chips raid-bfx">${fx}</div>`;
    sy.classList.toggle('nl', !!(r.neol || r.isle || r.pasu));
    chargeEnd = r.charge?.secs != null ? Date.now() + r.charge.secs * 1000 : 0; chargeDur = (r.charge?.dur || 8) * 1000;
    chargeTick(); nlTick();
  }
  const rg = $('#raid-ring', el); if (rg && r.kind === 'final') { rg.innerHTML = finalBoard(r, byRole(members), r.boss); bandFit(el); tokFit(rg); } else if (rg) rg.innerHTML = ringSvg(s.map, members, !!(me.joined && !me.left && r.status === 'fight'), r.boss_key === 'neol' ? '너울' : '그림자', r.boss_key === 'neol' ? 'ring' : 'square'); bandFit(el); tokFit(rg);
  const mc = $('#raid-mcount', el); if (mc) mc.textContent = `${members.length}명`;
  const ml = $('#raid-mem', el); if (ml) ml.innerHTML = membersHtml(members);
  mountMeter($('#raid-meter', el), members, 0, memDetail(members));
  patchActions(me, members);
  if (me.joined && !me.left && r.status === 'fight') mountHotbar(el, hbOpts); else unmountHotbar(el);
  hudMeter(el, !!(me.joined && !me.left && r.status === 'fight'));
  const log = $('#raid-log', el) || document.getElementById('raid-log');
  if (log) {
    const all = s.log || [], top = mobileLog(), myName = members.find(m => m.me)?.name || '';
    const lastId = all.length ? all[all.length - 1].id : 0, fresh = all.filter(l => l.id > logCount);
    const html = list => newestFirst(list, top).map(l => logLine(l, r.boss, myName)).join('');
    if (!logCount || log.dataset.top !== String(top) || fresh.length === all.length) {
      log.innerHTML = html(all) || '<li class="muted">아직 기록이 없습니다.</li>'; log.dataset.top = String(top);
      log.scrollTop = top ? 0 : log.scrollHeight;
    } else if (fresh.length) {
      const near = atLogEdge(log, top);
      log.insertAdjacentHTML(top ? 'afterbegin' : 'beforeend', html(fresh));
      while (log.children.length > 80) (top ? log.lastElementChild : log.firstElementChild).remove();
      if (near) log.scrollTop = top ? 0 : log.scrollHeight;
    }
    logCount = lastId;
    fitLog(log);
  }
  tray.redraw();
}
function inkFight(s) {
  const r = s.raid, ms = s.members || [], myName = ms.find(m => m.me)?.name, all = s.log || [];
  const cur = { id: r.id, st: r.status, boss: r.hp, mem: Object.fromEntries(ms.map(m => [m.id, { hp: m.hp, dmg: m.dmg, heal: m.heal, out: !!(m.out || m.away || m.left) }])) };
  const crit = all.some(l => l.id > fxLog && l.kind === 'crit' && l.who === myName);
  if (fxPrev?.id === r.id && (r.status === 'fight' || fxPrev.st === 'fight')) fightFx(el, fxPrev, cur, { me: ms.find(m => m.me)?.id, style: myWeaponStyle(), crit, guard: guardFx, sfx: r.kind === 'world' && store.character?.job_key, job: store.character?.job_key });
  guardFx = false;
  fxPrev = cur; fxLog = all.length ? all[all.length - 1].id : fxLog;
}
function chargeTick() {
  clearTimeout(chargeT);
  const box = el && $('#raid-says .raid-charge.timed', el); if (!box || !chargeEnd) return;
  const ms = Math.max(0, chargeEnd - Date.now());
  const sec = $('.ch-sec', box); if (sec) sec.textContent = (ms / 1000).toFixed(1);
  if (ms <= 0) { const lf = $('.ch-left', box); if (lf) lf.textContent = '곧 터짐'; }
  const bar = $('.ch-time', box); if (bar) bar.style.width = `${Math.min(100, ms / chargeDur * 100)}%`;
  box.classList.toggle('urgent', ms < 3000);
  if (ms > 0) chargeT = setTimeout(chargeTick, 100);
}
function neolBand(n, members, map) {
  const names = map?.names || ['북', '동', '남', '서'], zn = (z, w) => pair(z, w).map(x => names[x - 1]).join('·');
  const t0 = Date.now(), end = x => t0 + (Number(x?.secs) || 0) * 1000;
  const sec = x => `<b class="nl-sec" data-end="${end(x)}" data-dur="${(Number(x?.dur) || 1) * 1000}">${(Number(x?.secs) || 0).toFixed(1)}</b>`;
  const who = id => members.find(m => m.id === id)?.name || '누군가';
  const rows = [];
  if (n.tide) rows.push(`<div class="nl-tide ${esc(n.tide.stage)}" title="${esc(NEOL.tide)}"><i class="nl-time"></i>${icon('wind', 16)}<strong>${map?.tide?.z ? esc(n.tide.stage === 'tell' ? RAID_MAP.tide1(zn(map.tide.z, 1)) : RAID_MAP.tide2(zn(map.tide.z, 2))) : (n.tide.stage === 'tell' ? '첫 물' : '되밀린 물')}</strong><span>${sec(n.tide)}초</span></div>`);
  if (n.weight) rows.push(`<div class="nl-row nl-weight" title="${esc(NEOL.weight)}">${icon('target', 14)}<span>고임 무게 · <b>${esc(who(n.weight.tgt))}</b> · ${sec(n.weight)}초${map?.weight ? ` · 같은 구역 <b>${Object.values(map.zones || {}).filter(z => z === map.weight.z).length}</b>명` : ''}</span></div>`);
  if (n.core) rows.push(`<div class="nl-row nl-core" title="${esc(NEOL.core)}">${icon('spiral', 14)}<span>고임 심 · 친 사람 <b>${n.core.hit_n}/${n.hits}</b> · ${fmt.num(Math.round(n.core.got))}/${fmt.num(Math.round(n.core.need))} · ${sec(n.core)}초</span><div class="bar"><span style="width:${Math.min(100, n.core.got / Math.max(1, n.core.need) * 100)}%"></span></div></div>`);
  if (n.open) rows.push(`<div class="nl-row nl-open">${icon('spiral', 14)}<span>물길 트임 · 받는 피해 +${n.open.pct}% · ${sec(n.open)}초</span></div>`);
  return rows.length ? `<div class="nl-band">${rows.join('')}</div>` : '';
}
export function isleBand(n, members) {
  const t0 = Date.now(), who = id => members.find(m => m.id === id)?.name || '누군가';
  const sec = x => `<b class="nl-sec" data-end="${t0 + (Number(x?.secs) || 0) * 1000}" data-dur="1000">${(Number(x?.secs) || 0).toFixed(1)}</b>`;
  const B = ISLE.band, rows = [];
  if (n.brand) rows.push(`<div class="nl-row is-brand">${icon('target', 14)}<span>${Array.isArray(n.brand.tg) ? B.pair(n.brand.tg.map(who).map(esc).join('·'), sec(n.brand)) : B.brand(esc(who(n.brand.tg)), sec(n.brand))}</span></div>`);
  if (n.tide) rows.push(`<div class="nl-tide tell">${icon('drop', 16)}<strong>${B.tide(sec(n.tide), n.final ? n.tide.high : 0)}</strong></div>`);
  if (n.weight) rows.push(`<div class="nl-row">${icon('wind', 14)}<span>${B.weight(esc(who(n.weight.tg)), sec(n.weight))}</span></div>`);
  if (n.song) rows.push(`<div class="nl-row">${icon('bell', 14)}<span>${B.song}${n.song[members.find(m => m.me)?.id] ? ` · 나는 <b>${n.song[members.find(m => m.me).id] === 'a' ? '맏 노래' : '아우 노래'}</b>` : ''}</span></div>`);
  if (n.wave) rows.push(`<div class="nl-tide">${icon('spiral', 16)}<strong>${B.wave(sec(n.wave))}</strong></div>`);
  if (n.grip) rows.push(`<div class="nl-row">${icon('hand', 14)}<span>${B.grip(esc(who(n.grip)))}</span></div>`);
  if (n.split) rows.push(`<div class="nl-row nl-core">${icon('users', 14)}<span>${B.split(fmt.num(n.split.a), fmt.num(n.split.b))}</span><div class="bar"><span style="width:${Math.min(100, n.split.a / Math.max(1, n.split.a + n.split.b) * 100)}%"></span></div></div>`);
  return rows.length ? `<div class="nl-band is-band">${rows.join('')}</div>` : '';
}
export function pasuBand(p) {
  const t0 = Date.now(), rows = [];
  const sec = x => `<b class="nl-sec" data-end="${t0 + (Number(x) || 0) * 1000}" data-dur="1000">${(Number(x) || 0).toFixed(1)}</b>`;
  if (p.bell) rows.push(`<div class="nl-tide ${p.bell.stage === 'tell' ? 'tell' : ''}">${icon('bell', 16)}<strong>${p.bell.stage === 'tell' ? `${PASU.bellTell(sec(p.bell.secs))} · ${(p.bell.seq || []).join(' → ')}` : PASU.bell(p.bell.i, p.bell.n)}</strong></div>`);
  if (p.echo) rows.push(`<div class="nl-row">${icon('spiral', 14)}<span>${esc(PASU.echo(p.echo.act, p.echo.left))}</span></div>`);
  if (p.wake) rows.push(`<div class="nl-row">${icon('moon', 14)}<span>${PASU.wake(sec(p.wake.secs))}</span></div>`);
  if (p.next) rows.push(`<div class="nl-row muted">${icon('hourglass', 14)}<span>${esc(PASU.next(p.next))}</span></div>`);
  return rows.length ? `<div class="nl-band pasu-band">${rows.join('')}</div>` : '';
}
function specialBtns(r) {
  if (r.boss_key === 'isle_final') return Object.entries(ISLE.acts).map(([k, [nm, tip]]) => `<button class="btn" data-act="${k}" title="${esc(tip)}">${icon(k === 'echo' ? 'spiral' : k === 'high' ? 'flag' : 'users', 16)}<span>${esc(nm)}</span></button>`).join('');
  if (r.boss_key === 'pasu') return [1, 2, 3, 4].map(n => `<button class="btn" data-act="bell" data-arg="${n}" title="${n}번 종 치기">${icon('bell', 16)}<span>${n}번 종</span></button>`).join('');
  return '';
}
function nlTick() {
  clearTimeout(nlT);
  const list = el ? $$('#raid-says .nl-sec', el) : []; if (!list.length) return;
  const now = Date.now();
  list.forEach(b => {
    const ms = Math.max(0, Number(b.dataset.end) - now); b.textContent = (ms / 1000).toFixed(1);
    const t = b.closest('.nl-tide')?.querySelector('.nl-time'); if (t) t.style.width = `${Math.min(100, ms / Number(b.dataset.dur || 1000) * 100)}%`;
  });
  nlT = setTimeout(nlTick, 100);
}
let fitT = null;
window.addEventListener('resize', () => { clearTimeout(fitT); fitT = setTimeout(() => { if (el && snap?.raid && built) { logCount = 0; patch(); } }, 150); });
const hitSrc = k => /^hit_/.test(k || '') ? FX_NAME[k.slice(4)] : null;
function logLine(l, boss, myName) {
  const who = l.who, n = l.n, has = who != null && n != null, mine = who && who === myName ? ' mine' : '';
  const t = `<time>${fmt.time(l.at)}</time>`;
  if (has && (l.kind === 'atk' || l.kind === 'crit')) return logRow(`k-out${mine}`, `<b>${esc(who)}</b> → ${esc(boss)} <em>${fmt.num(+n)}</em> 피해${l.kind === 'crit' ? ' <i class="crit">치명타</i>' : ''}`, t);
  if (has && (l.kind === 'hit' || hitSrc(l.kind))) return logRow(`k-in${mine}`, `${esc(hitSrc(l.kind) || boss)} → <b>${esc(who)}</b> <em>−${fmt.num(+n)}</em> 맞음`, t);
  if (has && l.kind === 'fall') return logRow(`k-in fall${mine}`, `${esc(boss)} → <b>${esc(who)}</b> <em>−${fmt.num(+n)}</em> 쓰러져 물러남`, t);
  return logRow(`k-${esc(l.kind)}${mine || (myName && String(l.text || '').startsWith(`${myName} — `) ? ' mine' : '')}`, esc(l.text), t);
}
let votedFor = null;
function askVote(r) {
  const v = snap?.vote;
  if (!v || v.mine || votedFor === v.until || !snap.me?.joined) return;
  votedFor = v.until;
  askForfeitVote('결전', v)
    .then(agree => rpc('world_raid_forfeit_vote', { p_raid: r.id, p_agree: !!agree }))
    .then(out => { if (out?.raid) { snap = out; lastFetch = Date.now(); if (settled(snap)) settle(); draw(); } })
    .catch(e => toast(e.message || String(e), 'error'));
}

function joinHtml(r, me) {
  const late = r.kind === 'world' && r.status === 'fight';
  if (r.status !== 'signup' && !late) return '';
  if (late && me.joined && me.left) return `<p class="hint">${icon('back', 14)} 토벌에서 나왔습니다. 지금까지의 기여는 남아 토벌이 끝나면 그 몫만큼 보상을 받습니다.</p>
    <button class="btn primary" id="raid-join" data-here="토벌 합류">${icon('flag', 16)}<span>다시 참가</span></button><p class="muted small">토벌 지역에 있어야 다시 참가할 수 있습니다. 돌아오면 쉬는 중이니 준비되면 행동하세요.</p>`;
  if (late && me.joined) return '';
  if (me.joined) return `<p class="hint good">${icon('check', 14)} 참가를 신청했습니다. 신청이 끝나면 토벌이 시작됩니다.</p>
    ${r.kind === 'final' && r.leader ? `<button class="btn primary" id="raid-begin">${icon('sword', 16)}<span>지금 시작하기</span></button><p class="muted small">함께할 동료가 다 왔으면 바로 시작합니다. 90초가 지나면 저절로 시작합니다.</p>` : ''}`;
  return me.can_join ? `<button class="btn primary" id="raid-join" data-here="토벌 합류">${icon('flag', 16)}<span>${r.kind === 'final' ? '결전에 합류' : late ? '지금 토벌에 합류' : '토벌 참가 신청'}</span></button>${late ? `<p class="muted small">지금 합류하면 남은 시간만큼 ${r.boss_key === 'neol' ? esc(NEOL.short) : '그림자'}의 체력이 늘고, 기여도는 합류한 뒤부터 쌓입니다.</p>` : ''}`
    : `<p class="hint">${icon('pin', 14)} ${esc(me.why || '신청할 수 없습니다.')}</p>`;
}

function resultHtml(r, members) {
  const mine = (members || []).find(m => m.me), rw = mine?.reward;
  const items = rw?.items ? Object.entries(rw.items).map(([k, v]) => `${esc(nameOf(k))} ×${v}`).join(', ') : '';
  return resultBox(r.status === 'won', esc(r.boss_key === 'neol' ? `${r.boss}을(를) ${r.status === 'won' ? '흩어 보냈습니다' : '흩어 보내지 못했습니다 — 너울이 다른 곳으로 흘러갔습니다'}` : `${r.boss || '요괴'}을(를) ${r.status === 'won' ? '물리쳤습니다' : '막지 못했습니다'}`),
    `${rw ? `<p class="small">기여도 ${rw.share}%${rw.gil ? ` · ${fmt.num(rw.gil)}전` : ''}${rw.xp ? ` · 경험치 ${fmt.num(xpGot(rw.xp))}` : ''}${items ? ` · ${items}` : ''}${rw.lost ? ` · 가방이 모자라 두고 옴: ${esc(rw.lost)}` : ''}</p>` : mine ? '' : '<p class="muted small">관전한 토벌입니다.</p>'}
    ${r.kind === 'world' && r.boss_key === 'neol' ? `<p class="muted small">${esc(r.status === 'won' ? NEOL.win : NEOL.fail)} · 다음 ${esc(NEOL.short)}까지</p>` : r.kind === 'world' && r.status === 'failed' ? '<p class="muted small">출현 지역이 다음 회차까지 봉연에 잠깁니다(그곳·이웃 침식과 요괴 조우 증가).</p>' : ''}`);
}

function actionsShell(me) {
  return `<section class="panel raid-act"><div class="panel-body">
    <div class="raid-me" id="raid-me"></div>
    <div class="raid-buttons">
      ${isSpear() ? `<button class="btn primary sp-atk" data-act="attack" title="${esc(spearTitle(me?.fx?.spch))}">${spearRing(me?.fx?.spch, spearInner('공격', me?.fx?.spch))}</button>` : devJob(store.character?.job_key) ? (j => `<button class="btn primary sp-atk" data-act="attack" title="${esc(devTitle(j, devCount(j, me?.fx)))}">${devRing(j, devCount(j, me?.fx), devInner(j, '공격', devCount(j, me?.fx)))}</button>`)(store.character.job_key) : `<button class="btn primary" data-act="attack">${icon('sword', 16)}<span>공격</span></button>`}
      <button class="btn" data-act="guard">${icon('shield', 16)}<span>방어</span></button>
      <button class="btn" id="raid-items" type="button">${icon('heart', 16)}<span>물품</span></button>
      <button class="btn raid-coop-open" id="raid-coop-open" type="button">${icon('users', 16)}<span>기술</span></button>
    </div>
    ${snap?.raid && specialBtns(snap.raid) ? `<div class="raid-buttons raid-special">${specialBtns(snap.raid)}</div>` : ''}
    <div class="raid-coopbox" id="raid-coopbox"></div>
    <div class="raid-out" id="raid-out" hidden><b id="raid-out-title"></b><span id="raid-out-text"></span></div>
  </div></section>`;
}
const coopEnds = {};
function coopEnd(k) {
  if (!(k.cd > 0)) { coopEnds[k.id] = 0; return 0; }
  const e = lastFetch + k.cd * 1000;
  if (!coopEnds[k.id] || Math.abs(coopEnds[k.id] - e) > 1200) coopEnds[k.id] = e;
  return coopEnds[k.id];
}
function coopButtons(me) {
  return (me.coop || []).map(k => coopBtn({ ...k, cdEnd: coopEnd(k), why: !k.unlocked ? `전투 숙련 ${k.rank}단계` : k.cd > 0 ? `${k.cd}초` : (me.sp || 0) < k.cost ? `${spOf()[0]} ${k.cost}` : '' },
    `data-act="coop" data-skill="${esc(k.id)}" data-tgt="${esc(k.target)}"`)).join('');
}
function patchActions(me, members) {
  const box = $('#raid-me', el); if (!box) return;
  spearSet($('.sp-atk', el), me?.fx?.spch); devSet($('.sp-atk', el), store.character?.job_key, me?.fx);
  const tgt = target && members.some(m => m.id === target) ? target : members.find(m => m.me)?.id;
  const tName = members.find(m => m.id === tgt)?.name || '나';
  const mine = members.find(m => m.me), spName = spOf()[0];
  const so = me.solo;
  box.innerHTML = `${vitHtml('체력', me.hp, 'hp', me.hp < 35)}${vitHtml(spName, me.sp, spOf()[1])}${ammoHtml(me.ammo)}
    <div class="raid-mine"><span class="rm-txt">${mine ? `내 피해 <b>${fmt.num(mine.dmg || 0)}</b> · 기여 <b>${mine.share}%</b>${creditLine(mine.credits)}` : ''}</span><span class="rm-fx">${fxChips(Object.keys(me.fx || {}))}</span></div>`;
  outBox(me);
  const cb = $('#raid-coopbox', el);
  if (cb) {
    const btns = coopButtons(me);
    cb.innerHTML = btns ? `<p class="raid-tgt muted small">협동 기술 대상 · <b>${esc(tName)}</b></p><div class="coop-grid">${btns}</div>` : '<p class="muted small">협동 기술은 전투 숙련 3·8·18·36단계에서 열립니다.</p>';
    bindActs(cb);
  }
}
function outBox(me = snap?.me || {}) {
  const ob = el && $('#raid-out', el); if (!ob || !snap?.raid) return;
  const outNow = outUntil > Date.now(), off = outNow || away || resting;
  ob.hidden = !off; el.classList.toggle('raid-is-out', outNow || away); el.classList.toggle('raid-is-rest', !outNow && !away && resting); ob.classList.toggle('rest', resting && !outNow && !away);
  const region = esc(snap.raid.region || '토벌 자리');
  $('#raid-out-title', ob).innerHTML = away ? `${icon('pin', 14)} 토벌 자리를 비웠습니다`
    : outNow ? `${icon('hourglass', 14)} 물러나 숨을 고르는 중 · <span id="raid-out-sec">${Math.ceil((outUntil - Date.now()) / 1000)}</span>초`
    : `${icon('check', 14)} 쉬는 중 · 준비되면 행동해서 돌아가세요`;
  $('#raid-out-text', ob).innerHTML = away
    ? `지금은 물러난 것으로 셉니다. 요괴가 나를 노리지 않고 쌓은 기여도는 그대로입니다. 가방·퀵슬롯·거점 휴식으로 회복한 뒤 <b>${region}</b>${particle(snap?.raid?.region || '토벌 자리', '(으)로')} 돌아오면 다시 합류하지 않고 바로 싸웁니다.`
    : snap.raid.kind === 'final' ? (outNow ? `체력이 1이 되어 물러났습니다. 30초 동안 숨을 고른 뒤에도 <b>저절로 돌아가지 않으니</b>, <b>결전 화면의 「물품」</b>으로 회복하세요(결전 중에는 가방·퀵슬롯에서 바로 쓸 수 없습니다).`
      : `요괴가 나를 노리지 않습니다. 준비가 되면 <b>결전 화면의 「물품」</b>으로 회복하거나(쉬는 중에 쓰면 체력 30으로 돌아갑니다) <b>공격·방어·기술</b>을 눌러 돌아가세요. 돌아가면 먼저 <b>방어</b>가 안전합니다.`)
    : outNow ? `체력이 1이 되어 물러났습니다. 1분 동안 숨을 고른 뒤에도 <b>저절로 돌아가지 않으니</b>, 그사이 <b>「물품」·가방·퀵슬롯</b>으로 회복하거나 거점에 가서 쉬고 오세요(자리를 비운 동안도 물러난 것으로 셉니다).`
    : `요괴가 나를 노리지 않습니다. 가방·퀵슬롯으로 마저 회복하고, 준비가 되면 <b>공격·방어·기술</b>을 눌러 돌아가세요(「물품」 창의 물품도 쉬는 동안은 행동이 되지 않습니다). 돌아가면 먼저 <b>방어</b>가 안전합니다.`;
}
const hbOpts = {
  get job() { return store.character?.job_key; },
  inv: () => store.character?.inventory || {},
  items: () => { const fin = snap?.raid?.kind === 'final', left = snap?.me?.items_left; return battleItems().filter(k => !(fin && !left && catItem(baseOf(k))?.fx?.hp > 0)); },
  useItem: k => {
    const b = document.createElement('button'); b.dataset.use = k;
    if (snap?.raid?.kind !== 'final' && (outUntil > Date.now() || away || resting)) run(b, async () => { await act('world_use_item', { p_item_id: k }); return rpc('world_raid_snapshot', { p_raid: snap.raid.id }); }, false);
    else run(b, () => rpc('world_raid_action', { p_raid: snap.raid.id, p_action: 'item', p_item: k }), true);
  },
};
const tray = itemTray({ title: '토벌에서 쓸 물품', bodyId: 'raid-items-body', fill: fillItems });
function fillItems(box) {
  const inv = store.character?.inventory || {}, out = outUntil > Date.now() || away || resting;
  const fin = snap?.raid?.kind === 'final', left = snap?.me?.items_left;
  box.innerHTML = `<p class="muted small">${fin ? `체력 회복품은 <b>한 싸움에 다섯 개까지</b> · 남은 횟수 <b>${left ?? 0}/5</b>. 물품을 쓰면 그 차례의 행동이 되고, 쉬는 중이면 체력 30으로 싸움에 돌아갑니다.` : out ? '물러나 있거나 쉬는 중·자리를 비운 동안에는 행동 간격 없이 쓰고, 써도 싸움에 돌아가지 않습니다.' : '물품을 쓰면 그 차례의 행동이 됩니다(1초 간격).'}</p>
    ${fin && !left ? '<p class="hint warn">이 결전에서 쓸 수 있는 체력 회복품을 다 썼습니다.</p>' : ''}
    ${itemSectionsHtml(battleItems(), inv)}`;
  if (fin && !left) $$('[data-use]', box).forEach(b => { if (catItem(baseOf(b.dataset.use))?.fx?.hp > 0) { b.disabled = true; b.title = '다 썼습니다'; } });
  $$('[data-use]:not(:disabled)', box).forEach(b => b.onclick = () => {
    const k = b.dataset.use;
    if (!fin && (outUntil > Date.now() || away || resting)) run(b, async () => { await act('world_use_item', { p_item_id: k }); return rpc('world_raid_snapshot', { p_raid: snap.raid.id }); }, false).then(tray.refill);
    else run(b, () => rpc('world_raid_action', { p_raid: snap.raid.id, p_action: 'item', p_item: k }), true).then(tray.refill);
  });
}
function membersHtml(list) {
  if (!(list || []).length) return '<li class="muted small raid-mem-empty">아직 참가자가 없습니다.</li>';
  return byRole(list).map(m => memberLi(m, { me: m.me, tgt: m.id === target, sel: m.id === sel, out: m.out || m.away || m.resting || m.left, fx: m.buffs,
    state: settled(snap) ? '' : m.left ? '퇴장' : m.away ? '자리 비움' : m.out ? `쉼 ${m.out}초` : m.resting ? '쉬는 중' : '',
    title: `${m.name} · Lv${m.level} ${jobName(m.job)} · 기여 ${m.share}%`,
    sub: `${esc(jobName(m.job))} · 기여 ${m.share}%${fxKeys(m.buffs).length ? ` · ${fxKeys(m.buffs).map(k => FX_NAME[k]).join('·')}` : ''}` })).join('');
}
function memDetail(list) {
  return showSelected(el && $('#raid-memdetail', el), list, sel, m => ({
    state: settled(snap) ? '' : m.left ? '퇴장(기여 남음)' : m.away ? '자리 비움' : m.out ? `물러남 · ${m.out}초` : m.resting ? '쉬는 중' : snap.raid.status === 'fight' ? '싸우는 중' : '',
    nums: [['기여', `${m.share}%`], ...fightNums(m)],
    fx: m.buffs, extra: creditLine(m.credits) }), () => { sel = null; patch(); });
}
function locksHtml(locks) {
  if (!(locks || []).length) return '';
  return `<p class="hint warn raid-locks">${icon('flame', 14)}<span>봉연에 잠긴 곳 · ${locks.map(l => `<b>${esc(l.region)}</b>`).join(', ')} — 그곳은 침식·요괴 조우·받는 피해가 늘고 채집량이 줄며, 이웃 지역도 침식·요괴 조우가 늘어납니다. 다음 그림자를 물리치면 풀립니다.</span></p>`;
}

function flowsHtml(list) {
  if (!(list || []).length) return '';
  return list.map(l => `<p class="hint ${l.kind === 'flow' ? 'good' : 'warn'} raid-locks">${icon('drop', 14)}<span><b>${esc(l.region)}</b> · ${esc(l.kind === 'flow' ? NEOL.win : NEOL.fail)}. 다음 ${esc(NEOL.short)}을(를) 흩어 보내면 바뀝니다.</span></p>`).join('');
}

function bindActs(scope) {
  const r = snap?.raid; if (!r) return;
  $$('[data-act]', scope).forEach(b => b.onclick = () => {
    const a = b.dataset.act;
    const args = { p_raid: r.id, p_action: a };
    if (a === 'coop') {
      args.p_skill = b.dataset.skill;
      if (b.dataset.tgt === 'ally') {
        const ms = snap.members || [], picked = ms.find(m => m.id === target && !m.me);
        const ally = picked || ms.find(m => !m.me && !m.out && !m.away && !m.resting) || ms.find(m => !m.me && !m.away);
        if (!ally) { toast('이 기술을 받을 동료가 없습니다.', 'warn'); return; }
        args.p_target = ally.id;
      }
    }
    run(b, () => rpc('world_raid_action', args), true);
  });
}
function bind() {
  const r = snap?.raid; if (!r) return;
  const jb = $('#raid-join', el);
  if (jb) jb.onclick = () => run(jb, async () => { const o = await rpc('world_raid_join', { p_raid: r.id }); if (o?.content) toast(o.content, 'info'); return rpc('world_raid_snapshot', { p_raid: r.id }); });
  const fb = $('#raid-forfeit', el);
  if (fb) fb.onclick = async () => {
    const solo = (snap.members || []).length <= 1, v = snap.vote;
    const ok = await askForfeit('결전', solo, v);
    if (!ok) return;
    await run(fb, () => rpc('world_raid_forfeit', { p_raid: r.id }));
  };
  const lb = $('#raid-leave', el);
  if (lb) lb.onclick = async () => {
    const fighting = r.status === 'fight';
    const ok = await ask(fighting ? '토벌에서 나옵니다.\n지금까지 쌓은 기여도는 그대로 남아, 토벌이 끝나면 그 몫만큼 보상을 받습니다(기여 1% 이상).\n나간 동안은 요괴가 노리지 않고 가방 물품도 쓸 수 있습니다. 다시 참가하면 이어서 싸웁니다.'
      : '참가 신청을 거둡니다. 모집이 끝나기 전이면 다시 신청할 수 있습니다.', { title: fighting ? '토벌에서 나갈까요?' : '신청을 거둘까요?', ok: fighting ? '퇴장' : '거두기', cancel: '그대로 있기' });
    if (!ok) return;
    await run(lb, async () => { const o = await rpc('world_raid_leave', { p_raid: r.id }); if (o?.content) toast(o.content, 'info'); return rpc('world_raid_snapshot', { p_raid: r.id }); });
  };
  askVote(r);
  const bb = $('#raid-begin', el);
  if (bb) bb.onclick = () => run(bb, () => rpc('world_raid_begin', { p_raid: r.id }));
  const ml = $('#raid-mem', el);
  if (ml) ml.onclick = e => { const b = e.target.closest('[data-pick]'); if (!b) return; const id = b.dataset.pick; sel = sel === id ? null : id; if (snap?.me?.joined && snap?.raid?.status === 'fight') target = id; patch(); };
  $$('.raid-buttons [data-act]', el).forEach(b => b.onclick = () => { if (b.dataset.act === 'attack') ammoWarn(snap?.me?.ammo); return run(b, () => rpc('world_raid_action', { p_raid: r.id, p_action: b.dataset.act, ...(b.dataset.arg ? { p_skill: b.dataset.arg } : {}) }), true); });
  const ib = $('#raid-items', el); if (ib) ib.onclick = tray.open;
  const rg = $('#raid-ring', el);
  if (rg) rg.onclick = e => { const z = e.target.closest('[data-zone]'); if (!z) return; const b = document.createElement('button'); run(b, () => rpc('world_raid_move', { p_raid: r.id, p_zone: Number(z.dataset.zone) }), true); };
  const co = $('#raid-coop-open', el); if (co) co.onclick = () => { const w = $('.raid-act', el); w?.classList.toggle('coop-open'); co.classList.toggle('on', !!w?.classList.contains('coop-open')); };
}

async function run(btn, fn, isAct) {
  if (sending) { queued = () => run(btn, fn, isAct); return; }
  sending = true; btn.disabled = true;
  try {
    const out = await fn();
    if (out?.raid) { snap = out; lastFetch = Date.now(); guardFx = btn.dataset.act === 'guard'; }
    const gap = Number(snap?.me?.gap_ms) || 1000;
    if (isAct) { readyAt = Date.now() + gap; cdSweep(el, '[data-act]', readyAt, gap); setTimeout(countdown, gap + 10); }
    if (settled(snap)) await settle();
    else if (btn.dataset.act === 'item' || btn.dataset.use) await reloadCharacter();
    else if (store.character && snap?.me) { store.character = { ...store.character, health: snap.me.hp, spiritual_power: snap.me.sp }; emit('character', store.character); }
    invalidate('world_raid_brief');
    draw();
    if (isAct) cdSweep(el, '[data-act]', readyAt, gap);
  } catch (e) { toast(e?.hint === 'rate' ? FIGHT_RATE : e.message || String(e), e?.hint === 'rate' ? 'warn' : 'error'); if (!btn.dataset.act) btn.disabled = false; }
  finally { sending = false; countdown(); if (queued) { const q = queued; queued = null; q(); } }
  return null;
}

function briefAge() {
  const w = store.snaps['world_raid_briefnull']?.world; if (!w) return 600000;
  if (w.status === 'signup' || w.status === 'fight') return 60000;
  const now = Date.now(), at = x => x ? new Date(x).getTime() : Infinity;
  const due = Math.min(at(w.spawn_at), w.region ? Infinity : at(w.spawn_at) - 12 * 3600e3);
  return now >= due ? 0 : 600000;
}
export const raidBand = () => '<div id="raid-band"></div>';
const swAge = () => { const d = store.snaps['world_spar_watch_listnull']; return d && d.place === store.character?.location ? 1800000 : 0; };
const swNow = d => (d?.place === store.character?.location ? d.list || [] : []).filter(x => Date.now() - new Date(x.finished_at) < SPAR_WATCH.keepMin * 60000)
  .map(x => ({ ...x, live: Date.now() < new Date(x.ends_at) }));
window.addEventListener('yh-spar-news', () => { invalidate('world_spar_watch_list'); const box = document.getElementById('raid-band'); if (box) fillRaidBand(box); });
export async function fillRaidBand(box) {
  if (!box) return;
  const wedP = load('world_wedding_now', undefined, { maxAge: store.snaps['world_wedding_nownull'] ? 60000 : 300000 }).catch(() => null);
  const swP = load('world_spar_watch_list', undefined, { maxAge: swAge() }).catch(() => null);
  let b = null; if (RAID_ON) { try { b = await load('world_raid_brief', undefined, { maxAge: briefAge() }); } catch {} }
  const wed = await wedP, sw = swNow(await swP);
  if (!box.isConnected) return;
  const w = b?.world, rows = [];
  const fr = feastBandRow(); if (fr) rows.push(fr);
  const sfr = snowfestBandRow(); if (sfr) rows.push(sfr);
  if (wed?.wed_id) rows.push(`<a class="raid-band-row hot" href="#" data-wed-band="${esc(wed.wed_id)}">${icon('heart', 14)}<span><b>${esc(wed.a)}·${esc(wed.b)}</b>의 혼례 · ${esc(wed.place || '')} · ${wed.status === 'ceremony' || new Date(wed.starts_at) <= new Date() ? `${left(wed.ends_at)} 남음` : `${left(wed.starts_at)} 뒤 시작`}</span><small>혼례 보기</small></a>`);
  if (sw.length) rows.push(`<a class="raid-band-row${sw.some(x => x.live) ? ' hot' : ''}" href="#" data-sw-band>${icon('sword', 14)}<span>${esc(SPAR_WATCH.band(sw.length))}</span><small>보기</small></a>`);
  if (b?.final) rows.push(`<a class="raid-band-row hot" href="#/raid/${esc(b.final)}">${icon('sword', 14)}<span><b>구중 봉주와의 결전</b>이 열려 있습니다</span><small>들어가기</small></a>`);
  if (b?.isle) rows.push(...isleRows(b.isle));
  const flows = b?.flows || [], locks = b?.locks || [];
  if (w || flows.length || locks.length) {
    const more = [...flows.map(f => `${f.kind === 'flow' ? NEOL.winName : NEOL.failName} ${f.region}`), ...(locks.length ? [`봉연에 잠김 ${locks.map(l => l.region).join(', ')}`] : [])];
    const hot = w && w.status !== 'announced';
    rows.push(`<a class="raid-band-row ${hot ? 'hot' : w ? '' : flows.some(f => f.kind === 'flow') ? 'flow' : 'lock'}" href="#" data-sb-band>${icon(w ? 'flame' : 'drop', 14)}<span>${w ? `${esc(w.boss)} · ${bossWhat(w)}` : '서버 보스 소식'}${more.length ? `<em class="muted"> · ${esc(more.join(' · '))}</em>` : ''}</span><small>${w && w.status !== 'announced' ? (w.joined ? '들어가기' : w.status === 'signup' ? '신청·보기' : '합류·관전') : '보기'}</small></a>`);
  }
  box.innerHTML = rows.length ? `<div class="raid-band">${rows.join('')}</div>` : '';
  bindFeastBand(box);
  bindSnowfestBand(box);
  const swb = $('[data-sw-band]', box);
  if (swb) swb.onclick = async e => { e.preventDefault(); const m = await import('../spar.js'); if (sw.length === 1) m.openSparWatch(sw[0].id); else m.openSparWatchList(sw); };
  const wb = $('[data-wed-band]', box);
  if (wb) wb.onclick = async e => { e.preventDefault(); (await import('../bond.js')).openWedding(wb.dataset.wedBand); };
  bindIsleBand(box);
  const sbb = $('[data-sb-band]', box);
  if (sbb) sbb.onclick = e => { e.preventDefault(); openServerBoss(b); };
  backPrompt(w);
}
export function isleRows(i) {
  const out = [`<a class="raid-band-row" href="#" data-isle-band title="${esc(ISLE.skillTip)}">${icon('drop', 14)}<span><b>${esc(ISLE.skill(i.skill, i.cap))}</b>${i.job ? ` · ${esc(ISLE.jobs[i.job]?.name || i.job)}` : ''}${i.boss_today ? `<em class="muted"> · ${esc(ISLE.today)}</em>` : i.final_rest ? `<em class="muted"> · ${esc(ISLE.finalRest(left(i.final_rest)))}</em>` : ''}</span><small>${i.port ? '섬 일' : '보기'}</small></a>`];
  for (const f of i.fights || []) out.push(`<a class="raid-band-row hot" href="#/raid/${esc(f.id)}">${icon('flame', 14)}<span><b>${esc(ISLE.fight(f.boss, f.link))}</b> · ${esc(f.region)} · ${f.status === 'signup' ? `모임 ${left(f.until)} 남음` : `${left(f.until)} 남음`}</span><small>${f.final ? '달래러 가기' : '함께 가기'}</small></a>`);
  const h = i.hunt;
  if (h) out.push(h.s === 'guard' ? `<p class="raid-band-row">${icon('star', 14)}<span>${esc(ISLE.hunt.guard(h.n, h.need))} · ${left(h.until)} 남음</span></p>`
    : `<p class="raid-band-row ${h.here ? 'hot' : ''}">${icon('star', 14)}<span>${h.s === 'found' ? `<b>${esc(ISLE.grades[h.grade] || ISLE.hunt.found)}</b>` : esc(ISLE.hunt.hide)} · ${esc(h.near || '')}${h.patrol != null && h.s !== 'found' ? `<em class="muted"> · ${esc(ISLE.patrol(h.patrol))}</em>` : ''}</span>${h.s === 'found' && h.here ? '<button class="btn sm primary" type="button" data-isle-dig data-here="보물 꺼내기">꺼내기</button>' : ''}</p>`);
  return out;
}
async function bandRun(b, fn) {
  b.disabled = true;
  try { await fn(); } catch (e) { toast(e.message || String(e), 'error'); } finally { b.disabled = false; }
}
function bindIsleBand(box) {
  const d = $('[data-isle-dig]', box);
  if (d) d.onclick = () => bandRun(d, () => act('world_isle_act', { p_act: 'dig' }).then(out => { invalidate('world_raid_brief'); if (out) toast(`${ISLE.grades[out.grade] || ''} · ${fmt.num(out.gil)}전${out.line ? ` — ${out.line}` : ''}`, 'ok'); }));
  const j = $('[data-isle-band]', box);
  if (j) j.onclick = e => { e.preventDefault(); openIsleJobs(); };
}
async function openIsleJobs() {
  const b = await load('world_raid_brief', undefined, { maxAge: 0 }).catch(() => null), i = b?.isle;
  if (!i) return;
  const rows = Object.entries(ISLE.jobs).map(([k, v]) => `<li class="${i.job === k ? 'on' : ''}"><b>${esc(v.name)}</b> <span class="muted small">${i.jobs?.[k] ?? 0}단계${i.habit === k ? ' · 몸에 밴 일' : ''}</span>
    ${i.port ? `<button class="btn sm${i.job === k ? ' primary' : ''}" type="button" data-isle-job="${esc(k)}" data-here="섬 일 바꾸기">${i.job === k ? '하는 중' : '이 일 하기'}</button>${(i.jobs?.[k] ?? 0) >= 5 && i.habit !== k ? `<button class="btn sm" type="button" data-isle-habit="${esc(k)}">몸에 배게 하기</button>` : ''}` : ''}</li>`).join('');
  const m = openModal({ title: '섬 일', body: `<p class="small">${esc(ISLE.skill(i.skill, i.cap))} · 섬 발전 ${i.stage}단계</p><ul class="item-list isle-jobs">${rows}</ul>${i.port ? '' : '<p class="muted small">섬 일은 섬 나루(물참 나루·갯마당 나루)에서 바꿉니다.</p>'}` });
  $$('[data-isle-job],[data-isle-habit]', m).forEach(x => x.onclick = () => bandRun(x, () => act('world_isle_act', x.dataset.isleJob ? { p_act: 'job', p_arg: x.dataset.isleJob } : { p_act: 'job', p_arg: i.job, p_arg2: x.dataset.isleHabit }).then(() => { invalidate('world_raid_brief'); m.close?.(); })));
}
function bossWhat(w) {
  const t = x => x ? left(x) : '';
  return w.status === 'announced' ? (w.region ? `<b>${esc(w.region)}</b> · ${t(w.spawn_at)} 뒤 출현` : `후보 · ${esc((w.candidates || []).join(', '))}`)
    : w.status === 'signup' ? `<b>${esc(w.region || '')}</b> · 참가 신청 ${t(w.signup_until)} 남음${w.joined ? ' · 신청함' : ''}`
    : `<b>${esc(w.region || '')}</b> · 토벌 중 ${w.max_hp ? Math.round(w.hp / w.max_hp * 100) : 0}% · ${t(w.ends_at)} 남음${w.joined ? '' : ' · 지금도 합류 가능'}`;
}
export function openServerBoss(b) {
  const w = b?.world;
  const go = w ? `<a class="btn ${w.status === 'announced' ? '' : 'primary'}" href="#/raid/${esc(w.id)}" data-close>${icon('flag', 16)}<span>${w.status === 'announced' ? '토벌 화면 보기' : w.joined ? '토벌에 들어가기' : w.status === 'signup' ? '참가 신청·보기' : '합류·관전'}</span></a>` : '';
  const body = `<div class="sb-box">
    <section><h3>${icon('flame', 14)} 다음 서버 보스</h3>${w ? `<p><b>${esc(w.boss)}</b> · ${bossWhat(w)}</p>${go}` : `<p class="desc">지금은 드러난 서버 보스가 없습니다.</p>`}</section>
    ${(b?.flows || []).length ? `<section><h3>${icon('drop', 14)} ${esc(NEOL.name)} 뒤의 땅</h3>${flowsHtml(b.flows)}</section>` : ''}
    ${(b?.locks || []).length ? `<section><h3>${icon('moon', 14)} 봉연에 잠긴 곳</h3>${locksHtml(b.locks)}</section>` : ''}
    <p class="muted small">출현 하루 전부터 전체 채팅 「그림자 소식」·「${esc(NEOL.news)}」과 알림으로 후보 지역을 알려 드립니다.</p></div>`;
  openModal({ title: '서버 보스 소식', body });
}
function backPrompt(w) {
  const loc = store.character?.location; if (!w || !loc || w.status !== 'fight' || !w.joined) return;
  const key = `yh-raid-back:${w.id}`; let prev = null;
  try { prev = sessionStorage.getItem(key); sessionStorage.setItem(key, loc); } catch {}
  if (loc !== w.region || prev === loc || location.hash.startsWith('#/raid')) return;
  ask(`${w.boss}과(와)의 토벌이 아직 이어지고 있습니다(${w.max_hp ? Math.round(w.hp / w.max_hp * 100) : 0}% · ${left(w.ends_at)} 남음).\n참가 기록과 쌓은 기여도는 그대로라, 다시 합류하지 않고 바로 싸울 수 있습니다.`,
    { title: '토벌로 돌아가기', ok: '토벌 화면으로', cancel: '나중에' }).then(ok => { if (ok) location.hash = `#/raid/${w.id}`; });
}
export const raidShadow = async () => { if (!RAID_ON) return null; try { const w = (await load('world_raid_brief', undefined, { maxAge: briefAge() }))?.world; return w?.region ? w : null; } catch { return null; } };
export const raidLocks = async () => { if (!RAID_ON) return []; try { return (await load('world_raid_brief', undefined, { maxAge: briefAge() }))?.locks || []; } catch { return []; } };
export const raidFlows = async () => { if (!RAID_ON) return []; try { return (await load('world_raid_brief', undefined, { maxAge: briefAge() }))?.flows || []; } catch { return []; } };
