import { yohwaDownNow, erRing } from '../hud.js';
import { jobIcon } from '../jobicon.js';
import { snowfestHere, snowfestTile, snowfestBgm, openSnowfest } from '../snowfest.js';
import { cardName } from './card.js';
import { sealMark } from '../cosmetics.js';
import { deathAt, gmBadge, ask, store, on, act, rpc, nameOf, esc, icon, bar, guard, $, $$, fmt, empty, openModal, closeModal, toast, scrollAfterModal, userScrolledSince, cancelScrollRestore, spOf, hasWeapon } from '../core.js';
import { face } from '../people.js';
import { helpQ, helpLine } from '../tips.js';
import { haveOf, baseOf } from '../hq.js';
import { load, invalidate, chip, danger, loading, errorBox, safeZones, zonesNow, travelCdLeft, foldOpen, rarRow } from './common.js';
import { factionColor } from '../geo.js';
import { PARTY_EXP, AGILE, quietPctOf, SEARCH_GAP, GATHER_GAP, inflMine, MENTOR, FIGHT_KINDS, WHITE_NIGHT, TRADE, FOCUS, FISH_LOOK } from '../rules.js';
import { openItemPick } from './itempick.js';
import { openProject, projectBand, urgentSet } from './project.js';
import { openRegular, regularTiles } from './regular.js';
import { realmTile } from './realmbond.js';
import { bindTips, jobName } from './fightui.js';
import { renderShop, renderMarket, renderStable, renderSmithy, renderStorage, keepScroll, localAct } from './services.js';
import { openExpeditionWindow } from './expedition.js';
import { renderBattle, stopBattle, STYLE, kindJudge } from './battle.js';
import { tileStyle } from '../tileorder.js';
import { setScene } from '../sound.js';
import { envChip } from '../env.js';
import { sceneArt } from '../scenery.js';
import { registerDesigns } from '../housing/avatarsprite.js';
import { checklistHtml, noteRegion } from '../tutorial.js';
import { GAMEDATA } from '../gamedata.js';
import { questBox, fillQuests } from '../quests.js';
import { raidBand, fillRaidBand } from './raid.js';
import { regionIntro } from '../lore.js';
import { USABLE } from './item.js';
import { hit } from '../changes.js';
import { LANTERN } from '../rules.js';
import { HFEAST, ownerless, BEAST, VILLAGE } from '../rules.js';
import { villageArt } from '../village/scene.js';

const THEME_SCENE = { city: '도성', wild: '들과 숲', shrine: '사당', water: '물가', mountain: '산악', desert: '황무지', deep: '지하', sky: '천문' };
const OUTCOME = {
  path: ['route', '길'], spot: ['leaf', '채집터'], clue: ['scroll', '단서'], regional: ['map', '기록'], encounter: ['sword', '조우'],
  cache: ['bag', '보급'], hazard: ['flame', '위험'], omen: ['moon', '징조'], quiet: ['eye', '고요'], gather: ['leaf', '채집'], meisho: ['spark', '명소'],
  combat: ['sword', '토벌'], battle_lost: ['heart', '패배'], battle_fled: ['back', '도주'],
};
const CAT = GAMEDATA.names.gather;
const DEPTH = ['초입', '권역', '구역', '깊은 곳', '가장 깊은 곳'];

let el, off = [], snap = null, timer = null, busy = false, peopleTimer = null, peopleKey = '';
const peopleKeyOf = (r, p) => JSON.stringify([(r || []).map(x => x.owner_id || x.character_name).sort(), (p?.members || []).map(m => [m.owner_id, m.location, !!m.downed, !!m.in_combat, !!m.expedition, m.sailing || '', m.traveling || '', m.arrived || ''])]);
let lastPty = null, noPartySeen = 0, moveT = null, arriveT = null, peopleAt = 0;
function partyRead(maxAge) {
  return load('world_party_overview', undefined, { maxAge }).then(p => { lastPty = p?.party ? p : null; noPartySeen = p?.party ? 0 : Date.now(); planArrive(p); return p; }, () => undefined);
}
function planArrive(p) {
  clearTimeout(arriveT); arriveT = null;
  const me = store.character?.owner_id, ts = (p?.members || []).filter(m => m.owner_id !== me && m.traveling && m.arrives_at).map(m => new Date(m.arrives_at).getTime()).filter(Number.isFinite);
  if (!ts.length || !el?.isConnected) return;
  arriveT = setTimeout(() => { arriveT = null; invalidate('world_party_overview'); invalidate('world_region_roster'); onPartyMove(); }, Math.min(2 ** 31 - 1, Math.max(1500, Math.min(...ts) - Date.now() + 1500)));
}
function onPartyMove(e) {
  if (e?.detail?.k === 'arrive' && Date.now() - peopleAt < 10000) return;
  noPartySeen = 0; clearTimeout(moveT); moveT = setTimeout(movedCheck, 800);
}
function movedCheck() {
  moveT = null;
  if (!el?.isConnected) return;
  if (document.hidden || busy || snap?.battle || document.querySelector('.modal-backdrop')) { moveT = setTimeout(movedCheck, 5000); return; }
  peopleCheck();
}
function patchPeople(roster, pty) {
  const pp = $('.people-panel', el); if (!pp || !snap) return false;
  if (pty !== undefined && !!$('.party-strip', el) !== !!partyHtml(pty, snap)) return false;
  const swap = (node, html) => { const t = document.createElement('template'); t.innerHTML = html.trim(); const nu = t.content.firstElementChild; node.replaceWith(nu); return nu; };
  const roots = [swap(pp, people(roster, snap.corpses))];
  const ps = $('.party-strip', el);
  if (pty !== undefined && ps) roots.push(swap(ps, partyHtml(pty, snap)));
  for (const r of roots) { bindPeople(r); $('#pt-exp', r)?.addEventListener('click', () => openExpeditionWindow()); }
  return true;
}
function bindPeople(r) {
  $$('[data-rescue]', r).forEach(b => b.onclick = () => guard(b, () => act('world_rescue_character', { p_target: b.dataset.rescue })));
  $$('[data-aid]', r).forEach(b => b.onclick = () => openAid(b.dataset.aid, b.dataset.aidName));
  $$('[data-respect]', r).forEach(b => b.onclick = () => guard(b, () => act('world_corpse_respect', { p_corpse_id: b.dataset.respect })));
  $$('[data-loot]', r).forEach(b => b.onclick = async () => { if (await ask('유품을 수습할까요? 다른 조사원이 남긴 물건을 가져갑니다.', { title: '유품 수습', ok: '수습하기' })) guard(b, () => act('world_corpse_loot', { p_corpse_id: b.dataset.loot })); });
}
async function peopleCheck() {
  if (!el?.isConnected || document.hidden || busy || snap?.battle || document.querySelector('.modal-backdrop')) return;
  const skipParty = noPartySeen && Date.now() - noPartySeen < 600000;
  invalidate('world_region_roster'); if (!skipParty) invalidate('world_party_overview');
  try {
    const [r, p] = await Promise.all([load('world_region_roster').catch(() => []), skipParty ? null : partyRead(0)]);
    peopleAt = Date.now();
    if (p === undefined && !skipParty) return;
    const key = peopleKeyOf(r, p);
    if (key === peopleKey) return;
    if (patchPeople(r, skipParty ? undefined : p)) peopleKey = key; else draw();
  } catch {}
}

export async function render(root) {
  if (!store.character) return;
  el = root;
  el.style.overflowAnchor = 'none';
  bindTips(el);
  el.innerHTML = loading();
  off.forEach(f => f());
  off = [on('changed', ({ name }) => {
    if (hit('fieldQuiet', name)) return;
    draw();
  }), on('env', () => { const x = $('.scene .env-slot', el); if (x) x.innerHTML = envChip(); const f = $('.scene .scene-fx', el); if (f) f.outerHTML = sceneFx(snap?.region); }), on('expedition', () => draw())];
  window.addEventListener('yahang:arrived', draw);
  window.addEventListener('yh-party-move', onPartyMove);
  window.addEventListener('yh-party-vit', onPartyVit);
  clearInterval(peopleTimer); peopleKey = ''; peopleTimer = setInterval(peopleCheck, 120000);
  await draw();
}
export function destroy() { off.forEach(f => f()); off = []; window.removeEventListener('yahang:arrived', draw); window.removeEventListener('yh-party-move', onPartyMove); window.removeEventListener('yh-party-vit', onPartyVit); clearTimeout(moveT); clearTimeout(arriveT); moveT = arriveT = null; clearInterval(timer); clearInterval(peopleTimer); stopBattle(); }

let again = false, fishTown = false, fishSpot = null, restSt = null, idleSt = null;
const restAt = k => { const t = restSt?.[k + '_ready_at']; return t ? new Date(t).getTime() : 0; };
function restParts(now = Date.now()) {
  const a = restAt('short') - now, b = restAt('full') - now;
  return [a > 0 ? `잠깐 ${fmt.remain(a)}` : '', b > 0 ? `푹 ${fmt.remain(b)}` : ''].filter(Boolean).map(t => `<span>${esc(t)}</span>`).join('');
}
function restLine(now = Date.now(), short = false) {
  const a = restAt('short') - now, b = restAt('full') - now;
  const p = [a > 0 ? `잠깐 ${fmt.remain(a)}` : '', b > 0 ? `푹 ${fmt.remain(b)}` : ''].filter(Boolean);
  return p.length ? (short ? p.join(' · ') : `다시 쉬기까지 ${p.join(' · ')}`) : '';
}
async function draw() {
  if (!el?.isConnected) return;
  if (busy) { again = true; return; }
  busy = true; again = false;
  try {
    const [s, roster, fish, rest, pty] = await Promise.all([
      load('world_field_snapshot', undefined, { maxAge: 2000 }), load('world_region_roster', undefined, { maxAge: 120000 }).catch(() => []),
      load('world_fish_spot', undefined, { maxAge: 1800000 }).catch(() => null), load('world_rest_status', undefined, { maxAge: 600000 }).catch(() => null),
      partyRead(120000)]);
    snap = s; fishSpot = fish; restSt = rest; idleSt = store.idle?.active ? store.idle : null;
    peopleKey = peopleKeyOf(roster, pty);
    const c = store.character;
    const traveling = c.travel_arrives_at && new Date(c.travel_arrives_at) > new Date();
    const downed = c.downed_at || c.health <= 0;
    setScene({ safe: !!s.region.safe, battle: !!(s.battle && !downed), fest: snowfestBgm(s.region.region_id) });
    if (s.battle && !downed) { drawBattle(pty); return; }
    stopBattle();
    noteRegion(s.region);
    if (!traveling) regionIntro(s.region?.region_id, s.region?.region_name);
    const back = fieldY != null, y = fieldY ?? window.scrollY, t0 = Date.now(); fieldY = null;
    const oldQ = $('#quest-box', el)?.innerHTML, oldR = $('#raid-band', el)?.innerHTML;
    const oldSc = $('.scene', el), oldRide = oldSc && !traveling && oldSc.dataset.rideMid === String(c.mount_id || '') && oldSc.dataset.rideMove !== '1' && oldSc.dataset.rideAt === `${s.region?.region_id}|${store.env?.phase?.key}` ? $('canvas.ride-mount', oldSc) : null;
    const hold = Math.max(el.offsetHeight, back ? fieldH : 0); fieldH = 0;
    if (hold) el.style.minHeight = `${hold}px`;
    el.innerHTML =`${scene(s, traveling, downed)}${store.hud?.domain?.white_night ? `<p class="hint warn wn-band">${icon('mask', 14)}<span>${esc(WHITE_NIGHT.band)}</span></p>` : ''}${checklistHtml()}${raidBand()}${questBox()}${partyHtml(pty, s)}${s.region.safe ? town(s, roster) : field(s, roster, traveling || downed || !!store.expedition || !!idleSt || s.overflow > 0)}`;
    if (oldQ && $('#quest-box', el)) $('#quest-box', el).innerHTML = oldQ;
    if (oldR && $('#raid-band', el)) $('#raid-band', el).innerHTML = oldR;
    const newSc = $('.scene', el); if (oldRide && newSc && !store.expedition) { newSc.append(oldRide); Object.assign(newSc.dataset, { ride: oldSc.dataset.ride || '', rideMid: oldSc.dataset.rideMid, rideMove: '0', rideAt: oldSc.dataset.rideAt }); }
    const keepY = () => { if (userScrolledSince(t0) || $('.bt-wrap', el)) return; if ((y > 0 || back) && el.isConnected) scrollAfterModal(y, true); };
    keepY();
    bind(s);
    attachRide(s, pty, traveling);
    const release = () => { keepY(); requestAnimationFrame(() => { if (el.isConnected) el.style.minHeight = ''; }); };
    Promise.all([fillQuests($('#quest-box', el)), fillRaidBand($('#raid-band', el))]).then(release, release);
    clearInterval(timer); timer = setInterval(tick, 1000); tick();
  } catch (e) { el.style.minHeight = ''; el.innerHTML = errorBox(e.message); }
  finally { busy = false; }
  if (again) return draw();
}

