import { rpc, act, store, emit, esc, icon, $, $$, toast, ask, openLayer, fmt, nameOf, GRADES } from '../core.js';
import { load, loading, errorBox, catalogList, rarRow, foldOpen } from './common.js';
import { openStorage, openMarket } from './services.js';
import { bgroup, bclear } from '../rtb.js';
import { helpQ } from '../tips.js';
import { BEAST } from '../rules.js';
import { GAMEDATA } from '../gamedata.js';
import { beastChatOn } from '../chat.js';
import { openItemPick, pickRows, listFilterHtml, bindListFilter } from './itempick.js';
import { registerDesigns } from '../housing/avatarsprite.js';
import { PETS, petImage } from '../housing/petsprite.js';
import { loadBeast, paintShelter, paintLie, LIE, placeFolks, iso, CROP, paintHot, hotAt, hotWarm, hotTop, paintSteam, kidsInit, kidsTick, paintKids, walkSync, walkTick } from '../housing/shelter.js';

const PH = { dawn: 'dawn', noon: 'day', dusk: 'dusk', night: 'night' };
const WX = { clear: 'clear', cloudy: 'cloudy', rain: 'rain', drizzle: 'drizzle', fog: 'fog', snow: 'snow', wind: 'wind', bloodmist: 'blood' };
const FX_OF = k => (k === 'sing' || k === 'solo' || k === 'dance') ? 'note' : (['hug', 'hand', 'pat', 'comfort', 'praise', 'thanks', 'sorry', 'shy'].includes(k) ? 'heart' : k === 'yawn' ? 'zz' : 'star');

let paintT = null, paintAt = 0, leftHere = false;
let el = null, snap = null, cv = null, spots = [], fx = [], round = 0, reloadT = null, fxT = null, busy = false, target = null;

export async function render(root) {
  el = root; snap = null; fx = []; target = null; leftHere = false;
  el.innerHTML = head() + loading();
  el.addEventListener('click', onClick);
  document.addEventListener('visibilitychange', onVis);
  window.addEventListener('yh-beast-act', onRelay); window.addEventListener('yh-market-sold', onSold); window.addEventListener('yh-beast-say', onSay); window.addEventListener('yh-beast-in', onIn);
  const img = loadBeast().catch(() => {});
  await reload(img);
}
const onVis = () => { if (!el) return; if (document.hidden) { bclear('beast'); round = 0; } else reload(); };
const onRelay = e => { if (el && beastChatOn()) onAct(e.detail || {}); };
const onSold = e => { if (el && snap?.open && e.detail?.stall) soonReload(1200); };
const onSay = e => { if (el) sayBubble(e.detail?.who, e.detail?.content); };
const onIn = () => { if (el) { round = 0; listen(); } };
function listen() {
  if (!snap?.open || beastChatOn()) { bclear('beast'); return; }
  if (snap.round !== round) { round = snap.round; bgroup('beast', [`beast:${round}`], 'act', onAct, l => { if (l) soonReload(500); }, () => { bclear('beast'); round = 0; return true; }); }
}
export function destroy() { window.removeEventListener('yh-beast-act', onRelay); window.removeEventListener('yh-market-sold', onSold); window.removeEventListener('yh-beast-say', onSay); window.removeEventListener('yh-beast-in', onIn); document.removeEventListener('visibilitychange', onVis); bclear('beast'); clearTimeout(paintT); paintT = null; round = 0; clearTimeout(reloadT); clearTimeout(fxT); clearTimeout(kidT); kidT = null; kids = []; walkers.clear(); warmed = false; el = null; cv = null; }

const head = (sub = '', more = '', act = '') => `<div class="view-head"><div><p class="eyebrow">${icon('map', 14)} 큰 짐승${sub ? ` · ${esc(sub)}` : ''}</p><h1 class="bs-title">등 위 쉼터${helpQ([BEAST.tip(snap?.rules), more].filter(Boolean).join(' '), '쉼터 안내')}</h1></div>${act ? `<div class="head-actions">${act}</div>` : ''}</div>`;

async function reload(img) {
  reloadT = null;
  if (!el || (document.hidden && snap)) return;
  try { const v = rpc('world_beast_view'); if (img) await img; snap = await v; }
  catch (e) { if (el) el.innerHTML = head() + errorBox(e.message); return; }
  if (!el) return;
  registerDesigns(snap.folks?.designs || {});
  if (snap.open && snap.here && !snap.me?.inside && !leftHere && !busy) return enter();
  draw();
  listen();
  if (snap?.open && !reloadT) reloadT = setTimeout(reload, 60000);
}
async function enter() {
  busy = true;
  let v = null;
  try { v = await rpc('world_beast_act', { p_act: 'enter', p_arg: {} }); emit('beastIn', snap.round); } catch (e) { leftHere = true; toast(e.message, 'error'); } finally { busy = false; }
  if (!el) return;
  if (v?.me && 'open' in v) { snap = v; registerDesigns(snap.folks?.designs || {}); draw(); listen(); if (!reloadT) reloadT = setTimeout(reload, 60000); return; }
  return reload();
}
const soonReload = (ms = 2500) => { clearTimeout(reloadT); reloadT = setTimeout(reload, ms); };

