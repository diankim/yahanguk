import { deathAt, gmBadge, ask, store, on, emit, rpc, act, loadCharacter, nameOf, fmt, esc, icon, bar, $, $$, guard, emblem, bagLimit, bagUsed, spOf, openModal, closeModal, effectText as fxText, xpNeed, LEVEL_CAP, midBattle, useItemAct, xpPct, xpGot, xpNote } from './core.js';
import { envChip } from './env.js';
import { GAMEDATA } from './gamedata.js';
import { load } from './views/common.js';
import { playAlarm, armAlarm, setScene } from './sound.js';
import { QS_DEFAULT, qsDesc, presetNow } from './views/character.js';
import { expRoundOf, DOMAIN_FX, brokenName, NAMELESS, FIGHT_KINDS, onFightRoute, WHITE_NIGHT, TRADE, TOKEN_CAP, TOKEN_TIP, statusActs, statusIcon, statusRank, statusLeftShort } from './rules.js';
import { withHq, baseOf } from './hq.js';
import { hit } from './changes.js';

const IDLE_LABEL = { training: '자율 수련', research: '자료 조사', maintenance: '장비 정비', rest: '휴식' };
let root, tick, poll, refreshTimer, state = { idle: null, hud: null, exp: null };

export function mountHud(el) {
  root = el;
  root.classList.remove('open'); document.body.classList.remove('hud-open');
  root.innerHTML = `<button class="hud-strip" id="hud-strip" aria-expanded="false"></button><button class="hud-fold" id="hud-fold" type="button" aria-expanded="false" aria-label="상태판 펼치기" title="상태판 펼치기">${icon('dright', 18)}</button><div class="hud-body" id="hud-body"></div><div class="hud-dim" aria-hidden="true"></div>`;
  $('#hud-fold', root).onclick = () => { const open = document.body.classList.toggle('hud-peek'), b = $('#hud-fold', root), t = open ? '상태판 접기' : '상태판 펼치기'; b.setAttribute('aria-expanded', open); b.title = t; b.setAttribute('aria-label', t); };
  $('.hud-dim', root).onclick = closeStrip;
  $('#hud-strip', root).onclick = () => {
    const open = root.classList.toggle('open');
    $('#hud-strip', root).setAttribute('aria-expanded', open);
    document.body.classList.toggle('hud-open', open);
  };
  on('character', render);
  on('env', render);
  on('changed', ev => {
    if (midBattle(ev)) { const b = ev.data?.battle; if (b && state.hud?.battle) Object.assign(state.hud.battle, { hp: b.hp ?? state.hud.battle.hp, max_hp: b.max_hp ?? state.hud.battle.max_hp }); return render(); }
    const idle = hit('idle', ev.name);
    clearTimeout(refreshTimer); refreshTimer = setTimeout(() => refresh({ char: false, idle, hudAge: 3000 }), 350);
  });
  refresh();
  clearInterval(tick); tick = setInterval(onTick, 1000);
  clearInterval(poll); poll = setInterval(() => {
    if (document.hidden) return;
    const roundDue = store.expedition && expRoundOf(store.expedition) !== tickedRound;
    if (roundDue || Date.now() - (store.charAt || 0) > 300000) refresh({ char: true, idle: !!state.idle?.active, hudAge: 45000 });
  }, 60000);
  let hiddenAt = 0;
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) { hiddenAt = Date.now(); return; }
    if (Date.now() - hiddenAt < 30000) return;
    const at = store.character?.travel_arrives_at;
    if (at && new Date(at).getTime() <= Date.now()) { lastArriveTry = 0; onTick(); return; }
    refresh({ char: Date.now() - (store.charAt || 0) > 45000, idle: !!state.idle?.active });
  });
}
function bumpStamina() {
  const st = state.hud?.stamina; if (!st?.next_at) return false;
  const t = new Date(st.next_at).getTime(); if (t > Date.now()) return false;
  const was = st.now || 0;
  st.now = Math.min(st.max, (st.now || 0) + 1);
  if (was < st.max && st.now >= st.max) playAlarm('stamina', 'st:' + t);
  st.next_at = st.now >= st.max ? null : new Date(t + (st.per_seconds || 900) * 1000).toISOString();
  return true;
}