const rideCards = new Map();
const rideWiths = new Map();
const rideWith = trip => { if (!rideWiths.has(trip)) rideWiths.set(trip, rpc('world_ride_with').catch(() => null)); return rideWiths.get(trip); };
function rideLook(id, trip) {
  const k = `${id}|${trip}`;
  if (!rideCards.has(k)) rideCards.set(k, rpc('world_character_card', { p_owner: id }).then(r => { registerDesigns(r?.look_designs); return { look: r?.look, job: r?.job_key }; }).catch(() => null));
  return rideCards.get(k);
}
let rideArgs = null;
window.addEventListener('yh-mount-look', () => { const sc = el && $('.scene', el); if (!sc?.isConnected || !rideArgs) return; $('canvas.ride-mount', sc)?.remove(); attachRide(...rideArgs); });
async function attachRide(s, pty, traveling) {
  rideArgs = [s, pty, traveling];
  const sc = $('.scene', el);
  if (!sc || store.expedition) return;
  const c = store.character;
  try {
    const [R, me, ml] = await Promise.all([import('../mount/ride.js'), load('world_avatar_get', undefined, { maxAge: Infinity, keep: 6 * 3600000 }), c.mount_id ? load('world_mount_looks', undefined, { maxAge: Infinity, keep: 6 * 3600000 }).catch(() => null) : null]);
    const trip = `${c.travel_destination}|${c.travel_arrives_at}`, rw = traveling ? await rideWith(trip) : null;
    const D = GAMEDATA.domains || {}, realm = (D[s.region?.territory_id] || Object.values(D).find(d => d.name === s.region?.territory_name))?.realm || 'main', skin = rw ? rw.skin : (c.mount_id && ml?.[realm]) || c.mount_id;
    const key = `${c.mount_id || ''}|${skin || ''}|${traveling ? c.travel_destination : ''}`;
    if (!sc.isConnected || $('canvas.ride-mount', sc)) return;
    registerDesigns(me?.designs);
    const mine = { look: me?.look, job: me?.job || c.job_key }, looks = [mine];
    if (rw) {
      const room = Math.min(R.seatsOf(rw.mount), R.seatsOf(rw.skin));
      const lead = await rideLook(rw.leader, trip); looks.length = 0; if (lead) looks.push(lead); looks.push(mine);
      for (const m of await Promise.all((rw.with || []).slice(0, Math.max(0, room - looks.length)).map(id => rideLook(id, trip)))) if (m) looks.push(m);
    } else if (traveling && c.mount_id && pty?.party) {
      const dest = nameOf(c.travel_destination), room = Math.min(R.seatsOf(c.mount_id), R.seatsOf(skin)) - 1;
      const mates = (pty.members || []).filter(m => m.owner_id !== c.owner_id && m.traveling && m.traveling === dest).slice(0, Math.max(0, room));
      for (const m of await Promise.all(mates.map(m => rideLook(m.owner_id, `${c.travel_destination}|${c.travel_arrives_at}`)))) if (m) looks.push(m);
    }
    if (!sc.isConnected || $('canvas.ride-mount', sc)) return;
    sc.dataset.ride = key; sc.dataset.rideMid = String(c.mount_id || ''); sc.dataset.rideMove = traveling ? '1' : '0'; sc.dataset.rideAt = `${s.region?.region_id}|${store.env?.phase?.key}`;
    R.mountRide(sc, { mount: skin, looks, moving: !!traveling, phase: store.env?.phase?.key, weather: store.env?.weather?.key, theme: s.region?.theme, territory: s.region?.territory_id });
  } catch {}
}

const pmGauge = (k, label, v, down) => { const n = down ? 0 : Math.max(0, Math.round(Number(v) || 0)); const p = Math.min(100, n); return `<span class="pm-b ${k}${n < 35 ? ' low' : ''}" data-tip="${esc(`${label} ${n}`)}"><i>${esc(label)}</i><span class="pm-t"><span style="width:${p}%"></span><em>${n}</em></span></span>`; };
const pmEr = m => erRing(m.erosion, { cls: 'mini pm-er', num: true, who: m.character_name });
function onPartyVit(e) {
  const v = e?.detail, m = (lastPty?.members || []).find(x => x.owner_id === v?.u);
  if (!m || !el?.isConnected) return;
  m.health = v.hp; m.mental = v.mn; m.erosion = v.er; if (m.sp) m.sp = { ...m.sp, n: v.sp };
  const li = $(`.party-strip li.pm[data-u="${CSS.escape(v.u)}"]`, el); if (!li) return;
  const put = (node, html) => { if (!node) return; const t = document.createElement('template'); t.innerHTML = html.trim(); node.replaceWith(t.content.firstElementChild); };
  put($('.pm-b.hp', li), pmGauge('hp', '체력', m.health, m.downed || v.down));
  put($('.pm-b.mp', li), pmGauge('mp', '정신', m.mental));
  if (m.sp) put($('.pm-b.sp, .pm-b.ki', li), pmGauge(/영력/.test(m.sp.name) ? 'sp' : 'ki', m.sp.name, m.sp.n));
  put($('.pm-er', li), pmEr(m));
}
const mtChip = (m, near) => {
  const r = near && !m.downed ? MENTOR.role(store.character.level || 1, m.level || 1) : '';
  return r ? `<small class="pt-mt" title="${esc(r === 'mentor' ? '같은 곳의 선배와 함께하면 경험치 덤을 받습니다.' : '같은 곳의 새내기를 챙기면 챙김이 쌓입니다.')}">${r === 'mentor' ? '선배 덤' : '챙김'}</small>` : '';
};
function partyHtml(p, s) {
  if (!p?.party || (p.members || []).length < 2) return '';
  const me = store.character.owner_id, here = store.character.location;
  const mates = p.members.filter(m => m.owner_id !== me);
  const c = store.character, mine = p.members.find(m => m.owner_id === me);
  const self = mine && { ...mine, health: c.health ?? mine.health, mental: c.mental ?? mine.mental, erosion: c.erosion ?? mine.erosion, downed: !!c.downed_at, location: here,
    sp: mine.sp || c.spiritual_power != null ? { n: c.spiritual_power ?? mine.sp?.n ?? 0, name: mine.sp?.name || spOf()[0] } : null };
  const isNear = m => m.location === here && !m.traveling && !m.sailing;
  const near = mates.filter(m => isNear(m) && !m.downed).length;
  const state = m => m.downed ? ['down', 'heart', '전투불능', '']
    : m.expedition ? ['exp', 'flame', '원정 중', `${fmt.remain(new Date(m.expedition.ends_at) - Date.now())} 남음`]
    : m.sailing ? ['move', 'route', '항해 중', `${m.sailing}(으)로`]
    : m.traveling ? ['move', 'route', '이동 중', `${m.traveling}(으)로`]
    : m.in_combat ? ['fight', 'sword', '전투 중', ''] : null;
  const row = m => {
    const isMe = m.owner_id === me, st = state(m), nr = isNear(m), place = m.arrived || m.location || '';
    const spk = m.sp ? (/영력/.test(m.sp.name) ? 'sp' : 'ki') : '';
    const where = nr ? '같은 곳' : place;
    const tip = [st ? st[2] : '', st?.[3] || '', where ? `있는 곳: ${where}` : ''].filter(Boolean).join(' · ');
    const chipHtml = st ? `<span class="pm-st ${st[0]}" data-tip="${esc(tip)}">${icon(st[1], 12)}<span>${esc(st[2])}</span>${st[0] === 'exp' ? `<small>${esc(fmt.remain(new Date(m.expedition.ends_at) - Date.now()))}</small>` : st[0] === 'move' ? `<small>→ ${esc(m.sailing || m.traveling)}</small>` : ''}</span>`
      : `<span class="pm-st ${nr ? 'here' : 'far'}" data-tip="${esc(tip)}">${icon('pin', 12)}<span>${esc(where || '알 수 없음')}</span></span>`;
    const save = m.downed && m.location === here && m.owner_id !== me;
    const btn = isMe ? '' : save ? `<button class="btn small pm-btn rescue" data-here="구조" data-rescue="${esc(m.owner_id)}" data-tip="${esc(tip)}">${icon('heart', 12)}<span>구조</span></button>`
      : !m.downed && !m.expedition && nr ? `<button class="btn small pm-btn" data-aid="${esc(m.owner_id)}" data-aid-name="${esc(m.character_name)}" data-tip="${esc(`${m.character_name} 돌보기 — 약·부적·영력 회복약 쓰기`)}" aria-label="돌보기">${icon('potion', 14)}</button>` : '';
    return `<li data-u="${esc(m.owner_id)}" class="pm jb-${esc(m.job_key || '')}${isMe ? ' me' : nr ? ' near' : ' far'}${st ? ` st-${st[0]}` : ''}" style="--fc:${factionColor(m.major_faction_id)}">
      <div class="pm-head"><span class="pm-ji">${jobIcon(m.job_key, 14)}</span><b class="pm-name">${cardName(m.owner_id, m.character_name)}</b>${m.role === 'leader' ? `<span class="pt-lead" title="파티장">${icon('crown', 12)}</span>` : ''}<small class="pm-job">Lv${m.level}<span> ${esc(jobName(m.job_key))}</span></small>${pmEr(m)}${isMe ? (st ? chipHtml : '<span class="pm-st me">나</span>') : save ? '' : chipHtml}${isMe ? '' : mtChip(m, nr)}${btn}</div>
      <div class="pm-bars">${pmGauge('hp', '체력', m.health, m.downed)}${pmGauge('mp', '정신', m.mental ?? 0)}${m.sp ? pmGauge(spk, m.sp.name, m.sp.n) : ''}</div></li>`;
  };
  return `<section class="panel party-strip"><header class="panel-head"><h2>${icon('users', 16)} 파티 · ${p.members.length}명 <i class="help-q" role="img" aria-label="파티 안내" data-tip="${esc(`${near ? `같은 곳의 동료 ${near}명: 받는 피해 −${3 * Math.min(near, 3)}%·회복량 +4%. ` : '같은 곳에 있는 동료가 있으면 받는 피해가 줄고 회복량이 늘어납니다. '}${PARTY_EXP.who}와는 ${PARTY_EXP.fight}. 그리고 ${PARTY_EXP.bonus}.`)}">?</i></h2>
      <div class="btn-row">${!s.region.safe ? `<button class="btn small primary" id="pt-exp" ${store.expedition ? 'disabled' : ''}>${icon('route', 14)}<span>파티 원정</span></button>` : ''}<a class="btn small ghost" href="#/party">동료 화면</a></div></header>
    <div class="panel-body"><ul class="pt-list">${(self ? [self, ...mates] : mates).map(row).join('')}</ul></div></section>`;
}