function onAct(p) {
  if (!snap?.open) return;
  const list = snap.folks?.list || [];
  if (p.k === 'chat') { if (p.m && p.m.who !== store.user?.id) sayBubble(p.m.who, p.m.content); return; }
  if (p.k === 'leave') { if (list.some(f => f.id === p.who)) soonReload(); return; }
  if (p.k === 'stall') { if (p.who !== store.user?.id) soonReload(1200); return; }
  if (p.k === 'seat') { if (!list.some(f => f.id === p.who)) return soonReload(); snap.seats[p.who] = p.seat; paint(); return; }
  if (p.k === 'emote') {
    const s = spots.find(x => x.f.id === p.who); if (!s || (s.f.me && !p.to)) return;
    fx.push({ key: FX_OF(p.key), x: s.x, y: s.y, until: Date.now() + 2400 });
    const t = p.to && spots.find(x => x.f.id === p.to); if (t) fx.push({ key: FX_OF(p.key), x: t.x, y: t.y, until: Date.now() + 2400 });
    if (!p.quiet) bubble(s, BEAST.emoteSay(p.key, snap.rules?.emotes?.[p.key]?.name, s.f.name, t?.f.name), 'emo');
    paint();
  }
}

function emoteList(to) {
  const r = snap.rules || {}, ord = r.emote_order || [], rank = k => { const i = ord.indexOf(k); return i < 0 ? ord.length : i; };
  return Object.entries(r.emotes || {}).filter(([, e]) => !!e.to === to).sort(([a], [b]) => rank(a) - rank(b));
}
function openEmotePop(id) {
  const f = (snap.folks?.list || []).find(x => x.id === id && !x.me); if (!f) return;
  target = id; paint();
  const sel = $('[data-bs-to]', el); if (sel) sel.value = id;
  const on = snap.here && snap.me?.seat;
  const lay = openLayer({ title: BEAST.toTitle(f.name), body: `<div class="bs-pop">${on ? '' : `<p class="muted small">${esc(BEAST.toNeedSeat)}</p>`}<div class="chips bs-to-chips">${emoteList(false).concat(emoteList(true)).map(([k, e]) => `<button class="chip" data-bs-toem="${k}" ${on ? '' : 'disabled'}>${esc(e.name)}</button>`).join('')}</div></div>` });
  lay.addEventListener('click', ev => {
    const b = ev.target.closest('[data-bs-toem]'); if (!b) return;
    const k = b.dataset.bsToem; lay.close();
    doAct('emote', { key: k, to: id }, () => { const s = spots.find(x => x.f.me); if (s) fx.push({ key: FX_OF(k), x: s.x, y: s.y, until: Date.now() + 2400 }); });
  });
}
function folkAt(px, py, r = 1) {
  let best = null, bd = 1e9; const hw = Math.max(14, 20 * r), dn = Math.max(6, 12 * r);
  for (const s of spots) { if (s.f.me) continue; const [x, y] = iso(s.x + .5, s.y + .5); if (px < x - hw || px > x + hw || py < y - 46 || py > y + dn) continue; const d = Math.abs(px - x) + Math.abs(py - (y - 20)); if (d < bd) { bd = d; best = s; } }
  return best?.f.id || null;
}

function seatOf(f) { return snap.seats?.[f.id] || 'walk'; }

function pinsUp() {
  for (const b of $$('.bs-hot', el)) { const k = b.dataset.bsHot, [gx, gy] = HOTS[k] || [], [x] = iso(gx, gy), t = hotTop(k, x); if (t) { b.style.left = (t[0] / CROP.w * 100).toFixed(2) + '%'; b.style.top = ((t[1] - 2) / CROP.h * 100).toFixed(2) + '%'; } b.classList.add('up'); }
}
let kids = [], kidT = null, kidEnv = null, warmed = false; const walkers = new Map();
function kidsGo(phase, wx) {
  kids = kidsInit(snap.kinder || [], kids); kidEnv = [phase, wx];
  if (!warmed) { warmed = true; setTimeout(() => { try { hotWarm(); pinsUp(); } catch {} }, 300); } else pinsUp();
  const busyNow = () => kids.length || spots.some(x => x.wander);
  const kc = cv?.parentNode?.querySelector('.bs-kid'); if (kc && !busyNow()) kc.getContext('2d').clearRect(0, 0, kc.width, kc.height);
  if (kidT || !busyNow()) return;
  let n = 0;
  const tick = () => {
    const kc = cv?.parentNode?.querySelector('.bs-kid');
    if (!kc || !kc.isConnected || !busyNow()) { kidT = null; return; }
    if (!document.hidden) try { kidsTick(kids); const moved = walkTick(spots, walkers); paintKids(kc.getContext('2d'), kidEnv[0], kidEnv[1], kids, spots.filter(x => x.wander)); if (moved && ++n % 3 === 0) paintTags(); } catch (e) { console.error(e); kidT = null; return; }
    kidT = setTimeout(tick, 110);
  };
  tick();
}
let steamT = null, steamEnv = null;
function steamGo(phase, wx) {
  steamEnv = [phase, wx]; if (steamT) return;
  const tick = () => {
    const sc = cv?.parentNode?.querySelector('.bs-steam');
    if (!sc || !sc.isConnected) { steamT = null; return; }
    if (!document.hidden) try { paintSteam(sc.getContext('2d'), steamEnv[0], steamEnv[1], performance.now()); } catch (e) { console.error(e); steamT = null; return; }
    steamT = setTimeout(tick, 100);
  };
  tick();
}
function paint() {
  if (!cv || !snap?.open) return;
  const wait = paintAt + 1200 - Date.now();
  if (wait > 0) { if (!paintT) paintT = setTimeout(() => { paintT = null; paint(); }, wait); return; }
  paintAt = Date.now();
  fx = fx.filter(e => e.until > Date.now()).slice(-8);
  spots = walkSync(placeFolks(snap.folks?.list || [], seatOf), walkers);
  const phase = PH[store.env?.phase?.key] || 'dusk', wx = WX[store.env?.weather?.key] || 'clear';
  steamGo(phase, wx); kidsGo(phase, wx);
  try { paintShelter(cv.getContext('2d'), phase, wx, { folks: spots.filter(x => !x.wander), pets: [], fx, land: snap.land }); const lc = cv.parentNode?.querySelector('.bs-lie'); if (lc) paintLie(lc.getContext('2d'), phase, wx, spots); } catch (e) { console.error(e); }
  paintTags();
  clearTimeout(fxT); if (fx.length) fxT = setTimeout(paint, Math.max(200, Math.min(...fx.map(e => e.until)) - Date.now()));
}

