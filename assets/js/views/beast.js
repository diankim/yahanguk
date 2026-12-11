import { rpc, act, store, esc, icon, $, $$, toast, ask, openLayer, fmt, nameOf } from '../core.js';
import { loading, errorBox, catalogList, rarRow, foldOpen } from './common.js';
import { bgroup, bclear } from '../rtb.js';
import { helpQ } from '../tips.js';
import { BEAST } from '../rules.js';
import { nameStyle } from '../chat.js';
import { openItemPick, pickRows } from './itempick.js';
import { registerDesigns } from '../housing/avatarsprite.js';
import { PETS } from '../housing/petsprite.js';
import { loadBeast, paintShelter, placeFolks, iso, CROP } from '../housing/shelter.js';

const PH = { dawn: 'dawn', noon: 'day', dusk: 'dusk', night: 'night' };
const WX = { clear: 'clear', cloudy: 'cloudy', rain: 'rain', drizzle: 'drizzle', fog: 'fog', snow: 'snow', wind: 'wind', bloodmist: 'blood' };
const FX_OF = k => (k === 'sing' || k === 'solo' || k === 'dance') ? 'note' : (['hug', 'hand', 'pat', 'comfort', 'praise'].includes(k) ? 'heart' : k === 'yawn' ? 'zz' : 'star');

let paintT = null, paintAt = 0, chat = [], chatFor = 0;
let el = null, snap = null, cv = null, spots = [], fx = [], round = 0, reloadT = null, fxT = null, busy = false, target = null;

export async function render(root) {
  el = root; snap = null; fx = []; target = null; chat = []; chatFor = 0;
  el.innerHTML = head() + loading();
  el.addEventListener('click', onClick);
  document.addEventListener('visibilitychange', onVis);
  try { await loadBeast(); } catch { }
  await reload();
}
const onVis = () => { if (!el) return; if (document.hidden) { bclear('beast'); round = 0; } else reload(); };
export function destroy() { document.removeEventListener('visibilitychange', onVis); bclear('beast'); clearTimeout(paintT); paintT = null; round = 0; clearTimeout(reloadT); clearTimeout(fxT); el = null; cv = null; }

const head = (sub = '') => `<div class="view-head"><div><p class="eyebrow">${icon('map', 14)} 큰 짐승${sub ? ` · ${esc(sub)}` : ''}</p><h1>등 위 쉼터</h1></div><div class="head-actions">${helpQ(BEAST.tip(snap?.rules), '쉼터 안내')}</div></div>`;

async function reload() {
  if (!el) return;
  try { snap = await rpc('world_beast_view'); }
  catch (e) { if (el) el.innerHTML = head() + errorBox(e.message); return; }
  if (!el) return;
  registerDesigns(snap.folks?.designs || {});
  if (snap.open && snap.here && chatFor !== snap.round) { chatFor = snap.round; try { chat = (await rpc('world_beast_chat')).map(m => ({ ...m, kind: 'say' })); } catch { chat = []; } }
  draw();
  if (snap.open && snap.round !== round) { round = snap.round; bgroup('beast', [`beast:${round}`], 'act', onAct, l => { if (l) soonReload(500); }); }
}
const soonReload = (ms = 2500) => { clearTimeout(reloadT); reloadT = setTimeout(reload, ms); };

function onAct(p) {
  if (!snap?.open) return;
  const list = snap.folks?.list || [];
  if (p.k === 'chat') { if (p.m && !chat.some(m => m.id === p.m.id)) { addLine({ ...p.m, kind: 'say' }); sayBubble(p.m.who, p.m.content); } return; }
  if (p.k === 'seat') { if (!list.some(f => f.id === p.who)) return soonReload(); snap.seats[p.who] = p.seat; paint(); return; }
  if (p.k === 'emote') {
    const s = spots.find(x => x.f.id === p.who); if (!s) return;
    fx.push({ key: FX_OF(p.key), x: s.x, y: s.y, until: Date.now() + 2400 });
    const t = p.to && spots.find(x => x.f.id === p.to); if (t) fx.push({ key: FX_OF(p.key), x: t.x, y: t.y, until: Date.now() + 2400 });
    if (!p.quiet) { const line = BEAST.emoteLine(snap.rules?.emotes?.[p.key]?.name, s.f.name, t?.f.name); bubble(s, line); addLine({ kind: 'emote', content: line, at: new Date().toISOString() }); }
    paint();
  }
}