function authLost(e) { if (/로그인이 필요합니다|권한이 없습니다/.test(String(e?.message || e || ''))) window.dispatchEvent(new Event('yh-auth-lost')); return null; }
export async function refresh({ char = true, idle: readIdle = true, hudAge = 0 } = {}) {
  try {
    if (store.expedition) {
      const r = expRoundOf(store.expedition), id = store.expedition.expedition_id;
      if (r !== tickedRound || id !== tickedExp) { tickedRound = r; tickedExp = id; await rpc('world_expedition_tick').catch(() => null); }
    }
    const first = !state.hud;
    if (!(first || !char) || !store.character) { await loadCharacter({ hud: true }); hudAge = Math.max(hudAge, 1000); }
    const [idle, hud] = await Promise.all([
      readIdle || first ? load('world_idle_activity_snapshot', undefined, { maxAge: first ? 0 : 10000 }).catch(authLost) : state.idle,
      load('world_hud_snapshot', undefined, { maxAge: hudAge }).catch(authLost),
    ]);
    const was = !!store.expedition, sailed = state.hud?.voyage?.voyage?.status === 'sail' && state.hud.voyage.voyage.mode === 'direct';
    { const was = state.hud?.stamina, st = hud?.stamina;
      if (was?.next_at && was.now < was.max && st && st.now >= st.max) playAlarm('stamina', 'st:' + new Date(was.next_at).getTime()); }
    state = { idle, hud, exp: hud?.expedition || null };
    armAlarm('idle', 'end', idleReadyAt(idle)); armAlarm('exp', 'end', hud?.expedition?.ends_at);
    const wasIdle = !!store.idle?.active;
    store.expedition = state.exp; store.idle = idle;
    store.hud = hud;
    if (hud) emit('beastIn', hud.beast_in ?? null);
    render();
    if (was !== !!state.exp) emit('expedition', state.exp);
    if (hud && sailed && !['sail', 'raid'].includes(hud?.voyage?.voyage?.status)) window.dispatchEvent(new CustomEvent('yahang:arrived', { detail: { location: store.character?.location } }));
    if (wasIdle !== !!idle?.active) emit('idle', idle);
  } catch (e) { console.warn('HUD 갱신 실패', e); }
}

function effectText(effects, potency = 1, acts = '') { return fxText(effects, potency, acts); }
export function openStatus(st) {
  const good = st.polarity === 'positive';
  const left = new Date(st.expires_at).getTime() - Date.now();
  const inv = store.character?.inventory || {};
  const m = openModal({ title: `${good ? '길한 상태' : '흉한 상태'} · ${st.name}`, body: `
    <div class="status-detail ${good ? 'good' : 'bad'}">
      <p>${esc(st.description || '')}</p>
      <ul class="fx-list">${effectText(st.effects, st.potency, statusActs(st.key)).map(t => `<li>${esc(t)}</li>`).join('')}</ul>
      <p class="muted small">남은 시간 <b data-left="${new Date(st.expires_at).getTime()}">${fmt.remain(left)}</b>${st.stacks > 1 ? ` · ${st.stacks}겹` : ''}</p>
      ${good ? (String(st.key || '').startsWith('yohwa') ? '' : `<div class="btn-row"><button class="btn small" data-st-off>이 효과 끄기</button></div>`) : `<h3 class="sub-h">치료 방법</h3><p>${esc(st.cure || '시간이 지나면 사라집니다.')}</p>
        ${(st.cure_items || []).length ? `<div class="btn-row">${withHq(st.cure_items, inv).map(k => `<button class="btn small primary" data-here="물품 사용" data-here-down data-cure="${esc(k)}" ${inv[k] > 0 ? '' : 'disabled'}>${esc(nameOf(k))} 쓰기 <small>×${fmt.num(inv[k])}</small></button>`).join('')}</div>` : ''}`}
    </div>` });
  const t = setInterval(() => { const b = m.querySelector('[data-left]'); if (!b) return clearInterval(t); b.textContent = fmt.remain(Number(b.dataset.left) - Date.now()); }, 1000);
  const off = $('[data-st-off]', m);
  if (off) off.onclick = () => guard(off, async () => {
    if (!(await ask(`「${st.name}」 효과를 끌까요?\n끄면 남은 시간이 사라지고 되돌릴 수 없습니다. 상태 칸이 하나 비어 새 기운을 받을 수 있습니다.`, { title: '효과 끄기', ok: '끄기', danger: true }))) return;
    const r = await act('world_status_dismiss', { p_status: st.key }); closeModal(); return r;
  });
  $$('[data-cure]', m).forEach(b => b.onclick = () => guard(b, async () => { const r = await useItemAct(b.dataset.cure); closeModal(); return r; }));
}

function idleReadyAt(idle) {
  if (!idle?.active) return null;
  if (idle.ready_at) return new Date(idle.ready_at).getTime();
  if (idle.started_at && idle.duration_minutes) return new Date(idle.started_at).getTime() + idle.duration_minutes * 60000;
  return null;
}