function sayBubble(who, text) { const s = spots.find(x => x.f.id === who || (who === store.user?.id && x.f.me)); if (s && text) bubble(s, text.length > 40 ? text.slice(0, 39) + '…' : text, 'say'); }
function paintTags() {
  const tags = $('.bs-tags', el); if (!tags) return;
  tags.innerHTML = spots.filter(s => s.f.me || s.f.id === target).map(s => { const [x, y] = iso(s.x + .5, s.y + .5); return `<span class="scene-nm${s.f.me ? ' me' : ' cp'}" style="left:${(x / CROP.w * 100).toFixed(2)}%;top:${((y - 32) / CROP.h * 100).toFixed(2)}%">${s.f.me ? '나' : esc(s.f.name)}</span>`; }).join('') + bubsHtml();
  fitBubs(tags);
}
function fitBubs(tags) {
  const sc = tags.closest('.bs-scene'); if (!sc) return; const R = sc.getBoundingClientRect();
  for (const b of tags.querySelectorAll('.bs-bub')) {
    b.style.removeProperty('--dx'); b.style.removeProperty('--dy');
    const r = b.getBoundingClientRect(), k = r.width / (b.offsetWidth || 1) || 1;
    const dx = r.left < R.left + 4 ? R.left + 4 - r.left : r.right > R.right - 4 ? R.right - 4 - r.right : 0, dy = r.top < R.top + 4 ? R.top + 4 - r.top : r.bottom > R.bottom - 4 ? R.bottom - 4 - r.bottom : 0;
    if (dx) b.style.setProperty('--dx', `${dx / k}px`); if (dy) b.style.setProperty('--dy', `${dy / k}px`);
  }
}
let bubs = [];
function bubsHtml() {
  const now = Date.now(); bubs = bubs.filter(b => b.until > now);
  return bubs.map(b => { const s = spots.find(x => x.f.id === b.who) || b.s; const [x, y] = iso(s.x + .5, s.y + .5); return `<span class="bs-bub${b.kind ? ' ' + b.kind : ''}" style="left:${(x / CROP.w * 100).toFixed(2)}%;top:${((y - 32) / CROP.h * 100).toFixed(2)}%">${esc(b.text)}</span>`; }).join('');
}
function bubble(s, text, kind = '') {
  if (!text) return;
  const ms = kind === 'say' ? 5000 : 2600;
  bubs = bubs.filter(b => b.who !== s.f.id || b.kind !== kind); bubs.push({ who: s.f.id, s: { x: s.x, y: s.y }, text, kind, until: Date.now() + ms });
  paintTags(); setTimeout(() => { if (el) paintTags(); }, ms + 50);
}

const HOTS = { feed: [1.6, 1.6], brush: [5.2, 2.3], stall: [9.6, 2.6], fire: [3.5, 4.5], table: [8.8, 7.4], onsen: [13.6, 9.9], bench: [8.4, 13.4], kinder: [2.6, 11.8], rail: [14.6, 14.2] };
const fold = (key, title, body, { sum = '', open = false, help = '' } = {}) =>
  `<details class="panel fold bs-fold" data-fold="${key}" ${foldOpen(key, open) ? 'open' : ''}><summary class="panel-head"><h2>${esc(title)}${sum ? ` <small class="muted">${esc(sum)}</small>` : ''}${help ? helpQ(help, title + ' 안내') : ''}</h2></summary><div class="panel-body">${body}</div></details>`;