const chatHtml = () => chat.slice(-60).map(m => m.kind === 'emote' ? `<li class="bs-em">${esc(m.content)}</li>` : (ns => `<li class="${ns.cls}" style="--hu:${ns.hu}"><button type="button" class="name-link bs-nm" data-card="${esc(m.who || '')}">${esc(m.name)}</button> ${esc(m.content)}</li>`)(nameStyle(m.color == null ? null : Number(m.color), m.who))).join('');
function addLine(m) {
  chat.push(m); if (chat.length > 120) chat = chat.slice(-80);
  const ul = $('.bs-chat ul', el); if (!ul) return;
  const near = ul.scrollHeight - ul.scrollTop - ul.clientHeight < 40;
  ul.innerHTML = chatHtml(); if (near) ul.scrollTop = ul.scrollHeight;
}

function seatOf(f) { return snap.seats?.[f.id] || 'walk'; }

function paint() {
  if (!cv || !snap?.open) return;
  const wait = paintAt + 1200 - Date.now();
  if (wait > 0) { if (!paintT) paintT = setTimeout(() => { paintT = null; paint(); }, wait); return; }
  paintAt = Date.now();
  fx = fx.filter(e => e.until > Date.now()).slice(-8);
  spots = placeFolks(snap.folks?.list || [], seatOf);
  const phase = PH[store.env?.phase?.key] || 'dusk', wx = WX[store.env?.weather?.key] || 'clear';
  try { paintShelter(cv.getContext('2d'), phase, wx, { folks: spots, pets: snap.kinder || [], fx }); } catch (e) { console.error(e); }
  const tags = $('.bs-tags', el);
  if (tags) tags.innerHTML = spots.filter(s => s.f.me || s.f.id === target).map(s => { const [x, y] = iso(s.x + .5, s.y + .5); return `<span class="scene-nm${s.f.me ? ' me' : ' cp'}" style="left:${(x / CROP.w * 100).toFixed(2)}%;top:${((y - 44) / CROP.h * 100).toFixed(2)}%">${s.f.me ? '나' : esc(s.f.name)}</span>`; }).join('');
  clearTimeout(fxT); if (fx.length) fxT = setTimeout(paint, Math.max(200, Math.min(...fx.map(e => e.until)) - Date.now()));
}

function sayBubble(who, text) { const s = spots.find(x => x.f.id === who); if (s && text) bubble(s, text.length > 40 ? text.slice(0, 39) + '…' : text, 'say'); }
function bubble(s, text, kind = '') {
  const box = $('.bs-tags', el); if (!box || !text) return;
  const [x, y] = iso(s.x + .5, s.y + .5), b = document.createElement('span');
  b.className = 'bs-bub' + (kind ? ' ' + kind : ''); b.textContent = text; b.style.left = (x / CROP.w * 100).toFixed(2) + '%'; b.style.top = ((y - 60) / CROP.h * 100).toFixed(2) + '%';
  box.appendChild(b); setTimeout(() => b.remove(), kind === 'say' ? 5000 : 2600);
}

const HOTS = { feed: [1.6, 1.6], brush: [5.2, 2.3], stall: [9.6, 2.6], fire: [3.5, 4.5], table: [8.8, 7.4], onsen: [13.6, 9.9], bench: [7.9, 11.9], kinder: [2.6, 11.8], rail: [14.6, 14.2] };
const fold = (key, title, body, { sum = '', open = false, help = '' } = {}) =>
  `<details class="panel fold bs-fold" data-fold="${key}" ${foldOpen(key, open) ? 'open' : ''}><summary class="panel-head"><h2>${esc(title)}${sum ? ` <small class="muted">${esc(sum)}</small>` : ''}${help ? helpQ(help, title + ' 안내') : ''}</h2></summary><div class="panel-body">${body}</div></details>`;