function statusItems(c) {
  const items = [];
  if (c.is_dead) items.push({ kind: 'danger', icon: 'flame', title: '영구 사망', text: c.death_reason || '이 캐릭터는 더 이상 행동할 수 없습니다.' });
  else if (c.downed_at || c.health <= 0) {
    const yo = yohwaOf(state.hud?.statuses);
    if (yohwaDowned(c, yo)) items.push({ kind: 'danger', icon: 'mask', title: '요화로 쓰러짐', text: '목숨은 잃지 않습니다. 구조·회생 부적으로는 일어날 수 없고, 안전지대 봉인(24시간 해독)을 골라야 합니다.', action: ['대처하기', () => window.yahangGo('char', 'status')] });
    else items.push({ kind: 'danger', icon: 'heart', title: '전투불능', timer: deathAt(c) || Date.now() + GAMEDATA.rescue.death_h * 3600e3, text: '구조를 기다리거나 회생 부적·구조대를 쓰세요.', action: ['대처하기', () => window.yahangGo('char', 'status')] });
  }
  { const yo = yohwaOf(state.hud?.statuses); if (yo.seal) items.push({ kind: 'busy', icon: 'shield', title: '봉인 해독 중', timer: new Date(yo.seal.expires_at).getTime(), text: '끝날 때까지 채팅만 할 수 있습니다.' }); }
  if (c.travel_arrives_at) {
    const left = new Date(c.travel_arrives_at).getTime() - Date.now();
    items.push({ kind: 'travel', icon: 'route', title: `이동 중 → ${nameOf(c.travel_destination) || '목적지'}`, timer: c.travel_arrives_at, text: left > 0 ? `${fmt.remain(left)} 후 도착` : '도착 처리 중…', action: left > 0 ? ['이동 취소', cancelTravel] : null });
  }
  const fg = state.hud?.fight, fk = fg && FIGHT_KINDS[fg.kind];
  const vRaid = state.hud?.voyage?.voyage?.status === 'raid' && state.hud.voyage.voyage.fight_id === fg?.id;
  if (fk && !vRaid && !location.hash.startsWith(`#/${fk.route}`)) items.push({ kind: 'combat', icon: 'sword', title: `${fk.label}${fg.name ? ` · ${fg.name}` : ''}`,
    text: ['signup', 'wait', 'gather'].includes(fg.status) ? '함께할 동료를 기다리는 중입니다.' : '싸움 화면을 벗어나 있습니다.', action: ['싸움으로', () => window.yahangGo(fk.route, fg.id)] });
  const e = fg?.kind === 'pfight' ? null : state.hud?.battle;
  if (e) items.push({ kind: 'combat', icon: 'sword', title: `전투 중 · ${e.name}`, text: `적 체력 ${e.hp}/${e.max_hp}`, meter: [e.hp, e.max_hp], action: ['전투로', () => window.yahangGo('home')] });
  for (const v of voyageItems(state.hud?.voyage)) items.push(v);
  const ready = idleReadyAt(state.idle);
  if (ready) {
    const left = ready - Date.now();
    items.push({ kind: 'idle', icon: 'hourglass', title: IDLE_LABEL[state.idle.activity_type] || '자율 활동', timer: ready, text: left > 0 ? `${fmt.remain(left)} 남음` : '완료 · 보상 수령 가능', action: left > 0 ? null : ['보상 수령', claimIdle], ready: left <= 0 });
  }
  if (state.exp) {
    const left = new Date(state.exp.ends_at).getTime() - Date.now();
    items.push({ kind: 'exp', icon: 'flame', title: `원정 · ${state.exp.place_name || ''}`, timer: state.exp.ends_at, text: left > 0 ? `${fmt.remain(left)} 남음` : '귀환 · 결과 확인 가능', action: ['원정 보기', openExpeditionView], ready: left <= 0,
      action2: onField() ? null : ['현장 보기', () => window.yahangGo('home')] });
  }
  if (!items.length) items.push({ kind: 'calm', icon: 'moon', title: '대기 중', text: '지도에서 이동하거나 현재 지역을 탐사하세요.' });
  return items;
}