function section(key) {
  const r = snap.rules || {}, me = snap.me || {}, care = snap.care || {}, stages = r.stages || [], st = Math.max(0, care.stage || 0);
  if (key === 'emote') {
    const others = (snap.folks?.list || []).filter(f => !f.me), on = snap.here && me.seat, tn = others.find(f => f.id === target)?.name;
    const emotes = emoteList(false).map(([k, e]) => `<button class="chip" data-bs-emote="${k}" ${on ? '' : 'disabled'}>${esc(e.name)}</button>`).join('');
    return `<p class="small">${esc(BEAST.target)} <select data-bs-to><option value="">${esc(BEAST.noTarget)}</option>${others.map(f => `<option value="${f.id}" ${f.id === target ? 'selected' : ''}>${esc(f.name)}</option>`).join('')}</select>${tn ? ` <button class="btn small" data-bs-topop ${on ? '' : 'disabled'}>${esc(BEAST.toEmote(tn))}</button>` : ''}</p><p class="muted small">${esc(BEAST.toTip)}</p><div class="chips">${emotes}</div>`;
  }
  if (key === 'seats') {
    const seats = Object.entries(r.seats || {}).map(([k, t]) => `<button class="chip ${me.seat === k ? 'accent' : ''}" data-bs-seat="${k}" ${snap.here ? '' : 'disabled'}>${esc(t)}</button>`).join('');
    return `<div class="chips">${seats}</div><label class="small"><input type="checkbox" data-bs-quiet ${me.quiet ? 'checked' : ''} ${me.seat ? '' : 'disabled'}> ${esc(BEAST.quiet)}</label>`;
  }
  if (key.startsWith('seat:')) {
    const k = key.slice(5), n = Object.values(snap.seats || {}).filter(v => v === k).length;
    return `<p class="small">${esc(BEAST.seatHere(r.seats?.[k], n, (r.rest_seats || []).includes(k)))}</p>${r.soak?.seat === k ? `<p class="muted small">${esc(BEAST.soak(r.soak))}</p>` : ''}${me.seat === k ? `<p class="muted small">${esc(BEAST.seatMine)}</p><button class="btn small" data-bs-seat="walk" ${snap.here ? '' : 'disabled'}>${esc(r.seats?.walk)}</button>` : `<button class="btn small primary" data-bs-seat="${k}" ${snap.here ? '' : 'disabled'}>${esc(BEAST.sitHere(r.seats?.[k]))}</button>`}`;
  }
  if (key === 'feed') {
    const nextGoal = stages[st + 1], prev = stages[st] || 0, pct = nextGoal ? Math.min(100, Math.round((care.total - prev) / (nextGoal - prev) * 100)) : 100;
    const feedable = (r.feed?.items || []).filter(id => (store.character?.inventory || {})[id] > 0);
    return `<div class="bar"><i style="width:${pct}%"></i></div><p class="small">${esc(BEAST.careLine(care.total, st, nextGoal, r.deco?.[st]))}</p>${me.fed ? `<p class="muted small">${esc(BEAST.fed)}</p>` : feedable.length ? `<div class="chips">${feedable.map(id => `<button class="chip" data-bs-feed="${id}" ${snap.here ? '' : 'disabled'}>${esc(nameOf(id))}</button>`).join('')}</div>` : `<p class="muted small">${esc(BEAST.noFood)}</p>`}`;
  }
  if (key === 'kinder') {
    const k = me.kinder;
    return k ? (k.ready ? `<button class="btn small primary" data-bs="kinder_take">${esc(BEAST.kinderTake(k.nick || PETS[k.pet]?.name))}</button>` : `<p class="small">${esc(BEAST.kinderWait(k.nick || PETS[k.pet]?.name, untilText(k.until)))}</p>`)
      : `<button class="btn small primary" data-bs="kinder_put" ${snap.here && me.kinder_left > 0 ? '' : 'disabled'} data-here="동무 맡기기">${esc(BEAST.kinderPut(r.kinder?.cost))}</button> <span class="muted small">${esc(BEAST.kinderLeft(me.kinder_left))}</span>`;
  }
  if (key === 'stall') {
    const mine = me.stall ? `<p class="small">${esc(BEAST.myStall)} ${esc(nameOf(me.stall.item))} ×${me.stall.qty} · ${fmt.jeon(me.stall.price)} · ${esc(untilText(me.stall.until))} <button class="btn small" data-bs="stall_take">${esc(BEAST.stallTake)}</button></p>`
      : `<button class="btn small" data-bs="stall_put" ${snap.here ? '' : 'disabled'} data-here="가판 펼치기">${esc(BEAST.stallPut)}</button>`;
    const sl = (snap.stall_list || []).filter(o => !o.mine).map(o => `<li class="bs-stl ${rarRow(o.item)}"><span>${esc(nameOf(o.item))} ×${o.qty} · ${fmt.jeon(o.price)} · <span class="muted">${esc(o.seller || '')}</span></span><button class="btn small" data-bs-buy="${o.offer}" ${snap.here ? '' : 'disabled'} data-here="가판에서 사기">${esc(BEAST.buy)}</button></li>`).join('');
    return `${mine}${sl ? `<ul class="item-list bs-stalls">${sl}</ul>` : `<p class="muted small">${esc(BEAST.noStall)}</p>`}`;
  }
  return '';
}

const POPS = { feed: () => BEAST.careTitle, kinder: () => BEAST.kinderTitle, stall: () => BEAST.stallTitle };
const POP_HELP = { feed: () => BEAST.careTip, kinder: () => BEAST.kinderNote(snap.rules?.kinder), stall: () => BEAST.stallNote(snap.stalls, snap.rules?.stall) };
let pop = null;
function openPop(key) {
  const sk = POPS[key] ? key : 'seat:' + key, title = POPS[key] ? POPS[key]() : (snap.rules?.seats?.[key] || key);
  const lay = openLayer({ title, body: `<div class="bs-pop">${POP_HELP[key] ? `<p class="muted small">${esc(POP_HELP[key]())}</p>` : ''}<div class="bs-pop-in">${section(sk)}</div></div>` });
  pop = { lay, key: sk };
  lay.addEventListener('click', onClick);
  if (key === 'stall' && !busy) reload();
}