const AID_SP = ['spirit_tea', 'clear_spirit_pill', 'spirit_qi_pill', 'moonlight_essence', 'heavenly_dew'];
const AID_ITEMS = ['tonic', 'herbal_extract', 'herb', 'rejuv_pill', 'grand_pill', 'medicine_base', 'calm_brew', 'ward_talisman', 'purify_water', ...AID_SP];
function openAid(target, name) {
  const inv = store.character.inventory || {}, medic = store.character.job_key === 'medic';
  const have = haveOf(AID_ITEMS, inv).map(k => [k, USABLE[k] || USABLE[baseOf(k)] || '']);
  const m = openModal({ title: `${name} 돌보기`, body: `<p class="muted small">같은 곳에 있는 동료에게 약·부적·영력 회복약을 씁니다.${medic ? ' 의무관이 쓰면 체력·정신 회복이 1.4배입니다(영력·기력은 그대로).' : ''} 쓰러진 동료는 구조해야 합니다.</p>
    ${have.length ? `<ul class="item-list">${have.map(([k, d]) => `<li class="${rarRow(k)}"><div class="item-main"><b>${esc(nameOf(k))} ×${fmt.num(inv[k])}</b><small>${esc(d)}${medic && !AID_SP.includes(baseOf(k)) ? ' (×1.4)' : ''}</small></div><div class="item-act"><button class="btn small primary" data-here="동료 돌보기" data-aid-use="${esc(k)}">쓰기</button></div></li>`).join('')}</ul>`
      : empty('가방에 동료에게 쓸 약·부적·영력 회복약이 없습니다.')}` });
  $$('[data-aid-use]', m).forEach(b => b.onclick = () => guard(b, async () => { const r = await act('world_party_use_item', { p_target: target, p_item_id: b.dataset.aidUse }); closeModal(); return r; }));
}

let fieldY = null, fieldH = 0;
function drawBattle(pty) {
  if (store.hud?.fight?.kind === 'pfight' && store.hud.fight.id) { window.yahangGo('pfight', store.hud.fight.id); return; }
  const me = store.character.owner_id, here = store.character.location;
  const near = (pty?.party ? pty.members || [] : []).filter(m => m.owner_id !== me && m.location === here && !m.downed && !m.expedition && !m.in_combat && !m.sailing).length;
  const entering = !$('.bt-wrap', el);
  if (fieldY == null && entering) { fieldY = window.scrollY; fieldH = el.offsetHeight; }
  el.style.minHeight = '';
  const onCall = b => guard(b, async () => { const r = await act('world_pfight_call'); if (r?.fight_id) window.yahangGo('pfight', r.fight_id); return r; });
  renderBattle(el, snap, r => { if (!r) invalidate('world_field_snapshot'); draw(); }, { place: `${snap.region.region_name} · ${snap.node.name}`, ...(near ? { call: near, onCall } : {}) });
  if (entering) { cancelScrollRestore(); window.scrollTo(0, 0); requestAnimationFrame(() => { if (el.isConnected && $('.bt-wrap', el)) window.scrollTo(0, 0); }); }
  if (entering && !(store.hud && 'fight' in store.hud)) rpc('world_pfight_mine').then(id => { if (id && el?.isConnected) window.yahangGo('pfight', id); }).catch(() => {});
}

function sceneTint(r) {
  const f = r?.faction_id ?? zonesNow()?.get(r?.region_id)?.control_faction_id;
  return f ? ` style="--sc:${factionColor(f)}"` : '';
}
function sceneFx(r) {
  const e = store.env;
  const w = e?.weather?.key || '', p = e?.phase?.key || '';
  return `<div class="scene-fx" aria-hidden="true" data-w="${esc(w)}" data-p="${esc(p)}" data-t="${esc(r?.theme || '')}">${sceneArt(r?.theme || 'wild', p, w, r?.project?.here, r?.territory_id)}${r?.village && !r.village.hq ? `<span class="vg-field-art">${villageArt(r.village.name, r.village.stage)}</span>` : ''}<i class="fx-veil"></i><i class="fx-a"></i><i class="fx-b"></i><i class="fx-c"></i></div>`;
}
function inflHtml(m) {
  const v = inflMine(m);
  return v ? ` · <span class="infl-mine${v.full ? ' full' : ''}" tabindex="0" data-tip="${esc(v.tip)}">${esc(v.text)}</span>` : '';
}
function scene(s, traveling, downed) {
  const r = s.region, c = store.character, z = zonesNow()?.get(r.region_id);
  if (!zonesNow()) safeZones().catch(() => {});
  return `
    <div class="scene theme-${esc(r.theme || 'wild')} ${r.safe ? 'safe' : ''}"${sceneTint(r)}>
      ${sceneFx(r)}
      <span class="frame-c" aria-hidden="true"><i></i><i></i><i></i><i></i></span>
      <div class="scene-top">
        <p class="eyebrow">${icon('pin', 14)} ${esc(r.territory_name || '')} · <span class="fdot" style="--fc:${factionColor(r.faction_id ?? z?.control_faction_id)}"></span>${esc(r.faction_id ? r.faction_name : ownerless(r.territory_name))}${z?.contested ? ' · <b class="contest">분쟁 중</b>' : ''}${inflHtml(s.infl)}</p>
        <h1>${esc(r.region_name)}</h1>
        <div class="env-slot">${envChip()}</div>
        <div class="chips">${r.safe ? chip('안전지대', 'ok') : danger(r.danger)}${chip(THEME_SCENE[r.theme] || '야외')}${!r.safe ? chip(`답사 ${s.survey?.pct ?? 0}%`, 'accent') : ''}</div>
        ${r.safe ? `<p class="scene-desc">${esc(r.description || '요괴가 들어오지 못하는 곳입니다. 물자를 정리하고 다음 길을 준비하세요.')}</p>` : ''}
      </div>
      ${!r.safe ? `<nav class="crumbs" aria-label="지금 있는 곳">${(s.path || []).map((p, i, a) => i === a.length - 1
          ? `<b>${esc(p.name)}</b>` : `<button data-move="${esc(p.node_id)}">${esc(p.name)}</button>${icon('chevron', 12)}`).join('')}</nav>` : ''}
    </div>
    ${s.overflow > 0 ? `<div class="notice warn">${icon('bag', 18)}<div><b>원정 짐 보따리 · ${fmt.num(s.overflow)}개</b><span>가방에 들어가지 못한 전리품입니다. 챙기거나 버려야 다시 길을 나설 수 있습니다.</span></div><button class="btn small primary" id="ov-open">정리하기</button></div>` : ''}
    ${downed ? (yohwaDownNow(c)
      ? `<div class="notice danger">${icon('mask', 18)}<div><b>요화로 쓰러짐</b><span>목숨은 잃지 않습니다. 구조·회생 부적으로는 일어날 수 없고, 「안전지대 봉인」(24시간 해독)을 골라야 합니다.</span></div><a class="btn small" href="#/char/status">대처하기</a></div>`
      : `<div class="notice danger">${icon('heart', 18)}<div><b>전투불능</b><span>구조를 기다리거나 회생 부적·본부 구조대를 쓰세요. <em data-death></em></span></div><a class="btn small" href="#/char/status">대처하기</a></div>`) : ''}
    ${traveling ? `<div class="notice travel">${icon('route', 18)}<div><b>${esc(nameOf(c.travel_destination) + '(으)로')} 이동 중</b><span>도착하면 그 지역에서 행동할 수 있습니다.</span></div></div>` : ''}
    ${store.expedition ? (new Date(store.expedition.ends_at) <= new Date()
      ? `<div class="notice ok">${icon('check', 18)}<div><b>원정 완료 · ${esc(store.expedition.place_name || '원정지')}</b><span>원정대가 돌아왔습니다. 결과를 받으면 다시 현장에서 행동할 수 있습니다.</span></div><button class="btn small primary" id="exp-open">결과 받기</button></div>`
      : `<div class="notice">${icon('flame', 18)}<div><b>원정 중 · ${esc(store.expedition.place_name || '원정지')}</b><span><em class="exp-left" data-exp-end="${new Date(store.expedition.ends_at).getTime()}">${fmt.remain(new Date(store.expedition.ends_at) - Date.now())} 뒤 귀환</em> · 끝날 때까지 현장 행동을 할 수 없습니다.</span></div><button class="btn small" id="exp-open">원정 보기</button></div>`) : ''}
    ${idleSt ? `<div class="notice">${icon('hourglass', 18)}<div><b>자율 활동 중</b><span>활동이 끝나 보상을 받을 때까지 이동·탐색·전투·채집·낚시·제작·거래·물품 사용·퀘스트 보고를 할 수 없습니다. 장비 바꾸기는 됩니다. 도중에 그만두면 지난 시간만큼만 받습니다.</span></div><a class="btn small" href="#/char/idle">자율 활동 보기</a></div>` : ''}`;
}

