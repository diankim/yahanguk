import { rpc, act, store, on, esc, icon, $, $$, toast, guard, ask, openModal, openLayer, closeModal, nameOf, GRADES, userScrolledSince } from '../core.js';
import { messDust } from '../hud.js';
import { loading, errorBox, panel, catItem, foldPanel, foldOpen, loadPrices, catalogList } from './common.js';
import { listFilterHtml, bindListFilter, qtyHtml, bindQty, qtyOf, openItemPick, pickRows } from './itempick.js';
import { giveable } from './services.js';
import { makeRoom, TW, TH, WALLH, ZU, PAD, fishIcon } from '../housing/render.js';
import { FUR, WALL, PAPER, GROUND, footCells, footOne, isPartition, edgeKeys } from '../housing/furniture.js';
import { PETS, PET_SKINS, drawPet, drawEffect, petImage } from '../housing/petsprite.js';
import { drawAvatar, registerDesigns } from '../housing/avatarsprite.js';
import { lieSprite } from '../housing/shelter.js';
import { cardName } from './card.js';
import { GAMEDATA } from '../gamedata.js';
import { petLine, CAPS } from '../housing/petlines.js';
import { openGallery, pickDrawing, openViewer } from './drawings.js';
import { idOf, placedCounts, rememberHome } from '../housing/count.js';
import { helpQ, helpLine } from '../tips.js';
import { openDesignReport, wornDesigns } from './outfitdesign.js';
import { reportFlag, pickReport } from '../reportflag.js';
import { registerFurns } from '../housing/furndef.js';
import { kinLook, kinLookOf, kinFaceOf, kinTalk, kinGreet, kinWear, kinRoom, kinGift, openKinDress } from '../kin.js';
import { KIN } from '../rules.js';
import { kinTokenSvg } from '../kintoken.js';
import { loadBond } from '../bond.js';
import { BEAST, BOND_EMOTE, PET_SKIN, CABIN, MASIL, YARD, WELL, STORE_KINDS, storeKindOf, FURN_KINDS, furnKindOf, HOUSE_MOVE, HOUSE_SPLIT, PET_CLIMB, ROOM_LIGHT_TEXT } from '../rules.js';
import { ROOM_LIGHT } from '../housing/roomlight.js';
import { furnPic } from '../housing/thumbs.js';
import { yardDefs, yardEnv, paintYard, paintIndoor } from '../housing/yardscene.js';

const DEFS = { FUR, WALL, PAPER, GROUND };
on('env', () => { if (cv?.isConnected) paint(); });
const GRADE = GRADES;
const KINDS = GAMEDATA.kinds || {};
const KIND_CAP = [0, 4, 3, 2, 1, 1];
const kindCap = g => snap?.kind_caps?.[g - 1] ?? KIND_CAP[g];
const GATE = [['open', '활짝 엶', '누구나 구경'], ['friends', '벗에게만', '친구만 구경'], ['closed', '닫음', '나만 구경']];
const FOODS = ['pet_food', 'treat_fish', 'treat_rice', 'treat_honey', 'treat_herb', 'treat_meat', 'treat_box'];
const PAL_TABS = [['floor', '가구'], ['rug', '깔개'], ['wall', '벽걸이'], ['paper', '벽지'], ['ground', '바닥재']];
const YARD_TABS = [['floor', '가구'], ['paper', YARD.fence], ['ground', YARD.ground]];
const palTabs = () => (isYard() ? YARD_TABS : PAL_TABS);
const gradeOf = id => (id.startsWith('hp_') ? PAPER[id.slice(3)] : id.startsWith('hg_') ? GROUND[id.slice(3)] : FUR[id.slice(3)] || WALL[id.slice(3)])?.grade || 1;
const furName = id => (id.startsWith('hp_') ? PAPER[id.slice(3)] : id.startsWith('hg_') ? GROUND[id.slice(3)] : FUR[id.slice(3)] || WALL[id.slice(3)])?.name || nameOf(id);

let ex = 0, cabin = false, el = null, ownerArg = null, snap = null, room = null, cv = null, raf = null, lastDraw = 0, cur = 0;
let state = null, orig = null, editing = false, pick = null, sel = null, palTab = 'floor', dirty = false;
let pets = [], fx = [], poops = [], folks = [];
let bondP = null, emoteLeft = 0, emoteBusy = false, yv = null, roamT = null, roamAt = 0;
const housePets = () => (snap?.pets || (snap?.pet ? [snap.pet] : [])).filter(p => PETS[p.id]);
const petKey = p => `${p.keeper || ''}:${p.id}`;
const findPet = k => housePets().find(p => petKey(p) === k);
const houseKin = () => (snap?.kin || []).filter((k, i, a) => kinLook(k.npc) && a.findIndex(x => x.npc === k.npc) === i);
const findKin = o => houseKin().find(k => k.owner === o);

const HEAD_ICO = () => cabin ? 'ship' : 'home';
const HEAD_NAME = () => cabin ? (CABIN.name || '객실') : '별채';
const wellOf = () => snap?.well ? { relics: snap.well.relics || [], stage: WELL.wellStage(snap.well.deep) } : null;
const isYard = () => !cabin && !!curRoom()?.yard;
const traitsOf = id => catItem(id)?.equipment_traits || (/^hf_fd\d+$/.test(id) ? { cabin: true } : undefined);
const placeOk = id => { const t = traitsOf(id); if (cabin) return !!t?.cabin; if (t?.ship_only) return false; return isYard() ? !!t?.yard : t?.yard !== 'only'; };
const gifts = () => (cabin ? [] : snap?.gifts || []).filter(g => PETS[g.id]);
const guests = () => (cabin ? [] : snap?.guests || []).filter(g => PETS[g.id] && (g.room ?? 0) === (curRoom()?.room ?? 0));
let firstLoad = true;
export async function render(root, sub) {
  cabin = /^cabin/.test(sub || ''); el = root; ownerArg = (cabin ? (sub || '').slice(6) : sub) || null; cur = 0; firstLoad = true; editing = false; pick = null; sel = null; dirty = false; pets = []; fx = [];
  el.innerHTML = `<div class="view-head"><div><p class="eyebrow">${icon(HEAD_ICO(), 14)} ${HEAD_NAME()}</p><h1>${HEAD_NAME()}</h1></div></div>${loading()}`;
  await reload();
}
export function destroy() { cancelAnimationFrame(raf); raf = null; el = null; cv = null; clearTimeout(roamT); roamT = null; }

async function reload() {
  if (!el) return;
  loadBond().then(b => { bondP = b?.bond?.partner_id || null; emoteLeft = b?.bond?.emote_left ?? 0; }).catch(() => {});
  try {
    const pre = store.houseSnap; store.houseSnap = null;
    snap = cabin ? await rpc('world_cabin_view', { p_owner: ownerArg }) : pre && pre.owner === ownerArg && Date.now() - pre.at < 10000 ? pre.snap : await rpc('world_housing_snapshot', { p_owner: ownerArg });
    if (!cabin && (!ownerArg || snap.role === 'owner')) rememberHome(snap);
    if (!el) return;
    if (!snap.open) return cabin ? drawCabinClosed() : drawClosed();
    if (firstLoad && snap.first_room != null) cur = snap.first_room;
    firstLoad = false;
    resetState(); draw();
  } catch (e) { if (el) el.innerHTML = `<div class="view-head"><div><p class="eyebrow">${icon(HEAD_ICO(), 14)} ${HEAD_NAME()}</p><h1>${HEAD_NAME()}</h1></div></div>${errorBox(e.message)}${cabin ? `<p class="muted small">${esc(CABIN.viewTip || '')}</p><a class="btn small" href="#/port">${icon('ship', 14)} 항구로</a>` : ''}`; }
}
function resetState() {
  registerFurns(snap.furns);
  const cl = o => JSON.parse(JSON.stringify(o || []));
  const rs = roomsOf(); if (!rs[cur]?.open || rs[cur]?.why) cur = 0;
  const cr = curRoom();
  state = { items: cl(snap.items).filter(inRoom).map(it => it.f ? { ...it } : it), wall: cl(snap.wall).filter(inRoom), paper: cr.paper, ground: cr.ground };
  orig = counts(state); dirty = false; sel = null; pick = null;
  if (!cabin && snap.role === 'owner') rememberHome(snap);
  room = makeRoom(cr.size || snap.size, isYard() ? { ...DEFS, ...yardDefs(cr.size) } : cabin ? DEFS : { ...DEFS, topPad: ROOM_SKY });
  setupPet();
  setupFolks();
  roamSched();
}

function drawCabinClosed() {
  const nx = snap.next;
  const why = snap.why === 'no_ship' ? `아직 배가 없습니다. 조선소가 있는 항구에서 ${esc(GAMEDATA.trade?.ships?.[0]?.name || '나룻배')}를 받으세요.` : esc(CABIN.small || '');
  el.innerHTML = `<div class="view-head"><div><p class="eyebrow">${icon('ship', 14)} ${HEAD_NAME()}</p><h1>아직 객실이 없습니다</h1></div></div>
    <div class="notice">${icon('ship', 18)}<div><b>${why}</b><span>${esc(CABIN.nextLine ? CABIN.nextLine(nx) : '')} ${esc(Object.entries(CABIN.cap || {}).map(([n, c]) => `${n}×${n} 가구 ${c}`).join(' · '))}</span></div></div>
    <div class="btn-row"><a class="btn small" href="#/port">${icon('ship', 14)} 항구로</a><a class="btn small" href="#/house">${icon('home', 14)} 별채로</a></div>`;
}
function drawClosed() {
  const q = snap.quest || {}, c = store.character || {};
  const store_ = Object.entries(snap.store || {}).filter(([, n]) => n > 0);
  el.innerHTML = `<div class="view-head"><div><p class="eyebrow">${icon('home', 14)} 별채</p><h1>아직 별채가 없습니다</h1></div></div>
    <div class="notice">${icon('help', 18)}<div><b>본부 객사의 「객사 별채」 퀘스트</b><span>주 이야기 4장 「북령의 얼음 인장」을 마치고 Lv15가 되면 본부 객사의 살림꾼 순덕에게서 받을 수 있습니다. 부적목·황지를 채집하고 오방색 방석을 만든 뒤 수리비 1,000전을 치르면 6×6 별채와 기본 세트 「단청 별채」를 받습니다.</span></div></div>
    ${panel('지금 내 상태', `<ul class="hs-req"><li class="${c.level >= 15 ? 'ok' : 'no'}">레벨 15 이상 (지금 Lv.${c.level || 1})</li><li class="${q.step ? 'ok' : ''}">퀘스트 ${q.done ? '마침' : q.step ? `${q.step}장면까지 보고함` : '받지 않음'}</li></ul>
      <p class="muted small">일지 › 보조 퀘스트의 「생활」 칸에서도 볼 수 있습니다.</p>
      <div class="btn-row"><button class="btn small" id="hs-go-dorm">${icon('map', 14)} 본부 객사 지도에서 보기</button><button class="btn small" id="hs-go-log">${icon('scroll', 14)} 일지 › 보조 퀘스트</button></div>`, { ico: 'scroll' })}
    ${mergePanel()}
    ${panel('그림첩', `<p class="muted small">별채가 없어도 도트 그림을 그려 모으고 친구에게 보낼 수 있습니다. 별채를 얻으면 그림 액자에 걸 수 있습니다.</p><button class="btn small" id="hs-book">${icon('palette', 15)} 그림첩</button>`, { ico: 'palette' })}
    ${panel('초상 화첩', `<p class="muted small">이야기에서 만난 인물의 초상을 모읍니다. 별채가 없어도 볼 수 있고, 액자는 별채를 얻은 뒤에 꺼낼 수 있습니다.</p><button class="btn small" id="hs-portrait">${icon('scroll', 15)} 초상 화첩</button>`, { ico: 'scroll' })}
    ${panel('꼬마 동무', `<p class="muted small">별채가 없어도 동무를 모으고 한 마리를 데리고 다닐 수 있습니다(조사원 카드에 함께 보입니다).</p><button class="btn small" id="hs-pets">${icon('heart', 15)} 동무 도감</button>`, { ico: 'heart' })}
    ${store_.length ? panel('곳간에 쌓인 가구', `<p class="muted small">별채를 얻기 전에 받은 가구입니다. 별채를 얻으면 꺼내 놓을 수 있습니다.</p><ul class="hs-list">${store_.map(([id, n]) => `<li>${esc(furName(id))} ×${n}</li>`).join('')}</ul>`, { ico: 'chest' }) : ''}`;
  $$('[data-merge]', el).forEach(b => b.addEventListener('click', () => guard(b, () => mergeAct(b, b.dataset.merge))));
  $('#hs-pets')?.addEventListener('click', openPets);
  petsFocus();
  $('#hs-book')?.addEventListener('click', () => openGallery());
  $('#hs-portrait')?.addEventListener('click', () => import('./portraits.js').then(m => m.openPortraitBook()));
  $('#hs-go-dorm')?.addEventListener('click', () => import('./map.js').then(m => { m.focusRegion('hq_dorm'); window.yahangGo('map', 'world'); }));
  $('#hs-go-log')?.addEventListener('click', () => window.yahangGo('log', 'side'));
}

const counts = placedCounts;
const HR = GAMEDATA.houseRooms || {};
const STAIR = HR.stair;
const ROAM_MS = 600000;
const roamSlot = () => Math.floor(Date.now() / ROAM_MS);
const roamHash = t => { let h = 2166136261; for (let i = 0; i < t.length; i++) { h ^= t.charCodeAt(i); h = Math.imul(h, 16777619); } return h >>> 0; };
const roamOk = () => roomsOf().filter(r => r.open && !r.why).map(r => r.room);
function roamOf(id, list, fixed) {
  const ok = roamOk(), rs = (list || []).filter(r => ok.includes(r));
  return rs.length < 2 ? (fixed || 0) : rs[roamHash(`${id}:${roamSlot()}`) % rs.length];
}
const petRoom = p => roamOf('p:' + petKey(p), p.rooms, p.room);
const kinRoomOf = k => roamOf('kin:' + k.owner, k.rooms, k.room);
const lookRoom = () => roamOf('look:' + (snap?.owner_id || ''), snap?.look_rooms, snap?.look_room);
const roomsOf = () => snap?.rooms || [{ room: 0, name: '안채', open: true, size: snap?.size, cap: snap?.cap, paper: snap?.paper, ground: snap?.ground, next: snap?.next }];
const curRoom = () => roomsOf()[cur] || roomsOf()[0];
const inRoom = x => (x?.m || 0) === cur;
const capOfSize = (n, i = 0) => HR.rooms?.[i]?.cap?.[n] || HR.cap?.[n] || 0;
const roomMul = () => (cur ? (snap?.kind_caps?.[0] || 4) / 4 : 1);
const haveAll = id => (snap.bag?.[id] || 0) + (snap.store?.[id] || 0) + (orig[id] || 0);
const left = id => haveAll(id) - (counts(state)[id] || 0);
const dimsOf = it => { const f = FUR[it.k]; return (it.r || 0) % 2 ? [f.D, f.W] : [f.W, f.D]; };
function validate(st) {
  const N = room.N, occ = new Set(), tops = new Set(), surf = new Set(), cap = curRoom().cap;
  for (const it of st.items) {
    const f = FUR[it.k]; if (!f) return '알 수 없는 가구가 있습니다.';
    if (it.k === STAIR && cur) return `${f.name}은(는) 안채에만 놓을 수 있습니다.`;
    const [w, d] = dimsOf(it);
    const ft0 = footCells(f, it.r || 0);
    if (ft0?.size ? [...ft0].some(c => { const [fx, fy] = c.split(',').map(Number); return it.x + fx < 0 || it.y + fy < 0 || it.x + fx >= N || it.y + fy >= N; }) : (it.x < 0 || it.y < 0 || it.x + w > N || it.y + d > N)) return '방 밖으로 나갑니다.';
    if (it.e) {
      if (!isPartition(f)) return '칸 경계에는 칸막이만 세울 수 있습니다.';
      if ((it.r || 0) % 2 ? it.x < 1 : it.y < 1) return '벽에 붙은 선에는 칸막이를 세울 수 없습니다.';
      for (const key of edgeKeys(it, f)) { if (occ.has(key)) return '칸막이끼리 겹칩니다.'; occ.add(key); }
      continue;
    }
    const ft = footCells(f, it.r || 0);
    for (let x = it.x; x < it.x + w; x++) for (let y = it.y; y < it.y + d; y++) {
      const key = `${x},${y}`;
      if (ft && !ft.has(`${x - it.x},${y - it.y}`)) continue;
      if (f.layer === 'surface') { if (surf.has(key)) return '한 자리에 소품을 둘 올릴 수 없습니다.'; surf.add(key); }
      else { const kk = `${f.layer === 'rug' ? 'r' : 'f'}${key}`; if (occ.has(kk)) return '다른 가구와 겹칩니다.'; occ.add(kk); if (f.layer !== 'rug' && f.top > 0) tops.add(key); }
    }
  }
  for (const it of st.items) if (FUR[it.k].layer === 'surface' && !tops.has(`${it.x},${it.y}`)) return '소품은 탁자·서안·서가처럼 윗면이 있는 가구 위에만 올릴 수 있습니다.';
  if (isYard() && st.wall.length) return YARD.noWall;
  const ws = [];
  for (const w of st.wall) {
    const d = WALL[w.k]; if (!d) return '알 수 없는 장식이 있습니다.';
    if (w.t < 0 || w.t + d.w > N + 1e-9 || w.z < 4 || w.z + d.h > 75) return '벽 밖으로 나갑니다.';
    for (const o of ws) if (o.side === w.side && w.t < o.t + o.w && o.t < w.t + d.w && w.z < o.z + o.h && o.z < w.z + d.h) return '벽 장식이 서로 겹칩니다.';
    ws.push({ side: w.side, t: w.t, z: w.z, w: d.w, h: d.h });
  }
  if (st.items.length + st.wall.length > cap) return `이 방에는 가구를 ${cap}개까지 놓을 수 있습니다.`;
  const c = counts(st);
  for (const id of Object.keys(c)) if (!placeOk(id)) return cabin ? `${furName(id)}은(는) 배 객실에 놓을 수 없습니다.` : traitsOf(id)?.ship_only ? `${furName(id)}은(는) 배 객실에만 놓을 수 있습니다.` : isYard() ? YARD.notYard(furName(id)) : YARD.onlyYard(furName(id));
  for (const [id, n] of Object.entries(c)) {
    if (id.startsWith('hf_') && n > kindCap(gradeOf(id))) return `${furName(id)}은(는) 한 방에 ${kindCap(gradeOf(id))}개까지 놓을 수 있습니다.`;
    if (n > haveAll(id)) return `${furName(id)}이(가) 모자랍니다.`;
  }
  return null;
}
function tryChange(fn) {
  const keep = JSON.stringify(state);
  fn();
  const msg = validate(state);
  if (msg) { const k = JSON.parse(keep); state.items = k.items; state.wall = k.wall; state.paper = k.paper; state.ground = k.ground; sel = null; toast(msg, 'error'); return false; }
  dirty = true; return true;
}