function draw() {
  if (!el) return;
  if (!snap.open) { el.innerHTML = head() + `<section class="panel"><div class="panel-body"><p class="muted">${esc(BEAST.closed)}</p></div></section>`; return; }
  const r = snap.rules || {}, me = snap.me || {}, care = snap.care || {}, st = Math.max(0, care.stage || 0);
  const rd = snap.ride, main = rd?.side === 'main', rHere = main ? snap.mirror_name : snap.region_name, rPrev = main ? rd?.mirror_name : rd?.from_name;
  const ride = rd ? (rd.used ? `<span class="muted small">${esc(BEAST.rideUsed)}</span>` : `<button class="btn small" data-bs="ride" ${rd.at ? '' : 'disabled'} data-here="지름길 타기" title="${esc(BEAST.rideLine(rHere, rPrev))}">${esc(BEAST.ride(rd.at === 'here' ? rPrev : rHere))}</button>`) : '';
  const hots = Object.entries(HOTS).map(([k, [gx, gy]]) => { const [x, y] = iso(gx, gy); const t = POPS[k] ? POPS[k]() : r.seats?.[k]; return t ? `<button type="button" class="bs-hot" data-bs-hot="${k}" style="left:${(x / CROP.w * 100).toFixed(2)}%;top:${(y / CROP.h * 100).toFixed(2)}%" aria-label="${esc(t)}"><span>${esc(t)}</span></button>` : ''; }).join('');
  const where = `${BEAST.where(snap.region_name, untilText(snap.leave_at))}${snap.mirror_name ? ' ' + BEAST.mirrorLine(snap.mirror_name) : ''}`;
  el.innerHTML = head(snap.region_name, [snap.here ? '' : BEAST.far, BEAST.nextLine((snap.next || []).map(x => x.name || nameOf(x))), BEAST.hotTip].filter(Boolean).join(' '), snap.here ? (me.inside ? `<button class="btn small danger keep-label" data-bs="leave" title="${esc(BEAST.leaveTip)}">${icon('back', 15)}<span>${esc(BEAST.leave)}</span></button>` : `<button class="btn small primary keep-label" data-bs="enter" title="${esc(BEAST.enterTip)}">${icon('route', 15)}<span>${esc(BEAST.enter)}</span></button>`) : '') + `
    <div class="bs-wrap">
      <div class="bs-scene${zoomOn() ? ' zoom' : ''}" style="${zoomStyle()}"><div class="bs-zoom"><canvas width="${CROP.w}" height="${CROP.h}"></canvas><canvas class="bs-lie" width="${CROP.w * LIE.sub}" height="${CROP.h * LIE.sub}"></canvas><canvas class="bs-kid" width="${CROP.w}" height="${CROP.h}"></canvas><canvas class="bs-steam" width="${CROP.w}" height="${CROP.h}"></canvas><canvas class="bs-hl" width="${CROP.w}" height="${CROP.h}"></canvas><div class="bs-tags"></div><div class="bs-hots">${hots}</div></div><div class="hs-zoom bs-zbtn"><button type="button" class="icon-btn" data-bz="in" aria-label="크게" title="크게">${icon('plus', 16)}</button><button type="button" class="icon-btn" data-bz="out" aria-label="작게" title="작게">${icon('minus', 16)}</button><button type="button" class="icon-btn" data-bz="fit" aria-label="처음 배율" title="처음 배율">${icon('refresh', 16)}</button></div></div>
      <div class="bs-bar">
        <span class="bs-where">${esc(where)}</span>
        ${snap.here ? '' : `<button class="btn small" data-bs-map="${esc(snap.region)}">${esc(BEAST.toMap)}</button>`}
        ${me.inside ? `<button class="btn small" data-bs="storage">${icon('chest', 14)}<span>${esc(BEAST.storage)}</span></button><button class="btn small" data-bs="market">${icon('coin', 14)}<span>${esc(BEAST.market)}</span></button>` : ''}
        ${ride}
        <button class="btn small ghost" data-bs-zoom>${esc(zoomOn() ? BEAST.zoomAll : BEAST.zoomBack)}</button>
      </div>
      <div class="bs-grid"><div class="bs-col">
        ${fold('bs-emote', BEAST.emoteTitle, section('emote'), { open: true, sum: snap.more ? BEAST.more(snap.more) : '' })}
        ${fold('bs-seats', BEAST.seatTitle, section('seats'), { sum: me.seat ? r.seats?.[me.seat] : BEAST.noSeat })}
        </div><div class="bs-col">
        ${fold('bs-feed', BEAST.careTitle, section('feed'), { sum: `${st}단계${me.fed ? ' · ' + BEAST.fedShort : ''}`, help: BEAST.careTip })}
        ${fold('bs-kinder', BEAST.kinderTitle, section('kinder'), { sum: me.kinder ? (me.kinder.ready ? BEAST.kinderReady : BEAST.kinderBusy) : BEAST.kinderLeft(me.kinder_left), help: BEAST.kinderNote(r.kinder) })}
        ${fold('bs-stall', BEAST.stallTitle, section('stall'), { sum: BEAST.stallSum(snap.stalls), help: BEAST.stallNote(snap.stalls, r.stall) })}
      </div></div>
    </div>`;
  cv = $('.bs-scene canvas', el);
  const hl = $('.bs-hl', el)?.getContext('2d');
  const zm = $('.bs-zoom', el), fine = matchMedia('(hover: hover) and (pointer: fine)').matches;
  const at = e => { const b = cv.getBoundingClientRect(); return [(e.clientX - b.left) / b.width * CROP.w, (e.clientY - b.top) / b.height * CROP.h, CROP.w / b.width]; };
  if (hl && zm && fine) {
    let cur = null;
    const set = k => { if (k === cur) return; cur = k; paintHot(hl, k); zm.classList.toggle('bs-pt', !!k); $$('.bs-hot', el).forEach(b => b.classList.toggle('on', b.dataset.bsHot === k)); };
    zm.addEventListener('mousemove', e => { if (e.target.closest('[data-bs-hot]')) return set(e.target.closest('[data-bs-hot]').dataset.bsHot); const p = at(e); if (folkAt(...p)) { set(null); zm.classList.add('bs-pt'); return; } set(hotAt(...p)); });
    zm.addEventListener('mouseleave', () => set(null));
  }
  if (zm) bindView($('.bs-scene', el), zm);
  if (zm) zm.addEventListener('click', e => { const p = at(e), who = folkAt(...p); if (who) { e.stopPropagation(); return openEmotePop(who); } const k = hotAt(...p); if (k) openPop(k); });
  if (hl) $$('.bs-hot', el).forEach(b => { b.addEventListener('focus', () => paintHot(hl, b.dataset.bsHot)); b.addEventListener('blur', () => paintHot(hl, null)); });
  if (pop && !pop.lay.isConnected) pop = null;
  if (pop) { const box = $('.bs-pop-in', pop.lay); if (box) box.innerHTML = section(pop.key); }
  clearTimeout(paintT); paintT = null; paintAt = 0;
  paint();
}