const portLine = k => { const p = TRADE.port(k); return `${p.dock} · 시세판·교역${p.shipyard ? '·조선소' : ''}`; };
const ugBoards = s => Object.entries(GAMEDATA.ultimate?.boards || {}).filter(([, b]) => b.region === s.region?.region_id);
const ugReq = () => `Lv${GAMEDATA.ultimate?.level ?? 50} · ${(GAMEDATA.ultimate?.party || [2, 4]).join('~')}명`;
const ugShopTip = b => `${b.token_name}을(를) 꾸미기 물품으로 바꿉니다`;
function town(s, roster) {
  const r = s.region, wk = r.weak || null, pj = r.project?.here;
  const tiles = [
    ['shop', 'shop', r.shop_name || '상점', wk?.shop ? '품목이 적고 비쌈 · 하루에 살 수 있는 개수가 정해짐' : '물자 사고팔기'],
    ['smithy', 'hammer', '대장간', wk?.repair ? '수리비 세 배 · 강화 재료는 월철 주괴·정련 숯만' : '재료 사기 · 강화 · 수리 · 분해'],
    wk?.market ? null : ['market', 'coin', '거래소', '조사원끼리 사고팔기'],
    wk?.storage ? null : ['storage', 'chest', '창고', '어디서나 같은 개인 창고'],
    TRADE.isPort(r.region_id) ? ['port', 'ship', '항구', portLine(r.region_id)] : null,
    ...regularTiles(r.regular),
    r.village?.open && r.village.cur ? ['village', 'home', r.village.hq ? `${r.village.cur.name}의 집` : `${r.village.name} 마을`, VILLAGE.fieldTip(r.village)] : null,
    pj ? ['project', 'hammer', pj.kind !== 'faction' ? '공동 사업' : pj.help ? `${pj.place || ''} 사업 돕기` : '거점 사업', `${pj.name} · ${pj.stage >= 5 ? '다섯 단계 마침' : `${pj.stage + 1}단계 ${pj.pct}%`}`] : null,
    r.has_stable ? ['stable', 'route', '마구간', '탈것 들이기'] : null,
    ['inn', 'moon', r.rest_spot_name || '숙소', restLine() || '쉬며 회복하고 탐색력 채우기'],
    ['idle', 'hourglass', '자율 휴식', '접속하지 않는 동안 쉬어 두기'],
    ['board', 'scroll', '의뢰 게시판', '사건과 상시 의뢰'],
    ['focus', 'eye', FOCUS.name, store.hud?.focus?.l > 0 ? FOCUS.left(store.hud.focus) : '채집·낚시에서 노릴 재료 고르기'],
    ['tourney', 'sword', '비무 방', '야행 비무회 신청·대진표·관람'],
    r.region_id === GAMEDATA.well?.region ? ['well', 'compass', '깊은 우물', `Lv.${GAMEDATA.well.lv} · 도해록 15장 뒤 · 끝없이 내려가는 층`] : null,
    LANTERN.isPort(r.region_id) ? ['lantern', 'lantern', '등불 편지', LANTERN.tile] : null,
    HFEAST.isPort(r.region_id) ? ['hfeast', 'bowl', '나눔 잔칫상', HFEAST.tile] : null,
    realmTile(r.region_id),
    ['faction', 'flag', '세력', store.character?.major_faction_id ? `${nameOf(store.character.major_faction_id)} · 퀘스트·의뢰판·비고` : '대세력 살펴보기·가입'],
    snowfestHere(r.region_id) ? snowfestTile() : null,
    r.region_id === 'hq_yard' ? ['records', 'scroll', '정청 기록고', '첫째 밤의 흔적이 남은 장부'] : null,
    ['depart', 'map', '길 떠나기', '지도에서 목적지 고르기'],
  ].filter(Boolean);
  return `
    ${s.stamina ? townStamina(s.stamina) : ''}
    ${projectBand(r.project)}
    <div class="facilities">${tiles.map(([k, ic, n, d]) => `<button class="facility" data-fac="${k}">${icon(ic, 26)}<b>${esc(n)}</b><small ${k === 'inn' ? 'data-rest-line' : k === 'depart' ? 'data-tcd-home' : ''}>${esc(k === 'depart' && travelCdLeft() > 0 ? `다시 출발까지 ${fmt.remain(travelCdLeft())}` : d)}</small></button>`).join('')}${ugBoards(s).map(([k, b]) => `<a class="facility" href="#/gw/${esc(b.boss)}">${icon('flag', 26)}<b>${esc(b.name)}</b><small>${esc(ugReq())}</small></a><button class="facility" type="button" data-ug-shop="${esc(k)}">${icon('chest', 26)}<b>${esc(b.name)} 교환</b><small>${esc(ugShopTip(b))}</small></button>`).join('')}</div>
    ${(s.spots || []).length ? spotsPanel(s, !!idleSt || !!store.expedition, true) : ''}
    ${fishPanel(!!idleSt || !!store.expedition, true)}
    ${people(roster, s.corpses)}`;
}

function spotsPanel(s, blocked, town) {
  return `<section class="panel">
        <header class="panel-head"><h2>${icon('leaf', 16)}채집터${helpQ('채집은 12초마다 한 번(같은 채집터는 5분 뒤에 다시) 할 수 있고, 한국 시각 하루 처음 10번은 탐색력이 들지 않습니다(그 뒤로는 탐색력 1).', '채집 안내')}${focusChip((s.spots || []).some(p => (p.items || []).includes(store.hud?.focus?.i)))}</h2><span class="muted small">${s.hidden_spots && !town ? `숨은 채집터 ${s.hidden_spots}` : ''}</span></header>
        <div class="panel-body">
          ${(s.spots || []).length ? `<ul class="spots">${s.spots.map(p => `<li data-need-spot="${esc((p.items || []).join(','))}">
              <div><b>${esc(p.name)}${pjTag(s, p.items)}</b><small>${esc(CAT[p.category] || '')} · ${(p.items || []).map(id => `<span data-need-item="${esc(id)}"${id === store.hud?.focus?.i ? ' class="fc-item"' : ''}>${esc(nameOf(id))}</span>`).join(', ')}</small></div>
              <button class="btn small primary" data-gather="${esc(p.spot_id)}" data-ready="${p.ready_at ? new Date(p.ready_at).getTime() : ''}" ${blocked ? 'disabled data-blocked="1"' : ''}>채집</button></li>`).join('')}</ul>`
            : empty(s.hidden_spots ? '이곳의 채집터를 아직 찾지 못했습니다. 탐색해 보세요.' : '이곳에는 채집터가 없습니다.', 'leaf')}
          ${meishoHtml(s.meisho, blocked)}
        </div>
      </section>`;
}

function townStamina(st) {
  return `<section class="panel town-st"><span class="ts-label">${icon('spark', 14)} 탐색력</span>${bar(st.now, st.max, 'st big')}<b>${st.now} / ${st.max}</b>
      <small class="muted" data-st-next="${st.next_at ? new Date(st.next_at).getTime() : ''}">${st.now >= st.max ? '가득' : ''}</small></section>`;
}
function bumpFieldStamina(now) {
  const st = snap?.stamina; if (!st?.next_at) return;
  const t = new Date(st.next_at).getTime(); if (t > now) return;
  st.now = Math.min(st.max, (st.now || 0) + 1);
  st.next_at = st.now >= st.max ? null : new Date(t + (st.per_seconds || 900) * 1000).toISOString();
  $$('.stamina', el).forEach(b => { b.outerHTML = staminaBox(st); });
  $$('.town-st', el).forEach(b => { b.outerHTML = townStamina(st); });
}
function staminaBox(st) {
  return `<div class="stamina">
          <div class="st-top"><span>${icon('spark', 14)} 탐색력</span><b>${st.now} / ${st.max}</b></div>
          <div class="st-pips" style="--n:${st.max}">${Array.from({ length: st.max }, (_, i) => `<i class="${i < st.now ? 'on' : ''}"></i>`).join('')}</div>
          <small class="muted" data-st-next="${st.next_at ? new Date(st.next_at).getTime() : ''}">${st.now >= st.max ? '가득 찼습니다' : ''}</small>
        </div>`;
}

const fightBack = () => { const f = store.hud?.fight, k = f && FIGHT_KINDS[f.kind]; return k ? `<a class="tile danger" href="#/${k.route}/${esc(f.id)}" title="${esc(`${k.label}${f.name ? ` · ${f.name}` : ''}`)}">${icon(f.kind === 'bijang' ? 'chest' : f.kind === 'well' ? 'compass' : 'sword', 22)}<span>${f.kind === 'bijang' ? '비장고로' : f.kind === 'well' ? '우물로' : '싸움으로'}</span></a>` : ''; };
const bjHere = s => (store.hud?.bijang?.maps || []).find(m => m.status === 'open' && m.region_id === s.region?.region_id);
async function digBijang(b, s) {
  const m = bjHere(s); if (!m) return;
  if (!(await ask(`${m.name}을(를) 따라 흙을 팝니다. 비장고를 지키던 파수꾼이 일어나고, 같은 곳의 파티원은 60초 안에 합류할 수 있습니다. 파수꾼을 쓰러뜨리면 함께 선 이 모두 상자를 열고, 숨은 문이 나오면 비장고로 들어갑니다. 첫 싸움에서 지면 비장도는 남습니다.`, { title: '비장도 따라 파기', ok: '파기' }))) return;
  const r = await guard(b, () => act('world_bijang_dig'));
  if (r?.fight_id) window.yahangGo('pfight', r.fight_id);
}
const pjTag = (s, items) => { const u = urgentSet(s.region?.project), hit_ = (items || []).filter(id => u.has(id));
  return hit_.length ? `<span class="q-need-tag pj-tag" title="${esc(`사업에 급히 필요: ${hit_.map(nameOf).join(', ')}`)}">사업</span>` : ''; };