function draw() {
  if (!el || !snap) return;
  const me = snap.role === 'owner', can = !!snap.role, edBlock = snap.edit_block;
  const cr = curRoom();
  el.innerHTML = `${cabin ? cabinHead(can, edBlock) : `<div class="view-head"><div><p class="eyebrow">${icon('home', 14)} 별채 · ${esc(cr.name || '안채')} ${cr.size}×${cr.size}</p><h1>${esc(snap.owner_name)}${snap.mate_name ? `·${esc(snap.mate_name)}` : ''}의 별채</h1>
      <p class="muted small">발걸음 오늘 ${snap.visits_today} · 전체 ${snap.visits_total} · 대문 ${esc(GATE.find(g => g[0] === snap.gate)?.[1] || '')}${snap.yard_env?.site_name ? ` · 자리 ${esc(snap.yard_env.site_name)}` : ''}</p></div>
    <div class="head-actions">${can ? `<button class="btn small ${editing ? 'primary' : ''}" id="hs-edit" ${edBlock && !editing ? 'disabled' : ''} title="${esc(edBlock || '가구를 놓고 옮깁니다')}">${icon('hammer', 15)} ${editing ? '꾸미는 중' : '꾸미기'}</button>` : ''}
      ${can ? `<button class="btn small" id="hs-book">${icon('palette', 15)} 그림첩</button><button class="btn small" id="hs-furn">${icon('hammer', 15)} 가구 도안</button>` : ''}<a class="btn small" id="hs-garden" href="#/garden${ownerArg ? '/' + esc(ownerArg) : ''}">${icon('leaf', 15)} 뒤뜰 밭</a>${me ? `<button class="btn small" id="hs-store">${icon('chest', 15)} 곳간</button><button class="btn small" id="hs-pets">${icon('heart', 15)} 동무</button><button class="btn small" id="hs-portrait">${icon('scroll', 15)} 초상 화첩</button>` : ''}</div></div>
    ${roomBar()}`}
    ${can && edBlock && !editing ? `<p class="muted small hs-why">${esc(edBlock)}</p>` : ''}
    <div class="hs-wrap ${editing ? 'editing' : ''}">
      <div class="hs-stage"><div class="frame-c"><i></i><i></i><i></i><i></i></div>${zoomable() ? `<div class="hs-yv" id="hs-yv"><canvas id="hs-cv" aria-label="${esc(snap.owner_name)}의 ${isYard() ? '마당' : '별채'}"></canvas><div class="hs-zoom"><button type="button" class="icon-btn" data-yz="in" aria-label="크게" title="크게">${icon('plus', 16)}</button><button type="button" class="icon-btn" data-yz="out" aria-label="작게" title="작게">${icon('minus', 16)}</button><button type="button" class="icon-btn" data-yz="fit" aria-label="처음 배율" title="처음 배율">${icon('refresh', 16)}</button></div>${editing ? resetBtn() : ''}</div>` : `<canvas id="hs-cv" aria-label="${esc(snap.owner_name)}의 별채"></canvas>`}${editing ? toolbar() : ''}${editing || !designRows().length ? '' : reportFlag('data-hrep', '도안 제보')}</div>
      ${editing ? palette() : ''}
      ${!editing ? `<div data-hs-rows style="display:contents">${rowsHtml()}</div>` : ''}
    </div>
    ${me && !editing && !cabin ? ownerPanel() : ''}
    ${me && !editing && !cabin ? `<div class="grid-2">${movePanel()}${mergePanel()}</div>` : ''}
    ${cabin ? cabinFoot() : guestbook()}`;
  cv = $('#hs-cv'); fit(); paint(true); loop();
  bind();
}
function cabinHead(can, edBlock) {
  const sh = snap.ship || {}, cr = curRoom();
  return `<div class="view-head"><div><p class="eyebrow">${icon('ship', 14)} ${esc(sh.kind || '')} · ${esc(CABIN.sizeLine(cr.size, cr.cap))}</p><h1>${esc(sh.name || snap.owner_name)}의 ${HEAD_NAME()}</h1>
      <p class="muted small">${esc(snap.owner_name)}의 배 · ${esc(sh.status === 'docked' ? sh.port_name || '' : '물길 위')}</p></div>
    <div class="head-actions">${can ? `<button class="btn small ${editing ? 'primary' : ''}" id="hs-edit" ${edBlock && !editing ? 'disabled' : ''} title="${esc(edBlock || CABIN.editTip || '')}">${icon('hammer', 15)} ${editing ? '꾸미는 중' : '꾸미기'}</button><button class="btn small" id="hs-store">${icon('chest', 15)} 곳간</button>` : ''}<a class="btn small" href="#/port">${icon('ship', 15)} 항구</a><a class="btn small" href="#/house">${icon('home', 15)} 별채</a></div></div>`;
}
function cabinFoot() {
  if (editing) return '';
  const me = snap.role === 'owner';
  const gate = me ? `<p class="muted small">객실 공개 ${helpQ(CABIN.gateTip, '객실 공개')}</p><div class="chips">${(CABIN.gates || []).map(([k, l, d]) => `<button class="chip-btn ${(snap.gate || 'party') === k ? 'on' : ''}" data-cgate="${k}" title="${esc(d)}">${esc(l)}</button>`).join('')}</div>` : '';
  return panel(HEAD_NAME(), `${gate}<p class="muted small">${esc(CABIN.nextLine(snap.next))}</p><p class="muted small">${esc(me ? CABIN.editTip : CABIN.viewTip)}</p>`, { ico: 'ship' });
}
const lightOf = r => snap?.lights?.[r] ?? ROOM_LIGHT.def;
function openLightPop(it) {
  const v0 = lightOf(cur), nm = FUR[it.k]?.name || '', yd = isYard(), T = ROOM_LIGHT_TEXT, nmT = yd ? T.yardName : T.name;
  openModal({ title: nmT, body: `<p class="muted small">${esc(nm)} · ${esc(curRoom().name || '')}</p>
    <div class="hs-light"><input type="range" id="hs-light" min="0" max="100" step="5" value="${v0}" aria-label="${esc(nmT)}"><b id="hs-light-v">${esc((yd ? T.yardPct : T.pct)(v0))}</b></div>
    <p class="muted small">${esc(yd ? T.yardPop : T.pop)}</p>` });
  const r = $('#hs-light'), room = cur; if (!r) return;
  r.addEventListener('input', () => { const v = Number(r.value); snap.lights = { ...(snap.lights || {}), [room]: v }; const t = $('#hs-light-v'); if (t) t.textContent = (yd ? T.yardPct : T.pct)(v); paint(); });
  r.addEventListener('change', () => {
    const v = Number(r.value); clearTimeout(lightT);
    lightT = setTimeout(async () => { try { const res = await rpc('world_housing_light', { p_room: room, p_val: v }); if (res?.lights) snap.lights = res.lights; } catch (e) { toast(e.message, 'error'); } }, 400);
  });
}
let lightT = null;
function roomBar() {
  const rs = roomsOf(), me = snap.role === 'owner';
  const shown = rs.filter(r => r.open && (!r.why || me)).sort((a, b) => (b.yard ? 1 : 0) - (a.yard ? 1 : 0) || a.room - b.room);
  const cand = me ? rs.filter(r => !r.open && r.next) : [], ready = cand.filter(r => !r.next.why);
  const locks = ready.length ? ready : cand.slice(0, 1);
  if (shown.length < 2 && !locks.length) return '';
  return `<div class="chips hs-rooms">${shown.map(r => `<button class="chip-btn ${r.room === cur ? 'on' : ''}" data-room="${r.room}" title="${esc(r.why || `${r.name} ${r.size}×${r.size}`)}">${esc(r.name)} <small>${r.size}×${r.size}</small></button>`).join('')}${locks.map(l => `<button class="chip-btn" data-roominfo="${l.room}" title="${esc(l.name)} 여는 값">${icon('plus', 13)} ${esc(l.name)}</button>`).join('')}</div>`;
}
function openRoomInfo(i) {
  const r = roomsOf()[i], nx = r?.next; if (!r || !nx) return;
  const c = store.character || {}, lvOk = (c.level || 0) >= nx.level, mul = (snap?.kind_caps?.[0] || 4) / 4;
  const mats = Object.entries(nx.items || {}).map(([id, n]) => `${esc(nameOf(id))} ×${n}`).join(' · ');
  const why = nx.why || (!lvOk ? `Lv${nx.level}부터 열 수 있습니다.` : '') || snap.edit_block || '';
  openModal({ title: `${r.name} 열기`, body: `<p><b>${esc(r.name)}</b> ${nx.size}×${nx.size} · 놓을 수 있는 가구 ${capOfSize(nx.size, i) * mul} · 곳간 +${HR.store?.per_room || 0}칸</p>
    <p class="muted small">Lv${nx.level} · ${nx.gil.toLocaleString()}전 · ${mats}</p>
    ${r.yard ? `<p class="muted small">${esc(YARD.help)}</p>` : ''}
    ${HR.rooms?.[i]?.stair ? `<p class="muted small">${esc(`열면 「${FUR[STAIR]?.name || ''}」이(가) 곳간에 들어옵니다.`)} ${esc(roomsOf()[0]?.name || '')} 바닥에 놓아야 ${esc(r.name)}에 오를 수 있습니다.</p>` : ''}
    <p class="muted small">재료는 가방에서 먼저, 모자라면 창고에서 씁니다. 놓을 수 있는 가구 수·같은 가구 한도는 방마다 따로입니다.</p>
    ${why ? `<p class="bad-text small">${esc(why)}</p>` : ''}
    <div class="btn-row"><button class="btn small primary" id="hs-open" ${why ? 'disabled' : ''}>${esc(r.name)} 열기</button></div>` });
  $('#hs-open')?.addEventListener('click', e => guard(e.currentTarget, async () => {
    if (!(await ask(`${r.name}을(를) 열까요?\n${nx.gil.toLocaleString()}전과 ${Object.entries(nx.items || {}).map(([id, n]) => `${nameOf(id)} ×${n}`).join(', ')}이(가) 들어갑니다.`, { title: `${r.name} 열기`, ok: '열기' }))) return;
    const res = await act('world_housing_expand', { p_room: i }); closeModal(); cur = i; await reload(); return res;
  }));
}
async function goRoom(i) {
  const r = roomsOf()[i]; if (!r || i === cur) return;
  if (r.why) return toast(r.why, 'error');
  if (editing && dirty && !(await ask('저장하지 않은 배치가 있습니다. 버리고 다른 방으로 갈까요?', { title: '방 옮기기', ok: '버리고 옮기기', danger: true }))) return;
  cur = i; resetState(); draw();
}
function designRows() {
  const meId = store.character?.owner_id;
  const me = store.character?.character_name, here = new Set((snap?.items || []).map(i => i.k));
  const furns = Object.entries(snap?.furns || {}).filter(([k, f]) => here.has(k) && !f.gone && f.grp && f.a !== me).map(([, f]) => ({ id: f.grp, who: f.a, name: `가구 「${f.name}」` }));
  return (snap?.avatars || []).filter(a => a.id !== meId).flatMap(a => wornDesigns(a.look, snap.avatar_designs).map(w => ({ ...w, who: a.name }))).concat(furns);
}
function fit() {
  if (!cv || !room) return;
  ex = 0; cv.width = room.W; cv.height = room.H;
  const stage = cv.closest('.hs-stage'), cs = stage && getComputedStyle(stage);
  const box = (stage ? stage.clientWidth - parseFloat(cs.paddingLeft) - parseFloat(cs.paddingRight) : 0) || room.W * 2;
  if (isYard()) return fitYard(box);
  if (zoomable()) return fitRoomView(box);
  const raw = Math.min(box / room.W, (window.innerHeight * 0.72) / room.H);
  const s = raw >= 2 ? Math.min(4, Math.floor(raw)) : Math.max(1, raw);
  if (!cabin) { ex = Math.max(0, Math.floor((box / s - room.W) / 2)); cv.width = room.W + ex * 2; }
  cv.style.width = `${cv.width * s}px`; cv.style.height = `${room.H * s}px`;
}
const zoomable = () => isYard() || !cabin, ROOM_SKY = 110;
function fitRoomView(box) {
  const Hr = room.H - ROOM_SKY, raw = Math.min(box / room.W, (window.innerHeight * 0.72) / Hr);
  const z0 = raw >= 2 ? Math.min(4, Math.floor(raw)) : Math.max(1, raw);
  const vw = Math.floor(box), vh = Math.floor(Hr * z0), zmin = Math.min(z0, vh / room.H);
  ex = Math.max(0, Math.ceil((vw / zmin - room.W) / 2) + 1); cv.width = room.W + ex * 2;
  const key = ['in', cur, room.N, room.W, room.H, vw, vh].join('|'), view = cv.parentElement;
  view.style.width = `${vw}px`; view.style.height = `${vh}px`;
  if (!yv || yv.key !== key) yv = { key, vw, vh, z0, zmin, zmax: z0 * 3, z: z0, tx: vw / 2 - (room.O.x + ex) * z0, ty: vh - room.H * z0 };
  yardApply();
}
const YARD_HEAD = 84, YARD_REF = 9;
function fitYard(box) {
  const Wi = YARD_REF * TW + PAD * 2, Hi = WALLH + PAD + 4 + YARD_REF * TH + 12;
  const raw = Math.min(box / Wi, (window.innerHeight * 0.72) / Hi), s = raw >= 2 ? Math.min(4, Math.floor(raw)) : raw;
  const v0 = Math.floor(Math.min(box, Wi * s)), vw = Math.floor(box), vh = Math.floor(v0 * Hi / Wi);
  const N = room.N, O = room.O, base = O.y + N * TH + 8, cw = Math.min(room.W, N * TW + 32), ch = base - Math.max(0, O.y - YARD_HEAD);
  let z0 = Math.min(v0 / cw, vh / ch); if (z0 >= 2) z0 = Math.floor(z0);
  const zmin = Math.min(z0, vh / room.H);
  ex = Math.max(0, Math.ceil((vw / zmin - room.W) / 2) + 1); cv.width = room.W + ex * 2;
  const key = [cur, N, room.W, room.H, vw, vh].join('|'), view = cv.parentElement;
  view.style.width = `${vw}px`; view.style.height = `${vh}px`;
  if (!yv || yv.key !== key) yv = { key, vw, vh, z0, zmin, zmax: Math.min(4, Math.max(2.5, z0 * 2.5)), z: z0, tx: vw / 2 - (O.x + ex) * z0, ty: vh - base * z0 };
  yardApply();
}
function yardApply() {
  const v = yv, w = cv.width * v.z, h = room.H * v.z;
  v.tx = w <= v.vw ? (v.vw - w) / 2 : Math.min(0, Math.max(v.vw - w, v.tx));
  v.ty = h <= v.vh ? (v.vh - h) / 2 : Math.min(0, Math.max(v.vh - h, v.ty));
  cv.style.width = `${w}px`; cv.style.height = `${h}px`; cv.style.transform = `translate(${v.tx}px, ${v.ty}px)`;
  const zb = cv.parentElement.querySelectorAll('[data-yz]');
  zb.forEach(b => { b.disabled = b.dataset.yz === 'in' ? v.z >= v.zmax - 1e-6 : b.dataset.yz === 'out' ? v.z <= v.zmin + 1e-6 : Math.abs(v.z - v.z0) < 1e-6 && Math.abs(v.tx - (v.vw / 2 - (room.O.x + ex) * v.z0)) < 1; });
}
function yardZoom(k, cx, cy) {
  const v = yv, z = Math.min(v.zmax, Math.max(v.zmin, v.z * k));
  if (Math.abs(z - v.z) < 1e-6) return false;
  v.tx = cx - (cx - v.tx) * z / v.z; v.ty = cy - (cy - v.ty) * z / v.z; v.z = z; yardApply(); return true;
}
function bindYardView(view) {
  const pts = new Map(); let moved = 0, gest = null, swallow = 0;
  const local = e => { const r = view.getBoundingClientRect(); return [e.clientX - r.left, e.clientY - r.top]; };
  const reset = () => { const pr = [...pts.values()]; gest = pr.length > 1 ? { d: Math.hypot(pr[0][0] - pr[1][0], pr[0][1] - pr[1][1]) || 1, m: [(pr[0][0] + pr[1][0]) / 2, (pr[0][1] + pr[1][1]) / 2] } : pr.length ? { m: pr[0] } : null; };
  const move = e => {
    if (!pts.has(e.pointerId) || !yv) return;
    pts.set(e.pointerId, local(e)); const pr = [...pts.values()];
    if (pr.length > 1) {
      const d = Math.hypot(pr[0][0] - pr[1][0], pr[0][1] - pr[1][1]) || 1, m = [(pr[0][0] + pr[1][0]) / 2, (pr[0][1] + pr[1][1]) / 2];
      yv.tx += m[0] - gest.m[0]; yv.ty += m[1] - gest.m[1]; if (!yardZoom(d / gest.d, m[0], m[1])) yardApply();
      gest = { d, m }; moved = 99; return;
    }
    const [x, y] = pr[0], dx = x - gest.m[0], dy = y - gest.m[1];
    if (moved < 6) { moved += Math.abs(dx) + Math.abs(dy); if (moved < 6) return; }
    const ty0 = yv.ty + dy; yv.tx += dx; yv.ty = ty0; yardApply();
    if (e.pointerType === 'touch' && Math.abs(ty0 - yv.ty) > .5) window.scrollBy(0, yv.ty - ty0);
    gest = { m: local(e) };
  };
  const up = e => {
    if (!pts.delete(e.pointerId)) return;
    if (moved >= 6) swallow = performance.now() + 400;
    reset();
    if (!pts.size) { window.removeEventListener('pointermove', move); window.removeEventListener('pointerup', up); window.removeEventListener('pointercancel', up); }
  };
  view.addEventListener('pointerdown', e => {
    if (e.button > 0 || e.target.closest('.hs-zoom, .hs-reset')) { swallow = 0; return; }
    if (!pts.size) { moved = 0; swallow = 0; window.addEventListener('pointermove', move); window.addEventListener('pointerup', up); window.addEventListener('pointercancel', up); }
    pts.set(e.pointerId, local(e)); if (pts.size > 1) moved = 99; reset();
  });
  view.addEventListener('click', e => { if (swallow > performance.now()) { swallow = 0; e.stopPropagation(); e.preventDefault(); } }, true);
  view.addEventListener('wheel', e => { if (!yv) return; const [x, y] = local(e); e.preventDefault(); yardZoom(Math.exp(-e.deltaY * (e.deltaMode ? 0.05 : 0.0015)), x, y); }, { passive: false });
  view.querySelectorAll('[data-yz]').forEach(b => b.addEventListener('click', () => {
    if (!yv) return; const k = b.dataset.yz;
    if (k === 'fit') { yv.key = ''; fit(); return; }
    yardZoom(k === 'in' ? 1.25 : 0.8, yv.vw / 2, yv.vh / 2);
  }));
}
function paint() {
  if (!cv || !room) return;
  const drawn = pets.map(pt => ({ x: pt.x, y: pt.y, den: pt.inDen && pt.state === 'sleep' ? pt.inDen : null, after: !pt.inDen && pt.state === 'sleep' && pt.z ? lieBed({ cx: pt.x + .5, cy: pt.y + .5 }) : null, draw: c => drawPetIn(c, pt) })).concat(folks.map(f => ({ x: f.x, y: f.y, over: f.seat?.back ? backOver(f.seat.back) : null, after: f.seat?.lie ? lieBed(f.seat.lie) : null, draw: c => drawFolk(c, f) })), poops.map(([x, y]) => ({ x, y, draw: c => { const [px, py] = c.iso(x + .5, y + .5, 0); drawEffect(c.put, messDust() ? 'dust' : 'poop', px, py + 3); } })));
  const bg = getComputedStyle(document.body).getPropertyValue('--bg').trim() || '#1b1d24';
  const g = cv.getContext('2d');
  if (isYard()) {
    const ye = snap.yard_env || { phase: store.env?.phase?.key, weather: store.env?.weather?.key }, { phase, wx, land } = yardEnv(ye), env = { phase: ye.phase, weather: ye.weather };
    const fence = PAPER[state.paper]?.scene || 'stone', ground = GROUND[state.ground]?.scene || 'grass';
    g.putImageData(paintYard(room, () => room.render(state, { sel, bad: false, bg: '#000000', pets: drawn, env, well: wellOf(), sway: performance.now(), anim: performance.now(), glow: phase !== 'day' && lightOf(cur) > 0, glowSep: true }), () => room.render({ paper: state.paper, ground: state.ground, items: [], wall: [] }, { bg: '#000000' }), { phase, wx, fence, ground, ex, land, look: `${state.paper}|${state.ground}`, level: lightOf(cur) }), 0, 0);
  } else {
    const env = store.env ? { phase: store.env.phase?.key, weather: store.env.weather?.key } : null;
    if (cabin) {
      g.putImageData(room.render(state, { sel, bad: false, bg: /^#[0-9a-f]{6}$/i.test(bg) ? bg : '#1b1d24', pets: drawn, drawings: snap.drawings || {}, well: wellOf(), env, anim: performance.now() }), 0, 0);
    } else {
      const ye = snap.yard_env || env || {}, { phase, wx, land } = yardEnv(ye);
      const ie = { phase: ye.phase, weather: ye.weather };
      g.putImageData(paintIndoor(room.W, room.H, room.N, room.O.y, () => room.render(state, { sel, bad: false, bg: '#010203', pets: drawn, drawings: snap.drawings || {}, well: wellOf(), env: ie, anim: performance.now(), glowSep: true }), { phase, wx, ex, land, light: { room, level: lightOf(cur), state } }), 0, 0);
    }
  }
  if (pick && hover) { g.save(); g.translate(ex, 0); ghost(g); g.restore(); }
}
let hover = null;
function ghost(g) {
  if (pick.type === 'fur') {
    const f = FUR[pick.k]; const [w, d] = (pick.r || 0) % 2 ? [f.D, f.W] : [f.W, f.D];
    const pe = isPartition(f) && pick.e !== 0, odd = (pick.r || 0) % 2, hx = hover.x - (pe && odd ? .5 : 0), hy = hover.y - (pe && !odd ? .5 : 0);
    const one = footOne(f, pick.r || 0), q = one ? [room.iso(hx, hy), room.iso(hx + 1, hy), room.iso(hx + 1, hy + 1), room.iso(hx, hy + 1)] : [room.iso(hx, hy), room.iso(hx + w, hy), room.iso(hx + w, hy + d), room.iso(hx, hy + d)];
    g.strokeStyle = '#d8b25a'; g.lineWidth = 1; g.setLineDash([2, 2]); g.beginPath(); q.forEach(([x, y], i) => i ? g.lineTo(x, y) : g.moveTo(x, y)); g.closePath(); g.stroke(); g.setLineDash([]);
  }
}
function loop() {
  cancelAnimationFrame(raf);
  const step = t => {
    if (!el || !cv) return;
    raf = requestAnimationFrame(step);
    if (!pets.length && !fx.length && !folks.length && !state?.items?.some(x => (x.f?.length && FUR[x.k]?.tank) || FUR[x.k]?.anim || (isYard() && FUR[x.k]?.sway))) return;
    if (t - lastDraw < 125 || document.hidden) return;
    lastDraw = t; pets.forEach(tickPet); folks.forEach(tickFolk); pets = pets.filter(q => !q.gone && !(q.leaving && !q.path.length)); folks = folks.filter(q => !q.gone && !(q.leaving && !q.path.length)); fx = fx.filter(f => f.until > Date.now()); paint();
  };
  raf = requestAnimationFrame(step);
}
const resetBtn = () => `<button class="btn small danger hs-reset" id="hs-undo" title="저장하지 않은 배치를 모두 버리고 마지막으로 저장한 모습으로 돌아갑니다" ${dirty ? '' : 'disabled'}>초기화</button>`;
function toolbar() {
  const n = state.items.length + state.wall.length;
  return `<div class="hs-tools"><span class="chip">${n}/${curRoom().cap}</span>
    <button class="btn small" id="hs-rot" ${sel && FUR[sel.k] || pick?.type === 'fur' ? '' : 'disabled'}>${icon('refresh', 14)} 돌리기</button>
    ${(sel && isPartition(FUR[sel.k])) || (pick?.type === 'fur' && isPartition(FUR[pick.k])) ? `<button class="btn small ${(sel ? sel.e : pick.e !== 0) ? 'primary' : ''}" id="hs-edge" title="칸막이를 칸과 칸 사이 선 위에 세웁니다. 양옆 칸에 다른 가구를 놓을 수 있습니다">${icon('edge', 14)} 칸 경계</button>` : ''}
    <button class="btn small" id="hs-take" ${sel ? '' : 'disabled'}>${icon('down', 14)} 거두기</button>
    ${sel && WALL[sel.k]?.frame ? `<button class="btn small" id="hs-pic">${icon('palette', 14)} 그림 걸기</button>` : ''}
    <button class="btn small primary" id="hs-save" ${dirty ? '' : 'disabled'}>저장</button>
    <button class="btn small" id="hs-done">닫기</button>
    ${zoomable() ? '' : resetBtn()}</div>
    <p class="muted small hs-hint">${pick ? `「${esc(pick.type === 'wall' ? WALL[pick.k].name : FUR[pick.k].name)}」 · ${pick.type === 'wall' ? '벽을 눌러 거세요' : '바닥 칸을 눌러 놓으세요'}` : sel ? '빈 칸을 누르면 그리로 옮깁니다' : '아래에서 가구를 고르거나, 놓인 가구를 눌러 고르세요'}</p>`;
}
function palette() {
  if (!palTabs().some(([k]) => k === palTab)) palTab = 'floor';
  const list = palTab === 'paper' ? Object.entries(PAPER).map(([k, v]) => ['paper', k, v]) : palTab === 'ground' ? Object.entries(GROUND).map(([k, v]) => ['ground', k, v])
    : palTab === 'wall' ? Object.entries(WALL).map(([k, v]) => ['wall', k, v]) : Object.entries(FUR).filter(([, v]) => isYard() || (palTab === 'rug') === (v.layer === 'rug')).map(([k, v]) => ['fur', k, v]);
  const rows = list.map(([type, k, v]) => {
    if (type === 'fur' && k === STAIR && cur) return '';
    if (!placeOk(idOf(type, k))) return '';
    const id = idOf(type, k), n = left(id), on = (type === 'paper' && state.paper === k) || (type === 'ground' && state.ground === k) || (pick && pick.k === k && pick.type === type);
    if (n <= 0 && !on) return '';
    const pic = type === 'paper' ? `<span class="hs-sw" style="--a:${v.c};--b:${v.l}"></span>` : type === 'ground' ? `<span class="hs-sw" style="--a:${v.a};--b:${v.b}"></span>` : `<img src="${room.thumb(k)}" alt="">`;
    return `<button class="hs-pal-it g${v.grade} ${on ? 'on' : ''}" data-pal="${type}:${esc(k)}" title="${esc(v.name)} · ${GRADE[v.grade]}">${pic}<b>${esc(v.name)}</b><small>${type === 'paper' || type === 'ground' ? (on ? '바름' : `${n}장`) : `남은 ${n}`}</small></button>`;
  }).join('');
  return `<div class="hs-pal"><div class="chips">${palTabs().map(([k, l]) => `<button class="chip-btn ${palTab === k ? 'on' : ''}" data-paltab="${k}">${l}</button>`).join('')}</div>
    <div class="hs-pal-grid">${rows || `<p class="muted small">${cabin ? esc(CABIN.editTip || '') : '놓을 수 있는 것이 없습니다. 가구는 상점·제작·토벌·원정·칭호 보상으로 얻습니다.'}</p>`}</div></div>`;
}
const barHtml = (cls, img, name, info, btns) => `<div class="hs-petbar ${cls}">${img}<div class="hs-pb"><div class="hs-pb-n">${name}</div>${info ? `<div class="hs-pb-i muted small">${info}</div>` : ''}${btns ? `<span class="hs-petbtn">${btns}</span>` : ''}</div></div>`;
const roamBtn = (attr, n) => `<button class="btn small${n > 1 ? ' on' : ''}" data-roam="${attr}" title="${n > 1 ? `${n}곳을 10분마다 오가는 중 · 바꾸기` : '고른 방들을 10분마다 오가게 합니다'}">오가기</button>`;
function guestBar(g) {
  const host = snap.role === 'owner', k = esc(`${g.owner}:${g.id}`);
  return barHtml('', `<img src="${petImage(g.id, g.adult, { scale: 2, skin: g.skin })}" alt="">`, `<small class="muted">${esc(MASIL.guest(g.owner_name || ''))}</small> <b>${esc(g.nick || g.name)}</b>`, '',
    host ? `<button class="btn small" data-masil="pat" data-mk="${k}" ${g.pat ? 'disabled' : ''} title="쓰다듬기">쓰담</button><button class="btn small" data-masil="feed" data-mk="${k}" ${g.fed ? 'disabled' : ''} title="먹이 주기">먹이</button><button class="btn small" data-masil-gift="${k}" data-here="마실 선물" ${g.gift ? 'disabled' : ''}>${g.gift ? MASIL.giftHas : MASIL.giftBtn}</button>` : '');
}
const giftKey = g => `${g.src}:${g.keeper}:${g.id}`;
function giftBar(g) {
  const line = [g.src === 'kinder' ? MASIL.waitKinder : MASIL.waitMasil(g.home), g.item ? MASIL.giftBack(g.from_name, g.item_name || nameOf(g.item), g.qty) : '', g.item2 ? MASIL.giftBack(g.from_name2, g.item2_name || nameOf(g.item2), g.qty2) : '', cur ? `${roomsOf()[0]?.name || '안채'}에 있음` : ''].filter(Boolean).join(' · ');
  return barHtml('', `<img src="${petImage(g.id, g.adult, { scale: 2, skin: g.skin })}" alt="">`, `${g.mine ? '' : `<small class="muted">${esc(MASIL.mateWho(g.keeper_name))}</small> `}<b>${esc(g.name)}</b>`, esc(line),
    g.mine ? `<button class="btn small primary" data-gift-take="${esc(giftKey(g))}">맞이하기</button>` : `<small class="muted">${esc(MASIL.mateTake(g.keeper_name))}</small>`);
}
function rowsHtml() {
  const dirty = keeper() ? housePets().filter(p => p.mess?.n).length : 0;
  const petTip = housePets().length ? `<div class="hs-rows-head muted small">별채 동무 ${helpQ(PET_TIP(housePets()[0]?.mess), '별채 동무 안내')}</div>` : '';
  const ps = petTip + (dirty > 0 ? `<div class="btn-row"><button class="btn small primary" data-clean-all>${dirty > 1 ? `어질러진 자리 모두 치우기 (${dirty}마리)` : "어질러진 자리 치우기"}</button></div>` : '') + gifts().map(giftBar).join('') + housePets().map(petBar).join('') + guests().map(guestBar).join(''), ks = houseKin().map(kinBar).join('');
  if (!ks || !ps) return ps + ks;
  return `<div class="hs-rows"><div class="hs-col">${ps}</div><div class="hs-col">${ks}</div></div>`;
}
function kinBar(k) {
  const o = esc(k.owner), kr = kinRoomOf(k), away = kr !== cur ? roomsOf()[kr]?.name : '', roam = (k.rooms || []).length > 1;
  const who = k.mine ? '내 백년지기' : `${k.owner === snap.owner_id ? snap.owner_name : snap.mate_name || '정인'}의 백년지기`;
  const on = k.mine && k.wear && k.fx_until && new Date(k.fx_until) > new Date();
  const move = k.mine && roamOk().length > 1 ? `${away && !roam ? `<button class="btn small" data-kinroom="${o}" title="지금 보는 방으로 데려오기">부르기</button>` : ''}${roamBtn('kin', (k.rooms || []).length)}` : '';
  const btns = k.mine ? `${move}<button class="btn small primary" data-kin="talk" data-ko="${o}" ${k.left > 0 ? '' : 'disabled'} title="말 걸기">말</button><button class="btn small" data-kin="gift" data-ko="${o}" ${k.gift ? '' : 'disabled'} title="${esc(k.gift ? KIN.giftTip(k.name, k.line_name, k.npc) : '오늘은 이미 선물했습니다')}">선물</button><button class="btn small" data-kin="dress" data-ko="${o}" title="${esc(KIN.dressBtnTip)}">옷</button><button class="btn small" data-kin="wear" data-ko="${o}">${k.wear ? '벗기' : '차기'}</button>`
    : `<button class="btn small" data-kin="greet" data-ko="${o}">인사</button>`;
  const info = [!k.mine ? `${kinTokenSvg(k.npc, 14)}${esc(k.token)}` : '', away && !roam ? `${esc(away)}에 있음` : '', roam ? `${k.rooms.length}곳 오감` : '', k.mine ? `${kinTokenSvg(k.npc, 14)}정표 「${esc(k.token)}」 ${k.wear ? '차는 중' : '벗어 둠'} · ${esc(KIN.left(Math.max(0, k.left || 0)))}${on ? ' · <span class="ok">회복 +5%·침식 −5%</span>' : ''}` : ''].filter(Boolean).join(' · ');
  return barHtml('hs-kinbar', `<img src="${kinFaceOf(k, 1)}" alt="">`, `<small class="muted">${esc(who)}</small> <b>${esc(k.name)}</b>${k.mine ? helpQ(KIN.tip(), '백년지기 안내') : ''}`, info, btns);
}
async function kinAct(b, what, o) {
  const k = findKin(o); if (!k) return;
  if (what === 'greet') return guard(b, () => kinGreet(k));
  if (what === 'talk') return guard(b, () => kinTalk(k, r => { k.left = r.left; if (r.fx_until) k.fx_until = r.fx_until; rowsOrDraw(); }));
  if (what === 'gift') return kinGift(k, () => { k.gift = false; rowsOrDraw(); });
  if (what === 'dress') return openKinDress(k, () => { setupFolks(); rowsOrDraw(); paint(); });
  if (what === 'wear') return guard(b, () => kinWear(k, !k.wear, r => { k.wear = r.wear; rowsOrDraw(); }));
}
async function masilGift(b, g) {
  const prices = await loadPrices().catch(() => []), ref = new Map((prices || []).map(p => [p.item_id, p]));
  const have = store.character?.inventory || {};
  const rows = pickRows(giveable(have, ref, true).filter(([k]) => !MASIL.giftDeny(k))
    .map(([k, n]) => ({ id: k, have: n, max: Math.min(MASIL.giftMax, n) })), catalogList() || []);
  const who = g.nick || g.name;
  openItemPick({ title: MASIL.giftTitle(who), rows, many: true, kinds: 1, okText: '쥐여 보내기', note: `<p class="muted small">${esc(MASIL.giftNote)}</p>`, onDone: async picked => {
    const [[id, n] = []] = Object.entries(picked || {}); if (!id || !n) return;
    if (!(await ask(MASIL.giftAsk(who, g.owner_name || '', nameOf(id), n), { title: MASIL.title, ok: '쥐여 보내기' }))) return;
    await guard(b, async () => {
      const r = await act('world_pet_masil_gift', { p_owner: g.owner, p_pet: g.id, p_item: id, p_qty: n });
      g.gift = true; fx.push({ key: 'heart', pk: `${g.owner}:${g.id}`, until: Date.now() + 1500 }); refreshRows(); paint(); return r;
    });
  } });
}
async function takeGift(g, b) {
  if (!g.mine) return void openLayer({ title: MASIL.waitTitle, body: `<div class="hs-back"><img src="${petImage(g.id, g.adult, { scale: 4, skin: g.skin })}" alt=""><p><b>${esc(MASIL.mateWho(g.keeper_name))} ${esc(g.name)}</b><br><span class="muted">${esc(g.src === 'kinder' ? MASIL.waitKinder : MASIL.waitMasil(g.home))}</span><br>${esc(MASIL.mateTake(g.keeper_name))}</p></div>` });
  const run = async () => {
    const r = g.src === 'kinder' ? await act('world_beast_act', { p_act: 'kinder_take', p_arg: {} }) : await act('world_pet_masil_take', { p_visit: g.vid });
    const text = g.src === 'kinder' ? BEAST.kinderGot(g.name, r?.item_name) : r?.content || '';
    snap.gifts = (snap.gifts || []).filter(x => giftKey(x) !== giftKey(g));
    setupPet(); fx.push({ key: 'heart', pk: petKey({ keeper: g.keeper, id: g.id }), until: Date.now() + 1600 }); refreshRows(); paint();
    openLayer({ title: MASIL.waitTitle, body: `<div class="hs-back"><img src="${petImage(g.id, g.adult, { scale: 4, skin: g.skin })}" alt=""><p>${esc(text)}</p></div><p class="muted small">${esc(MASIL.backList)}</p>` });
    return {};
  };
  return b ? guard(b, run) : run().catch(e => toast(e.message, 'error'));
}
function refreshRows() {
  const box = el && !editing ? $('[data-hs-rows]', el) : null; if (!box) return false;
  box.innerHTML = rowsHtml(); bindRows(box); return true;
}
function rowsOrDraw() { if (!refreshRows()) draw(); }
function bindRows(scope) {
  $$('[data-pet]', scope).forEach(b => b.addEventListener('click', () => petAct(b, b.dataset.pet, b.dataset.pk)));
  $$('[data-masil]', scope).forEach(b => b.addEventListener('click', () => guard(b, async () => {
    const g = guests().find(x => `${x.owner}:${x.id}` === b.dataset.mk); if (!g) return;
    const r = await act('world_pet_masil', { p_act: b.dataset.masil, p_pet: g.id, p_owner: g.owner });
    if (b.dataset.masil === 'pat') g.pat = true; else g.fed = true;
    fx.push({ key: 'heart', pk: `${g.owner}:${g.id}`, until: Date.now() + 1500 }); refreshRows(); paint(); return r;
  })));
  $$('[data-masil-gift]', scope).forEach(b => b.addEventListener('click', () => {
    const g = guests().find(x => `${x.owner}:${x.id}` === b.dataset.masilGift); if (g) masilGift(b, g);
  }));
  $$('[data-gift-take]', scope).forEach(b => b.addEventListener('click', () => { const g = gifts().find(x => giftKey(x) === b.dataset.giftTake); if (g) takeGift(g, b); }));
  $$('[data-kin]', scope).forEach(b => b.addEventListener('click', () => kinAct(b, b.dataset.kin, b.dataset.ko)));
  $$('[data-kinroom]', scope).forEach(b => b.addEventListener('click', () => guard(b, async () => {
    const k = findKin(b.dataset.kinroom); if (!k) return;
    return kinRoom(cur, r => { k.room = r.room; k.rooms = null; setupFolks(); rowsOrDraw(); paint(); roamSched(); });
  })));
  $$('[data-care]', scope).forEach(b => b.addEventListener('click', () => petCare(b, b.dataset.care, b.dataset.pk)));
  $$('[data-clean-all]', scope).forEach(b => b.addEventListener('click', () => guard(b, async () => {
    const r = await rpc('world_pet_clean_all');
    for (const q of r.pets || []) { const p = findPet(petKey(q)); if (p) { p.mess = q.mess; fx.push({ key: 'heart', pk: petKey(p), until: Date.now() + 1600 }); } }
    setupPoops(); if (!editing) { refreshRows(); paint(); }
    return { content: r.content };
  })));
  $$('[data-roam]:not([data-roam="look"]):not([data-roam="kin"])', scope).forEach(b => b.addEventListener('click', () => openRoam('pet', b.dataset.roam)));
  $$('[data-roam="kin"]', scope).forEach(b => b.addEventListener('click', () => openRoam('kin')));
  $$('[data-petroom]', scope).forEach(b => b.addEventListener('click', () => guard(b, async () => {
    const p = findPet(b.dataset.petroom); if (!p) return;
    const r = await rpc('world_pet_room_set', { p_pet: p.id, p_room: cur, p_keeper: p.keeper || null });
    p.room = r.room; p.rooms = null; setupPet(); setupFolks(); rowsOrDraw(); paint(); return r;
  })));
}
function petBar(p) {
  const me = keeper(), today = p.today || {}, m = p.mess || {}, k = esc(petKey(p));
  const pr = petRoom(p), away = pr !== cur ? roomsOf()[pr]?.name : '', roam = (p.rooms || []).length > 1;
  const owner = p.keeper && p.keeper !== snap.owner_id && snap.mate_name ? `${snap.mate_name}의 ` : p.keeper && p.keeper === snap.owner_id && snap.mate_name ? `${snap.owner_name}의 ` : '';
  const many = roamOk().length > 1, move = me && many ? `${away && !roam ? `<button class="btn small" data-petroom="${k}" title="지금 보는 방으로 데려오기">부르기</button>` : ''}${roamBtn(k, (p.rooms || []).length)}` : '';
  const info = [away && !roam ? `${esc(away)}에 있음` : '', roam ? `${(p.rooms || []).length}곳 오감` : '', `친밀도 ${p.affinity || 0}${(p.grown ?? p.adult) ? ' · 다 자람' : ' / 100이면 자람'}`, m.n ? `어질러진 자리 ${m.n}` : ''].filter(Boolean).join(' · ');
  return barHtml('', `<img src="${petImage(p.id, p.adult, { scale: 2, skin: p.skin })}" alt="">`, `${owner ? `<small class="muted">${esc(owner)}</small>` : ''}<b>${esc(p.nick || p.name)}</b>${m.sick ? ' <b class="bad-text">배탈</b>' : ''}`, info, `${move}<button class="btn small" data-pet="pat" data-pk="${k}" ${!me && today.pat ? 'disabled' : ''} title="쓰다듬기">쓰담</button><button class="btn small" data-pet="play" data-pk="${k}" ${!me && today.play ? 'disabled' : ''} title="놀아 주기">놀기</button>${me ? `<button class="btn small" data-pet="feed" data-pk="${k}" title="먹이 주기">먹이</button>` : ''}${m.n ? `<button class="btn small" data-care="clean" data-pk="${k}">치우기</button>` : ''}${me && m.sick && !m.n ? `<button class="btn small primary" data-care="cure" data-pk="${k}" title="약 먹이기">약</button>` : ''}`);
}
const PET_TIP = (m = {}) => `「오가기」를 누르면 고른 방들을 10분마다 오가고, 「부르기」는 지금 보는 방으로 데려옵니다. 별채 동무는 ${m.every_h || 8}시간마다 한 번 자리를 어지릅니다(최대 ${m.max || 3}번). 가득 찬 채 하루가 지나면 배탈이 나서 쓰다듬기·놀아 주기로 친밀도가 오르지 않습니다. 자리를 치운 뒤 「동무 약」을 먹이면 낫습니다.`;
function ownerPanel() {
  const cr = curRoom(), nx = cr.next && !cr.next.open ? cr.next : null, rs = roomsOf(), many = rs.filter(r => r.open).length > 1;
  const nm = r => esc(rs[r || 0]?.name || '안채');
  return `<div class="grid-2">${foldPanel('hs-gate', '대문', `<div class="chips">${GATE.map(([k, l, d]) => `<button class="chip-btn ${snap.gate === k ? 'on' : ''}" data-gate="${k}" title="${esc(d)}">${esc(l)}</button>`).join('')}</div>
      <p class="muted small">닫아 두면 나(와 혼례를 올린 정인)만 들어옵니다. 차단한 사람은 늘 들어오지 못합니다.</p>`, { ico: 'home', open: false, sum: GATE.find(g => g[0] === snap.gate)?.[1] || '' })}
    ${foldPanel('hs-expand', `넓히기 · ${cr.name || '안채'}`, nx ? `<p>${cr.size}×${cr.size} → <b>${nx.size}×${nx.size}</b> · 놓을 수 있는 가구 ${cr.cap} → ${cr.cap + (capOfSize(nx.size, cur) - capOfSize(cr.size, cur)) * roomMul()} · 곳간 +${HR.store?.per_size || 0}칸</p>
      <p class="muted small">Lv${nx.level} · ${nx.gil.toLocaleString()}전 · ${Object.entries(nx.items).map(([i, n]) => `${esc(nameOf(i))} ×${n}`).join(' · ')}</p><button class="btn small" id="hs-expand">넓히기</button>`
      : `<p class="muted small">가장 넓은 9×9 ${esc(cr.name || '안채')}입니다.</p>`, { ico: 'hammer', open: false, sum: `${cr.size}×${cr.size}` })}
    ${many ? foldPanel('hs-rooms', '방 쓰임', `<p class="muted small">${(snap.look_rooms || []).length > 1 ? `내 모습은 ${(snap.look_rooms || []).map(r => nm(r)).join('·')}을(를) 10분마다 오갑니다(지금 ${nm(lookRoom())}).` : `내 모습은 ${nm(snap.look_room)}에 머뭅니다.`} 별채 동무는 동무마다 머무는 방이 따로이고, 동무 칸의 「부르기」로 데려오거나 「오가기」로 고른 방들을 오가게 합니다.</p>
      <div class="btn-row"><button class="btn small" data-roomset="look" ${(snap.look_room || 0) === cur && !((snap.look_rooms || []).length > 1) ? 'disabled' : ''}>내 모습을 이 방에</button><button class="btn small" data-roam="look">오가기</button></div>`, { ico: 'home', open: false }) : ''}</div>`;
}
function movePanel() {
  const m = snap.move; if (!m) return '';
  const R = GAMEDATA.houseMove || {}, nm = k => (R.names || {})[k] || k, ask = m.ask;
  const left = m.until && new Date(m.until) > new Date() ? Math.ceil((new Date(m.until) - Date.now()) / 60000) : 0;
  const leftTxt = left ? (left >= 60 ? `${Math.floor(left / 60)}시간 ${left % 60}분` : `${left}분`) : '';
  const sites = (R.sites || []).map(k => `<span class="chip ${k === m.site ? 'on' : ''}">${k === m.site ? `<b>${esc(nm(k))} · 지금</b>` : esc(nm(k))}</span>`).join('');
  const accept = ask && !ask.mine && m.here === ask.to;
  const btn = left ? `<p class="muted small">옮긴 지 얼마 안 되었습니다. ${esc(leftTxt)} 뒤에 다시 옮길 수 있습니다.</p>`
    : m.can_here ? `<div class="btn-row"><button class="btn small ${accept ? 'primary' : ''}" data-move="${esc(m.here)}" data-here="별채 이사">${accept ? '받아 옮기기' : esc(`${nm(m.here)}(으)로 옮기기`)}</button><small class="muted">${esc(HOUSE_MOVE.costLine(m.cost))}${m.mate && !m.cost?.free ? ' · 전은 둘이 반씩' : ''}</small></div>`
    : `<p class="muted small">${esc(HOUSE_MOVE.notHere)}</p><p class="muted small">옮길 때 드는 것: ${esc(HOUSE_MOVE.costLine(m.cost))}</p>`;
  const askLine = ask ? `<p class="${ask.mine ? 'muted small' : ''}">${esc(ask.mine ? HOUSE_MOVE.waiting(ask.name) : HOUSE_MOVE.ask(ask.name))}</p>` : '';
  return foldPanel('hs-move', HOUSE_MOVE.title, `<p>지금 별채가 선 곳: <b>${esc(nm(m.site))}</b></p>
    <div class="chips hs-move-sites">${sites}</div>${askLine}${btn}`, { ico: 'home', open: !!(ask && !ask.mine), dot: !!(ask && !ask.mine), sum: nm(m.site), help: HOUSE_MOVE.help(R.cd_h || 24, R.ask_h || 24) });
}
function mergePanel() {
  const m = snap.merge; if (!m) return '';
  let body;
  if (m.shared) {
    const s = m.shared;
    body = `<p><b>${esc(s.home_name)}</b>님의 별채를 <b>${esc(s.mate_name)}</b>님과 함께 씁니다${snap.cap ? ` · 안채 가구 ${snap.cap}개 · 곳간 ${snap.store_cap}칸 · 같은 가구 두 배` : ''}.</p>
      <p class="muted small">${esc(s.mate_name)}님의 별채는 그대로 보관합니다. 각자 별채로 돌아가면 ${esc(s.mate_name)}님이 들여온 가구${s.mate_items ? `(지금 ${s.mate_items}점)` : ''}는 ${esc(s.mate_name)}님의 곳간으로 돌아갑니다. ${esc(HOUSE_SPLIT.note)} 연리가 끝나도 저절로 돌아갑니다.</p>
      <button class="btn small danger" data-merge="split">각자 별채로 돌아가기</button>`;
  } else if (m.ask_in) {
    const mine = m.ask_in.home_id !== m.partner_id;
    body = `<p><b>${esc(m.ask_in.from_name)}</b>님이 ${mine ? '내 별채' : `${esc(m.ask_in.from_name)}님의 별채`}를 함께 쓰자고 합니다.</p>
      <p class="muted small">받으면 한 별채를 둘이 고치고, 설치할 수 있는 가구와 곳간이 두 사람 몫이 됩니다. ${mine ? '정인' : '내'} 별채는 그대로 보관하고 그 곳간 가구는 함께 쓰는 곳간으로 옮깁니다.</p>
      <div class="btn-row"><button class="btn small primary" data-merge="yes">받기</button><button class="btn small" data-merge="no">미루기</button></div>`;
  } else if (m.ask_out) {
    body = `<p>${esc(m.partner_name)}님의 답을 기다립니다. (24시간 안에 받지 않으면 사라집니다)</p><button class="btn small" data-merge="cancel">제안 거두기</button>`;
  } else if (m.partner_id) {
    body = `<p>혼례를 올린 <b>${esc(m.partner_name)}</b>님과 별채 하나를 함께 쓸 수 있습니다.</p>
      ${helpLine(`고른 별채가 「우리 집」이 되어 둘이 함께 꾸미고, 넓이는 그대로지만 설치할 수 있는 가구·곳간이 두 사람 몫이 됩니다(넓히기는 둘 중 누구나). 다른 별채는 지우지 않고 보관하며, 각자 별채로 돌아가면 들여온 가구는 들여온 사람에게 돌아갑니다. ${HOUSE_SPLIT.note}`, '한 지붕 안내')}
      <div class="btn-row">${m.my_house ? '<button class="btn small primary" data-merge="mine">내 별채로 합치자고 하기</button>' : ''}${m.partner_house ? `<button class="btn small" data-merge="theirs">${esc(m.partner_name)}님 별채로 합치자고 하기</button>` : ''}</div>
      ${!m.my_house && !m.partner_house ? '<p class="muted small">둘 중 한 사람에게 별채가 있어야 합칠 수 있습니다.</p>' : ''}`;
  } else return '';
  return foldPanel('hs-merge', '한 지붕', body, { ico: 'heart', open: !!m.ask_in, dot: !!m.ask_in });
}
async function mergeAct(b, k) {
  if (k === 'split' && !(await ask(HOUSE_SPLIT.ask, { title: '한 지붕', ok: '각자 별채로', danger: true }))) return;
  if ((k === 'mine' || k === 'theirs') && !(await ask(`${k === 'mine' ? '내 별채' : '정인의 별채'}를 함께 쓰자고 정인에게 전할까요?`, { title: '한 지붕', ok: '전하기' }))) return;
  const r = k === 'split' ? await rpc('world_housing_split') : k === 'cancel' ? await rpc('world_housing_merge_cancel')
    : k === 'yes' || k === 'no' ? await rpc('world_housing_merge_answer', { p_accept: k === 'yes' }) : await rpc('world_housing_merge_ask', { p_home: k });
  await reload(); return r;
}
function guestbook() {
  const g = snap.guestbook || [], left3 = Math.max(0, 3 - (snap.wrote_today || 0));
  return foldPanel('hs-gb', '방명록', `<form class="hs-gb-form" id="hs-gb"><input maxlength="80" name="body" placeholder="한 줄 남기기 (80자 · 오늘 ${left3}개 더)" ${left3 ? '' : 'disabled'} autocomplete="off"><button class="btn small primary" ${left3 ? '' : 'disabled'}>남기기</button></form>
    <ul class="hs-gb">${g.map(x => `<li><div>${cardName(x.writer_id, x.writer)} <small class="muted">${esc(new Date(x.at).toLocaleString('ko-KR', { month: 'numeric', day: 'numeric', hour: '2-digit', minute: '2-digit', hour12: false }))}</small>${x.can_delete ? `<button class="linkish small" data-gbdel="${x.id}">지우기</button>` : ''}</div><p>${esc(x.body)}</p></li>`).join('') || '<li class="muted small">아직 남긴 글이 없습니다.</li>'}</ul>
    <p class="muted small">별채마다 최근 20개를 남깁니다.</p>`, { ico: 'letter', sum: `${g.length}개` });
}

function bind() {
  $$('[data-hrep]', el).forEach(b => b.addEventListener('click', () => pickReport(designRows().map(w => ({ label: `${w.who}의 ${w.name} 도안`, run: () => openDesignReport(Number(w.id), reload) })))));
  $('#hs-edit')?.addEventListener('click', () => { if (editing && dirty) return; editing = !editing; pick = null; sel = null; draw(); });
  $('#hs-done')?.addEventListener('click', async () => {
    if (dirty && !(await ask('저장하지 않은 배치가 있습니다. 버리고 닫을까요?', { title: '꾸미기 닫기', ok: '버리고 닫기', danger: true }))) return;
    resetState(); editing = false; draw();
  });
  $('#hs-undo')?.addEventListener('click', async () => { if (!await ask('저장하지 않은 배치를 모두 버리고 마지막으로 저장한 모습으로 돌아갈까요? 되돌릴 수 없습니다.', { title: '배치 초기화', ok: '초기화', danger: true })) return; resetState(); editing = true; draw(); });
  $('#hs-save')?.addEventListener('click', e => guard(e.currentTarget, save));
  $('#hs-rot')?.addEventListener('click', () => {
    if (pick?.type === 'fur') { pick.r = ((pick.r || 0) + 1) % 4; return paint(); }
    if (sel && FUR[sel.k]) { const s = sel; if (tryChange(() => { s.r = ((s.r || 0) + 1) % 4; })) sel = s; redrawEdit(); }
  });
  $('#hs-edge')?.addEventListener('click', () => {
    if (pick?.type === 'fur') { pick.e = pick.e === 0 ? 1 : 0; return redrawEdit(); }
    if (!sel) return;
    const s = sel; if (tryChange(() => { if (s.e) { delete s.e; } else { s.e = 1; if ((s.r || 0) % 2) s.x = Math.max(1, s.x); else s.y = Math.max(1, s.y); } })) sel = s; redrawEdit();
  });
  $('#hs-take')?.addEventListener('click', () => {
    if (!sel) return;
    const s = sel; tryChange(() => { state.items = state.items.filter(i => i !== s); state.wall = state.wall.filter(w => w !== s); }); sel = null; redrawEdit();
  });
  $$('[data-paltab]', el).forEach(b => b.addEventListener('click', () => { palTab = b.dataset.paltab; redrawEdit(); }));
  $$('[data-pal]', el).forEach(b => b.addEventListener('click', () => {
    const [type, k] = b.dataset.pal.split(':');
    if (type === 'paper' || type === 'ground') { if (state[type] !== k) tryChange(() => { state[type] = k; }); pick = null; return redrawEdit(); }
    pick = pick && pick.k === k && pick.type === type ? null : { type, k, r: 0 }; sel = null; redrawEdit();
  }));
  $$('[data-gate]', el).forEach(b => b.addEventListener('click', () => guard(b, async () => { const r = await rpc('world_housing_gate', { p_gate: b.dataset.gate }); snap.gate = r.gate; draw(); return { content: '대문을 바꿨습니다.' }; })));
  $$('[data-cgate]', el).forEach(b => b.addEventListener('click', () => guard(b, async () => { const r = await rpc('world_cabin_set_gate', { p_gate: b.dataset.cgate }); snap.gate = r.gate; draw(); return { content: '객실 공개 범위를 바꿨습니다.' }; })));
  $('#hs-expand')?.addEventListener('click', e => guard(e.currentTarget, async () => {
    const cr = curRoom(), nx = cr.next; if (!nx) return;
    if (!(await ask(`${cur ? cr.name : '별채'}을(를) ${nx.size}×${nx.size}로 넓힐까요?\n${nx.gil.toLocaleString()}전과 ${Object.entries(nx.items).map(([i, n]) => `${nameOf(i)} ×${n}`).join(', ')}이(가) 들어갑니다. 재료는 가방에서 먼저, 모자라면 창고에서 씁니다.`, { title: `${cr.name || '별채'} 넓히기`, ok: '넓히기' }))) return;
    const r = await act('world_housing_expand', { p_room: cur }); await reload(); return r;
  }));
  $$('[data-room]', el).forEach(b => b.addEventListener('click', () => goRoom(Number(b.dataset.room))));
  $$('[data-roominfo]', el).forEach(b => b.addEventListener('click', () => openRoomInfo(Number(b.dataset.roominfo))));
  $$('[data-roam="look"]', el).forEach(b => b.addEventListener('click', () => openRoam('look')));
  $$('[data-roomset]', el).forEach(b => b.addEventListener('click', () => guard(b, async () => {
    const what = b.dataset.roomset, r = await rpc('world_housing_room_set', { p_what: what, p_room: cur });
    snap.look_room = r.room; if (what === 'look') snap.look_rooms = null; (snap.avatars || []).forEach(a => { a.room = r.room; });
    setupPet(); setupFolks(); draw(); return r;
  })));
  $('#hs-store')?.addEventListener('click', openStore);
  $('#hs-book')?.addEventListener('click', () => openGallery(drawingChanged));
  $('#hs-portrait')?.addEventListener('click', () => import('./portraits.js').then(m => m.openPortraitBook(res => storeGot(res?.item, 1))));
  $('#hs-furn')?.addEventListener('click', () => import('./furndesign.js').then(m => m.openFurnBook(res => {
    if (!res?.item) return;
    if (snap?.furns?.[res.item.replace(/^hf_/, '')] || editing) storeGot(res.item, Number(res.n) || 1); else reload();
  })));
  $('#hs-pic')?.addEventListener('click', () => {
    const s = sel; if (!s || !WALL[s.k]?.frame) return;
    pickDrawing(WALL[s.k].frame, s.d, d => {
      if (d) snap.drawings = { ...(snap.drawings || {}), [d.id]: d };
      if (tryChange(() => { if (d) s.d = d.id; else delete s.d; })) sel = s;
      redrawEdit();
    });
  });
  $$('[data-merge]', el).forEach(b => b.addEventListener('click', () => guard(b, () => mergeAct(b, b.dataset.merge))));
  $$('[data-move]', el).forEach(b => b.addEventListener('click', () => guard(b, async () => {
    const R = GAMEDATA.houseMove || {}, to = (R.names || {})[b.dataset.move] || b.dataset.move, m = snap.move || {};
    const accept = m.ask && !m.ask.mine && m.ask.to === b.dataset.move;
    const msg = m.mate && !accept ? `${to}(으)로 옮기자고 정인에게 전할까요? 정인이 ${R.ask_h || 24}시간 안에 ${to}에서 받으면 옮겨 갑니다.`
      : `별채를 ${to}(으)로 옮길까요?\n드는 것: ${HOUSE_MOVE.costLine(m.cost)}${m.mate && !m.cost?.free ? '(전은 둘이 반씩)' : ''}\n옮긴 뒤 ${R.cd_h || 24}시간은 다시 옮길 수 없습니다.`;
    if (!(await ask(msg, { title: HOUSE_MOVE.title, ok: m.mate && !accept ? '전하기' : '옮기기' }))) return;
    const r = await act('world_housing_move', { p_site: b.dataset.move });
    await reload(); return r;
  })));
  $('#hs-pets')?.addEventListener('click', openPets);
  petsFocus();
  bindRows(el);
  $('#hs-gb')?.addEventListener('submit', e => {
    e.preventDefault(); const f = e.currentTarget, body = f.body.value.trim(); if (!body) return;
    guard(f.querySelector('button'), async () => { snap = await rpc('world_housing_guest_write', { p_owner: snap.owner_id, p_body: body }); resetKeepEdit(); return { content: '방명록에 남겼습니다.' }; });
  });
  $$('[data-gbdel]', el).forEach(b => b.addEventListener('click', () => guard(b, async () => {
    if (!(await ask('이 글을 지울까요?', { title: '방명록', ok: '지우기', danger: true }))) return;
    await rpc('world_housing_guest_delete', { p_id: Number(b.dataset.gbdel) }); snap.guestbook = snap.guestbook.filter(x => String(x.id) !== b.dataset.gbdel); draw(); return { content: '지웠습니다.' };
  })));
  if (cv) {
    if (zoomable()) bindYardView(cv.parentElement);
    cv.addEventListener('click', onCanvas);
    cv.addEventListener('mousemove', e => { if (!pick || pick.type !== 'fur') return; const [gx, gy] = gridFor(...bufXY(e), pick.k); const pe = isPartition(FUR[pick.k]) && pick.e !== 0, odd = (pick.r || 0) % 2; const h = { x: pe && odd ? Math.round(gx) : Math.floor(gx), y: pe && !odd ? Math.round(gy) : Math.floor(gy) }; if (!hover || h.x !== hover.x || h.y !== hover.y) { hover = h; paint(); } });
    cv.addEventListener('mouseleave', () => { hover = null; paint(); });
  }
}
function storeGot(id, n) {
  if (!id || !snap || snap.role !== 'owner') return;
  snap.store = snap.store || {}; snap.store[id] = (snap.store[id] || 0) + n;
  if (editing) redrawEdit();
}
function drawingChanged(r, x) {
  const ds = snap?.drawings; if (!ds) return;
  let hit = false;
  if (x?.deleted != null && ds[x.deleted]) { delete ds[x.deleted]; hit = true; }
  const id = r?.saved; if (id != null && ds[id]) { const d = (r.mine || []).find(v => String(v.id) === String(id)); if (d) { ds[id] = d; hit = true; } }
  if (hit) paint();
}
function resetKeepEdit() { if (!editing) { resetState(); } draw(); }
function redrawEdit() { const y = window.scrollY, pl = $('.hs-pal', el)?.scrollTop || 0; draw(); window.scrollTo(0, y); const p = $('.hs-pal', el); if (p) p.scrollTop = pl; }
const bufXY = e => { const r = cv.getBoundingClientRect(); return [(e.clientX - r.left) * cv.width / r.width - ex, (e.clientY - r.top) * room.H / r.height]; };
function wallAt(bx, by) {
  const O = room.O, N = room.N; let side, t;
  if (bx < O.x) { side = 'L'; t = (O.x - bx) / (TW / 2); } else { side = 'R'; t = (bx - O.x) / (TW / 2); }
  const z = O.y + t * TH / 2 - by;
  return t >= 0 && t <= N && z >= 0 && z <= WALLH ? { side, t, z } : null;
}
function gridFor(bx, by, k) {
  if (FUR[k]?.layer === 'surface') {
    const hosts = state.items.filter(it => { const f = FUR[it.k]; return f && f.layer !== 'rug' && f.layer !== 'surface' && f.top > 0; }).sort((a, b) => FUR[b.k].top - FUR[a.k].top);
    for (const it of hosts) { const [w, d] = dimsOf(it), [gx, gy] = room.toGrid(bx, by + FUR[it.k].top * ZU); if (gx >= it.x && gy >= it.y && gx < it.x + w && gy < it.y + d) return [gx, gy]; }
  }
  return room.toGrid(bx, by);
}
function onCanvas(e) {
  const [bx, by] = bufXY(e);
  const [gx, gy] = room.toGrid(bx, by), cx = Math.floor(gx), cy = Math.floor(gy), N = room.N, onFloor = gx >= 0 && gy >= 0 && gx < N && gy < N;
  if (!editing) {
    const hitPet = onFloor && pets.find(pt => Math.abs(gx - pt.x - .5) < 1 && Math.abs(gy - pt.y - .5) < 1);
    if (hitPet?.gift) return void takeGift(hitPet.gift);
    if (hitPet) { fx.push({ key: 'heart', pk: hitPet.key, until: Date.now() + 1200 }); paint(); return; }
    const hitMate = onFloor && bondP && folks.find(f => f.id === bondP && Math.abs(gx - f.x - .5) < 1 && Math.abs(gy - f.y - .5) < 1.4);
    if (hitMate) return openEmoteMenu(hitMate);
    const hitKin = onFloor && folks.find(f => f.kin && Math.abs(gx - f.x - .5) < 1 && Math.abs(gy - f.y - .5) < 1.4);
    if (hitKin) { const k = hitKin.kin; if (!k.mine || k.left > 0) kinAct(null, k.mine ? 'talk' : 'greet', k.owner); else toast(KIN.left(0)); return; }
    const hitW = room.hit(bx, by), pic = hitW && WALL[hitW.k]?.frame && hitW.d != null ? snap.drawings?.[hitW.d] : null;
    if (hitW && WALL[hitW.k]?.portrait) return void import('./portraits.js').then(m => m.openPortraitView(WALL[hitW.k].portrait));
    if (pic) openViewer(pic, snap.owner_id, () => reload());
    if (hitW && FUR[hitW.k]?.tank && !cabin) return void openTank(hitW);
    if (hitW && FUR[hitW.k]?.glow && snap.role && !cabin) return void openLightPop(hitW);
    return;
  }
  if (pick?.type === 'wall') {
    const w = wallAt(bx, by); if (!w) return toast('벽을 눌러 거세요.', 'error');
    const d = WALL[pick.k], t = Math.max(0, Math.min(N - d.w, Math.round((w.t - d.w / 2) * 10) / 10)), z = Math.max(4, Math.min(75 - d.h, Math.round(w.z - d.h / 2)));
    const it = { k: pick.k, side: w.side, t, z };
    if (tryChange(() => state.wall.push(it))) { pick = null; sel = it; }
    return redrawEdit();
  }
  if (pick?.type === 'fur') {
    const [px, py] = gridFor(bx, by, pick.k);
    if (!(px >= 0 && py >= 0 && px < N && py < N)) return;
    const pe = isPartition(FUR[pick.k]) && pick.e !== 0, odd = (pick.r || 0) % 2;
    const one = footOne(FUR[pick.k], pick.r || 0) || [0, 0];
    const it = pe ? { k: pick.k, x: odd ? Math.round(px) : Math.floor(px), y: odd ? Math.floor(py) : Math.round(py), r: pick.r || 0, e: 1 } : { k: pick.k, x: Math.floor(px) - one[0], y: Math.floor(py) - one[1], r: pick.r || 0 };
    if (tryChange(() => state.items.push(it))) { pick = null; sel = it; }
    return redrawEdit();
  }
  const got = room.hit(bx, by);
  const onTop = sel && got && got !== sel && FUR[sel.k]?.layer === 'surface' && FUR[got.k]?.top > 0 && state.items.includes(got);
  if (!onTop && got && (state.items.includes(got) || state.wall.includes(got))) { sel = got === sel ? null : got; return redrawEdit(); }
  if (sel && state.items.includes(sel)) {
    const [px, py] = gridFor(bx, by, sel.k); if (!(px >= 0 && py >= 0 && px < N && py < N)) return;
    const s = sel, odd = (s.r || 0) % 2, one = s.e ? [0, 0] : footOne(FUR[s.k], s.r || 0) || [0, 0]; if (tryChange(() => { s.x = s.e && odd ? Math.round(px) : Math.floor(px) - one[0]; s.y = s.e && !odd ? Math.round(py) : Math.floor(py) - one[1]; })) sel = s; return redrawEdit();
  }
  if (sel && state.wall.includes(sel)) {
    const w = wallAt(bx, by); if (!w) return;
    const s = sel, d = WALL[s.k];
    if (tryChange(() => { s.side = w.side; s.t = Math.max(0, Math.min(N - d.w, Math.round((w.t - d.w / 2) * 10) / 10)); s.z = Math.max(4, Math.min(75 - d.h, Math.round(w.z - d.h / 2))); })) sel = s;
    return redrawEdit();
  }
  sel = null; redrawEdit();
}
async function save() {
  const body = { room: cur, items: state.items.map(({ k, x, y, r, e }) => (e ? { k, x, y, r: r || 0, e: 1 } : { k, x, y, r: r || 0 })), wall: state.wall.map(({ k, side, t, z, d }) => (d != null ? { k, side, t, z, d } : { k, side, t, z })), paper: state.paper, ground: state.ground };
  snap = cabin ? await act('world_cabin_save', { p_state: body }) : await act('world_housing_save', { p_owner: snap.owner_id, p_state: body });
  editing = false; resetState(); draw();
  return { content: `${HEAD_NAME()}을(를) 저장했습니다.` };
}

let storeTab = 'store', storeKind = 'all', storeFk = 'all', storeFkOpen = false;
async function openTank(it) {
  const args = { p_room: cur, p_x: it.x, p_y: it.y, p_owner: snap.owner_id };
  let v;
  try { v = await rpc('world_housing_tank_view', args); } catch (e) { return toast(e.message, 'error'); }
  const R = v.rules || { named_slots: 2, named_max: 1 }, slotOf = f => f.named ? R.named_slots : 1;
  const used = () => v.fish.reduce((n, f) => n + slotOf(f), 0), namedIn = () => v.fish.filter(f => f.named).length;
  const canPut = f => used() + slotOf(f) <= v.cap && !(f.named && namedIn() >= R.named_max);
  const whyNot = f => f.named && namedIn() >= R.named_max ? `명어는 한 수조에 ${R.named_max}마리까지` : `칸이 모자랍니다(명어는 ${R.named_slots}칸)`;
  const full = () => used() >= v.cap;
  const fishHtml = () => v.fish.length ? `<ul class="hs-fgrid">${v.fish.map(f => `<li><p>${fishIcon(f.id)}<b>${esc(f.name || nameOf(f.id))}</b>${f.named ? ` <small class="muted">명어 · ${R.named_slots}칸</small>` : ''}</p>${v.can ? `<button class="btn small" data-here="수조 돌보기" data-tk-take="${f.i}">꺼내기</button>` : ''}</li>`).join('')}</ul>` : '<p class="muted small">아직 아무것도 없습니다.</p>';
  const bagLi = f => `<li data-tb="${esc(f.id)}"><p>${fishIcon(f.id)}<b>${esc(f.name)}</b> <small class="muted" data-tn>×${f.n}${f.named ? ` · 명어 ${R.named_slots}칸` : ''}</small></p><button class="btn small" data-here="수조 돌보기" data-tk-put="${esc(f.id)}" ${canPut(f) ? '' : `disabled title="${esc(whyNot(f))}"`}>넣기</button></li>`;
  const bagEmpty = '<p class="muted small">가방에 물고기가 없습니다.</p>';
  const bagHtml = () => v.bag.length ? `<ul class="hs-fgrid">${v.bag.map(bagLi).join('')}</ul>` : bagEmpty;
  const body = `<p class="muted small">낚은 물고기를 ${v.cap}칸까지 넣어 둘 수 있습니다. 명어는 ${R.named_slots}칸을 차지하고 한 수조에 ${R.named_max}마리까지 들어갑니다. 꺼내면 가방으로 돌아옵니다. 넣고 꺼내기는 안전지대에서 합니다. 물고기가 든 수조는 옮기거나 거둘 수 없습니다.</p>
    <h4>수조 안 <small class="muted" data-tk-n>${used()}/${v.cap}칸</small></h4>
    <div data-tk-fish>${fishHtml()}</div>
    ${v.can ? `<h4>가방의 물고기</h4><div data-tk-bag>${bagHtml()}</div>` : ''}`;
  const box = openModal({ title: FUR[it.k].name, wide: true, body });
  const names = new Map([...v.fish, ...v.bag].map(f => [f.id, { name: f.name, named: f.named }]));
  const setBag = id => {
    const wrap = $('[data-tk-bag]', box); if (!wrap) return;
    const f = v.bag.find(x => x.id === id), li = wrap.querySelector(`[data-tb="${CSS.escape(id)}"]`);
    if (!f) { li?.remove(); if (!v.bag.length) wrap.innerHTML = bagEmpty; return; }
    if (li) { const t = $('[data-tn]', li); if (t) t.textContent = `×${f.n}${f.named ? ` · 명어 ${R.named_slots}칸` : ''}`; return; }
    let ul = $('ul', wrap); if (!ul) { wrap.innerHTML = '<ul class="hs-fgrid"></ul>'; ul = $('ul', wrap); }
    const nx = v.bag[v.bag.indexOf(f) + 1], at = nx && ul.querySelector(`[data-tb="${CSS.escape(nx.id)}"]`);
    if (at) at.insertAdjacentHTML('beforebegin', bagLi(f)); else ul.insertAdjacentHTML('beforeend', bagLi(f));
  };
  const bagN = (id, d) => {
    const inv = store.character?.inventory, f = v.bag.find(x => x.id === id);
    const n = inv && id in inv ? Number(inv[id]) || 0 : Math.max(0, (f?.n || 0) + d);
    if (f) { if (n > 0) f.n = n; else v.bag.splice(v.bag.indexOf(f), 1); }
    else if (n > 0) {
      const g = { id, n, ...(names.get(id) || { name: nameOf(id), named: false }) };
      const i = v.bag.findIndex(x => (x.named ? 1 : 0) < (g.named ? 1 : 0) || ((x.named ? 1 : 0) === (g.named ? 1 : 0) && String(x.name).localeCompare(String(g.name), 'ko') > 0));
      if (i < 0) v.bag.push(g); else v.bag.splice(i, 0, g);
    }
    setBag(id);
  };
  const run = (b, extra, fid) => guard(b, async () => {
    const res = await act('world_housing_tank', { ...args, ...extra });
    if (res && typeof res === 'object') snap = res;
    const si = (snap.items || []).find(x => (x.m || 0) === args.p_room && x.x === it.x && x.y === it.y && FUR[x.k]?.tank);
    const fl = Array.isArray(si?.f) ? si.f : [];
    const st = state?.items?.find(x => x.x === it.x && x.y === it.y && FUR[x.k]?.tank);
    if (st && args.p_room === cur) { if (fl.length) st.f = [...fl]; else delete st.f; paint(); }
    v.fish = fl.map((id, i) => ({ i, id, ...(names.get(id) || { name: nameOf(id), named: false }) }));
    const fb = $('[data-tk-fish]', box); if (fb) fb.innerHTML = fishHtml();
    const n = $('[data-tk-n]', box); if (n) n.textContent = `${used()}/${v.cap}칸`;
    if (v.can) { if (fid) bagN(fid, extra.p_act === 'put' ? -1 : 1); $$('[data-tk-put]', box).forEach(x => { const f = v.bag.find(g => g.id === x.dataset.tkPut); const ok = f ? canPut(f) : !full(); x.disabled = !ok; x.title = ok ? '' : whyNot(f || {}); }); }
    return null;
  });
  box.addEventListener('click', e => {
    const p = e.target.closest('[data-tk-put]'); if (p) return run(p, { p_act: 'put', p_item: p.dataset.tkPut }, p.dataset.tkPut);
    const t = e.target.closest('[data-tk-take]'); if (t) { const i = Number(t.dataset.tkTake); return run(t, { p_act: 'take', p_idx: i }, v.fish[i]?.id); }
  });
}
function askDiscard(id, have) {
  if (have <= 1) return ask(`${furName(id)} 하나를 버릴까요? 되돌릴 수 없습니다.`, { title: '가구 버리기', ok: '버리기', danger: true }).then(v => v ? 1 : 0);
  return new Promise(resolve => {
    const max = Math.min(99, have);
    const ly = openLayer({ title: '가구 버리기', body: `<div class="hs-dc">${furnPic(id)}<p><b>${esc(furName(id))}</b> <small class="muted">곳간 ×${have}</small></p></div>
      <p class="muted small">몇 개를 버릴지 고르세요. 버린 가구는 되돌릴 수 없습니다.</p>
      <div class="hs-dc-row">${qtyHtml({ key: 'dc', min: 1, max, value: 1, all: true, label: '버릴 수량' })}<button class="btn danger" data-dc-ok>버리기</button></div>`, confirmClose: async () => { resolve(0); return true; } });
    bindQty(ly);
    $('[data-dc-ok]', ly)?.addEventListener('click', () => { const n = qtyOf(ly, 'dc'); ly.close?.(); resolve(n); });
  });
}
async function openStore() {
  const kindOf = id => storeKindOf(traitsOf(id));
  const fkOf = id => { const t = traitsOf(id); if (t?.kind) return furnKindOf(t); const f = FUR[id.slice(3)]; return furnKindOf(f ? { kind: f.layer === 'rug' ? 'rug' : 'floor', yard: f.yard, cat: f.cat, pet: f.pet } : t); };
  const shown = id => (storeKind === 'all' || storeKind === kindOf(id)) && (storeFk === 'all' || storeFk === fkOf(id));
  const th = id => `<div class="hs-fth" data-th="${esc(id)}"></div>`;
  const storeLi = (id, n) => `<li data-fid="${esc(id)}" data-k="${kindOf(id)}" data-fk="${fkOf(id)}" ${shown(id) ? '' : 'hidden'}>${th(id)}<p><b>${esc(furName(id))}</b> <small class="muted"><span data-fn>×${n}</span> · ${GRADE[gradeOf(id)]}</small></p><span>${/^hf_fd\d+$/.test(id) ? '' : `<button class="btn small" data-here="곳간 정리" data-st="take:${id}">꺼내기</button>`}<button class="btn small danger" data-here="곳간 정리" data-st="discard:${id}">버리기</button></span></li>`;
  const bagLi = (id, n) => `<li data-fid="${esc(id)}" data-k="${kindOf(id)}" data-fk="${fkOf(id)}" ${shown(id) ? '' : 'hidden'}>${th(id)}<p><b>${esc(furName(id))}</b> <small class="muted"><span data-fn>×${n}</span> · ${GRADE[gradeOf(id)]}</small></p><span><button class="btn small" data-here="곳간 정리" data-st="put:${id}">곳간에 넣기</button></span></li>`;
  const EMPTY = { store: '<li class="muted small empty">비어 있습니다.</li>', bag: '<li class="muted small empty">가방에 가구가 없습니다.</li>' };
  const nums = () => { const st = Object.values(snap.store || {}).filter(n => n > 0); return { used: st.reduce((a, n) => a + n, 0), st: st.length, bag: Object.values(snap.bag || {}).filter(n => n > 0).length }; };
  const drawStore = () => {
    const st = Object.entries(snap.store || {}).filter(([, n]) => n > 0), bag = Object.entries(snap.bag || {}).filter(([, n]) => n > 0), c = nums();
    return `<p class="muted small">거둔 가구가 들어가는 곳입니다. 곳간 <span data-used>${c.used}</span>/${snap.store_cap}칸 · 꺼내면 가방으로 갑니다. 넣기·꺼내기는 안전지대에서, 버리기는 어디서나 됩니다. 곳간이 차면 새로 얻은 가구는 가방으로 갑니다.${snap.edit_block ? ` <b class="bad-text">넣기·꺼내기: ${esc(snap.edit_block)}</b>` : ''}</p>
      <div class="seg-mini hs-st-tabs" role="tablist"><button class="${storeTab === 'store' ? 'on' : ''}" data-st-tab="store">곳간 <span data-kinds="store">${c.st}</span></button><button class="${storeTab === 'bag' ? 'on' : ''}" data-st-tab="bag">가방 <span data-kinds="bag">${c.bag}</span></button></div>
      <div class="seg-mini hs-st-kinds" role="tablist">${STORE_KINDS.map(([k, n, tip]) => `<button class="${storeKind === k ? 'on' : ''}" data-st-kind="${k}" ${tip ? `title="${esc(tip)}"` : ''}>${esc(n)}</button>`).join('')}</div>
      <details class="hs-st-fold" ${storeFkOpen || storeFk !== 'all' ? 'open' : ''}><summary><span>가구 종류</span><b data-fk-now>${esc(storeFk === 'all' ? '모든 종류' : (FURN_KINDS.find(x => x[0] === storeFk) || [])[1] || '')}</b></summary>
      <div class="seg-mini hs-st-kinds hs-st-fk" role="tablist" aria-label="가구 종류">${FURN_KINDS.filter(([k]) => k !== 'yard').map(([k, n]) => `<button class="${storeFk === k ? 'on' : ''}" data-st-fk="${k}">${esc(k === 'all' ? '모든 종류' : n)}</button>`).join('')}</div></details>
      <div class="hs-st-cols" data-tab="${storeTab}">
        <section class="hs-st-col" data-col="store"><h4>곳간 <small class="muted"><span data-used>${c.used}</span>/${snap.store_cap}칸</small></h4><ul class="hs-fgrid">${st.map(([id, n]) => storeLi(id, n)).join('') || EMPTY.store}</ul></section>
        <section class="hs-st-col" data-col="bag"><h4>가방의 가구</h4><ul class="hs-fgrid">${bag.map(([id, n]) => bagLi(id, n)).join('') || EMPTY.bag}</ul></section>
      </div>`;
  };
  const setRow = (root, col, id, n) => {
    const ul = $(`.hs-st-col[data-col="${col}"] .hs-fgrid`, root); if (!ul) return;
    const li = [...ul.children].find(x => x.dataset.fid === id);
    if (n <= 0) { if (li) li.outerHTML = ''; if (!ul.querySelector('[data-fid]')) ul.innerHTML = EMPTY[col]; return; }
    if (li) { const f = $('[data-fn]', li); if (f) f.textContent = `×${n}`; return; }
    const em = ul.querySelector('.empty'); if (em) em.outerHTML = '';
    ul.insertAdjacentHTML('beforeend', (col === 'store' ? storeLi : bagLi)(id, n));
    fillThumbs(ul);
  };
  const fillThumbs = rootEl => {
    const todo = $$('[data-th]:empty', rootEl);
    const step = () => { const t0 = performance.now(); while (todo.length && performance.now() - t0 < 12) { const x = todo.shift(); if (x.isConnected) x.innerHTML = furnPic(x.dataset.th); } if (todo.length) setTimeout(step, 0); };
    step();
  };
  const applyKind = r => $$('.hs-st-col li[data-k]', r).forEach(li => { li.hidden = (storeKind !== 'all' && li.dataset.k !== storeKind) || (storeFk !== 'all' && li.dataset.fk !== storeFk); });
  const bump = (root, dir, id, moved) => {
    snap.store = snap.store || {}; snap.bag = snap.bag || {};
    const ds = dir === 'put' ? moved : -moved, db = dir === 'put' ? -moved : dir === 'take' ? moved : 0;
    snap.store[id] = Math.max(0, (snap.store[id] || 0) + ds); snap.bag[id] = Math.max(0, (snap.bag[id] || 0) + db);
    setRow(root, 'store', id, snap.store[id]); if (db) setRow(root, 'bag', id, snap.bag[id]);
    const c = nums();
    $$('[data-used]', root).forEach(x => { x.textContent = c.used; });
    const ks = $('[data-kinds="store"]', root), kb = $('[data-kinds="bag"]', root); if (ks) ks.textContent = c.st; if (kb) kb.textContent = c.bag;
  };
  const m = openModal({ title: '곳간', wide: true, body: drawStore() });
  const root = $('#modal');
  root.addEventListener('toggle', e => { if (e.target.classList?.contains('hs-st-fold')) storeFkOpen = e.target.open; }, true);
  if (root) fillThumbs(root);
  root?.addEventListener('click', e => {
    const k = e.target.closest('[data-st-kind]');
    if (k) { storeKind = k.dataset.stKind; $$('[data-st-kind]', root).forEach(x => x.classList.toggle('on', x === k)); applyKind(root); return; }
    const fk = e.target.closest('[data-st-fk]');
    if (fk) { storeFk = fk.dataset.stFk; $$('[data-st-fk]', root).forEach(x => x.classList.toggle('on', x === fk)); const nb = $('[data-fk-now]', root); if (nb) nb.textContent = fk.textContent; applyKind(root); return; }
    const t = e.target.closest('[data-st-tab]');
    if (t) { storeTab = t.dataset.stTab; $$('[data-st-tab]', root).forEach(x => x.classList.toggle('on', x === t)); const c = $('.hs-st-cols', root); if (c) c.dataset.tab = storeTab; return; }
    const b = e.target.closest('[data-st]'); if (!b) return;
    const [dir, id] = b.dataset.st.split(':');
    guard(b, async () => {
      let q = 1;
      if (dir === 'discard') { q = await askDiscard(id, Number(snap.store?.[id] || 0)); if (!q) return; }
      const r = await act('world_housing_store_move', { p_item: id, p_qty: q, p_dir: dir });
      bump(root, dir, id, Number(r?.moved ?? q));
      if (editing) draw();
      return r;
    });
  });
  return m;
}

const tokenRow = inv => { const n = Number(inv.pet_token || 0); return n ? `<div class="hs-token"><span>${icon('heart', 14)} 동무 정표 ×${n} <small class="muted">다섯 개 = 빛나는 알 하나</small></span><button class="btn small ${n >= 5 ? 'primary' : ''}" data-token data-here="동무 정표 바꾸기" ${n >= 5 ? '' : 'disabled'}>빛나는 알로 바꾸기</button></div>` : ''; };
function petsFocus() { let k = null; try { k = sessionStorage.getItem('yh-pets-open'); sessionStorage.removeItem('yh-pets-open'); } catch {} if (k) openPets(); }
const petHow = (h = '') => {
  const s = String(h).split(' · ')[0].trim();
  return s.replace(/^안전지대 상점의 바구니$/, '상점 바구니').replace(/^탐색 중 「(.*)」$/, '$1').replace(/에서 만난다$/, '')
    .replace(/(을\(를\)|을|를) (마친다|얻는다)$/, '').replace(/^외전 /, '이야기 ').replace(/을 처음 쓰러뜨린다$/, ' 첫 처치');
};
const PET_CATS = [['all', '전체'], ['mine', '가진 동무'], ['locked', '아직 못 만남']];
async function openPets(keepY = 0) {
  let ps, backed = false;
  try {
    ps = await rpc('world_pet_snapshot');
    if (ps.masil?.out?.some(o => o.back && !o.done)) { await rpc('world_pet_masil', { p_act: 'view' }); ps = await rpc('world_pet_snapshot'); backed = true; }
  } catch (e) { return toast(e.message, 'error'); }
  const meId = store.character?.owner_id;
  let mine, prof, room_, book, placed, sl, nx, cost, houseSync = false, houseLoad = false;
  const derive = () => {
    mine = new Map((ps.mine || []).map(p => [p.id, p])); prof = ps.profile || null; room_ = ps.room || null;
    book = (ps.skin_book || []).filter(b => PET_SKINS[b.k]);
    placed = ps.placed || (room_?.pet_id ? [room_.pet_id] : []); sl = ps.slots || { cap: 1, used: placed.length };
    nx = sl.next && typeof sl.next === 'object' ? sl.next : null;
    cost = nx ? [nx.gil ? `${Number(nx.gil).toLocaleString()}전` : '', ...Object.entries(nx.items || {}).map(([id, n]) => `${nameOf(id)} ×${n}`)].filter(Boolean).join(' · ') : '';
  };
  derive();
  if (backed) { houseSync = true; houseLoad = true; }
  const skinsOf = id => book.filter(b => b.pet === id);
  const nm = id => mine.get(id)?.nick || PETS[id]?.name || '';
  const pic = id => id ? `<img src="${petImage(id, mine.get(id)?.adult, { scale: 2, skin: mine.get(id)?.skin })}" alt="">` : '<span class="ps-empty"></span>';
  const tamer = store.character?.job_key === 'tamer';
  const helpHtml = () => helpLine(`${tamer ? '조련사는 데리고 다니는 동무와 함께 싸웁니다(동무의 힘은 친밀도로 정해집니다). 별채에 둔 동무는 싸우지 않습니다.' : '꼬마 동무는 능력치 효과가 없습니다.'} 데리고 다니는 동무는 한 마리로 조사원 카드에 함께 보이고(별채가 없어도 됩니다), 별채에는 동무 자리만큼 두어 방 안을 돌아다니게 합니다. 한 지붕에 사는 정인은 서로 자기 동무를 둡니다. 같은 동무를 두 곳에 함께 둘 수는 없어서, 다른 곳으로 고르면 앞 자리에서 빠집니다.${ps.house && sl.cap === 1 ? ' 자리가 하나뿐이면 「별채」가 별채 동무를 바꿉니다.' : ''}`, '동무 안내');
  const slotsHtml = () => {
    const buy = ps.house && nx ? `<span class="btn-row"><button class="btn small" data-slotbuy data-here="동무 자리 늘리기">${icon('plus', 13)} 동무 자리 늘리기</button><small class="muted">${esc(cost)}</small></span>` : '';
    const housed = !ps.house ? '<span class="muted small">별채를 얻으면 동무를 둘 수 있습니다.</span>'
      : `${placed.length ? `<span class="ps-many">${placed.map(id => `<span class="ps-one">${pic(id)}<b>${esc(nm(id))}</b><button class="btn small" data-unplace="${esc(id)}">내보내기</button></span>`).join('')}</span>` : '<span class="muted small">도감에서 「별채」</span>'}${buy}`;
    return `<div class="pet-slots">
      <div class="pet-slot"><small class="eyebrow">데리고 다니는 동무 · 조사원 카드에 보임</small>${pic(prof)}<span class="ps-body">${prof ? `<b>${esc(nm(prof))}</b><span class="muted small">친밀도 ${mine.get(prof)?.affinity || 0}</span><span class="btn-row"><button class="btn small primary" data-carry>돌보기</button><button class="btn small" data-prof="">쉬게 하기</button></span>` : '<span class="muted small">도감에서 「동행」</span>'}</span></div>
      <div class="pet-slot many"><small class="eyebrow">별채 동무 ${ps.house ? `${placed.length}/${sl.cap} ` : ''}· 방 안을 돌아다님</small><span class="ps-body">${housed}</span></div>
    </div>`;
  };
  const bagHtml = () => {
    const inv = store.character?.inventory || {};
    const items = Object.entries(inv).filter(([k, n]) => n > 0 && (k.startsWith('pt_') || k.startsWith('pet_egg_')));
    return `${tokenRow(inv)}${items.length ? `<h4>열 수 있는 바구니·알</h4><ul class="hs-list">${items.map(([k, n]) => `<li><span>${esc(nameOf(k))} ×${n}</span><button class="btn small primary" data-adopt="${esc(k)}">열기</button></li>`).join('')}</ul>` : ''}`;
  };
  const headHtml = () => `동무 도감 ${mine.size}/${(ps.species || []).length}${book.length ? ` <button class="linkish small" data-skinbook>${esc(PET_SKIN.book)} ${book.filter(b => b.got).length}/${book.length}</button>` : ''}`;
  const acts = (s, m) => {
    const away = (ps.masil?.out || []).find(o => o.pet === s.id);
    if (away) return `<em class="on" title="${esc(away.back ? MASIL.back(away.home || '') : MASIL.out(away.home || '', tm(away.until)))}">${away.back ? '기다림' : '마실'}</em><button class="btn small" data-nick="${s.id}" title="별명 짓기">별명</button>`;
    const out = [prof === s.id ? '<em class="on" title="데리고 다니는 중">동행</em>' : `<button class="btn small primary" data-prof="${s.id}" title="데리고 다니기">동행</button>`];
    if (room_) out.push(placed.includes(s.id) ? '<em class="on" title="별채에 두었습니다">별채</em>' : `<button class="btn small primary" data-place="${s.id}" title="별채에 두기">별채</button>`);
    if (ps.masil && ps.house) out.push(`<button class="btn small primary" data-masil-send="${s.id}" data-here="마실 보내기" ${ps.masil.left > 0 ? '' : 'disabled'} title="${esc(ps.masil.left > 0 ? '마실 보내기' : MASIL.left(0))}">마실</button>`);
    out.push(`<button class="btn small" data-nick="${s.id}" title="별명 짓기">별명</button>`);
    if (m.grown) out.push(`<button class="btn small" data-look="${s.id}" data-baby="${m.baby ? '' : '1'}" title="${m.baby ? '자란 모습으로 바꾸기' : '아기 모습으로 바꾸기'} · 조사원 카드·별채에 보이는 모습">모습</button>`);
    if (skinsOf(s.id).length) out.push(`<button class="btn small" data-skins="${s.id}" title="조사원 카드·별채에 보이는 무늬${m.skin ? ` · 지금 ${esc(PET_SKINS[m.skin]?.name || '')}` : ''}">무늬</button>`);
    return out.join('');
  };
  const findOf = s => { const m = mine.get(s.id); return [s.name, m?.nick, KINDS[PETS[s.id]?.kind], GRADE[s.grade]].filter(Boolean).join(' ').toLowerCase(); };
  const cardHtml = s => { const m = mine.get(s.id), kind = KINDS[PETS[s.id]?.kind] || ''; return `<div class="pet-card g${s.grade} ${m ? '' : 'locked'}" data-psc="${esc(s.id)}" data-mk-cat="${m ? 'mine' : 'locked'}" data-mk-name="${esc(findOf(s))}">
      <span class="pet-face" data-tip="${esc(`${s.name}${kind ? ` · ${kind}` : ''} — ${PETS[s.id]?.desc || ''}`)}"><img src="${petImage(s.id, m?.adult, { dark: !m, scale: 4, skin: m?.skin })}" alt=""><b>${esc(m?.nick || s.name)}</b></span><small>${kind ? `<i class="pet-kind">${esc(kind)}</i>` : ''}${GRADE[s.grade]}${m ? ` · 친밀도 ${m.affinity}` : ''}</small>
      ${m ? `<span class="pet-btns">${acts(s, m)}</span>` : `<small class="muted pet-how" title="${esc(s.how || '')}">${esc(petHow(s.how))}</small>`}</div>`; };
  const tm = t => new Date(t).toLocaleTimeString('ko-KR', { hour: '2-digit', minute: '2-digit' });
  const masilHtml = () => {
    const m = ps.masil; if (!m || !ps.house) return '';
    const out = (m.out || []).map(o => `<li><span>${pic(o.pet)}<b>${esc(nm(o.pet))}</b> <small class="muted">${esc(o.back ? MASIL.back(o.home || '') : MASIL.out(o.home || '', tm(o.until)))}</small></span></li>`).join('');
    const notes = (m.notes || []).map(n => `<li><span>${pic(n.pet)}<span><b>${esc(nm(n.pet))}</b> <small class="muted">${esc(tm(n.at))}</small><br><small>${esc(n.note || '')}</small></span></span></li>`).join('');
    return `<details class="fold f-fold masil-fold" data-fold="pet-masil" ${foldOpen('pet-masil') ? 'open' : ''}><summary>${esc(MASIL.title)} ${helpQ(MASIL.help, MASIL.title)} <small class="muted">${esc(MASIL.left(m.left))} · ${esc(MASIL.book(m.book))}</small></summary>
      ${out ? `<ul class="hs-list masil-list">${out}</ul>` : ''}${notes ? `<ul class="hs-list masil-list masil-notes">${notes}</ul>` : ''}</details>`;
  };
  const parts = () => ({ help: helpHtml(), slots: slotsHtml(), masil: masilHtml(), bag: bagHtml(), head: headHtml() });
  const pf = { cat: 'all', q: '' };
  const last = parts(), lastCard = new Map((ps.species || []).map(s => [s.id, cardHtml(s)]));
  const body = `<div data-ps="help">${last.help}</div><div data-ps="slots">${last.slots}</div><div data-ps="masil">${last.masil}</div><div data-ps="bag">${last.bag}</div>
    <h4 data-ps="head">${last.head}</h4>
    ${listFilterHtml(pf, { cats: PET_CATS, label: '동무 찾기', cls: 'pet-find' })}
    <div class="pet-codex">${[...lastCard.values()].join('')}</div><p class="muted small pet-none" hidden>찾는 동무가 없습니다.</p>`;
  const root = openModal({ title: '꼬마 동무', body, wide: true, onClose: () => {
    if (!houseSync) return; houseSync = false;
    if (!el || cabin || !snap?.open) return;
    if (houseLoad && !editing) { houseLoad = false; reload(); return; }
    setupPet(); refreshRows(); paint();
  } });
  const syncHouse = () => {
    if (!Array.isArray(snap?.pets) || !snap.open || cabin || !meId) return;
    houseSync = true;
    snap.pets = snap.pets.filter(p => p.keeper !== meId || placed.includes(p.id));
    for (const p of snap.pets) { if (p.keeper !== meId) continue; const m = mine.get(p.id); if (m) Object.assign(p, { nick: m.nick, affinity: m.affinity, adult: m.adult, grown: m.grown, skin: m.skin }); }
    if (placed.some(id => !snap.pets.some(p => p.keeper === meId && p.id === id))) houseLoad = true;
  };
  const sync = () => {
    derive();
    const p = parts();
    for (const [k, h] of Object.entries(p)) { if (last[k] === h) continue; last[k] = h; const x = root.querySelector(`[data-ps="${k}"]`); if (x) x.innerHTML = h; }
    for (const s of ps.species || []) { const h = cardHtml(s); if (lastCard.get(s.id) === h) continue; lastCard.set(s.id, h); const x = root.querySelector(`[data-psc="${CSS.escape(s.id)}"]`); if (x) x.outerHTML = h; }
    refind();
    syncHouse();
  };
  const setSkin = (id, r) => { const m = mine.get(id); if (m) m.skin = r?.skin ?? null; sync(); };
  const refind = bindListFilter(root, pf, () => $$('.pet-codex .pet-card', root), n => { const e = $('.pet-none', root); if (e) e.hidden = n > 0; });
  const mb = $('.modal-body', root), back = () => { if (mb && typeof keepY === 'number' && keepY > 0) mb.scrollTop = keepY; };
  const t0 = Date.now();
  back(); setTimeout(() => { if (!userScrolledSince(t0)) back(); }, 40);
  root.addEventListener('click', async e => {
    const b = e.target.closest('[data-adopt],[data-place],[data-prof],[data-nick],[data-token],[data-look],[data-carry],[data-unplace],[data-slotbuy],[data-skins],[data-skinbook],[data-masil-send]'); if (!b) return;
    if (b.dataset.masilSend && !(await ask(MASIL.sendAsk(nm(b.dataset.masilSend), prof === b.dataset.masilSend || placed.includes(b.dataset.masilSend)), { title: MASIL.title, ok: '보내기' }))) return;
    if (b.dataset.skins) { const id = b.dataset.skins; openSkins(mine.get(id), skinsOf(id), r => setSkin(id, r)); return; }
    if (b.dataset.skinbook != null) { openSkinBook(book, mine, setSkin); return; }
    if (b.dataset.carry != null) { openCarry(mine.get(prof), ps); return; }
    if (b.dataset.nick) {
      const id = b.dataset.nick, was = mine.get(id)?.nick || '';
      const ly = openLayer({ title: '별명 짓기', body: `<form class="hs-gb-form"><input name="nick" maxlength="8" value="${esc(was)}" placeholder="${esc(PETS[id]?.name || '')}" autocomplete="off"><button class="btn small primary">짓기</button></form><p class="muted small">8자까지 · 한글·영문·숫자 · 비우면 원래 이름으로 돌아갑니다.</p>` });
      $('form', ly)?.addEventListener('submit', ev => {
        ev.preventDefault(); const f = ev.currentTarget;
        guard(f.querySelector('button'), async () => { const r = await rpc('world_pet_nickname', { p_pet: id, p_name: f.nick.value }); const m = mine.get(id); if (m) m.nick = r?.nickname ?? null; ly.close(); sync(); return { content: '별명을 지었습니다.' }; });
      });
      return;
    }
    if (b.dataset.slotbuy != null && !(await ask(`동무 자리를 하나 늘릴까요?\n${cost}이(가) 들어갑니다. 재료는 가방에서 먼저, 모자라면 창고에서 씁니다.`, { title: '동무 자리 늘리기', ok: '늘리기' }))) return;
    if (b.dataset.place && store.character?.job_key === 'tamer' && b.dataset.place === prof && !(await ask('조련사는 데리고 다니는 동무와 함께 싸웁니다. 별채에 두면 싸움에서 빠집니다.', { title: '별채에 두기', ok: '별채에 두기' }))) return;
    guard(b, async () => {
      let r, fetch = false;
      if (b.dataset.look) {
        r = await rpc('world_pet_look', { p_pet: b.dataset.look, p_baby: !!b.dataset.baby });
        const m = mine.get(b.dataset.look); if (m) { m.baby = !!r?.baby; m.adult = !!m.grown && !m.baby; }
      } else if (b.dataset.adopt) { r = await act('world_pet_adopt', { p_item: b.dataset.adopt }); fetch = true; }
      else if (b.dataset.token != null) { r = await act('world_pet_token_trade'); fetch = true; }
      else if (b.dataset.slotbuy != null) { r = await act('world_pet_slot_buy'); if (r?.slots) ps.slots = r.slots; else fetch = true; }
      else if (b.dataset.unplace) { const id = b.dataset.unplace; r = await rpc('world_pet_unplace', { p_pet: id }); ps.placed = placed.filter(x => x !== id); }
      else if (b.dataset.masilSend) { r = await act('world_pet_masil', { p_act: 'send', p_pet: b.dataset.masilSend }); fetch = true; r = { ...r, content: r?.content || `${nm(b.dataset.masilSend)}을(를) ${r?.home || ''}님 별채로 마실 보냈습니다.` }; }
      else if (b.dataset.prof !== undefined) { const id = b.dataset.prof || null; r = await rpc('world_pet_profile_set', { p_pet: id }); ps.profile = id; if (id) ps.placed = placed.filter(x => x !== id); }
      else {
        const id = b.dataset.place || null; r = await rpc('world_pet_place', { p_pet: id });
        if (id) { if (prof === id) ps.profile = null; ps.placed = placed.length >= (sl.cap || 1) && (sl.cap || 1) <= 1 ? [id] : [...placed.filter(x => x !== id), id]; } else ps.placed = [];
      }
      if (fetch) ps = await rpc('world_pet_snapshot');
      else if (ps.slots && ps.placed) ps.slots = { ...ps.slots, used: ps.placed.length };
      sync();
      return r?.content ? r : { content: '바꿨습니다.' };
    });
  });
}
const skinHidden = () => `<div class="skin-opt locked hidden"><div class="skin-pics"><span class="skin-q">?</span><span class="skin-q">?</span></div><b>${esc(PET_SKIN.hiddenName)}</b><small class="skin-src">${esc(PET_SKIN.hidden)}</small></div>`;
const skinLock = b => `<small class="skin-src">${esc(b.src || PET_SKIN.basic)}</small>${b.how === 'earn' ? `<span class="skin-bar"><i style="width:${Math.min(100, Math.round(100 * (b.n || 0) / Math.max(1, b.need || 1)))}%"></i></span><small class="skin-state">${esc(PET_SKIN.prog(b.n, b.need))}</small>` : ''}`;
function openSkins(m, list = [], onPick) {
  if (!m) return;
  const can = new Set(m.skins || []), info = new Map(list.map(b => [b.k, b]));
  const opts = [null, ...list.map(b => b.k).filter(k => PET_SKINS[k])];
  const card = k => { if (k && info.get(k)?.hidden) return skinHidden();
    const on = (m.skin || null) === k, sk = k && PET_SKINS[k], lock = k && !can.has(k);
    return `<div class="skin-opt${on ? ' on' : ''}${lock ? ' locked' : ''}"><div class="skin-pics"><img src="${petImage(m.id, false, { scale: 3, skin: k })}" alt=""><img src="${petImage(m.id, true, { scale: 3, skin: k })}" alt=""></div>
      <b>${esc(sk ? sk.name : '원래 무늬')}</b><small class="muted">${esc(sk ? sk.desc : PETS[m.id]?.desc || '')}</small>
      ${lock ? skinLock(info.get(k) || {}) : on ? '<em class="on">쓰는 중</em>' : `<button class="btn small primary" data-skin="${esc(k || '')}">이 모습으로</button>`}</div>`; };
  const ly = openLayer({ title: `${m.nick || PETS[m.id]?.name || ''} 무늬`, body: `<p class="muted small">고른 무늬는 조사원 카드·별채·행사 장면에 보입니다. 아기 모습·자란 모습 모두 바뀝니다.</p><div class="skin-grid">${opts.map(card).join('')}</div>` });
  ly.addEventListener('click', e => {
    const b = e.target.closest('[data-skin]'); if (!b) return;
    guard(b, async () => { const r = await rpc('world_pet_skin', { p_pet: m.id, p_skin: b.dataset.skin || null }); ly.close(); onPick?.(r); return r; });
  });
  return ly;
}
function openSkinBook(book, mine, onPick) {
  const card = b => { if (b.hidden) return skinHidden();
    const sk = PET_SKINS[b.k], ok = b.got && b.have;
    return `<div class="skin-opt${ok ? '' : ' locked'}"><div class="skin-pics"><img src="${petImage(b.pet, true, { scale: 3, skin: b.k })}" alt=""></div>
      <b>${esc(sk.name)}</b><small class="muted">${esc(PETS[b.pet]?.name || '')}</small>
      ${!b.got ? skinLock(b) : !b.have ? `<small class="skin-state">${esc(PET_SKIN.got)} · ${esc(PET_SKIN.noPet)}</small>` : `<small class="skin-state ok">${esc(PET_SKIN.can)}</small><button class="btn small" data-bookpet="${esc(b.pet)}">무늬 고르기</button>`}</div>`; };
  const rank = b => (b.hidden ? 3 : b.got && b.have ? 0 : b.got ? 1 : 2);
  const list = [...book].sort((a, b) => rank(a) - rank(b));
  const ly = openLayer({ title: `${PET_SKIN.book} ${book.filter(b => b.got).length}/${book.length}`, body: `${helpLine(PET_SKIN.bookHelp, PET_SKIN.book)}<div class="skin-grid">${list.map(card).join('')}</div>`, wide: true });
  ly.addEventListener('click', e => {
    const b = e.target.closest('[data-bookpet]'); if (!b) return;
    const id = b.dataset.bookpet; openSkins(mine.get(id), book.filter(x => x.pet === id), r => { ly.close(); onPick?.(id, r); });
  });
  return ly;
}
function openCarry(p, ps) {
  if (!p) return;
  const today = { pat: p.pat || 0, play: p.play || 0, feed: p.feed || 0 };
  const draw = () => `<div class="carry-care"><img src="${petImage(p.id, p.adult, { scale: 4, skin: p.skin })}" alt=""><div><b>${esc(p.nick || PETS[p.id]?.name || '')}</b>
      <p class="muted small">친밀도 ${p.affinity || 0}${p.grown ? ' · 다 자람' : ' / 100이면 자람'} · 오늘 쓰다듬기 ${today.pat}/${CAPS.pat} · 놀기 ${today.play}/${CAPS.play} · 먹이 ${today.feed}/${CAPS.feed}</p>
      <p class="small" id="carry-line"></p>
      <span class="btn-row"><button class="btn small" data-c="pat">쓰다듬기</button><button class="btn small" data-c="play">놀아 주기</button><button class="btn small" data-c="feed">먹이 주기</button></span></div></div>`;
  openModal({ title: '데리고 다니는 동무 돌보기', body: draw() });
  const root = $('#modal');
  const say = (kind, r) => { const box = $('#carry-line', root); if (box) box.innerHTML = esc(petLine(kind, { name: p.nick || PETS[p.id]?.name, kind: PETS[p.id]?.kind, affinity: r.affinity, liked: r.react === 'star', gain: r.gain ?? 1, count: r.counts?.[kind] || 0 })); };
  const done = (kind, r) => { p.affinity = r.affinity; p.adult = r.adult; p.grown = r.grown; if (r.counts) Object.assign(today, r.counts); const mb = $('.modal-body', root); if (mb) mb.innerHTML = draw(); say(kind, r); if (r.grew) toast('꼬마 동무가 훌쩍 자랐습니다!', 'ok'); };
  root?.addEventListener('click', e => {
    const b = e.target.closest('[data-c],[data-cf]'); if (!b) return;
    if (b.dataset.cf) return guard(b, async () => { const r = await act('world_pet_act', { p_owner: null, p_act: 'feed', p_item: b.dataset.cf }); done('feed', r); return { content: null }; });
    const kind = b.dataset.c;
    if (kind === 'feed') {
      const inv = store.character?.inventory || {}, likes = PETS[p.id]?.likes, have = FOODS.filter(f => (inv[f] || 0) > 0);
      if (!have.length) return toast('가방에 동무 먹이가 없습니다. 안전지대 상점의 동무 주먹밥·별미를 사 오세요.', 'error');
      const box = $('#carry-line', root);
      if (box) box.innerHTML = `<span class="btn-row">${have.map(f => `<button class="btn small" data-cf="${f}">${esc(nameOf(f))} ×${inv[f]}${f === likes ? ' · 좋아함' : ''}</button>`).join('')}</span>`;
      return;
    }
    guard(b, async () => { const r = await rpc('world_pet_act', { p_owner: null, p_act: kind }); done(kind, r); return { content: null }; });
  });
}
function petCare(btn, kind, pk) {
  const p = findPet(pk); if (!p) return;
  return guard(btn, async () => {
    const args = { p_owner: p.keeper || snap.owner_id, p_act: kind, p_pet: p.id };
    const r = kind === 'cure' ? await act('world_pet_care', args) : await rpc('world_pet_care', args);
    p.mess = r.mess; if (r.affinity != null) p.affinity = r.affinity;
    setupPoops(); fx.push({ key: kind === 'cure' ? 'star' : 'heart', pk, until: Date.now() + 1600 });
    if (!editing) { refreshRows(); paint(); }
    return { content: r.content };
  });
}
const keeper = () => snap.role === 'owner' || snap.role === 'partner';
async function petAct(btn, kind, pk) {
  const p = findPet(pk); if (!p) return;
  if (kind === 'feed') return chooseFood(btn, p);
  return guard(btn, async () => {
    const r = await rpc('world_pet_act', { p_owner: p.keeper || snap.owner_id, p_act: kind, p_pet: p.id });
    afterPet(r, kind, p); return { content: careLine(kind, r, p) };
  });
}
function chooseFood(btn, p) {
  const inv = store.character?.inventory || {}, likes = PETS[p.id]?.likes;
  const have = FOODS.filter(f => (inv[f] || 0) > 0);
  if (!have.length) return toast('가방에 동무 먹이가 없습니다. 안전지대 상점의 동무 주먹밥·별미를 사 오세요.', 'error');
  openModal({ title: '먹이 주기', body: `<p class="muted small">하루 세 번까지 친밀도가 오릅니다. 좋아하는 별미를 주면 더 많이 오릅니다.</p><ul class="hs-list">${have.map(f => `<li><span>${esc(nameOf(f))} ×${inv[f]}${f === likes ? ' <b class="good-text">좋아함</b>' : ''}</span><button class="btn small primary" data-food="${f}">주기</button></li>`).join('')}</ul>` });
  $('#modal')?.addEventListener('click', e => {
    const b = e.target.closest('[data-food]'); if (!b) return;
    guard(b, async () => { const r = await act('world_pet_act', { p_owner: p.keeper || snap.owner_id, p_act: 'feed', p_item: b.dataset.food, p_pet: p.id }); closeModal(); afterPet(r, 'feed', p); return { content: careLine('feed', r, p) }; });
  });
}
function careLine(kind, r, p) {
  return petLine(kind, { id: p.id, name: p.nick || p.name || PETS[p.id]?.name, kind: PETS[p.id]?.kind, affinity: r?.affinity ?? p.affinity, liked: r?.react === 'star', guest: !keeper(), gain: r?.gain ?? 1, count: r?.counts?.[kind] || 0 });
}
function afterPet(r, kind, p) {
  const pk = petKey(p), sim = pets.find(s => s.key === pk);
  fx.push({ key: r.react || 'heart', pk, until: Date.now() + 1600 });
  if (sim) { sim.state = kind === 'play' ? 'play' : 'idle'; sim.wait = 12; sim.path = []; }
  p.affinity = r.affinity; p.adult = r.adult; p.grown = r.grown;
  if (!keeper()) p.today = { ...(p.today || {}), [kind]: true };
  if (r.grew) { toast('꼬마 동무가 훌쩍 자랐습니다!', 'ok'); if (sim) sim.adult = !!r.adult; }
  if (!editing) { refreshRows(); paint(); }
}

const PET_GO = { bed: 'sleep', bowl: 'eat', toy: 'play', perch: 'perch' };
const SEAT_P = 1 / 3, LIE_LIFT = -3, SEAT_DROP = 3, SEAT_T = [32, 64], LIE_T = [64, 128], SEAT_RE = /방석|소파|의자|걸상|교의|용상|옥좌|왕좌/, LIE_RE = /이부자리|금침|침상|침대/, furnUse = f => !f || f.layer !== 'floor' || f.cat === '동무 가구' ? null : f.use || (LIE_RE.test(f.name || '') ? 'lie' : SEAT_RE.test(f.name || '') ? 'sit' : null), isSeat = f => furnUse(f) === 'sit';
function denPoint(it) {
  const f = FUR[it.k]; let [x, y] = f.den, w = f.W;
  for (let i = 0; i < (it.r || 0); i++) { [x, y] = [y, w - x]; w = i % 2 ? f.W : f.D; }
  return [it.x + x, it.y + y];
}
function walkable(kind) {
  const N = room.N, block = new Set(), edges = new Set(), spots = { bed: [], bowl: [], toy: [], perch: [], fav: [], seat: [], lie: [] };
  for (const it of state.items) {
    const f = FUR[it.k]; if (it.e && f) { for (const e of edgeKeys(it, f)) edges.add(e); continue; }
    if (!f || f.layer !== 'floor') continue;
    const [w, d] = dimsOf(it), ft = footCells(f, it.r || 0);
    for (let x = it.x; x < it.x + w; x++) for (let y = it.y; y < it.y + d; y++) {
      const tank = !!f.tank || f.cat === '어항', inF = !ft || ft.has(`${x - it.x},${y - it.y}`);
      if (!tank && f.den && f.pet === 'bed') { const [dx, dy] = denPoint(it); if (x === Math.min(N - 1, Math.floor(dx)) && y === Math.min(N - 1, Math.floor(dy))) spots.bed.push([x, y, 0, it]); }
      else if (!tank && (f.pet === 'bed' || f.pet === 'bowl' || f.pet === 'toy')) spots[f.pet].push([x, y, f.pet === 'bed' ? f.petNap || f.nap || 0 : f.nap || 0]); else if (inF) block.add(`${x},${y}`);
      if (f.pet === 'perch' && (!kind || (f.petKind ? f.petKind === kind : PET_CLIMB.includes(kind)))) spots.perch.push([x, y, f.top || 1]);
      if (!tank && f.pet && kind && f.petKind === kind) spots.fav.push([x, y, f.pet, f.top || f.nap || 0]);
      if (isSeat(f)) spots.seat.push([x, y, seatZ(f), it]);
      if (x === it.x && y === it.y && furnUse(f) === 'lie') { const hd = headDir(it), ax = hd.endsWith('x'), across = ax ? d : w, z = f.nap || seatZ(f); if (across >= 2) { for (const s2 of [0, 1]) spots.lie.push([ax ? it.x : it.x + s2, ax ? it.y + s2 : it.y, z, ax ? it.x + w / 2 : it.x + w * (s2 ? .75 : .25), ax ? it.y + d * (s2 ? .75 : .25) : it.y + d / 2, hd]); } else spots.lie.push([x, y, z, it.x + w / 2, it.y + d / 2, hd]); }
    }
  }
  for (const it of state.items) { const f = FUR[it.k]; if (f?.layer === 'rug' && f.pet === 'bed') { const [w, d] = dimsOf(it); for (let x = it.x; x < it.x + w; x++) for (let y = it.y; y < it.y + d; y++) spots.bed.push([x, y]); } }
  const pass = (x, y, nx, ny) => !edges.has(nx !== x ? `v${Math.max(x, nx)},${y}` : `h${x},${Math.max(y, ny)}`);
  return { N, ok: (x, y) => x >= 0 && y >= 0 && x < N && y < N && !block.has(`${x},${y}`), pass, spots };
}
function setupPet() {
  pets = []; poops = [];
  const gl = cur === 0 ? gifts() : [], gid = new Set(gifts().map(g => `${g.keeper}:${g.id}`));
  const list = housePets().filter(p => !p.out && petRoom(p) === cur && !gid.has(`${p.keeper}:${p.id}`)).concat(guests().map(g => ({ ...g, keeper: g.owner, guest: true }))); if ((!list.length && !gl.length) || !state) return;
  const w = walkable(), taken = [];
  const front = freeTiles(w).sort((a, b) => (b[0] + b[1]) - (a[0] + a[1]) || Math.abs(a[0] - a[1]) - Math.abs(b[0] - b[1]));
  for (const g of gl) {
    const t = front.find(([x, y]) => !taken.some(([a, c]) => Math.abs(a - x) + Math.abs(c - y) < 3)) || front.find(([x, y]) => !taken.some(([a, c]) => a === x && c === y)); if (!t) break; taken.push(t);
    pets.push({ key: petKey({ keeper: g.keeper, id: g.id }), d: g, id: g.id, skin: g.skin, kind: PETS[g.id]?.kind, adult: !!g.adult, x: t[0], y: t[1], path: [], state: 'idle', wait: 1e9, flip: false, f: Math.floor(Math.random() * 28), z: 0, top: 0, gift: g });
  }
  for (const p of list) {
    const free = freeTiles(w, taken); if (!free.length) break;
    const [x, y] = free[Math.floor(Math.random() * free.length)]; taken.push([x, y]);
    pets.push({ key: petKey(p), d: p, id: p.id, skin: p.skin, kind: PETS[p.id]?.kind, adult: !!p.adult, x, y, path: [], state: 'idle', wait: 10 + Math.random() * 20, flip: false, f: Math.floor(Math.random() * 28), z: 0, top: 0 });
  }
  setupPoops();
}
function setupPoops() {
  poops = [];
  if (!state) return;
  const w = walkable(), free = freeTiles(w);
  for (const pt of pets) {
    const n = pt.d?.mess?.n || 0;
    let h = 0; for (const ch of `${snap.owner_id || ''}${pt.key}`) h = (h * 31 + ch.charCodeAt(0)) >>> 0;
    for (let i = 0; i < n && free.length; i++) { h = (h * 1103515245 + 12345) >>> 0; poops.push(free.splice(h % free.length, 1)[0]); }
  }
}
function pathTo(w, sx, sy, tx, ty) {
  const key = (x, y) => `${x},${y}`, prev = new Map([[key(sx, sy), null]]), q = [[sx, sy]];
  const goal = (x, y) => x === tx && y === ty;
  while (q.length) {
    const [x, y] = q.shift();
    if (goal(x, y)) { const out = []; let k = key(x, y); while (k && k !== key(sx, sy)) { const [a, b] = k.split(',').map(Number); out.unshift([a, b]); k = prev.get(k); } return out; }
    for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const nx = x + dx, ny = y + dy, k = key(nx, ny);
      if (prev.has(k) || !(w.ok(nx, ny) || goal(nx, ny)) || (w.pass && !w.pass(x, y, nx, ny))) continue;
      prev.set(k, key(x, y)); q.push([nx, ny]);
    }
  }
  return null;
}
function tickPet(pet) {
  pet.f++;
  if (pet.gift) return;
  if (pet.path.length) {
    const [tx, ty] = pet.path[0], dx = tx - pet.x, dy = ty - pet.y, sp = 0.14;
    if (Math.abs(dx) + Math.abs(dy) <= sp) { pet.x = tx; pet.y = ty; pet.path.shift(); if (!pet.path.length) { pet.state = pet.next || 'idle'; enterDen(pet); if (pet.state === 'perch' || (pet.state === 'sleep' && pet.top)) pet.z = pet.top * ZU; pet.wait = pet.state === 'sleep' ? 60 : pet.state === 'perch' ? 40 : pet.state === 'idle' ? 10 + Math.random() * 30 : 24; } }
    else { pet.x += Math.sign(dx) * Math.min(sp, Math.abs(dx)); pet.y += Math.sign(dy) * Math.min(sp, Math.abs(dy)); pet.flip = (dx - dy) < 0; pet.state = 'walk'; }
    return;
  }
  if (--pet.wait > 0) return;
  const w = walkable(pet.kind), r = Math.random(), sx = Math.round(pet.x), sy = Math.round(pet.y);
  let target = null, next = 'idle';
  const pickOf = list => list[Math.floor(Math.random() * list.length)];
  pet.z = 0; pet.top = 0; pet.inDen = null; pet.denIt = null;
  if (r < 0.3 && w.spots.fav.length) { target = pickOf(w.spots.fav); next = PET_GO[target[2]] || 'idle'; pet.top = target[3]; }
  else if (r < 0.44 && w.spots.bed.length) { target = pickOf(w.spots.bed); next = 'sleep'; pet.top = target[2] || 0; pet.denIt = target[3] || null; }
  else if (r < 0.52 && w.spots.bowl.length) { target = pickOf(w.spots.bowl); next = 'eat'; }
  else if (r < 0.6 && w.spots.toy.length) { target = pickOf(w.spots.toy); next = 'play'; }
  else if (r < 0.68 && w.spots.perch.length) { target = pickOf(w.spots.perch); next = 'perch'; pet.top = target[2]; }
  else { const free = []; for (let x = 0; x < w.N; x++) for (let y = 0; y < w.N; y++) if (w.ok(x, y)) free.push([x, y]); target = pickOf(free); }
  const path = target && pathTo(w, sx, sy, target[0], target[1]);
  pet.x = sx; pet.y = sy;
  if (path && path.length) { pet.path = path; pet.next = next; } else { const here = target && target[0] === sx && target[1] === sy; pet.state = here ? next : 'idle'; enterDen(pet); if (here && (next === 'perch' || (next === 'sleep' && pet.top))) pet.z = pet.top * ZU; pet.wait = 20; }
}
function enterDen(pet) {
  if (pet.state !== 'sleep' || !pet.denIt || !state.items.includes(pet.denIt)) return;
  const [x, y] = denPoint(pet.denIt); pet.x = x - .5; pet.y = y - .5; pet.inDen = pet.denIt;
}
function drawPetIn(c, pet) {
  const [sx, sy] = c.iso(pet.x + .5, pet.y + .5, pet.z || 0);
  const st = pet.state, blink = st === 'idle' && pet.f % 28 < 2;
  const frame = st === 'sleep' ? 'sleep' : st === 'walk' || st === 'play' ? (pet.f % 4 < 2 ? 'step' : 'idle') : blink ? 'blink' : 'idle';
  const hop = st === 'play' && pet.f % 4 < 2 ? 2 : 0;
  drawPet(c.put, pet.id, pet.adult, frame, sx, sy + 3 - hop, st === 'play' ? pet.f % 8 < 4 : pet.flip, pet.skin);
  const top = sy - 14 - (pet.adult ? 4 : 0);
  if (st === 'sleep' && pet.f % 16 < 10) drawEffect(c.free || c.put, 'zz', sx + 6, top);
  if (st === 'eat' && pet.f % 10 < 6) drawEffect(c.put, 'bowl', sx + 8, sy + 2);
  if (pet.d?.mess?.sick && pet.f % 24 < 12) drawEffect(c.put, 'sick', sx - 7, top);
  if (pet.gift) drawEffect(c.put, 'ask', sx, top + 5 - (pet.f % 20 < 10 ? 1 : 0));
  for (const f of fx) if (!f.pk || f.pk === pet.key) drawEffect(c.put, f.key, sx, top - 2 - Math.floor((1600 - (f.until - Date.now())) / 300));
}
function freeTiles(w, skip = []) {
  const out = [];
  for (let x = 0; x < w.N; x++) for (let y = 0; y < w.N; y++) if (w.ok(x, y) && !skip.some(([a, b]) => a === x && b === y)) out.push([x, y]);
  return out;
}
function roamDoor(w) {
  const dr = (state?.wall || []).find(x => WALL[x.k]?.kind === 'door'), d = dr && WALL[dr.k];
  const t = dr ? Math.floor((dr.t || 0) + (d.w || 1) / 2) : 0, want = dr ? (dr.side === 'R' ? [t, 0] : [0, t]) : [0, 0];
  const free = freeTiles(w); if (!free.length) return null;
  return free.reduce((a, b) => (Math.abs(b[0] - want[0]) + Math.abs(b[1] - want[1]) < Math.abs(a[0] - want[0]) + Math.abs(a[1] - want[1]) ? b : a));
}
function roamSched() {
  clearTimeout(roamT); roamT = null;
  if (cabin || !snap || !el) return;
  const any = (snap.look_rooms || []).length > 1 || housePets().some(p => (p.rooms || []).length > 1) || houseKin().some(k => (k.rooms || []).length > 1);
  if (!any) return;
  roamAt = roamSlot();
  roamT = setTimeout(roamTick, (roamAt + 1) * ROAM_MS - Date.now() + 300);
}
function roamTick() {
  roamT = null;
  if (!el || !state) return;
  if (editing) return roamSched();
  const w = walkable(), door = roamDoor(w);
  const leave = m => { const path = door && pathTo(w, Math.round(m.x), Math.round(m.y), door[0], door[1]); if (path && path.length) { m.path = path; m.leaving = true; m.seat = null; m.wait = 0; } else m.gone = true; };
  const want = housePets().filter(p => !p.out && petRoom(p) === cur), wantK = new Set(want.map(petKey));
  for (const pt of pets) if (!pt.gift && !pt.guest && !wantK.has(pt.key) && housePets().some(p => petKey(p) === pt.key)) leave(pt);
  const have = new Set(pets.map(pt => pt.key));
  for (const p of want) if (!have.has(petKey(p)) && door) pets.push({ key: petKey(p), d: p, id: p.id, skin: p.skin, kind: PETS[p.id]?.kind, adult: !!p.adult, x: door[0], y: door[1], path: [], state: 'idle', wait: 6, flip: false, f: 0, z: 0, top: 0 });
  const lookHere = lookRoom() === cur, ids = new Set((snap.avatars || []).map(a => a.id));
  for (const m of folks) if (ids.has(m.id) && !lookHere) leave(m);
  if (lookHere && door) for (const a of snap.avatars || []) if (!folks.some(m => m.id === a.id)) folks.push({ id: a.id, name: a.name, look: { ...(a.look || {}) }, job: a.job, x: door[0], y: door[1], path: [], wait: 6, flip: false, f: 0, walking: false });
  for (const m of folks) if (m.kin && kinRoomOf(m.kin) !== cur) leave(m);
  if (door) for (const k of houseKin()) if (kinRoomOf(k) === cur && !folks.some(m => m.id === 'kin:' + k.owner)) folks.push({ id: 'kin:' + k.owner, kin: k, name: k.name, look: kinLookOf(k), x: door[0], y: door[1], path: [], wait: 6, flip: false, f: 0, walking: false });
  if (!editing) refreshRows();
  loop(); roamSched();
}
function openRoam(what, pk) {
  const p = pk ? findPet(pk) : null, mk = what === 'kin' ? houseKin().find(k => k.mine) : null, rs = roomsOf().filter(r => r.open && !r.why), now = new Set(what === 'look' ? snap.look_rooms || [] : what === 'kin' ? mk?.rooms || [] : p?.rooms || []);
  const nm = what === 'look' ? '내 모습' : what === 'kin' ? esc(mk?.name || '백년지기') : esc(p?.nick || p?.name || '동무');
  const l = openLayer({ title: '여러 방 오가기', body: `<p class="muted small">${nm}이(가) 고른 방들을 10분마다 오갑니다. 방이 바뀔 때 문 쪽으로 걸어 나가고 들어옵니다. 둘 이상 고르세요.</p>
    <div class="chips hs-roam">${rs.map(r => `<label class="chip-btn"><input type="checkbox" value="${r.room}" ${now.has(r.room) ? 'checked' : ''}> ${esc(r.name)}</label>`).join('')}</div>
    <div class="btn-row"><button class="btn small primary" data-roam-save>오가기</button><button class="btn small" data-roam-off ${now.size > 1 ? '' : 'disabled'}>한 방에만 머물기</button></div>` });
  const send = (list, b) => guard(b, async () => {
    const r = await rpc('world_housing_roam', { p_what: what, p_rooms: list, p_pet: p?.id || null, p_keeper: p?.keeper || null });
    if (what === 'look') snap.look_rooms = r.rooms; else if (what === 'kin') { if (mk) mk.rooms = r.rooms; } else if (p) p.rooms = r.rooms;
    l.close(); setupPet(); setupFolks(); rowsOrDraw(); paint(); roamSched(); return r;
  });
  $('[data-roam-save]', l).onclick = e => { const list = $$('.hs-roam input:checked', l).map(i => Number(i.value)); if (list.length < 2) return toast('오갈 방은 둘 이상 골라 주세요.', 'error'); send(list, e.currentTarget); };
  $('[data-roam-off]', l).onclick = e => send(null, e.currentTarget);
}
function setupFolks() {
  folks = [];
  registerDesigns(snap?.avatar_designs);
  if (!state) return;
  const list = lookRoom() === cur ? snap?.avatars || [] : [];
  const kins = houseKin().filter(k => kinRoomOf(k) === cur);
  if (!list.length && !kins.length) return;
  const w = walkable(), taken = pets.map(pt => [Math.round(pt.x), Math.round(pt.y)]);
  for (const k of kins) {
    const free = freeTiles(w, taken); if (!free.length) break;
    const [x, y] = free[Math.floor(Math.random() * free.length)]; taken.push([x, y]);
    folks.push({ id: 'kin:' + k.owner, kin: k, name: k.name, look: kinLookOf(k), x, y, path: [], wait: 8 + Math.random() * 20, flip: Math.random() < .5, f: Math.floor(Math.random() * 40), walking: false });
  }
  for (const a of list) {
    const free = freeTiles(w, taken); if (!free.length) break;
    const [x, y] = free[Math.floor(Math.random() * free.length)]; taken.push([x, y]);
    folks.push({ id: a.id, name: a.name, look: { ...(a.look || {}) }, job: a.job, x, y, path: [], wait: 8 + Math.random() * 20, flip: Math.random() < .5, f: Math.floor(Math.random() * 40), walking: false });
  }
}
function tickFolk(m) {
  m.f++;
  if (m.hop > 0) m.hop--;
  if (m.hold > 0) { m.hold--; return; }
  if (m.seat) { if (--m.seat.t > 0) return; m.seat = null; m.wait = 10; return; }
  if (m.path.length) {
    const [tx, ty] = m.path[0], dx = tx - m.x, dy = ty - m.y, sp = m.fast ? 0.3 : 0.1;
    if (Math.abs(dx) + Math.abs(dy) <= sp) { m.x = tx; m.y = ty; m.path.shift(); if (!m.path.length) { m.walking = false; m.wait = 24 + Math.random() * 60; const cb = m.onArrive; m.onArrive = null; m.fast = false; cb?.(); } }
    else { m.x += Math.sign(dx) * Math.min(sp, Math.abs(dx)); m.y += Math.sign(dy) * Math.min(sp, Math.abs(dy)); m.flip = (dx - dy) < 0; m.walking = true; }
    return;
  }
  if (--m.wait > 0) return;
  const w = walkable(), sx = Math.round(m.x), sy = Math.round(m.y);
  const others = folks.filter(o => o !== m).map(o => [Math.round(o.x), Math.round(o.y)]);
  const taken = folks.filter(o => o !== m).flatMap(o => [[Math.round(o.x), Math.round(o.y)], o.path.at(-1) || []]);
  const lying = Math.random() < .5, seats = Math.random() < SEAT_P ? (lying && w.spots.lie.length ? w.spots.lie : w.spots.seat).filter(([x, y]) => !taken.some(([a, b]) => a === x && b === y)) : [];
  const seat = seats[Math.floor(Math.random() * seats.length)];
  const spath = seat && (seat[0] === sx && seat[1] === sy ? [] : pathTo(w, sx, sy, seat[0], seat[1]));
  m.x = sx; m.y = sy;
  if (spath) { const T = seat.length > 4 ? LIE_T : SEAT_T, sit = () => { m.seat = { z: seat[2], t: T[0] + Math.floor(Math.random() * (T[1] - T[0])), lie: seat.length > 4 ? { cx: seat[3], cy: seat[4], dir: seat[5] } : null, back: seat.length === 4 && backFront(seat[3]) ? seat[3] : null }; m.wait = 0; }; if (spath.length) { m.path = spath; m.onArrive = sit; } else sit(); return; }
  const near = freeTiles(w, others).filter(([x, y]) => Math.abs(x - sx) + Math.abs(y - sy) <= 4 && (x !== sx || y !== sy));
  const target = near[Math.floor(Math.random() * near.length)];
  const path = target && pathTo(w, sx, sy, target[0], target[1]);
  if (path && path.length) m.path = path; else m.wait = 30;
}
function seatZ(f) {
  if (f?.top) return f.top;
  if (f?.spr) return .3;
  const ps = (f?.parts || []).filter(p => p.t !== 'ell' && p.w && p.d);
  if (!ps.length) return .12;
  const top = p => (p.z || 0) + (p.h || 0), area = Math.max(...ps.map(p => p.w * p.d)), hi = Math.max(...ps.map(top));
  const ok = ps.filter(p => p.w * p.d >= area * .35 && (top(p) <= hi - .2 || p.w * p.d >= area - 1e-6));
  return Math.max(...ok.map(top));
}
const LIE_FLIP = { '-y': [1, 1], '-x': [-1, 1], '+x': [1, -1], '+y': [-1, -1] };
function headDir(it) {
  const f = FUR[it.k];
  if (f.spr) { const r = it.r || 0, back = (r & 2) && f.spr.back; let l = f.head ? f.head === 'l' : f.W >= f.D; if (r & 1) l = !l; return l ? (back ? '+x' : '-x') : (back ? '+y' : '-y'); }
  const wide = f.head ? f.head === 'l' : f.W >= f.D; let hx = wide ? .25 : f.W / 2, hy = wide ? f.D / 2 : .25, Wd = f.W;
  for (let i = 0; i < (it.r || 0); i++) { [hx, hy] = [hy, Wd - hx]; Wd = i % 2 ? f.W : f.D; }
  const [w, d] = dimsOf(it), dx = hx - w / 2, dy = hy - d / 2;
  return Math.abs(dx) >= Math.abs(dy) ? (dx < 0 ? '-x' : '+x') : (dy < 0 ? '-y' : '+y');
}
function lieBed(L) {
  return state.items.find(it => { const f = FUR[it.k]; if (f?.layer !== 'floor') return false; const [w, d] = dimsOf(it); return L.cx > it.x && L.cx < it.x + w && L.cy > it.y && L.cy < it.y + d; }) || null;
}
function backOver(it) {
  const k = it.k + '#back';
  if (!FUR[k]) { const f = FUR[it.k], ps = f.parts.filter(p => p.t !== 'ell'), hi = Math.max(...ps.map(p => (p.z || 0) + (p.h || 0))), z = seatZ(f); FUR[k] = { ...f, parts: f.parts.filter(p => p.t !== 'ell' && (p.z || 0) + (p.h || 0) > z + .15 && (p.z || 0) >= z - .15 && (p.z || 0) + (p.h || 0) >= hi - .45) }; }
  return { k, x: it.x, y: it.y, r: it.r, src: it };
}
function backFront(it) {
  const f = FUR[it.k], ps = (f?.parts || []).filter(p => p.t !== 'ell'), hi = Math.max(0, ...ps.map(p => (p.z || 0) + (p.h || 0))), tall = hi > seatZ(f) + .3 ? ps.filter(p => (p.z || 0) + (p.h || 0) >= hi - .15) : [];
  if (!tall.length) return false;
  let cx = tall.reduce((a, p) => a + p.x + (p.w || 0) / 2, 0) / tall.length, cy = tall.reduce((a, p) => a + p.y + (p.d || 0) / 2, 0) / tall.length, Wd = f.W;
  for (let i = 0; i < (it.r || 0); i++) { [cx, cy] = [cy, Wd - cx]; Wd = i % 2 ? f.W : f.D; }
  const [w, d] = dimsOf(it);
  return cx + cy > (w + d) / 2 + .1;
}
function drawFolk(c, m) {
  if (m.seat?.lie) { const L = m.seat.lie, [lx, ly] = c.iso(L.cx, L.cy, m.seat.z * ZU); const [fx_, fy_] = LIE_FLIP[L.dir] || [1, 1]; for (const [x, y, v] of lieSprite(m.look, m.job, 1)) c.put(lx + x * fx_, ly + y * fy_ + LIE_LIFT, v); for (const f of fx) if (f.fk === m.id) drawEffect(c.put, f.key, lx, ly - 22 - Math.floor((2400 - (f.until - Date.now())) / 300)); return; }
  const [sx, sy0] = c.iso(m.x + .5, m.y + .5, m.seat ? m.seat.z * ZU : 0), hop = m.hop > 0 ? Math.round(Math.abs(Math.sin(m.hop / 6 * Math.PI)) * 5) : 0, sy = sy0 - hop + (m.seat ? SEAT_DROP : 0);
  const blink = m.f % 36 < 2, frame = m.seat ? (blink ? 'sitblink' : 'sit') : m.walking ? ['walk', 'stand', 'walk2', 'stand'][Math.floor(m.f / 2) % 4] : blink ? 'blink' : 'stand';
  drawAvatar(c.put, m.look, frame, sx, sy + 4, m.flip, m.job);
  for (const f of fx) if (f.fk === m.id) drawEffect(c.put, f.key, sx, sy - 34 - Math.floor((2400 - (f.until - Date.now())) / 300));
}
function closeEmoteMenu() { el?.querySelector('.hs-emote')?.remove(); }
function openEmoteMenu(mate) {
  closeEmoteMenu();
  if (emoteBusy) return;
  const stage = $('.hs-stage', el); if (!stage || !room) return;
  const [bx, by] = room.iso(mate.x + .5, mate.y + .5, 0), r = cv.getBoundingClientRect(), sr = stage.getBoundingClientRect();
  const px = r.left - sr.left + (bx + ex) * r.width / cv.width, py = r.top - sr.top + (by - 18) * r.height / room.H;
  const list = BOND_EMOTE.emotes, rad = Math.min(118, Math.max(84, r.width * 0.2));
  const box = document.createElement('div'); box.className = 'hs-emote';
  box.innerHTML = `<button type="button" class="hs-emote-c" data-emx aria-label="닫기"><b>${esc(mate.name)}</b><small>${esc(BOND_EMOTE.left(emoteLeft))}</small></button>` + list.map((e, i) => {
    const a = -Math.PI / 2 + i * 2 * Math.PI / list.length;
    return `<button type="button" class="btn small hs-emote-b" data-emote="${esc(e.k)}" style="left:${Math.cos(a) * rad}px;top:${Math.sin(a) * rad * 0.78}px" ${emoteLeft > 0 ? '' : 'disabled'}>${esc(e.name)}</button>`;
  }).join('');
  box.style.left = `${Math.max(rad + 50, Math.min(sr.width - rad - 50, px))}px`; box.style.top = `${Math.max(rad * 0.78 + 24, Math.min(sr.height - rad * 0.78 - 24, py))}px`;
  stage.append(box);
  const off = ev => { if (!box.contains(ev.target)) { closeEmoteMenu(); document.removeEventListener('pointerdown', off, true); } };
  setTimeout(() => document.addEventListener('pointerdown', off, true), 0);
  box.addEventListener('click', ev => {
    if (ev.target.closest('[data-emx]')) { closeEmoteMenu(); return; }
    const b = ev.target.closest('[data-emote]'); if (!b || b.disabled) return;
    document.removeEventListener('pointerdown', off, true); closeEmoteMenu(); sendEmote(mate, b.dataset.emote);
  });
}
async function sendEmote(mate, key) {
  if (emoteBusy) return; emoteBusy = true;
  let r;
  try { r = await rpc('world_bond_emote', { p_emote: key }); }
  catch (e) { emoteBusy = false; toast(e.hint === 'rate' ? BOND_EMOTE.rate : e.message, 'error'); return; }
  emoteLeft = r.left ?? Math.max(0, emoteLeft - 1);
  const me = folks.find(f => f.id === store.user?.id), icon = BOND_EMOTE.icon(r.icon);
  const react = () => {
    mate.hold = 26; mate.walking = false; mate.path = []; mate.hop = 12;
    if (me) { me.flip = (mate.x - me.x) - (mate.y - me.y) < 0; mate.flip = !me.flip; me.hold = 26; }
    fx.push({ key: icon, fk: mate.id, until: Date.now() + 2400 });
    toast(r.line, 'ok', 6500);
    if (r.gained) setTimeout(() => toast(BOND_EMOTE.gained(r.gained), 'ok'), 700);
    setTimeout(() => { emoteBusy = false; }, 2400);
  };
  mate.path = []; mate.hold = 200; mate.walking = false;
  if (!me) return react();
  const w = walkable(), tx = Math.round(mate.x), ty = Math.round(mate.y), sx = Math.round(me.x), sy = Math.round(me.y);
  const near = [[1, 0], [-1, 0], [0, 1], [0, -1]].map(([a, b]) => [tx + a, ty + b]).filter(([x, y]) => w.ok(x, y)).sort((a, b) => (Math.abs(a[0] - sx) + Math.abs(a[1] - sy)) - (Math.abs(b[0] - sx) + Math.abs(b[1] - sy)));
  const dest = near[0], path = dest && (dest[0] !== sx || dest[1] !== sy) ? pathTo(w, sx, sy, dest[0], dest[1]) : null;
  if (path && path.length) { me.hold = 0; me.seat = null; me.fast = true; me.x = sx; me.y = sy; me.path = path; me.onArrive = react; setTimeout(() => { if (me.onArrive === react) { me.onArrive = null; react(); } }, 6000); }
  else react();
}
window.addEventListener('resize', () => { if (cv && room) { fit(); paint(); } });