const ZOOM = { x: 230, y: 70, w: 620, h: 420 };
const bz = { z: 1, tx: 0, ty: 0 };
const bzMin = (sc, zm) => Math.min(1, Math.max(sc.clientWidth / (zm.offsetWidth || 1), sc.clientHeight / (zm.offsetHeight || 1)));
function bzApply(sc, zm) {
  const W = sc.clientWidth, H = sc.clientHeight, ow = zm.offsetWidth, oh = zm.offsetHeight, ol = zm.offsetLeft, ot = zm.offsetTop;
  const zmin = bzMin(sc, zm); bz.z = Math.min(4, Math.max(zmin, bz.z));
  const w = ow * bz.z, h = oh * bz.z;
  bz.tx = w <= W ? (W - w) / 2 - ol : Math.min(-ol, Math.max(W - w - ol, bz.tx));
  bz.ty = h <= H ? (H - h) / 2 - ot : Math.min(-ot, Math.max(H - h - ot, bz.ty));
  if (bz.z === 1 && w >= W) { bz.tx = Math.min(-ol, Math.max(W - w - ol, bz.tx)); }
  zm.style.setProperty('--bzi', String(1 / bz.z)); const tg = zm.querySelector('.bs-tags'); if (tg) fitBubs(tg); zm.style.setProperty('--bzn', String(Math.pow(bz.z, -0.45)));
  zm.style.transformOrigin = '0 0'; zm.style.transform = bz.z === 1 && !bz.tx && !bz.ty ? '' : `translate(${bz.tx}px, ${bz.ty}px) scale(${bz.z})`;
  sc.querySelectorAll('[data-bz]').forEach(b => { b.disabled = b.dataset.bz === 'in' ? bz.z >= 4 - 1e-6 : b.dataset.bz === 'out' ? bz.z <= zmin + 1e-6 : bz.z === 1 && !bz.tx && !bz.ty; });
}
function bzZoom(sc, zm, k, cx, cy) {
  const z = Math.min(4, Math.max(bzMin(sc, zm), bz.z * k)); if (Math.abs(z - bz.z) < 1e-6) return false;
  const ol = zm.offsetLeft, ot = zm.offsetTop, px = (cx - ol - bz.tx) / bz.z, py = (cy - ot - bz.ty) / bz.z;
  bz.z = z; bz.tx = cx - ol - px * z; bz.ty = cy - ot - py * z; bzApply(sc, zm); return true;
}
function bindView(sc, zm) {
  if (!sc) return;
  bzApply(sc, zm);
  const pts = new Map(); let moved = 0, gest = null, swallow = 0;
  const local = e => { const r = sc.getBoundingClientRect(); return [e.clientX - r.left, e.clientY - r.top]; };
  const reset = () => { const pr = [...pts.values()]; gest = pr.length > 1 ? { d: Math.hypot(pr[0][0] - pr[1][0], pr[0][1] - pr[1][1]) || 1, m: [(pr[0][0] + pr[1][0]) / 2, (pr[0][1] + pr[1][1]) / 2] } : pr.length ? { m: pr[0] } : null; };
  const move = e => {
    if (!pts.has(e.pointerId)) return;
    pts.set(e.pointerId, local(e)); const pr = [...pts.values()];
    if (pr.length > 1) { const d = Math.hypot(pr[0][0] - pr[1][0], pr[0][1] - pr[1][1]) || 1, m = [(pr[0][0] + pr[1][0]) / 2, (pr[0][1] + pr[1][1]) / 2]; bz.tx += m[0] - gest.m[0]; bz.ty += m[1] - gest.m[1]; if (!bzZoom(sc, zm, d / gest.d, m[0], m[1])) bzApply(sc, zm); gest = { d, m }; moved = 99; return; }
    if (zm.offsetWidth * bz.z <= sc.clientWidth + 1 && zm.offsetHeight * bz.z <= sc.clientHeight + 1) return;
    const [x, y] = pr[0], dx = x - gest.m[0], dy = y - gest.m[1];
    if (moved < 6) { moved += Math.abs(dx) + Math.abs(dy); if (moved < 6) return; }
    bz.tx += dx; bz.ty += dy; bzApply(sc, zm); gest = { m: local(e) };
  };
  const up = e => {
    if (!pts.delete(e.pointerId)) return;
    if (moved >= 6) swallow = performance.now() + 400;
    reset();
    if (!pts.size) { window.removeEventListener('pointermove', move); window.removeEventListener('pointerup', up); window.removeEventListener('pointercancel', up); }
  };
  sc.addEventListener('pointerdown', e => {
    if (e.button > 0 || e.target.closest('.bs-zbtn')) return;
    if (!pts.size) { moved = 0; swallow = 0; window.addEventListener('pointermove', move); window.addEventListener('pointerup', up); window.addEventListener('pointercancel', up); }
    pts.set(e.pointerId, local(e)); if (pts.size > 1) moved = 99; reset();
  });
  sc.addEventListener('click', e => { if (swallow > performance.now()) { swallow = 0; e.stopPropagation(); e.preventDefault(); } }, true);
  sc.addEventListener('wheel', e => { const [x, y] = local(e); e.preventDefault(); bzZoom(sc, zm, Math.exp(-e.deltaY * (e.deltaMode ? 0.05 : 0.0015)), x, y); }, { passive: false });
  sc.querySelectorAll('[data-bz]').forEach(b => b.addEventListener('click', e => {
    e.stopPropagation(); const k = b.dataset.bz;
    if (k === 'fit') { bz.z = 1; bz.tx = 0; bz.ty = 0; zm.style.transform = ''; return bzApply(sc, zm); }
    bzZoom(sc, zm, k === 'in' ? 1.25 : 0.8, sc.clientWidth / 2, sc.clientHeight / 2);
  }));
}
function zoomOn() { try { return localStorage.getItem('yh-bs-zoom') !== '0'; } catch { return true; } }
function zoomStyle() { return `--zw:${(CROP.w / ZOOM.w * 100).toFixed(3)}%;--zl:${(-ZOOM.x / ZOOM.w * 100).toFixed(3)}%;--zt:${(-ZOOM.y / ZOOM.h * 100).toFixed(3)}%;--zr:${ZOOM.w}/${ZOOM.h}`; }