function field(s, roster, blocked) {
  const st = s.stamina || { now: 0, max: 20 }, n = s.node;
  const kids = (s.nodes || []).filter(x => x.parent_id === n.node_id);
  const parent = (s.nodes || []).find(x => x.node_id === n.parent_id);
  const w = s.weapon || {};
  const kinds = [...new Set((s.monsters || []).map(m => m.kind_name).filter(Boolean))];
  const c = store.character;
  const stateWhy = !blocked ? '' : s.overflow > 0 ? '원정 짐 보따리를 먼저 정리하세요' : (c.downed_at || c.health <= 0) ? '전투불능 상태에서는 움직일 수 없습니다'
    : (c.travel_arrives_at && new Date(c.travel_arrives_at) > new Date()) ? '다른 지역으로 이동 중에는 움직일 수 없습니다'
    : store.expedition ? '원정 중에는 움직일 수 없습니다' : '지금은 움직일 수 없습니다';
  const whyNot = k => stateWhy || (c.level < k.min_level ? `Lv.${k.min_level}부터 들어갈 수 있습니다 · 지금 Lv.${c.level} (${k.min_level - c.level}레벨 더 필요)` : '');
  return `
    <div class="field-wrap">
    <div class="field-grid">
      <div class="fg-col fg-a">
      <section class="panel explore-card">
        <div class="ex-top">
        <div class="place">
          <p class="eyebrow">${esc(DEPTH[n.depth] || '')} · 권장 Lv.${n.min_level}+</p>
          <h2>${esc(n.name)}</h2>
          <p class="desc">${esc(n.description || '')}</p>
        </div>
        <div class="ex-tools">${kinds.map(k => kindChip(k, w, c.job_key)).join('')}${quietBtn()}</div>
        </div>
        ${staminaBox(st)}
        <div class="act-tiles">
          <button class="tile primary" id="search"${tileStyle('search')} title="탐색력 1 · 길·채집터·요괴·보급·단서" ${blocked || st.now <= 0 ? 'disabled' : ''}>${icon('search', 22)}<span>탐색</span></button>
          <button class="tile" id="exp-open2"${tileStyle('exp')} title="원정 보내기" ${blocked ? 'disabled' : ''}>${icon('flame', 22)}<span>원정</span></button>
          <button class="tile" id="camp"${tileStyle('camp')} title="야영" ${blocked ? 'disabled' : ''}>${icon('moon', 22)}<span>야영</span><small class="rest-cd" data-rest-line="short">${restParts()}</small></button>
          <button class="tile" id="idle-rest"${tileStyle('idle')} title="자율 휴식: 접속하지 않는 동안 쉬어 체력·정신·영력을 채웁니다">${icon('hourglass', 22)}<span>자율 휴식</span></button>
          ${s.region.region_id === 'gwiheo_core' ? `<a class="tile danger" href="#/gw" title="귀허의 주인 · 「요인록」 4장을 마치고 Lv38부터">${icon('flag', 22)}<span>귀허의 주인</span></a>` : ''}
          ${fightBack()}
          ${TRADE.isPort(s.region.region_id) ? `<a class="tile" href="#/port" title="${esc(portLine(s.region.region_id))}">${icon('ship', 22)}<span>항구</span></a>` : ''}
          ${ugBoards(s).map(([k, b]) => `<a class="tile danger" href="#/gw/${esc(b.boss)}" title="${esc(`${b.name} · ${ugReq()}`)}">${icon('flag', 22)}<span>${esc(b.name)}</span></a><button class="tile" type="button" data-ug-shop="${esc(k)}" title="${esc(ugShopTip(b))}">${icon('chest', 22)}<span>${esc(b.name)} 교환</span></button>`).join('')}
          ${s.region.village?.open && !s.region.safe ? `<a class="tile" href="#/village" title="${esc(VILLAGE.fieldTip(s.region.village))}">${icon('home', 22)}<span>${esc(s.region.village.name || VILLAGE.tile)}</span></a>` : ''}
          ${s.region.beast ? `<a class="tile primary" href="#/beast" title="${esc(BEAST.tileTip(s.region.beast))}">${icon('route', 22)}<span>${esc(BEAST.tile)}</span></a>` : ''}
          ${LANTERN.isPort(s.region.region_id) ? `<button class="tile" type="button" data-fac="lantern" title="${esc(LANTERN.tile)}">${icon('lantern', 22)}<span>등불 편지</span></button>` : ''}
          ${HFEAST.isPort(s.region.region_id) ? `<button class="tile" type="button" data-fac="hfeast" title="${esc(HFEAST.tile)}">${icon('bowl', 22)}<span>잔칫상</span></button>` : ''}
          ${bjHere(s) ? `<button class="tile danger" id="bj-dig" title="${esc(`펼친 ${bjHere(s).name}을(를) 따라 흙을 팝니다 · 탐색력 ${GAMEDATA.bijang?.stamina ?? 1} · 파수꾼과 싸움`)}" ${blocked ? 'disabled' : ''}>${icon('chest', 22)}<span>비장도 따라 파기</span></button>` : ''}
          ${['mukjeok', 'gapgwi', 'baekya', 'dohaesu', 'ttangul', 'cheonhyeong', 'sugyeja'].filter(k => GAMEDATA.boss?.[k]?.region === s.region.region_id).map(k => [k, GAMEDATA.boss[k]]).map(([k, B]) => `<a class="tile danger" href="#/gw/${k}" title="${esc(B.name)} · ${B.story?.lv != null && B.story.lv !== B.lv ? `${esc(B.modes?.story || '이야기판')} Lv${B.story.lv}부터 · ${esc(B.modes?.hard || '깊은 판')} Lv${B.lv}부터` : `Lv${B.lv}부터`}">${icon('flag', 22)}<span>${esc(B.name)}</span></a>`).join('')}
        </div>
        ${!hasWeapon() ? `<p class="hint warn gear-warn">${icon('sword', 14)} <span><b>무기가 없습니다</b> · 맨손으로는 제대로 싸울 수 없습니다. 상점·제작·거래소에서 지금 직업의 무기를 마련해 <a href="#/bag/equip">가방 › 장비</a>에서 끼우세요.</span></p>` : ''}
        ${(s.gear_warn || []).length ? `<p class="hint warn gear-warn">${icon('wrench', 14)} <span><b>닳은 장비</b> · ${s.gear_warn.map(g => `${esc(g.name)}(${g.dur > 0 ? `${g.dur}/${g.max}` : '부서짐'})`).join(', ')} — 부서진 장비는 효과가 없고, 4분의 1 아래면 성능이 20% 떨어집니다. 안전지대 대장간이나 수리 도구로 고치세요.</span></p>` : ''}
        ${s.trail?.expires_at && new Date(s.trail.expires_at) > new Date() ? `<p class="hint good trail-line">${icon('spark', 14)}<span><b>비경이 열려 있습니다</b> · ${esc(fmt.remain(new Date(s.trail.expires_at) - Date.now()))} 남음 · 채집량 +50% · 희귀품·단서 +10%</span></p>` : ''}
        ${!blocked && st.now <= 0 ? `<div class="hint warn st-empty">${icon('flame', 14)}<span>탐색력이 바닥났습니다. 차오르는 동안 <b>원정</b>을 보내 두면 시간을 버리지 않습니다. 원정은 탐색력을 쓰지 않습니다.</span><button class="btn small primary" id="exp-open3">원정 보내기</button></div>` : ''}
        ${s.story_here?.length ? `<p class="hint accent">${icon('scroll', 14)} 이 지역 어딘가에 「${esc(s.story_here[0].chapter)}」의 단서가 있습니다. 탐색을 이어가세요.</p>` : ''}
      </section>

      <details class="panel fold log-card" data-fold="field-log" ${foldOpen('field-log') ? 'open' : ''}>
        <summary class="panel-head"><h2>${icon('scroll', 16)}탐사 기록 <small class="muted">${(s.recent || []).length}</small></h2></summary>
        <div class="panel-body"><ol class="field-log">${(s.recent || []).map(e => { const o = OUTCOME[e.kind] || OUTCOME.quiet; return `<li class="k-${esc(e.kind)}">${icon(o[0], 14)}<span>${esc(e.content)}</span><time>${fmt.time(e.at)}</time></li>`; }).join('') || `<li class="muted">아직 기록이 없습니다. 탐색을 시작하세요.</li>`}</ol></div>
      </details>
      </div>
      <div class="fg-col fg-b">
      <section class="panel">
        <header class="panel-head"><h2>${icon('route', 16)}이어진 길</h2><span class="muted small">${s.hidden_paths ? `찾지 못한 길 ${s.hidden_paths}` : '모두 찾음'}</span></header>
        <div class="panel-body">
          <ul class="paths">
            ${parent ? `<li><button class="path back" data-move="${esc(parent.node_id)}" ${blocked ? 'disabled' : ''}>${icon('back', 16)}<span><b>${esc(parent.name)}</b><small>되돌아가기</small>${stateWhy ? `<small class="path-why">${esc(stateWhy)}</small>` : ''}</span></button></li>` : ''}
            ${kids.map(k => { const why = whyNot(k); return `<li><button class="path ${why ? 'locked' : ''}" data-move="${esc(k.node_id)}" ${why ? 'disabled' : ''}>${icon('chevron', 16)}<span><b>${esc(k.name)}</b><small>${esc(DEPTH[k.level - 1] || '')} · Lv.${k.min_level}+ · 채집터 ${k.spots_found}/${k.spots_total}</small>${why ? `<small class="path-why">${esc(why)}</small>` : ''}</span></button></li>`; }).join('')}
            ${Array.from({ length: s.hidden_paths || 0 }, () => `<li><div class="path unknown">${icon('help', 16)}<span><b>아직 찾지 못한 길</b><small>탐색하면 드러납니다</small></span></div></li>`).join('')}
          </ul>
          ${!kids.length && !s.hidden_paths && !parent ? empty('더 이어진 길이 없습니다.', 'route') : ''}
        </div>
      </section>

      ${spotsPanel(s, blocked)}

      </div>
      ${fishPanel(blocked, false)}
    </div>
    <details class="panel fold fw-map" data-fold="field-map" ${foldOpen('field-map', false) ? 'open' : ''}><summary class="panel-head"><h2>${icon('map', 16)}${esc(s.region.region_name)} 답사 지도 · ${s.survey?.pct ?? 0}%</h2>${(s.meisho?.open || []).length ? `<span class="chip accent t-mz">${icon('spark', 11)}명소 열림 ${s.meisho.open.length}</span>` : ''}</summary>
      <div class="panel-body">${tree(s)}</div></details>
    <details class="panel fold fw-foes" data-fold="field-foes" ${foldOpen('field-foes', false) ? 'open' : ''}><summary class="panel-head"><h2>${icon('eye', 16)}${esc(FOCUS.panel)}</h2>${store.hud?.focus?.l > 0 ? `<span class="muted small fc-sum">${esc(FOCUS.left(store.hud.focus))}</span>` : ''}</summary>
      <div class="panel-body">${focusBox()}<h3 class="sub-h fc-foes">${icon('sword', 14)}<span>출몰 요괴</span></h3><ul class="foe-list">${(s.monsters || []).map(m => m.revealed === false
        ? `<li class="locked"><b>???</b>${m.role === 'guardian' ? chip('우두머리', 'bad') : ''}<small>${esc(m.kind_name || '')} · 답사도 ${m.need}%에 드러납니다</small></li>`
        : `<li><b>${esc(m.name)}</b>${m.role === 'guardian' ? chip('우두머리', 'bad') : ''}<small>${esc(m.type || '')}${m.kind_name ? ` · ${esc(m.kind_name)}` : ''} · Lv.${m.min_level}–${m.max_level}</small></li>`).join('')}</ul>
        ${fishLook()}${loreHtml(s.lore)}</div></details>
    ${people(roster, s.corpses)}
    </div>`;
}