function voyageItems(b) {
  if (!b) return [];
  const out = [], v = b.voyage, go = ['항구 보기', () => { closeStrip(); window.yahangGo('port'); }];
  if (v?.status === 'sail') out.push({ kind: 'voyage', icon: 'ship', title: TRADE.sailTitle(v), timer: v.arrives_at, text: TRADE.leftText(new Date(v.arrives_at).getTime() - Date.now()), action: location.hash.startsWith('#/port') ? null : go });
  else if (v?.status === 'raid') out.push({ kind: 'combat', icon: 'ship', title: TRADE.sailTitle(v), text: TRADE.raidText, action: v.fight_id ? ['싸움으로', () => { closeStrip(); window.yahangGo('pfight', v.fight_id); }] : null });
  else if (v?.status === 'board') out.push({ kind: 'boarding', icon: 'ship', title: TRADE.boardTitle(v), timer: v.board_ends, text: TRADE.departText(new Date(v.board_ends).getTime() - Date.now()), action: location.hash.startsWith('#/port') ? null : go });
  if (b.boarding) out.push({ kind: 'boarding', icon: 'ship', title: TRADE.boardingTitle(b.boarding), timer: b.boarding.board_ends, text: TRADE.departText(new Date(b.boarding.board_ends).getTime() - Date.now()), action: location.hash.startsWith('#/port') ? null : go });
  for (const x of b.sends || []) out.push({ kind: 'voyage', icon: 'ship', title: TRADE.sendTitle(x), timer: x.arrives_at, text: TRADE.leftText(new Date(x.arrives_at).getTime() - Date.now()) });
  return out;
}
let voyTried = '', voyAt = 0;
function voyageDue(now) {
  const b = state.hud?.voyage; if (!b) return;
  const ts = [b.voyage?.check_at, b.boarding?.board_ends, ...(b.sends || []).map(x => x.check_at), ...(b.invites || []).map(x => x.board_ends)].filter(Boolean).map(t => new Date(t).getTime()).filter(t => t <= now);
  if (!ts.length) return;
  const key = ts.sort().join(',');
  if (key === voyTried && now - voyAt < 60000) return;
  if (now - voyAt < 5000) return;
  voyTried = key; voyAt = now;
  refresh({ char: true, idle: false });
}
function openExpeditionView() { closeStrip(); window.dispatchEvent(new CustomEvent('yh-open-expedition')); }
const holdPage = e => {
  if (!document.body.classList.contains('hud-open') || window.innerWidth >= 1100) return;
  if (!e.target.closest?.('#main, .topbar, .tabbar, .hud-strip, .hud-dim')) return;
  e.preventDefault();
};
window.addEventListener('touchmove', holdPage, { passive: false });
window.addEventListener('wheel', holdPage, { passive: false });
function closeStrip() { root?.classList.remove('open'); $('#hud-strip', root)?.setAttribute('aria-expanded', 'false'); document.body.classList.remove('hud-open'); }
const onField = () => !location.hash || location.hash === '#' || /^#\/(home)?(\/|$)/.test(location.hash);
window.addEventListener('hashchange', e => { closeStrip(); render(); if (store.character && onFightRoute(new URL(e.oldURL).hash) && !onFightRoute()) refresh({ char: false, idle: false }).catch(() => {}); });
let qsList = null, qsBusy = false;
async function loadQs() {
  if (qsBusy) return; qsBusy = true;
  try { const r = await load('world_quickslots_get', undefined, { maxAge: 600000 }); qsList = Array.isArray(r?.slots) ? r.slots : QS_DEFAULT; }
  catch { qsList = qsList || QS_DEFAULT; }
  qsBusy = false; render();
}
window.addEventListener('yh-qs-changed', () => { qsList = null; loadQs(); });
on('catalog', () => render());
function qsCard(c) {
  if (!qsList) { loadQs(); return ''; }
  const inv = c.inventory || {}, moving = !!c.travel_destination, downed = c.health <= 0 || !!c.downed_at;
  const cells = Array.from({ length: 8 }, (_, i) => qsList[i] || '').map(k => {
    if (!k) return '<span class="hqs empty"></span>';
    const n = Number(inv[k] || 0), off = !n || ((downed || moving) && baseOf(k) !== 'revival_charm');
    return `<button class="hqs ${n ? '' : 'none'}" data-here="물품 사용" data-here-down data-hqs="${esc(k)}" ${off ? 'disabled' : ''} title="${esc(nameOf(k))}${qsDesc(k) ? ` · ${esc(qsDesc(k))}` : ''}"><b>${esc(nameOf(k))}</b><small>×${fmt.num(n)}</small></button>`;
  }).join('');
  return `<section class="hud-card hud-qs"><h3>퀵슬롯 <a class="linkish" href="#/char/status">바꾸기</a></h3><div class="hqs-grid">${cells}</div></section>`;
}
export function messDust() { try { return localStorage.getItem('yh-mess-dust') === '1'; } catch { return false; } }
export function setMessDust(on) { try { localStorage.setItem('yh-mess-dust', on ? '1' : '0'); } catch {} window.dispatchEvent(new Event('yh-mess-dust')); }
export function wnSoft() { try { return localStorage.getItem('yh-whitenight-soft') === '1'; } catch { return false; } }
export function setWnSoft(on) { try { localStorage.setItem('yh-whitenight-soft', on ? '1' : '0'); } catch {} document.body.classList.toggle('wn-soft', !!on && document.body.classList.contains('wn')); }
function paintWhiteNight() {
  const on = !!store.hud?.domain?.white_night;
  document.body.classList.toggle('wn', on);
  setScene({ wn: on });
  const soft = wnSoft();
  document.body.classList.toggle('wn-soft', on && soft);
}
function render() {
  paintWhiteNight();
  const c = store.character; if (!root || !c) return;
  const items = statusItems(c);
  const need = xpNeed(c.level);
  const first = items[0];
  const rest = yohwaOf(state.hud?.statuses).rest;
  const badN = rest.filter(x => x.polarity !== 'positive').length, goodN = Math.min(10 - Math.min(10, badN), rest.length - badN);
  const slots = Array.from({ length: 10 }, (_, i) => i < badN ? 'bad' : i < badN + goodN ? 'good' : '');
  $('#hud-strip', root).innerHTML = `
    <span class="hs-name"><b><span class="hs-nm">${myName(c)}</span>${gmBadge(c.owner_id)}</b><small>Lv.${c.level}${c.profile?.title_name ? ` <span class="hs-ttl">「${esc(c.profile.title_name)}」</span>` : ''}</small></span>
    <span class="hs-bars"><i style="--v:${c.health}%" class="hp"></i><i style="--v:${c.mental}%" class="mp"></i><i style="--v:${c.spiritual_power}%" class="${spOf()[1]}"></i></span>
    ${erosionRing(c, 'mini')}
    ${(() => { const yo = yohwaOf(state.hud?.statuses);
      return `${yo.y ? `<span class="hs-yohwa s${yo.stage}${yo.fr ? ' frenzy' : ''}">${yo.fr ? '요괴화' : `요화${yo.stage}`}</span>` : yo.seal ? '<span class="hs-yohwa sealed">봉인</span>' : ''}${domainChip()}`; })()}
    ${store.env ? `<span class="hs-env"${store.hud?.domain?.white_night ? ` title="${esc(WHITE_NIGHT.phaseTip)}"` : ''}>${esc(store.hud?.domain?.white_night ? WHITE_NIGHT.phase(store.env.phase?.name || '') : store.env.phase?.name || '')}·${esc(store.env.weather?.name || '')}</span>` : ''}
    <span class="hs-status st-${first.kind}">${icon(first.icon, 14)}<em data-timer="${first.timer ? new Date(first.timer).getTime() : ''}">${esc(first.title)}</em></span>
    <span class="hs-slots" role="img" aria-label="상태 ${rest.length}/10 · 흉한 상태 ${badN}개" title="상태 ${rest.length}/10 · 흉한 상태 ${badN}개">${slots.map(k => `<i class="${k}"></i>`).join('')}</span>
    <span class="hs-caret">${icon('chevron', 14)}</span>`;
  const body = $('#hud-body', root);
  body.innerHTML = `
    <section class="hud-card">
      <div class="hud-id">${emblem(c.owner_id, c.profile, 44)}
        <div><h2>${myName(c)}${gmBadge(c.owner_id)}${c.profile?.title_name ? `<span class="title-badge">「${esc(c.profile.title_name)}」</span>` : ''}</h2><p>${esc(nameOf(c.job_key))} · ${esc(nameOf(c.faction_key))}</p></div>
        <span class="lv">Lv.${c.level}</span>${erosionRing(c)}</div>
      <div class="title-row">${envChip()}<button class="btn small ghost" id="hud-title-swap" title="저장해 둔 칭호 묶음으로 바꿔 낍니다">${icon('refresh', 13)}<span>칭호 바꾸기</span></button></div>
      <div class="xp"><span>경험치${xpPct() !== 100 ? ` <i class="xp-damp${xpPct() > 100 ? ' up' : ''}" data-tip="${esc(xpNote())}">${xpPct() > 100 ? '덤' : '조절'} ${xpPct()}%</i>` : ''}</span><span>${(c.level || 1) >= LEVEL_CAP ? '최고 레벨' : `${fmt.num(c.experience)} / ${fmt.num(need)}`}</span></div>${bar((c.level || 1) >= LEVEL_CAP ? 1 : c.experience, (c.level || 1) >= LEVEL_CAP ? 1 : need, 'xp')}
    </section>
    <section class="hud-card vitals">
      ${vital('체력', c.health, 'hp')}${vital('정신', c.mental, 'mp')}${vital(spOf()[0], c.spiritual_power, spOf()[1])}${vital('침식', c.erosion || 0, 'er')}
      ${stamina(c)}
      ${statusCard()}
    </section>
    <section class="hud-card money">
      <div>${icon('coin', 14)}<span>소지금</span><b>${fmt.jeon(c.gil)}</b></div>
      <div title="${esc(TOKEN_TIP)}">${icon('token', 14)}<span>노정패</span><b class="${Number(c.mount_tokens) >= TOKEN_CAP ? 'tok-full' : ''}">${fmt.num(c.mount_tokens)}<small> / ${fmt.num(TOKEN_CAP)}</small></b></div>
      <div>${icon('bag', 14)}<span>가방</span><b>${bagUsed(c)} / ${bagLimit(c)}칸</b></div>
      <div title="${esc(c.location)}">${icon('pin', 14)}<span>위치</span><b>${esc(c.location)}</b></div>
      ${state.hud?.ship ? `<div class="ship-berth" id="hud-ship" role="button" tabindex="0" title="${esc(state.hud.ship.status === 'docked' ? TRADE.berthTip : '')}">${icon('ship', 14)}<span>배</span><b>${esc(TRADE.berth(state.hud.ship))}</b></div>` : ''}
    </section>
    ${qsCard(c)}
    <section class="hud-card now"><h3>진행 중</h3>
      ${items.map((it, i) => `<div class="now-item st-${it.kind}">
        <div class="now-ico">${icon(it.icon, 18)}</div>
        <div class="now-text"><b>${esc(it.title)}</b><span data-timer="${it.timer ? new Date(it.timer).getTime() : ''}" data-kind="${it.kind}">${esc(it.text)}</span>
          ${it.meter ? bar(it.meter[0], it.meter[1], 'enemy') : ''}</div>
        ${it.action || it.action2 ? `<div class="now-acts">${it.action ? `<button class="btn small ${it.ready ? 'primary' : 'ghost'}" data-act="${i}">${esc(it.action[0])}</button>` : ''}${it.action2 ? `<button class="btn small ghost" data-act2="${i}">${esc(it.action2[0])}</button>` : ''}</div>` : ''}
      </div>`).join('')}
    </section>`;
  const ts = $('#hud-title-swap', body); if (ts) ts.onclick = () => openTitleSwap();
  const sb = $('#hud-ship', body); if (sb) sb.onclick = async () => { const s = state.hud?.ship; if (s?.status !== 'docked' || !s.region) return; closeStrip(); const { focusRegion } = await import('./views/map.js'); focusRegion(s.region); window.yahangGo('map', 'world'); };
  body.querySelectorAll('[data-hqs]').forEach(b => b.onclick = () => guard(b, () => useItemAct(b.dataset.hqs)));
  body.querySelectorAll('[data-act]').forEach(b => b.onclick = () => items[Number(b.dataset.act)].action[1](b));
  body.querySelectorAll('[data-act2]').forEach(b => b.onclick = () => { closeStrip(); items[Number(b.dataset.act2)].action2[1](b); });
  const sts = yohwaOf(state.hud?.statuses).rest;
  body.querySelectorAll('[data-st]').forEach(b => b.onclick = () => openStatus(sts[Number(b.dataset.st)]));
}
function stamina(c) {
  const st = state.hud?.stamina; if (!st) return '';
  const t = st.next_at ? new Date(st.next_at).getTime() : 0, left = t - Date.now();
  return `<div class="vital st"><span>탐색력 <small class="muted" data-timer="${t || ''}" data-kind="stamina">${st.now >= st.max ? '가득' : (t && left > 0 ? `${fmt.remain(left)} 뒤 +1` : '')}</small></span><b>${st.now}/${st.max}</b>${bar(st.now, st.max, 'st')}</div>`;
}
const myName = c => domainNow()?.nameless ? `<span class="name-broken" title="${esc(NAMELESS.mine)}">${esc(brokenName(c.character_name))}</span>` : esc(c.character_name);
export function domainNow() {
  const d = state.hud?.domain;
  if (!d?.name) return null;
  const until = d.guard_until ? new Date(d.guard_until).getTime() : 0, fx = fxText(d.effects);
  const max = d.blur?.strokes || 0, left = d.blur ? (d.strokes_left ?? max) : 0, stage = d.stage || 0;
  return { name: d.stage_name || d.name, guarded: until > Date.now(), off: !fx.length, until, max, left, stage,
    wn: !!(d.white_night || d.no_rescue), strokes: d.blur ? `이름 획 ${left}/${max}` : '', nameless: !!(stage && d.blur?.stages?.[stage - 1]?.nameless), text: fx.join(' · ') };
}
function domainChip() {
  const d = domainNow();
  return d ? `<span class="hs-yohwa blur s${d.stage}${d.off ? ' off' : ''}" title="${esc([d.name, d.strokes, d.off ? (d.wn ? WHITE_NIGHT : DOMAIN_FX).guardedOff : d.text].filter(Boolean).join(' · '))}">${d.max ? `획 <b>${d.left}/${d.max}</b>` : esc(d.name)}</span>` : '';
}
function domainPin() {
  const d = domainNow(); if (!d) return '';
  const fx = d.wn ? WHITE_NIGHT : DOMAIN_FX, eff = d.off ? fx.guardedOff : d.text;
  const tip = `${eff ? `${eff}\n` : ''}${d.wn ? `${DOMAIN_FX.note} ${WHITE_NIGHT.tip}` : `${DOMAIN_FX.note}${d.max ? ` ${DOMAIN_FX.blur} ${DOMAIN_FX.guard}` : ''}`}`;
  return `<span class="yohwa-pin blur mini s${d.stage}${d.off ? ' off' : ''}" tabindex="0" data-tip="${esc(tip)}">${icon('mask', 14)}<b>${esc(d.name)}${d.max ? ` <em class="nb-n">${esc(d.strokes)}</em>` : ''}</b>${d.guarded ? `<small>${esc(d.off ? '' : fx.guarded)} <i data-timer="${d.until}" data-kind="status">${fmt.remain(d.until - Date.now())}</i></small>` : ''}</span>`;
}
function statusCard() {
  const yo = yohwaOf(state.hud?.statuses), list = yo.rest, yl = yohwaLine(yo);
  return `<div class="statuses">${domainPin()}${yl ? `<a class="yohwa-pin ${yl.cls}" href="#/char/status">${icon(yo.seal ? 'shield' : 'mask', 14)}<span><b>${esc(yl.title)}</b><small>${esc(yo.seal ? '해독 끝까지' : yl.text)} <i data-timer="${new Date(yl.until).getTime()}" data-kind="status">${fmt.remain(new Date(yl.until) - Date.now())}</i></small></span></a>` : ''}<h3>상태 ${list.length}/10</h3>${list.length ? `<div class="st-icons">${list.map((s, i) => [s, i]).sort((a, b) => (a[0].polarity === 'positive') - (b[0].polarity === 'positive')).map(([s, i]) => stIcon(s, i)).join('')}</div>`
    : ''}</div>`;
}
export function stTipBase(s) {
  const good = s.polarity === 'positive', r = statusRank(s);
  return [`${good ? '길한 상태' : '흉한 상태'} · ${s.name}${r ? ` ${r}단계` : ''}${s.stacks > 1 ? ` ${s.stacks}겹` : ''}`, ...effectText(s.effects, s.potency, statusActs(s.key))].join('\n');
}
export function stTip(base, left, good) { return `${base}\n남은 시간 ${left > 0 ? fmt.remain(left) : '끝'}\n${good ? '누르면 자세히 · 효과 끄기' : '누르면 자세히 · 치료 방법'}`; }
export function stIconTick(el, left) {
  el.textContent = statusLeftShort(left);
  const b = el.closest('.st-ico'); if (b) { b.classList.toggle('soon', left > 0 && left < 60000); b.dataset.tip = stTip(b.dataset.tipbase || '', left, b.classList.contains('good')); }
  return left <= 0;
}
export function stIcon(s, i) {
  const t = new Date(s.expires_at).getTime(), left = t - Date.now(), good = s.polarity === 'positive', base = stTipBase(s);
  return `<button class="st-ico ${good ? 'good' : 'bad'}${left < 60000 ? ' soon' : ''}" data-st="${i}" aria-label="${esc(s.name)}" data-tipbase="${esc(base)}" data-tip="${esc(stTip(base, left, good))}">
    <span class="st-face">${icon(statusIcon(s), 16)}${s.stacks > 1 ? `<em class="st-n">${s.stacks}</em>` : ''}</span><i data-timer="${t}" data-kind="stshort">${statusLeftShort(left)}</i></button>`;
}
export const YOHWA_STAGES = ['', '요기 스밈', '요문 발현', '반요'];
export const PINNED = new Set(['yohwa', 'yohwa_seal', 'yohwa_frenzy']);
export function yohwaOf(statuses) {
  const now = new Date(), live = (statuses || []).filter(s => new Date(s.expires_at) > now || s.key === 'yohwa');
  const y = live.find(s => s.key === 'yohwa'), seal = live.find(s => s.key === 'yohwa_seal');
  const fr = y ? live.find(s => s.key === 'yohwa_frenzy' && new Date(s.expires_at) > now) : null;
  return { y, seal, fr, stage: y ? Math.max(1, Math.min(3, Number(y.potency || 1))) : 0, rest: live.filter(s => !PINNED.has(s.key) && new Date(s.expires_at) > now) };
}
export const yohwaDownNow = c => yohwaDowned(c, yohwaOf(state.hud?.statuses));
export function yohwaDowned(c, yo) {
  const e = Number(yo?.y?.metadata?.down_epoch || 0);
  return !!(e && c?.downed_at && Math.abs(new Date(c.downed_at).getTime() / 1000 - e) < 1);
}
export function yohwaLine(st) {
  if (st.seal) return { cls: 'sealed', title: '봉인 해독 중', text: '안전지대 봉인술사들이 요기를 걷어내고 있습니다. 끝날 때까지 채팅만 할 수 있습니다.', until: st.seal.expires_at };
  if (st.fr) return { cls: 's3 frenzy', title: '요괴화', text: '요괴의 힘이 몸을 차지했습니다 · 쓰러지기까지', until: st.fr.expires_at };
  if (st.y) return { cls: `s${st.stage}`, title: `요화: ${st.stage}단계 ${YOHWA_STAGES[st.stage]}`, text: st.stage < 3 ? '다음 단계까지' : '쓰러지기까지', until: st.y.expires_at };
  return null;
}
export function erRing(val, o = {}) {
  const v = Math.max(0, Math.min(100, Math.round(Number(val || 0))));
  const st = v >= 80 ? ['s3', '붕괴 직전'] : v >= 55 ? ['s2', '위험'] : v >= 30 ? ['s1', '주의'] : ['s0', '안정'];
  const cls = o.cls || '', tag = o.href ? 'a' : 'span', d = o.d;
  const blur = d?.max ? `<g class="nb s${d.stage}">${Array.from({ length: d.max }, (_, i) => `<circle class="${i < d.left ? 'on' : ''}" cx="22" cy="22" r="20.4" pathLength="${d.max * 10}" stroke-dasharray="7.5 ${d.max * 10 - 7.5}" stroke-dashoffset="${-i * 10 - 1.25}"/>`).join('')}</g>` : '';
  const tip = `${o.who ? `${o.who} · ` : ''}침식 ${v} · ${st[1]}${d?.max ? ` · ${d.name} · ${d.strokes}` : ''}`;
  return `<${tag} class="er-ring ${st[0]} ${cls}${blur ? ' has-nb' : ''}" ${o.href ? `href="${o.href}"` : ''} title="${esc(tip)}" aria-label="${esc(tip)}">
    <svg viewBox="${blur ? '0 0 44 44' : '0 0 36 36'}" aria-hidden="true"><g transform="translate(${blur ? 4 : 0} ${blur ? 4 : 0})"><circle class="t" cx="18" cy="18" r="15.9"/><circle class="v" cx="18" cy="18" r="15.9" stroke-dasharray="${v} 100" pathLength="100"/></g>${blur}</svg>${o.num ? `<b class="er-n">${v}</b>` : ''}</${tag}>`;
}
function erosionRing(c, cls = '') {
  return erRing(c?.erosion, { cls, d: domainNow(), href: cls === 'mini' ? '' : '#/char/status' });
}
function vital(label, v, kind) {
  return `<div class="vital ${kind}"><span>${label}</span><b>${Math.round(v || 0)}</b>${bar(v, 100, kind)}</div>`;
}