function untilText(t) { if (!t) return ''; const u = BEAST.until(t); return u === '곧' ? BEAST.now : BEAST.left(u); }

async function doAct(a, arg = {}, done) {
  if (busy) return; busy = true;
  try { const r = await act('world_beast_act', { p_act: a, p_arg: arg }); await done?.(r); await reload(); }
  catch (e) { toast(e.hint === 'rate' ? BEAST.rate : e.message, 'error'); }
  finally { busy = false; }
}

async function onClick(e) {
  const t = e.target;
  if (t.closest('[data-bs-map]')) { const { focusRegion } = await import('./map.js'); focusRegion(t.closest('[data-bs-map]').dataset.bsMap); location.hash = '#/map'; return; }
  const seat = t.closest('[data-bs-seat]'); if (seat) { if (pop?.lay?.contains(seat)) { pop.lay.close?.(); pop = null; } return doAct('seat', { seat: seat.dataset.bsSeat }); }
  const em = t.closest('[data-bs-emote]');
  if (em) { const k = em.dataset.bsEmote; return doAct('emote', { key: k, to: null }, () => { const s = spots.find(x => x.f.me); if (s) { fx.push({ key: FX_OF(k), x: s.x, y: s.y, until: Date.now() + 2400 }); if (!snap.me?.quiet) bubble(s, BEAST.emoteSay(k, snap.rules?.emotes?.[k]?.name, s.f.name), 'emo'); paint(); } }); }
  if (t.closest('[data-bs-topop]')) return target && openEmotePop(target);
  const fd = t.closest('[data-bs-feed]'); if (fd) { if (!(await ask(BEAST.feedAsk(nameOf(fd.dataset.bsFeed))))) return; return doAct('feed', { item: fd.dataset.bsFeed }, () => toast(BEAST.fedOk, 'ok')); }
  if (t.closest('[data-bs-zoom]')) { try { localStorage.setItem('yh-bs-zoom', zoomOn() ? '0' : '1'); } catch {} bz.z = 1; bz.tx = 0; bz.ty = 0; return draw(); }
  const hot = t.closest('[data-bs-hot]'); if (hot) return openPop(hot.dataset.bsHot);
  const by = t.closest('[data-bs-buy]'); if (by) return buyStall(by.dataset.bsBuy);
  const b = t.closest('[data-bs]'); if (!b) return;
  const a = b.dataset.bs;
  if (a === 'kinder_take') return doAct(a, {}, r => toast(BEAST.kinderGot(snap?.me?.kinder?.nick || PETS[r.pet]?.name, r.item_name), 'ok', 6000));
  if (a === 'stall_take') { if (!(await ask(BEAST.stallTakeAsk))) return; return doAct(a); }
  if (a === 'ride') { const rd = snap.ride, main = rd?.side === 'main'; if (!(await ask(BEAST.rideAsk(rd?.at === 'here' ? (main ? rd.mirror_name : rd.from_name) : (main ? snap.mirror_name : snap.region_name))))) return; if (busy) return; busy = true; try { const r = await act('world_beast_travel'); toast(BEAST.rideOk(r.location), 'ok'); } catch (er) { toast(er.message, 'error'); } finally { busy = false; } return reload(); }
  if (a === 'enter') { leftHere = false; return enter(); }
  if (a === 'leave') { leftHere = true; return doAct('leave', {}, () => emit('beastIn', null)); }
  if (a === 'storage') return openStorage();
  if (a === 'market') return openMarket();
  if (a === 'kinder_put') return pickPet();
  if (a === 'stall_put') return pickStall();
}