const FISH_HAB = 'yh-fish-hab:', FISH_BAIT = 'yh-fish-bait';
const lsGet = k => { try { return localStorage.getItem(k) || ''; } catch { return ''; } };
const lsSet = (k, v) => { try { localStorage.setItem(k, v); } catch {} };
let fishBlocked = false, fishAt = 0;
const fishReady = f => fishAt > Date.now() ? fishAt : (f.ready_at ? new Date(f.ready_at).getTime() : 0);
function fishGround(f) {
  const gs = f.grounds || [];
  return gs.find(g => g.habitat === lsGet(FISH_HAB + f.region_id)) || gs[0] || f;
}
function fishBait(g) {
  const want = lsGet(FISH_BAIT);
  return (g.baits || []).find(b => b.fish_id === want) ? want : '';
}
function fishPanel(blocked, town) {
  const f = fishSpot; if (!f) return '';
  fishBlocked = blocked; fishTown = town;
  const g = fishGround(f), gs = f.grounds || [], bait = fishBait(g);
  const recent = (f.recent || []).slice(0, 3);
  const named = (g.named || []).map(n => `<li>${icon('spark', 12)}<span>${n.caught ? `<b>${esc(n.name)}</b> · ` : '<b>명어 ???</b> · '}${esc(n.hint || '')}</span></li>`).join('');
  return `<section class="panel fish-panel"><header class="panel-head"><h2>${icon('leaf', 16)}낚시터 · ${esc(g.ground_name)}${focusChip(Array.isArray(g.mine) ? g.mine.includes(store.hud?.focus?.i) : undefined, true)}</h2><a class="btn small ghost" href="#/log/fish" data-fish-focus="${esc(JSON.stringify({ r: nameOf(f.region_id), h: g.habitat, g: g.ground_name }))}">도감 ${g.species_caught ?? f.species_caught}/${g.species_total ?? f.species_total}</a></header>
    <div class="panel-body">
      ${gs.length > 1 ? `<div class="chips fish-grounds">${gs.map(x => `<button class="chip${x.habitat === g.habitat ? ' accent' : ''}" data-fish-hab="${esc(x.habitat)}">${esc(x.ground_name)}</button>`).join('')}</div>` : ''}
      <p class="desc">${esc(g.description || '')}</p>
      ${named ? `<ul class="fish-named">${named}</ul>` : ''}
      ${town ? `<details class="fish-look-fold" data-fold="town-fish" ${foldOpen('town-fish', false) ? 'open' : ''}><summary>${icon('leaf', 12)}${esc(FISH_LOOK.head)}</summary>${fishLook(true)}</details>` : ''}
      ${(g.baits || []).length ? `<label class="fish-bait">미끼 <select id="fish-bait"><option value="">쓰지 않음</option>${g.baits.map(b => `<option value="${esc(b.fish_id)}"${b.fish_id === bait ? ' selected' : ''}>${esc(b.name)} (${b.n})</option>`).join('')}</select><small class="muted">걸면 던질 때마다 한 마리씩 씁니다. 명어는 미끼·시간대·날씨가 모두 맞을 때만 뭅니다.</small></label>` : ''}
      <div class="fish-act">
        <button class="btn primary" id="fish-go" data-ready="${fishReady(f) || ''}" ${blocked || !f.rod ? 'disabled' : ''}>${icon('leaf', 16)}<span>낚시하기</span></button>
        <small class="muted">${f.rod ? `${esc(f.rod_name)} · 탐색력 1 · ${f.gap || 20}초마다` : '낚싯대가 없습니다. 상점에서 사거나 가방 › 제작에서 만들 수 있습니다.'}</small>
      </div>
      ${recent.length ? `<ol class="field-log">${recent.map(r => `<li>${icon('leaf', 14)}<span>${esc(r.text)}</span><time>${fmt.time(r.at)}</time></li>`).join('')}</ol>` : '<p class="muted small">시간대와 날씨에 따라 잘 무는 물고기가 다릅니다. 도감에서 힌트를 확인하세요.</p>'}
    </div></section>`;
}
function fishLook(town) {
  const gs = fishSpot?.grounds || []; if (!gs.length) return '';
  const rows = gs.map(g => { const mine = g.mine || [], left = Math.max(0, (g.species_total || 0) - mine.length);
    return `<li><b>${esc(g.ground_name)}</b><small>${mine.length ? mine.map(id => `<span${id === store.hud?.focus?.i ? ' class="fc-item"' : ''}>${esc(nameOf(id))}</span>`).join(' · ') : esc(FISH_LOOK.none)}${left ? ` · ${esc(FISH_LOOK.left(left))}` : ''}</small></li>`; }).join('');
  return `${town ? '' : `<h3 class="sub-h fc-foes">${icon('leaf', 14)}<span>${esc(FISH_LOOK.head)}</span></h3>`}<ul class="foe-list fish-look">${rows}</ul>`;
}
function focusChip(here, fish) {
  const f = store.hud?.focus; if (!(f?.l > 0)) return '';
  const off = here === false;
  return `<span class="fc-chip${off ? ' off' : ''}" data-tip="${esc(off ? FOCUS.away(f, fish) : `${FOCUS.name} · ${FOCUS.left(f)}`)}">${icon('eye', 12)}<span class="fc-n">${esc(f.n)}</span><b>${off ? '×' : f.l}</b></span>`;
}
function focusBox() {
  const f = store.hud?.focus, on = f?.l > 0, day = f?.dm ?? 3;
  return `<div class="fc-box"><p class="fc-now">${icon('eye', 14)}<span><b>${esc(FOCUS.name)}</b> ${on ? `<b>${esc(f.n)}</b> · <b>${f.l}</b>번 남음` : esc(FOCUS.none)}<small class="muted fc-day">${esc(FOCUS.day(f?.d ?? day, day))}</small></span></p>
    <button class="btn small primary" data-focus-pick>${icon('eye', 14)}<span>${f ? '다른 재료 고르기' : '재료 고르기'}</span></button></div>`;
}
async function pickFocus(b) {
  let v;
  try { v = await guard(b, () => rpc('world_gather_focus_view'), { success: '' }); } catch { return; }
  if (!v) return;
  const r = v.rules || {}, cur = v.cur;
  const rows = (v.list || []).map(x => ({ id: x.id, name: x.name, cat: x.line, rarity: x.grade, off: !x.ok,
    sub: `${FOCUS.cats.find(c => c[0] === x.line)?.[1] || ''} ${x.need}단계 · ${fmt.jeon(x.gil)}${x.ok ? '' : ` · 지금 ${x.rank}단계`}${cur?.i === x.id ? ' · 지금 찍혀 있음' : ''}` }))
    .sort((a, b) => (a.off - b.off) || a.name.localeCompare(b.name, 'ko'));
  openItemPick({ title: `${FOCUS.name} 찍을 재료`, titleHtml: `${esc(FOCUS.name)} 찍을 재료${helpQ(FOCUS.help(r), `${FOCUS.name} 안내`)}`, rows, cats: FOCUS.cats,
    head: `<p class="fc-head">${icon('eye', 14)}<b>${esc(FOCUS.day(v.day_left, r.day))}</b><small class="muted">${esc(FOCUS.grades(r))}</small></p>`,
    empty: '직접 거둔 채집물이나 낚아 본 물고기가 아직 없습니다.',
    onDone: async id => {
      const x = rows.find(y => y.id === id), e = (v.list || []).find(y => y.id === id); if (!x || !e) return;
      const warn = cur ? (cur.i === id ? FOCUS.again(cur) : FOCUS.swap(cur, x.name)) : '';
      if (!(await ask(`${warn ? `${warn} ` : ''}${x.name}에 ${FOCUS.name}을(를) 찍습니다. ${fmt.jeon(e.gil)}이 들고, 오늘 ${v.day_left}번 중 하나를 씁니다.`, { title: FOCUS.name, ok: '찍기', danger: !!warn }))) return;
      await guard(b, () => act('world_gather_focus_set', { p_item: id }));
    } });
}
function bindFish() {
  const box = $('.fish-panel', el); if (!box) return;
  $$('[data-fish-focus]', box).forEach(b => b.addEventListener('click', () => { try { sessionStorage.setItem('yh-fish-focus', b.dataset.fishFocus); } catch {} }));
  $$('[data-fish-hab]', box).forEach(b => b.onclick = () => { lsSet(FISH_HAB + fishSpot.region_id, b.dataset.fishHab); redrawFish(); });
  $('#fish-bait', box)?.addEventListener('change', e => lsSet(FISH_BAIT, e.target.value));
  $('#fish-go', box)?.addEventListener('click', e => doFish(e.currentTarget));
}
function redrawFish() {
  const box = $('.fish-panel', el); if (!box || !fishSpot) return;
  const t = document.createElement('div'); t.innerHTML = fishPanel(fishBlocked, fishTown);
  box.replaceWith(t.firstElementChild); bindFish();
}


function tree(s) {
  const nodes = s.nodes || [], byParent = new Map();
  for (const n of nodes) { const k = n.parent_id || 'root'; (byParent.get(k) || byParent.set(k, []).get(k)).push(n); }
  const left = n => (n.paths_total - n.paths_found) + (n.spots_total - n.spots_found);
  const mzOpen = new Map(); for (const x of s.meisho?.open || []) (mzOpen.get(x.node_id) || mzOpen.set(x.node_id, []).get(x.node_id)).push(x);
  const walk = pid => (byParent.get(pid) || []).map(n => {
    const missing = Math.max(0, n.paths_total - n.paths_found), done = !left(n);
    const mz = mzOpen.get(n.node_id);
    return `<li><button class="${n.here ? 'here' : ''} ${done ? 'done' : ''} ${mz ? 'mz-on' : ''}" data-move="${esc(n.node_id)}"${mz ? ` title="${esc(mz.map(x => `${x.name} 열림 · ${fmt.time(x.close_at)}까지`).join(' / '))}"` : ''}>
        ${icon(done ? 'check' : n.here ? 'pin' : 'chevron', 13)}<span class="t-name">${esc(n.name)}${n.here ? '<em>지금 여기</em>' : ''}${mz ? `<span class="chip accent t-mz">${icon('spark', 11)}명소 열림</span><span hidden data-mz-at="${new Date(mz[0].close_at).getTime()}" data-mz-open="1"></span>` : ''}</span>
        <small>${n.paths_total ? `길 ${n.paths_found}/${n.paths_total}` : '막다른 곳'}${n.spots_total ? ` · 채집터 ${n.spots_found}/${n.spots_total}` : ''}</small></button>
      ${byParent.has(n.node_id) || missing ? `<ul>${walk(n.node_id)}${Array.from({ length: missing }, () => `<li class="t-unknown">${icon('help', 13)}<span>찾지 못한 곳</span><small>${esc(n.name)}에서 탐색</small></li>`).join('')}</ul>` : ''}</li>`;
  }).join('');
  const sv = s.survey || {}, pct = sv.pct ?? 0;
  const steps = [[30, '심부 원정지'], [70, '핵심 원정지'], [100, '완전 답사 · 가방 +1칸']];
  return `<div class="survey-sum">
      <div class="bar"><i style="width:${Math.min(100, pct)}%"></i>${steps.map(([p]) => `<b style="left:${p}%" class="${pct >= p ? 'on' : ''}"></b>`).join('')}</div>
      <p class="small">찾은 장소 <b>${sv.nodes_found ?? 0}/${sv.nodes_total ?? 0}</b> · 찾은 채집터 <b>${sv.spots_found ?? 0}/${sv.spots_total ?? 0}</b> · ${steps.map(([p, t]) => `<span class="${pct >= p ? 'ok' : 'muted'}">${p}% ${t}</span>`).join(' · ')}</p>
    </div>
    <ul class="tree">${walk('root')}</ul>
    ${helpLine(`「길」은 그 장소에서 이어지는 다음 장소, 「채집터」는 그 장소의 채집터입니다(찾은 수/전체). 표시된 곳은 다 찾았고, 「찾지 못한 곳」은 바로 위 장소에서 탐색하면 드러납니다. 이름을 누르면 그곳으로 갑니다.`, '답사 지도 안내')}`;
}