function section(key) {
  const r = snap.rules || {}, me = snap.me || {}, care = snap.care || {}, stages = r.stages || [], st = Math.max(0, care.stage || 0);
  if (key === 'emote') {
    const others = (snap.folks?.list || []).filter(f => !f.me);
    const emotes = Object.entries(r.emotes || {}).map(([k, e]) => `<button class="chip" data-bs-emote="${k}" ${snap.here && me.seat ? '' : 'disabled'} ${e.to && !target ? 'data-need="1"' : ''}>${esc(e.name)}</button>`).join('');
    return `<p class="small">${esc(BEAST.target)} <select data-bs-to><option value="">${esc(BEAST.noTarget)}</option>${others.map(f => `<option value="${f.id}" ${f.id === target ? 'selected' : ''}>${esc(f.name)}</option>`).join('')}</select></p><div class="chips">${emotes}</div>`;
  }
  if (key === 'seats') {
    const seats = Object.entries(r.seats || {}).map(([k, t]) => `<button class="chip ${me.seat === k ? 'accent' : ''}" data-bs-seat="${k}" ${snap.here ? '' : 'disabled'}>${esc(t)}</button>`).join('');
    return `<div class="chips">${seats}</div><label class="small"><input type="checkbox" data-bs-quiet ${me.quiet ? 'checked' : ''} ${me.seat ? '' : 'disabled'}> ${esc(BEAST.quiet)}</label>`;
  }
  if (key.startsWith('seat:')) {
    const k = key.slice(5), n = Object.values(snap.seats || {}).filter(v => v === k).length;
    return `<p class="small">${esc(BEAST.seatHere(r.seats?.[k], n, (r.rest_seats || []).includes(k)))}</p>${me.seat === k ? `<p class="muted small">${esc(BEAST.seatMine)}</p>` : `<button class="btn small primary" data-bs-seat="${k}" ${snap.here ? '' : 'disabled'}>${esc(BEAST.sitHere(r.seats?.[k]))}</button>`}`;
  }
  if (key === 'feed') {
    const nextGoal = stages[st + 1], prev = stages[st] || 0, pct = nextGoal ? Math.min(100, Math.round((care.total - prev) / (nextGoal - prev) * 100)) : 100;
    const feedable = (r.feed?.items || []).filter(id => (store.character?.inventory || {})[id] > 0);
    return `<div class="bar"><i style="width:${pct}%"></i></div><p class="small">${esc(BEAST.careLine(care.total, st, nextGoal, r.deco?.[st]))}</p>${me.fed ? `<p class="muted small">${esc(BEAST.fed)}</p>` : feedable.length ? `<div class="chips">${feedable.map(id => `<button class="chip" data-bs-feed="${id}" ${snap.here ? '' : 'disabled'}>${esc(nameOf(id))}</button>`).join('')}</div>` : `<p class="muted small">${esc(BEAST.noFood)}</p>`}`;
  }
  if (key === 'kinder') {
    const k = me.kinder;
    return k ? (k.ready ? `<button class="btn small primary" data-bs="kinder_take">${esc(BEAST.kinderTake(PETS[k.pet]?.name))}</button>` : `<p class="small">${esc(BEAST.kinderWait(PETS[k.pet]?.name, untilText(k.until)))}</p>`)
      : `<button class="btn small primary" data-bs="kinder_put" ${snap.here && me.kinder_left > 0 ? '' : 'disabled'} data-here="동무 맡기기">${esc(BEAST.kinderPut(r.kinder?.cost))}</button> <span class="muted small">${esc(BEAST.kinderLeft(me.kinder_left))}</span>`;
  }
  if (key === 'stall') {
    const mine = me.stall ? `<p class="small">${esc(BEAST.myStall)} ${esc(nameOf(me.stall.item))} ×${me.stall.qty} · ${fmt.jeon(me.stall.price)} · ${esc(untilText(me.stall.until))} <button class="btn small" data-bs="stall_take">${esc(BEAST.stallTake)}</button></p>`
      : `<button class="btn small" data-bs="stall_put" ${snap.here ? '' : 'disabled'} data-here="가판 펼치기">${esc(BEAST.stallPut)}</button>`;
    const sl = (snap.stall_list || []).filter(o => !o.mine).map(o => `<li class="bs-stl ${rarRow(o.item)}"><span>${esc(nameOf(o.item))} ×${o.qty} · ${fmt.jeon(o.price)} · <span class="muted">${esc(o.seller || '')}</span></span><button class="btn small" data-bs-buy="${o.offer}" ${snap.here ? '' : 'disabled'} data-here="가판에서 사기">${esc(BEAST.buy)}</button></li>`).join('');
    return `${mine}${sl ? `<ul class="item-list bs-stalls">${sl}</ul>` : `<p class="muted small">${esc(BEAST.noStall)}</p>`}`;
  }
  if (key === 'talk') return snap.here ? `<div class="bs-chat"><ul>${chatHtml()}</ul><form class="bs-say"><input name="t" maxlength="500" autocomplete="off" placeholder="${esc(BEAST.chatPh)}"><button class="btn small primary" type="submit">${esc(BEAST.chatSend)}</button></form></div>` : `<p class="muted small">${esc(BEAST.far)}</p>`;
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
}