async function pickPet() {
  let ps; try { ps = await rpc('world_pet_snapshot'); } catch (e) { return toast(e.message, 'error'); }
  const mine = (ps.mine || []).filter(p => PETS[p.id]);
  if (!mine.length) return toast(BEAST.noPet, 'error');
  const sp = new Map((ps.species || []).map(x => [x.id, x])), KINDS = GAMEDATA.kinds || {};
  const kinds = [...new Set(mine.map(p => PETS[p.id]?.kind).filter(Boolean))];
  const pf = { cat: 'all', q: '' }, cats = [['all', '전체'], ...kinds.map(k => [k, KINDS[k] || k])];
  const card = p => { const s = sp.get(p.id) || {}, kd = PETS[p.id]?.kind, kind = KINDS[kd] || '', nm = p.nick || s.name || PETS[p.id].name;
    return `<button type="button" class="pet-card g${s.grade || 1}" data-bs-pet="${esc(p.id)}" title="${esc(`${s.name || nm}${kind ? ` · ${kind}` : ''} — ${PETS[p.id]?.desc || ''}`)}" data-mk-cat="${esc(kd || '')}" data-mk-name="${esc([nm, s.name, kind, GRADES[s.grade]].filter(Boolean).join(' ').toLowerCase())}">
      <span class="pet-face"><img src="${petImage(p.id, p.adult, { scale: 4, skin: p.skin })}" alt=""><b>${esc(nm)}</b></span><small>${kind ? `<i class="pet-kind">${esc(kind)}</i>` : ''}${GRADES[s.grade] || ''} · 친밀도 ${p.affinity}</small></button>`; };
  const lay = openLayer({ title: BEAST.kinderTitle, body: `<p class="muted small">${esc(BEAST.kinderNote(snap.rules?.kinder))}</p>${listFilterHtml(pf, { cats, label: '동무 찾기', cls: 'pet-find' })}<div class="pet-codex">${mine.map(card).join('')}</div><p class="muted small pet-none" hidden>찾는 동무가 없습니다.</p>` });
  bindListFilter(lay, pf, () => $$('.pet-codex .pet-card', lay), n => { const e = $('.pet-none', lay); if (e) e.hidden = n > 0; });
  lay.addEventListener('click', ev => { const c = ev.target.closest('[data-bs-pet]'); if (!c) return; lay.close(); doAct('kinder_put', { pet: c.dataset.bsPet }, () => toast(BEAST.kinderOk, 'ok')); });
}

function buyStall(id) {
  const o = (snap.stall_list || []).find(x => x.offer === id); if (!o) return;
  const lay = openLayer({ title: nameOf(o.item), body: `<form class="bs-stall"><p class="small">${esc(BEAST.buyLine(o.seller, o.price, snap.rules?.stall))}</p><label>${esc(BEAST.qty)} <input name="qty" type="number" min="1" max="${o.qty}" value="1"></label> <button class="btn primary small" type="submit">${esc(BEAST.buy)}</button></form>` });
  $('form', lay).addEventListener('submit', ev => { ev.preventDefault(); const q = Math.max(1, Math.min(o.qty, Number(ev.target.qty.value) || 1)); lay.close(); doAct('stall_buy', { offer: id, qty: q }, r => toast(r.content || BEAST.bought, 'ok')); });
}

async function pickStall() {
  const inv = store.character?.inventory || {}, st = {};
  try { const s = await load('world_storage_snapshot', undefined, { maxAge: 60000 }); if (s?.can_move) for (const i of s.items || []) st[i.item_id] = Number(i.qty) || 0; } catch {}
  const all = { ...st }; for (const [id, n] of Object.entries(inv)) all[id] = (all[id] || 0) + (Number(n) || 0);
  const list = Object.entries(all).filter(([, n]) => n > 0).map(([id, n]) => ({ id, have: n }));
  openItemPick({ title: BEAST.stallPut, rows: pickRows(list, catalogList() || []), note: BEAST.stallNote(snap.stalls, snap.rules?.stall), onDone: id => {
    const have = all[id] || 1;
    const lay = openLayer({ title: nameOf(id), body: `<form class="bs-stall"><label>${esc(BEAST.qty)} <input name="qty" type="number" min="1" max="${have}" value="1"></label> <label>${esc(BEAST.price)} <input name="price" type="number" min="1" value="10"></label> <button class="btn primary small" type="submit">${esc(BEAST.stallPut)}</button></form>` });
    $("form", lay).addEventListener('submit', ev => { ev.preventDefault(); const f = ev.target; lay.close(); doAct('stall_put', { item: id, qty: Number(f.qty.value), price: Number(f.price.value) }, () => toast(BEAST.stallOk, 'ok')); });
  } });
}

document.addEventListener('change', e => {
  if (!el || !el.contains(e.target)) return;
  if (e.target.matches('[data-bs-to]')) { target = e.target.value || null; paint(); const box = $('[data-fold="bs-emote"] .panel-body', el); if (box) box.innerHTML = section('emote'); if (target) openEmotePop(target); }
  if (e.target.matches('[data-bs-quiet]')) doAct('quiet', { on: e.target.checked });
});