let arriving = false, lastArriveTry = 0;
let staminaDue = false, statusDue = false, tickedRound = -1, tickedExp = null;
function onTick() {
  if (!root) return;
  const now = Date.now();
  if (staminaDue) { staminaDue = false; if (bumpStamina()) render(); }
  if (statusDue) { statusDue = false; render(); }
  root.querySelectorAll('[data-timer]').forEach(el => {
    const t = Number(el.dataset.timer); if (!t) return;
    const left = t - now, kind = el.dataset.kind;
    if (el.tagName === 'EM') return;
    if (kind === 'travel') el.textContent = left > 0 ? `${fmt.remain(left)} 후 도착` : '도착 처리 중…';
    if (kind === 'busy') el.textContent = left > 0 ? `${fmt.remain(left)} 남음` : '곧 끝납니다';
    if (kind === 'idle') el.textContent = left > 0 ? `${fmt.remain(left)} 남음` : '완료 · 보상 수령 가능';
    if (kind === 'voyage') el.textContent = TRADE.leftText(left);
    if (kind === 'boarding') el.textContent = TRADE.departText(left);
    if (kind === 'exp') el.textContent = left > 0 ? `${fmt.remain(left)} 남음` : '귀환 · 결과 확인 가능';
    if (kind === 'danger') el.textContent = left > 0 ? `목숨이 다하기까지 ${fmt.remain(left)}` : '시간이 다했습니다';
    if (kind === 'status') { el.textContent = left > 0 ? fmt.remain(left) : '끝'; if (left <= 0) statusDue = true; }
    if (kind === 'stshort') { if (stIconTick(el, left)) statusDue = true; }
    if (kind === 'stamina') { el.textContent = left > 0 ? `${fmt.remain(left)} 뒤 +1` : ''; if (left <= 0) staminaDue = true; }
  });
  const c = store.character;
  if (c?.travel_arrives_at && new Date(c.travel_arrives_at).getTime() <= now && !arriving && now - lastArriveTry > 5000) {
    arriving = true; lastArriveTry = now;
    let where = null;
    rpc('world_travel_status').then(s => { if (!s?.in_transit) where = s.location; return refresh({ idle: !!state.idle?.active }); })
      .catch(() => {}).finally(() => { arriving = false; if (where) window.dispatchEvent(new CustomEvent('yahang:arrived', { detail: { location: where } })); });
  }
  const ready = idleReadyAt(state.idle);
  if (ready && ready <= now && !root.dataset.idleReady) { root.dataset.idleReady = '1'; render(); }
  const expEnd = state.exp?.ends_at ? new Date(state.exp.ends_at).getTime() : 0;
  if (expEnd && expEnd <= now && root.dataset.expDone !== String(expEnd)) {
    root.dataset.expDone = String(expEnd);
    render(); emit('expedition', state.exp);
    const seen = `yh-exp-done-${c?.owner_id}-${expEnd}`;
    let shown = false; try { shown = !!localStorage.getItem(seen); localStorage.setItem(seen, '1'); } catch {}
    if (!shown) window.dispatchEvent(new CustomEvent('yh-local-note', { detail: { id: `exp-${expEnd}`, kind: 'expedition_done', title: '원정 귀환',
      content: `${state.exp.place_name || '원정지'}에서 돌아왔습니다. 결과를 받아 보세요.` } }));
  }
  if (!ready) delete root.dataset.idleReady;
  voyageDue(now);
}