function draw() {
  if (!el) return;
  if (!snap.open) { el.innerHTML = head() + `<div class="panel"><p class="muted">${esc(BEAST.closed)}</p></div>`; return; }
  const r = snap.rules || {}, me = snap.me || {}, care = snap.care || {}, st = Math.max(0, care.stage || 0);
  const rd = snap.ride, main = rd?.side === 'main', rHere = main ? snap.mirror_name : snap.region_name, rPrev = main ? rd?.mirror_name : rd?.from_name;
  const ride = rd ? (rd.used ? `<span class="muted small">${esc(BEAST.rideUsed)}</span>` : `<button class="btn small" data-bs="ride" ${rd.at ? '' : 'disabled'} data-here="지름길 타기" title="${esc(BEAST.rideLine(rHere, rPrev))}">${esc(BEAST.ride(rd.at === 'here' ? rPrev : rHere))}</button>`) : '';
  const draft = $('.bs-say input', el)?.value || '';
  const hots = Object.entries(HOTS).map(([k, [gx, gy]]) => { const [x, y] = iso(gx, gy); const t = POPS[k] ? POPS[k]() : r.seats?.[k]; return t ? `<button type="button" class="bs-hot" data-bs-hot="${k}" style="left:${(x / CROP.w * 100).toFixed(2)}%;top:${(y / CROP.h * 100).toFixed(2)}%" aria-label="${esc(t)}"><span>${esc(t)}</span></button>` : ''; }).join('');
  const where = `${BEAST.where(snap.region_name, untilText(snap.leave_at))}${snap.mirror_name ? ' ' + BEAST.mirrorLine(snap.mirror_name) : ''}`;
  el.innerHTML = head(snap.region_name) + `
    <div class="bs-wrap">
      <div class="bs-scene${zoomOn() ? ' zoom' : ''}" style="${zoomStyle()}"><div class="bs-zoom"><canvas width="${CROP.w}" height="${CROP.h}"></canvas><div class="bs-tags"></div><div class="bs-hots">${hots}</div></div></div>
      <div class="bs-bar">
        <span class="bs-where">${esc(where)}${helpQ([snap.here ? '' : BEAST.far, BEAST.nextLine((snap.next || []).map(x => x.name || nameOf(x))), BEAST.hotTip].filter(Boolean).join(' '), '짐승이 머무는 곳')}</span>
        ${snap.here ? '' : `<button class="btn small" data-bs-map="${esc(snap.region)}">${esc(BEAST.toMap)}</button>`}
        ${ride}
        <button class="btn small ghost" data-bs-zoom>${esc(zoomOn() ? BEAST.zoomAll : BEAST.zoomBack)}</button>
      </div>
      <div class="bs-grid">
        ${fold('bs-talk', BEAST.chatTitle, section('talk'), { open: true })}
        ${fold('bs-emote', BEAST.emoteTitle, section('emote'), { open: true, sum: snap.more ? BEAST.more(snap.more) : '' })}
        ${fold('bs-seats', BEAST.seatTitle, section('seats'), { sum: me.seat ? r.seats?.[me.seat] : BEAST.noSeat })}
        ${fold('bs-feed', BEAST.careTitle, section('feed'), { sum: `${st}단계${me.fed ? ' · ' + BEAST.fedShort : ''}`, help: BEAST.careTip })}
        ${fold('bs-kinder', BEAST.kinderTitle, section('kinder'), { sum: me.kinder ? (me.kinder.ready ? BEAST.kinderReady : BEAST.kinderBusy) : BEAST.kinderLeft(me.kinder_left), help: BEAST.kinderNote(r.kinder) })}
        ${fold('bs-stall', BEAST.stallTitle, section('stall'), { sum: BEAST.stallSum(snap.stalls), help: BEAST.stallNote(snap.stalls, r.stall) })}
      </div>
    </div>`;
  cv = $('.bs-scene canvas', el);
  const inp = $('.bs-say input', el); if (inp && draft) inp.value = draft;
  const ul = $('.bs-chat ul', el); if (ul) ul.scrollTop = ul.scrollHeight;
  if (pop && !pop.lay.isConnected) pop = null;
  if (pop) { const box = $('.bs-pop-in', pop.lay); if (box) box.innerHTML = section(pop.key); }
  paint();
}