function people(roster, corpses) {
  const list = Array.isArray(roster) ? roster : [];
  const dead = corpses || [];
  return `<section class="panel people-panel"><header class="panel-head"><h2>${icon('users', 16)}여기 있는 이들</h2><a class="btn small ghost" href="#/party">동료</a></header><div class="panel-body">
    ${list.length ? `<ul class="people">${list.map(p => `<li>${face(p.owner_id, p.profile, 34, p.character_name)}<div><b>${cardName(p.owner_id, p.character_name)}${sealMark(p.profile?.seal)}${gmBadge(p.owner_id)}</b><small>Lv.${p.level} · ${esc(nameOf(p.job_key))}${p.away ? ' · 원정 중' : ''}${p.in_combat ? ' · 전투 중' : ''}${p.downed ? ' · 전투불능' : ''}</small></div>
      ${p.downed && !p.is_dead ? `<button class="btn small primary" data-here="구조" data-rescue="${esc(p.owner_id)}">구조</button>` : ''}</li>`).join('')}</ul>` : `<p class="muted small">같은 곳에 다른 조사원이 없습니다.</p>`}
    ${dead.length ? `<h3 class="sub-h">쓰러진 이의 자리</h3><ul class="people">${dead.map(d => `<li><span class="emblem corpse">${icon('flame', 18)}</span><div><b>${esc(d.character_name)}의 시신</b><small>${new Date(d.died_at).toLocaleDateString('ko-KR')} · ${esc(d.death_reason || '')}${d.items_left ? ` · 유품 ${d.items_left}점` : ''}</small></div>
      <div class="btn-row">${d.can_respect ? `<button class="btn small" data-respect="${esc(d.corpse_id)}">명복 빌기</button>` : ''}${d.items_left ? `<button class="btn small" data-here="시신 수습" data-loot="${esc(d.corpse_id)}">유품 수습</button>` : ''}</div></li>`).join('')}</ul>` : ''}
  </div></section>`;
}

const MZ = GAMEDATA.meisho || {};
const mzName = x => x.name || `이름 모를 ${x.kind_name || ''} 명소`;
function meishoHtml(m, blocked) {
  if (!m) return '';
  const next = (m.next || []).length ? `<p class="mz-line mz-next">${icon('eye', 14)}<span><b>명소 향</b> ${m.next.map(x => `${esc(mzName(x))}(${esc(x.region_name)}) ${x.open ? '지금 열려 있음' : `${fmt.when(x.at)}~${fmt.time(x.end)}`}`).join(' · ')}</span></p>` : '';
  const sense = (m.sense || []).length ? `<p class="mz-line mz-sense">${icon('route', 14)}<span><b>명장 나침반</b> ${m.sense.map(x => `${esc(x.node_name)} 쪽에 ${esc(mzName(x))}의 기척 · <span data-mz-at="${new Date(x.close_at).getTime()}" data-mz-open="1"></span>`).join(' · ')}</span></p>` : '';
  const near = m.near ? `<p class="mz-line mz-near">${icon('spark', 14)}<span>이 근처 어딘가 이름난 자리의 기척이 있습니다. 열려 있는 동안 탐색하면 찾을 수 있습니다.</span></p>` : '';
  const row = x => {
    const need = x.rank_need || MZ.rank?.base || 30, at = x.open ? x.close_at : x.next_at;
    const digWhy = !x.open ? '지금은 닫혀 있습니다' : x.dug ? '이번에 열린 동안은 이미 캤습니다' : (x.rank || 1) < need ? `${nameOf(x.line)} 기술 ${need}단계부터 캘 수 있습니다(지금 ${x.rank}단계)` : '';
    return `<li class="mz ${x.open ? 'open' : 'shut'}" data-need-spot="${esc((x.items || []).join(','))}">
      <div><b>${esc(x.name)} ${chip('명소', x.open ? 'accent' : '')}</b>
        <small>${esc(x.kind_name)} · ${(x.items || []).map(id => `<span data-need-item="${esc(id)}">${esc(nameOf(id))}</span>`).join(', ')}</small>
        <small>${esc(nameOf(x.phase))} · ${[x.weather, x.weather2].filter(Boolean).map(w => esc(nameOf(w))).join('·')} 날씨에 한 시간 · <span data-mz-at="${at ? new Date(at).getTime() : ''}" data-mz-open="${x.open ? 1 : 0}"></span></small>${digWhy && x.open ? `<small class="mz-why">${esc(digWhy)}</small>` : ''}</div>
      <div class="btn-row mz-act"><button class="btn small primary" data-mz-dig="${esc(x.id)}" ${blocked || digWhy ? 'disabled data-blocked="1"' : ''} ${digWhy ? `title="${esc(digWhy)}"` : ''}>캐기</button>
        <button class="btn small" data-mz-soil="${esc(x.id)}" data-here="흙 살피기" ${blocked || x.soil_done || !x.open ? 'disabled' : ''} title="${esc(!x.open ? '명소가 열려 있는 동안에만 흙을 살필 수 있습니다' : x.soil_done ? '오늘은 이미 살폈습니다' : '열려 있는 동안 하루 한 번, 흙 속에 묻힌 비장도를 찾아봅니다')}">흙 살피기</button></div></li>`;
  };
  const here = (m.here || []).length ? `<ul class="spots mz-list">${m.here.map(row).join('')}</ul>` : '';
  return next + sense + near + here;
}
function paintMeisho(now) {
  let flip = false;
  $$('[data-mz-at]', el).forEach(x => {
    const t = Number(x.dataset.mzAt), open = x.dataset.mzOpen === '1';
    const txt = !t ? '앞으로 3주 안에는 열리지 않습니다' : t > now ? (open ? `닫히기까지 ${fmt.remain(t - now)}` : `다음 열림 ${fmt.when(t)} (${fmt.remain(t - now)} 뒤)`) : open ? '닫혔습니다' : '열렸습니다';
    if (x.textContent !== txt) x.textContent = txt;
    if (t && t <= now && !x.dataset.mzDone) { x.dataset.mzDone = '1'; flip = true; }
  });
  if (flip) setTimeout(draw, 1500);
}

function bind(s) {
  $('#pt-exp', el)?.addEventListener('click', () => openExpeditionWindow());
  $('[data-focus-pick]', el)?.addEventListener('click', e => { e.preventDefault(); pickFocus(e.currentTarget); });
  $('#search', el)?.addEventListener('click', e => doSearch(e.currentTarget));
  bindQuiet();
  $$('[data-move]', el).forEach(b => b.onclick = () => guard(b, () => act('world_field_move', { p_node_id: b.dataset.move }), { success: '' }));
  $$('[data-gather]', el).forEach(b => b.onclick = () => { if (gatherWait() > 0) return; guard(b, async () => {
    try { const r = await act('world_field_gather', { p_spot_id: b.dataset.gather }); setGatherCd(GATHER_GAP); window.dispatchEvent(new CustomEvent('yh-sfx', { detail: 'gather' })); return r; }
    catch (e) { if (e?.hint === 'rate') setGatherCd(3000); throw e; } }); });
  paintGather(Date.now());
  $$('[data-mz-dig]', el).forEach(b => b.onclick = () => { if (gatherWait() > 0) return toast(`채집은 ${Math.ceil(gatherWait() / 1000)}초 뒤에 할 수 있습니다.`, 'info'); guard(b, async () => {
    try { const r = await act('world_meisho_dig', { p_meisho: b.dataset.mzDig }); setGatherCd(GATHER_GAP); window.dispatchEvent(new CustomEvent('yh-sfx', { detail: 'find' })); showFind(['leaf', '명소'], { outcome: 'spot', content: r.content }); return r; }
    catch (e) { if (e?.hint === 'rate') setGatherCd(3000); throw e; } }, { success: '' }); });
  $$('[data-mz-soil]', el).forEach(b => b.onclick = () => guard(b, async () => {
    const r = await act('world_meisho_soil', { p_meisho: b.dataset.mzSoil });
    window.dispatchEvent(new CustomEvent('yh-sfx', { detail: r.got ? 'find' : 'tick' }));
    if (r.got) showFind(['map', '비장도'], { outcome: 'spot', content: r.content }); else toast(r.content, 'info');
    return r; }, { success: '' }));
  paintMeisho(Date.now());
  bindPeople(el);
  const openExp = () => openExpedition();
  $('#exp-open', el)?.addEventListener('click', openExp); $('#exp-open2', el)?.addEventListener('click', openExp); $('#exp-open3', el)?.addEventListener('click', openExp);
  $('#camp', el)?.addEventListener('click', () => openRest(s.region));
  $('#idle-rest', el)?.addEventListener('click', goIdleRest);
  $('#bj-dig', el)?.addEventListener('click', e => digBijang(e.currentTarget, s));
  el.querySelectorAll('[data-ug-shop]').forEach(b => b.addEventListener('click', () => import('../ultimate.js').then(m => m.openUltimateShop(b.dataset.ugShop))));
  $('#ov-open', el)?.addEventListener('click', async () => (await import('../overflow.js')).openOverflow());
  $$('[data-fac]', el).forEach(b => b.onclick = () => b.dataset.fac === 'focus' ? pickFocus(b) : openFacility(b.dataset.fac, s));
  $$('[data-pj-open]', el).forEach(b => b.onclick = () => openProject(b.dataset.pjOpen));
  bindFish();
}