async function cancelTravel(btn) {
  if (!(await ask('이동을 취소할까요? 취소하면 3분 동안 다시 출발할 수 없습니다. 출발할 때 낸 운임은 돌려받지 못합니다.', { title: '이동 취소', ok: '취소하기', cancel: '계속 가기', danger: true }))) return;
  await guard(btn, () => act('world_travel_cancel'));
}
async function claimIdle(btn) {
  await guard(btn, async () => {
    const r = await act('world_claim_idle_activity');
    return { content: `${r.message || '보상 수령'} · 경험치 +${xpGot(r.experience)}` };
  });
}

async function openTitleSwap() {
  const m = openModal({ title: '칭호 바꾸기', body: '<div class="t-swap"><p class="muted small">읽는 중…</p></div>' });
  const box = $('.t-swap', m);
  try {
    const snap = await load('world_title_snapshot', undefined, { maxAge: 600000 });
    const list = snap?.titles || [], nm = Object.fromEntries(list.map(t => [t.key, t.name]));
    const ps = (snap?.presets || []).slice().sort((a, b) => a.slot - b.slot);
    box.innerHTML = ps.length ? `<ul class="spot-list">${ps.map(p => {
      const now = presetNow(p, list);
      return `<li><div><b>${esc(p.name || `묶음 ${p.slot}`)}</b><small>${(p.titles || []).filter(k => nm[k]).map(k => esc(nm[k])).join(' · ') || '장착 없음'}</small></div>
        <button class="btn small ${now ? '' : 'primary'}" data-tsw="${p.slot}" ${now ? 'disabled' : ''}>${now ? '쓰는 중' : '바꿔 끼기'}</button></li>`; }).join('')}</ul>`
      : '<p class="muted small">저장한 칭호 묶음이 없습니다. 캐릭터 › 칭호 위의 묶음 칸에 지금 장착한 칭호를 저장해 두세요.</p>';
    box.insertAdjacentHTML('beforeend', '<p class="muted small"><a href="#/char/titles" data-tsw-go>칭호 화면에서 묶음 고치기</a></p>');
    $('[data-tsw-go]', box).onclick = () => closeModal();
    $$('[data-tsw]', box).forEach(b => b.onclick = () => guard(b, async () => { const r = await act('world_title_preset_apply', { p_slot: Number(b.dataset.tsw) }); closeModal(); return r; }));
  } catch (e) { box.innerHTML = `<p class="bad small">${esc(e.message)}</p>`; }
}