const ZOOM = { x: 230, y: 70, w: 620, h: 420 };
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
  const seat = t.closest('[data-bs-seat]'); if (seat) return doAct('seat', { seat: seat.dataset.bsSeat });
  const em = t.closest('[data-bs-emote]');
  if (em) { const k = em.dataset.bsEmote, to = snap.rules?.emotes?.[k]?.to; if (to && !target) return toast(BEAST.pickTarget, 'error'); return doAct('emote', { key: k, to: to ? target : null }, () => { const s = spots.find(x => x.f.me); if (s) { fx.push({ key: FX_OF(k), x: s.x, y: s.y, until: Date.now() + 2400 }); } }); }
  const fd = t.closest('[data-bs-feed]'); if (fd) { if (!(await ask(BEAST.feedAsk(nameOf(fd.dataset.bsFeed))))) return; return doAct('feed', { item: fd.dataset.bsFeed }, () => toast(BEAST.fedOk, 'ok')); }
  if (t.closest('[data-bs-zoom]')) { try { localStorage.setItem('yh-bs-zoom', zoomOn() ? '0' : '1'); } catch {} return draw(); }
  const hot = t.closest('[data-bs-hot]'); if (hot) return openPop(hot.dataset.bsHot);
  const by = t.closest('[data-bs-buy]'); if (by) return buyStall(by.dataset.bsBuy);
  const b = t.closest('[data-bs]'); if (!b) return;
  const a = b.dataset.bs;
  if (a === 'kinder_take') return doAct(a, {}, r => toast(BEAST.kinderGot(PETS[r.pet]?.name, r.item_name), 'ok', 6000));
  if (a === 'stall_take') { if (!(await ask(BEAST.stallTakeAsk))) return; return doAct(a); }
  if (a === 'ride') { const rd = snap.ride, main = rd?.side === 'main'; if (!(await ask(BEAST.rideAsk(rd?.at === 'here' ? (main ? rd.mirror_name : rd.from_name) : (main ? snap.mirror_name : snap.region_name))))) return; if (busy) return; busy = true; try { const r = await act('world_beast_travel'); toast(BEAST.rideOk(r.location), 'ok'); } catch (er) { toast(er.message, 'error'); } finally { busy = false; } return reload(); }
  if (a === 'kinder_put') return pickPet();
  if (a === 'stall_put') return pickStall();
}