const QUIET_KEY = 'yh-quiet-search';
const quietOn = () => { try { return localStorage.getItem(QUIET_KEY) === '1'; } catch { return false; } };
const quietPct = () => quietPctOf(store.character);
const quietTip = () => `조용히 살피기 · ${quietOn() ? '켜짐' : '꺼짐'}\n요괴 조우 −${quietPct()}% · 꾸러미 −${Math.floor(quietPct() / 2)}% (기민, 최대 ${AGILE.quietCap}%)\n누르면 ${quietOn() ? '끕니다' : '켭니다'}`;
const quietBtn = () => `<button type="button" class="ex-quiet${quietOn() ? ' on' : ''}" id="quiet-mode" aria-pressed="${quietOn()}" aria-label="조용히 살피기" data-tip="${esc(quietTip())}">${icon('eye', 15)}</button>`;
function bindQuiet() {
  $('#quiet-mode', el)?.addEventListener('click', e => { const on = !quietOn(); try { localStorage.setItem(QUIET_KEY, on ? '1' : '0'); } catch {} e.currentTarget.outerHTML = quietBtn(); toast(on ? `조용히 살피기를 켰습니다 · 요괴 조우 −${quietPct()}%` : '조용히 살피기를 껐습니다', 'info'); bindQuiet(); });
}
function kindChip(k, w, job) {
  const j = kindJudge(k, w.type, job);
  return `<button type="button" class="ex-kind ${j.cls}" data-tip="${esc(`이 지역 요괴 갈래 · ${k} — ${j.cls === 'kg-good' ? '유리' : j.cls ? '불리' : '보통'}\n${w.name || '맨손'} · ${j.tip}`)}">${esc(k)}${j.mark}</button>`;
}
async function doSearch(btn) {
  if (btn.dataset.busy === '1') return;
  const hp = Number(store.character?.health ?? 100);
  if (hp < 35 && !(await ask(`체력이 ${hp}입니다. 탐색하다 요괴를 만나면 쓰러질 수 있습니다. 쉬거나 회복약을 먼저 쓰는 것이 좋습니다.`, { title: '체력이 낮습니다', ok: '그래도 탐색', cancel: '그만두기' }))) return;
  if (Date.now() < searchAt) return;
  btn.dataset.busy = '1'; btn.disabled = true; btn.classList.add('searching');
  window.dispatchEvent(new CustomEvent('yh-sfx', { detail: 'search' }));
  const t0 = Date.now(); let hold = SEARCH_GAP;
  try {
    const r = await act(quietOn() ? 'world_field_search_quiet' : 'world_field_search');
    const o = OUTCOME[r.outcome] || OUTCOME.quiet;
    window.dispatchEvent(new CustomEvent('yh-sfx', { detail: r.outcome === 'encounter' ? 'encounter' : r.outcome === 'hazard' ? 'hurt' : ['path', 'spot', 'meisho', 'clue', 'cache', 'regional'].includes(r.outcome) ? 'find' : 'tick' }));
    if (r.outcome === 'encounter') toast(r.content, 'warn');
    else showFind(o, r);
  } catch (e) { if (e?.hint === 'rate') hold = SEARCH_GAP + 500; else { const { friendlyError } = await import('../core.js'); toast(friendlyError(e), 'error'); } }
  finally {
    searchAt = t0 + hold; btn.classList.remove('searching');
    setTimeout(() => { btn.dataset.busy = ''; if (btn.isConnected) btn.disabled = false; }, Math.max(0, searchAt - Date.now()));
  }
}
let searchAt = 0;
async function doFish(btn) {
  if (btn.dataset.busy === '1' || Number(btn.dataset.ready) > Date.now()) return;
  btn.dataset.busy = '1'; btn.disabled = true;
  window.dispatchEvent(new CustomEvent('yh-sfx', { detail: 'gather' }));
  try {
    const g = fishSpot ? fishGround(fishSpot) : null;
    const r = await act('world_fish_at', { p_habitat: g?.habitat || null, p_bait: g ? fishBait(g) || null : null });
    fishAt = Date.now() + (fishSpot?.gap || 20) * 1000;
    [...$$('#fish-go', el), btn].forEach(b => { b.dataset.ready = String(fishAt); });
    if (r.caught) { window.dispatchEvent(new CustomEvent('yh-sfx', { detail: ['rare', 'epic', 'legendary'].includes(r.rarity) || r.first ? 'find' : 'tick' })); showFind(['leaf', r.first ? '새 어종' : '낚시'], { outcome: r.first ? 'spot' : 'gather', content: r.content }); }
    else toast(r.content, 'info');
  } catch (e) { const { friendlyError } = await import('../core.js'); toast(friendlyError(e), 'error'); }
  finally { btn.dataset.busy = ''; if (btn.isConnected) btn.disabled = false; }
}
function showFind([ic, label], r) {
  const n = document.createElement('div');
  n.className = `find-pop k-${r.outcome}`;
  n.innerHTML = `${icon(ic, 22)}<div><b>${esc(label)}</b><span>${esc(r.content)}</span></div>`;
  document.body.append(n);
  setTimeout(() => n.classList.add('out'), 2600); setTimeout(() => n.remove(), 3100);
}

const GATHER_KEY = 'yh-gather-cd';
let gatherCd = 0;
try { gatherCd = Number(localStorage.getItem(GATHER_KEY)) || 0; } catch {}
function setGatherCd(ms) { gatherCd = Date.now() + ms; try { localStorage.setItem(GATHER_KEY, String(gatherCd)); } catch {} paintGather(Date.now()); }
const gatherWait = () => Math.max(0, gatherCd - Date.now());
function paintGather(now) {
  $$('[data-gather]', el).forEach(b => {
    if (b.dataset.blocked === '1' || b.dataset.busy === '1') return;
    const own = Number(b.dataset.ready) || 0, t = Math.max(own, gatherCd);
    if (t > now) { b.disabled = true; const txt = t === own ? fmt.remain(t - now) : `${Math.ceil((t - now) / 1000)}초`; if (b.textContent !== txt) b.textContent = txt; }
    else { if (own) b.dataset.ready = ''; if (b.disabled || b.textContent !== '채집') { b.disabled = false; b.textContent = '채집'; } }
  });
}

function tick() {
  if (!el?.isConnected) return clearInterval(timer);
  const now = Date.now();
  $$('[data-st-next]', el).forEach(s => { const t = Number(s.dataset.stNext); if (t) s.textContent = t > now ? `${fmt.remain(t - now)} 뒤 1 회복` : '곧 회복'; if (t && t <= now) { s.dataset.stNext = ''; bumpFieldStamina(now); } });
  $$('#fish-go', el).forEach(b => { const t = Number(b.dataset.ready); if (!t || b.dataset.busy === '1') return; if (t > now) { b.disabled = true; b.querySelector('span').textContent = fmt.remain(t - now); } else { b.dataset.ready = ''; b.disabled = false; b.querySelector('span').textContent = '낚시하기'; } });
  paintGather(now);
  paintMeisho(now);
  const line = restLine(now);
  $$('[data-rest-line]', el).forEach(x => { const fac = x.closest('.facility'); if (x.dataset.restLine === 'short') { const h = restParts(now); if (x.innerHTML !== h) x.innerHTML = h; } else x.textContent = line || (fac ? '쉬며 회복하고 탐색력 채우기' : ''); });
  $$('.modal [data-rest]').forEach(b => { const t = restAt(b.dataset.rest), sm = b.querySelector('[data-rest-cd]'); if (!sm) return;
    if (t > now) { b.disabled = true; sm.textContent = `다시 쉬기까지 ${fmt.remain(t - now)}`; } else if (sm.textContent) { b.disabled = false; sm.textContent = ''; } });
  const c = store.character;
  $$('[data-tcd-home]', el).forEach(s => { const left = travelCdLeft(now); const t = left > 0 ? `다시 출발까지 ${fmt.remain(left)}` : '지도에서 목적지 고르기'; if (s.textContent !== t) s.textContent = t; });
  $$('[data-exp-end]', el).forEach(s => { const t = Number(s.dataset.expEnd); if (!t) return; if (t > now) s.textContent = `${fmt.remain(t - now)} 뒤 귀환`; else { s.dataset.expEnd = ''; s.textContent = '돌아오는 중…'; setTimeout(draw, 1500); } });
  $$('[data-death]', el).forEach(s => { const t = deathAt(c); s.textContent = t ? `목숨이 다하기까지 ${fmt.remain(t - now)}` : ''; });
}

function goIdleRest() { try { sessionStorage.setItem('yh-idle-focus', 'rest'); } catch {} window.yahangGo('char', 'idle'); }
function openFacility(k, s) {
  if (k === 'depart') return window.yahangGo('map');
  if (k === 'board') return window.yahangGo('log', 'commission');
  if (k === 'faction') return window.yahangGo('char', 'faction');
  if (k === 'tourney') return window.yahangGo('tourney');
  if (k === 'well') return window.yahangGo('well');
  if (k === 'snowfest') return openSnowfest();
  if (k === 'port') return window.yahangGo('port');
  if (k === 'records') return import('./legacy.js').then(x => x.openLegacyRecords());
  if (k === 'inn') return openRest(s.region);
  if (k === 'idle') return goIdleRest();
  if (k === 'lantern') return import('../lantern.js').then(x => x.openLantern());
  if (k === 'hfeast') return import('../hfeast.js').then(x => x.openHarborFeast());
  if (k === 'realm') return import('./realmbond.js').then(x => x.openRealmBond(null));
  if (k === 'village') { location.hash = '#/village'; return; }
  if (k === 'project') return openProject(s.region.project?.here?.key || null);
  if (k.startsWith('regular')) return openRegular(k.split(':')[1] || s.region.regular?.npc || null);
  const title = { shop: s.region.shop_name || '상점', smithy: '대장간', market: '거래소', stable: '마구간', storage: '창고' }[k];
  const m = openModal({ title, wide: true, body: '<div class="fac-body"></div>' });
  const box = $('.fac-body', m);
  const fill = () => (k === 'market' ? renderMarket : k === 'stable' ? renderStable : k === 'smithy' ? renderSmithy : k === 'storage' ? renderStorage : renderShop)(box);
  fill();
  const offc = on('changed', ({ name } = {}) => { if (!box.isConnected) return offc(); if (!hit('invQuiet', name) && !localAct(name)) keepScroll(box, fill); });
}

function restGain(r, full) {
  const half = v => r.safe ? v : Math.floor(v * 2 / 3);
  const q = r.rest_quality ?? 1;
  return { hp: half((full ? 65 : 25) + q * 5), mn: half(full ? 50 : 20), sp: half(full ? 50 : 27), er: half(full ? 18 : 6) };
}
const gainText = g => `체력 +${g.hp} · 정신 +${g.mn} · ${spOf()[0]} +${g.sp} · 침식 -${g.er}`;

function openRest(r) {
  const safe = r.safe;
  const m = openModal({ title: safe ? (r.rest_spot_name || '숙소') : '야영', body: `
    <p class="desc">${safe ? '안전한 곳에서 쉬면 체력·정신·영력이 회복되고 흉한 상태가 풀립니다. 푹 쉬면 탐색력이 가득 찹니다.' : '바깥에서 야영합니다. 회복은 적고, 쉬는 동안 습격받을 수 있습니다.'}</p>
    <div class="action-grid two">
      <button class="btn" data-rest="short"><span>잠깐 쉬기</span><small>${gainText(restGain(r, false))}</small><small>${fmt.jeon(r.rest_fee || 0)} · 탐색력 +3 · 10분마다</small><small class="rest-cd" data-rest-cd></small></button>
      <button class="btn primary" data-rest="full"><span>푹 쉬기</span><small>${gainText(restGain(r, true))}</small><small>${fmt.jeon((r.rest_fee || 0) * 2)} · ${safe ? '탐색력 가득' : '탐색력 +6'} · 30분마다</small><small class="rest-cd" data-rest-cd></small></button>
    </div>
    ${helpLine(`이미 가득 찬 수치는 그만큼 덜 오릅니다. 회복량 보정(침식·날씨·소속 등)에 따라 실제 회복은 달라질 수 있습니다. 쉬고 나면 실제로 오른 만큼을 알려 드립니다. 같은 방식의 휴식은 잠깐 쉬기 10분, 푹 쉬기 30분이 지나야 다시 할 수 있습니다.`, '쉬기 안내')}` });
  tick();
  $$('[data-rest]', m).forEach(b => b.onclick = () => guard(b, async () => { const out = await act('world_field_rest', { p_style: b.dataset.rest }); closeModal(); return out; }));
}

const openExpedition = () => openExpeditionWindow();

function loreHtml(l) {
  if (!l) return '';
  const row = (label, need, list) => `<li class="${list ? '' : 'locked'}"><b>${label}</b>${list ? `<small>${list.map(k => esc(nameOf(k))).join(', ') || '없음'}</small>` : `<small>답사도 ${need}%에 드러납니다</small>`}</li>`;
  return `<h3 class="sub-h">이 지역에서 얻는 것 <small class="muted">답사도 ${l.pct ?? 0}%</small></h3><ul class="foe-list">
    ${row('채집 재료', 30, l.gather)}${row('요괴 전리품', 70, l.drops)}${row('희귀품', 100, l.rare)}</ul>
    <p class="muted small">원정과 탐색으로 답사도를 올리면 출몰 요괴와 얻는 것이 차례로 드러납니다. 이미 만난 요괴는 바로 보입니다.</p>`;
}