async function pickPet() {
  let ps; try { ps = await rpc('world_pet_snapshot'); } catch (e) { return toast(e.message, 'error'); }
  const mine = (ps.mine || []).filter(p => PETS[p.id]);
  if (!mine.length) return toast(BEAST.noPet, 'error');
  const lay = openLayer({ title: BEAST.kinderTitle, body: `<p class="muted small">${esc(BEAST.kinderNote(snap.rules?.kinder))}</p><div class="chips">${mine.map(p => `<button class="chip" data-bs-pet="${p.id}">${esc(p.nick || PETS[p.id].name)}</button>`).join('')}</div>` });
  lay.addEventListener('click', ev => { const c = ev.target.closest('[data-bs-pet]'); if (!c) return; lay.close(); doAct('kinder_put', { pet: c.dataset.bsPet }, () => toast(BEAST.kinderOk, 'ok')); });
}

function buyStall(id) {
  const o = (snap.stall_list || []).find(x => x.offer === id); if (!o) return;
  const lay = openLayer({ title: nameOf(o.item), body: `<form class="bs-stall"><p class="small">${esc(BEAST.buyLine(o.seller, o.price, snap.rules?.stall))}</p><label>${esc(BEAST.qty)} <input name="qty" type="number" min="1" max="${o.qty}" value="1"></label> <button class="btn primary small" type="submit">${esc(BEAST.buy)}</button></form>` });
  $('form', lay).addEventListener('submit', ev => { ev.preventDefault(); const q = Math.max(1, Math.min(o.qty, Number(ev.target.qty.value) || 1)); lay.close(); doAct('stall_buy', { offer: id, qty: q }, r => toast(r.content || BEAST.bought, 'ok')); });
}

function pickStall() {
  const inv = store.character?.inventory || {}, list = Object.entries(inv).filter(([, n]) => n > 0).map(([id, n]) => ({ id, have: n }));
  openItemPick({ title: BEAST.stallPut, rows: pickRows(list, catalogList() || []), note: BEAST.stallNote(snap.stalls, snap.rules?.stall), onDone: id => {
    const have = inv[id] || 1;
    const lay = openLayer({ title: nameOf(id), body: `<form class="bs-stall"><label>${esc(BEAST.qty)} <input name="qty" type="number" min="1" max="${have}" value="1"></label> <label>${esc(BEAST.price)} <input name="price" type="number" min="1" value="10"></label> <button class="btn primary small" type="submit">${esc(BEAST.stallPut)}</button></form>` });
    $("form", lay).addEventListener('submit', ev => { ev.preventDefault(); const f = ev.target; lay.close(); doAct('stall_put', { item: id, qty: Number(f.qty.value), price: Number(f.price.value) }, () => toast(BEAST.stallOk, 'ok')); });
  } });
}

document.addEventListener('submit', async e => {
  if (!el || !e.target.matches?.('.bs-say') || !el.contains(e.target)) return;
  e.preventDefault();
  const inp = e.target.t, text = inp.value.trim(); if (!text) return;
  try { const r = await rpc('world_chat_send', { p_channel: 'beast', p_content: text, p_recipient_name: null }); inp.value = ''; if (r?.id && !chat.some(m => m.id === r.id)) { addLine({ id: r.id, who: store.user?.id, name: r.sender_name, content: r.content, at: r.created_at, kind: 'say' }); const s = spots.find(x => x.f.me); if (s) bubble(s, text.length > 40 ? text.slice(0, 39) + '…' : text, 'say'); } }
  catch (er) { toast(er.message, 'error'); }
});
document.addEventListener('change', e => {
  if (!el || !el.contains(e.target)) return;
  if (e.target.matches('[data-bs-to]')) { target = e.target.value || null; paint(); $$('[data-bs-emote]', el).forEach(b => { b.toggleAttribute('data-need', !target && !!snap.rules?.emotes?.[b.dataset.bsEmote]?.to); }); }
  if (e.target.matches('[data-bs-quiet]')) doAct('quiet', { on: e.target.checked });
});
