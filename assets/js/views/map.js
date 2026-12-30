import { ask, store, on, act, rideGoLater, rpc, nameOf, esc, icon, guard, $, $$, fmt, empty, segmented, bindSegmented, RAID_ON } from '../core.js';
import { load, panel, chip, danger, loading, errorBox, currentRegion, invalidate, safeZones, MAJOR_FACTIONS, travelCdLeft, travelCdFromError, foldOpen } from './common.js';
import { buildCells, centroid, factionColor } from '../geo.js';
import { waterUnder, waterOver, SEA_FISH } from '../water.js';
import { raidLocks, raidShadow, raidFlows } from './raid.js';
import { hit as touched } from '../changes.js';
import { GAMEDATA } from '../gamedata.js';
import { helpQ, helpLine } from '../tips.js';
import { weakSafe, TRAVEL_FAMILIAR, MOUNT_REALM, TOKEN_CAP, TOKEN_TIP, CARE, REALM_NAMES, ownerless, FINDS, NEOL, BEAST, VILLAGE, TWIN_FOLD } from '../rules.js';
import { mountRealmBar, bindMountRealm, mountRow, mountFold, mountRealmSum, mountFavFirst, mountFavBtn, bindMountFav, loadMountLooks, mountLookBtn, bindMountLook } from './services.js';

function careHatch(r, i, d, tf) {
  const c = r.care; if (!c?.f?.length) return null;
  const n = c.f.length, w = 7, k = Math.max(0, Math.min(1, (c.c - CARE.mapMin) / (100 - CARE.mapMin)));
  const col = f => f === '-' ? 'var(--fg)' : factionColor(f);
  const lines = c.f.map((f, j) => `<line x1="${j * w + w / 2}" y1="0" x2="${j * w + w / 2}" y2="10" class="care-line" style="stroke:${col(f)}"/>`).join('');
  return { def: `<pattern id="care-${i}" width="${n * w}" height="10" patternUnits="userSpaceOnUse" patternTransform="${tf} rotate(45)">${lines}</pattern>`,
    path: `<path d="${d}" class="cell-care" style="fill:url(#care-${i});--ck:${k.toFixed(2)};--cf:${col(c.f[0])}"/>` };
}

const FOLD = Object.values(GAMEDATA.domains || {}).flatMap(d => Object.entries(d.fold || {}).map(([h, f]) => ({ hanul: h, main: f.main, chip: f.chip })));
function twinOf(id) {
  const f = FOLD.find(x => x.hanul === id || x.main === id); if (!f || !mapData) return null;
  const a = mapData.regions.find(r => r.region_id === f.main), b = mapData.regions.find(r => r.region_id === f.hanul); if (!a || !b) return null;
  return f.hanul === id ? { to: a, realm: realmOf(a), chip: a.region_name } : { to: b, realm: realmOf(b), chip: f.chip || b.region_name };
}
let arrive = null;
function twinGo(id) {
  const t = twinOf(id); if (!t) return;
  arrive = t.to.region_id;
  if (t.realm !== realm) goRealm(t.realm, t.to.region_id); else select(t.to.region_id, true);
  if (!$('#map-peek', el)?.hidden) showPeek(selected);
  setTimeout(() => { if (arrive === t.to.region_id) { arrive = null; if ($('#map-svg', el)) paint(); } }, 4800);
}
const bjMaps = () => store.hud?.bijang?.maps || [];
const bjAt = id => bjMaps().filter(m => m.region_id === id);
const SUBS = [['world', '세계 지도', 'map'], ['travel', '이동·탈것', 'route']];
const shadowText = w => w.status === 'fight' ? `${w.boss || '사슬 벗은 그림자'} ${w.boss_key === 'neol' ? '흩어 보내는 중' : '토벌 중'}` : w.status === 'signup' ? `${w.boss || '사슬 벗은 그림자'} · 모이는 중`
  : `${w.boss || '사슬 벗은 그림자'} 출현 예정${w.spawn_at ? ` · ${new Date(w.spawn_at).toLocaleString('ko-KR', { month: 'numeric', day: 'numeric', hour: '2-digit', minute: '2-digit', hour12: false })}` : ''}`;
let realm = null, realmFit = null;
const realmOf = r => GAMEDATA.domains?.[r?.territory_id]?.realm || 'main';
const viewRegions = () => mapData.regions.filter(r => realmOf(r) === realm);
const realmGap = (a, b) => realmOf(a) !== realmOf(b) ? GAMEDATA.domains?.[b.territory_id]?.gap ?? GAMEDATA.domains?.[a.territory_id]?.gap ?? null : null;
const hopDist = (a, b) => { const g = realmGap(a, b); return g != null ? Number(g) : Math.hypot(b.world_x - a.world_x, b.world_y - a.world_y); };
let viewRealm = null, entry = false;
let el, sub = 'world', off = [], selected = null, focusPending = false, view = null, mapData = null, mountData = null, partyData = null, zones = new Map(), sealed = new Set(), flows = new Map(), shadow = null, surveyed = new Set();

export async function render(root, s) {
  if (!store.character) return;
  el = root; sub = SUBS.some(x => x[0] === s) ? s : 'world'; entry = true;
  el.innerHTML = `<div class="view-head"><div><p class="eyebrow">${icon('map', 14)} 세계</p><h1>지도</h1></div></div>
    ${segmented('map-sub', SUBS, sub)}<div id="map-body"></div>`;
  bindSegmented(el, 'map-sub', k => { sub = k; history.replaceState(null, '', `#/map/${k}`); draw(); });
  off.forEach(f => f());
  off = [on('changed', ({ name } = {}) => { if (touched('survey', name)) loadSurveyed(true); draw(true); }), on('env', () => draw(true))];
  window.addEventListener('yahang:arrived', onArrive);
  raidLocks().then(l => { sealed = new Set(l.map(x => x.region_id)); if (mapData && $('#map-body', el)) { try { paint(); } catch {} } });
  raidFlows().then(l => { flows = new Map(l.map(x => [x.region_id, x.kind])); if (mapData && $('#map-body', el)) { try { paint(); } catch {} } });
  raidShadow().then(w => { shadow = w; if (mapData && $('#map-body', el)) { try { paint(); } catch {} } });
  loadSurveyed();
  await draw();
}
function loadSurveyed(force) {
  if (force) invalidate('world_survey_full_regions');
  load('world_survey_full_regions', undefined, { maxAge: 600000 }).then(l => {
    const next = new Set(Array.isArray(l) ? l : []);
    if (next.size === surveyed.size && [...next].every(x => surveyed.has(x))) return;
    surveyed = next; if (mapData && $('#map-body', el)) { try { paint(); } catch {} }
  }).catch(() => {});
}
export function destroy() { off.forEach(f => f()); off = []; window.removeEventListener('yahang:arrived', onArrive); window.removeEventListener('resize', onResize); }
function onArrive() { draw(true); }

async function draw(soft = false) {
  const body = $('#map-body', el); if (!body) return;
  if (!soft) body.innerHTML = loading();
  try {
    if (sub === 'world') await drawWorld(body, soft);
    else await drawTravel(body);
  } catch (e) { body.innerHTML = errorBox(e.message); }
}

async function drawWorld(body, soft) {
  [mapData, mountData, partyData, zones] = await Promise.all([
    load('world_map_snapshot', undefined, { maxAge: 30000 }),
    load('world_mount_snapshot', undefined, { maxAge: 60000 }).catch(() => null),
    load('world_party_overview', undefined, { maxAge: 5000 }).catch(() => null),
    safeZones().catch(() => new Map()),
  ]);
  const here = currentRegion(mapData);
  if (selected && !mapData.regions.some(r => r.region_id === selected)) selected = mapData.regions.find(r => r.region_name === selected)?.region_id || null;
  if (!selected || !mapData.regions.some(r => r.region_id === selected)) selected = here?.region_id || mapData.regions[0]?.region_id;
  if (entry && !focusPending && here && realmOf(mapData.regions.find(r => r.region_id === selected)) !== realmOf(here)) selected = here.region_id;
  entry = false;
  realm = realmOf(mapData.regions.find(r => r.region_id === selected) || here);
  if (view && viewRealm && viewRealm !== realm) view = null;
  const keepScroll = soft && $('#region-q', body)?.value, focused = focusPending;
  body.innerHTML = `
    <div class="map-layout">
      <div class="map-frame" id="map-frame">
        <svg id="map-svg" role="img" aria-label="세계 지도"></svg>
        <div class="map-tools">
          <button class="icon-btn" data-zoom="in" aria-label="확대">${icon('plus')}</button>
          <button class="icon-btn" data-zoom="out" aria-label="축소">${icon('minus')}</button>
          <button class="icon-btn" data-zoom="here" aria-label="현재 위치로">${icon('target')}</button>
          <button class="icon-btn" data-zoom="fit" aria-label="전체 보기">${icon('refresh')}</button>
        </div>
        <div class="map-twins" id="map-twins"></div><div class="map-realm" id="map-realm"></div><div class="map-edges" id="map-edges"></div>
        <div class="map-peek" id="map-peek" hidden></div>
        <div class="map-legend${legendOpen() ? '' : ' shut'}">${legendHtml()}</div>
      </div>
      <div class="map-side" id="map-detail"></div>
    </div>
    <details class="panel fold"><summary class="panel-head"><h2>${icon('pin', 16)}지역 찾기</h2></summary><div class="panel-body"><div class="search"><span>${icon('search', 16)}</span><input id="region-q" placeholder="지역 이름 검색" autocomplete="off" value="${esc(keepScroll || '')}"></div>
      ${segmented('region-filter', [['near', '이웃 지역'], ['all', '전체']], 'near')}<ul class="region-list" id="region-list"></ul></div></details>
    ${factionLegend()}`;
  setupMap(here);
  drawDetail();
  if (focused) showPeek(selected);
  let filter = 'near';
  const list = () => drawList(filter, $('#region-q', body).value.trim());
  $('#region-q', body).oninput = list;
  bindSegmented(body, 'region-filter', k => { filter = k; list(); });
  list();
}

const ZOOM_KEY = 'yh-map-zoom';
const zoomPref = () => { try { const v = Number(localStorage.getItem(ZOOM_KEY)); return v > 0 ? v : null; } catch { return null; } };
const saveZoom = z => { try { localStorage.setItem(ZOOM_KEY, String(Math.round(z * 1000) / 1000)); } catch {} };
function bounds(regs) {
  const vr = (regs || viewRegions()).filter(r => r.world_x != null), xs = vr.map(r => r.world_x), ys = vr.map(r => r.world_y);
  const pad = 40;
  return { x: Math.min(...xs) - pad, y: Math.min(...ys) - pad, w: Math.max(...xs) - Math.min(...xs) + pad * 2, h: Math.max(...ys) - Math.min(...ys) + pad * 2 };
}
function setupMap(here) {
  const frame = $('#map-frame', el), svg = $('#map-svg', el);
  const b = bounds();
  const fitK = () => { Object.assign(b, bounds()); return Math.min(frame.clientWidth / b.w, frame.clientHeight / b.h); };
  const refK = () => { const m = bounds(mapData.regions.filter(r => realmOf(r) === 'main')); return Math.min(frame.clientWidth / m.w, frame.clientHeight / m.h); };
  const mobile = () => frame.clientWidth < 520;
  const userK = () => refK() * (zoomPref() ?? (mobile() ? 2.4 : 1.8));
  realmFit = tgt => {
    fitK(); const at = tgt?.world_x != null ? tgt : null;
    view = { cx: at?.world_x ?? b.x + b.w / 2, cy: at?.world_y ?? b.y + b.h / 2, k: userK() }; clamp(); paint();
  };
  if (!view) {
    const tgt = focusPending ? mapData.regions.find(r => r.region_id === selected && r.world_x != null) : null; focusPending = false;
    fitK(); let k = userK();
    if (tgt) k = Math.max(k, refK() * (mobile() ? 3.4 : 2.8));
    const at = tgt || here;
    view = { cx: at?.world_x ?? b.x + b.w / 2, cy: at?.world_y ?? b.y + b.h / 2, k };
  }
  const minK = () => Math.min(fitK(), refK()) * 0.9, maxK = () => Math.max(fitK(), refK()) * 6;
  const clamp = () => {
    Object.assign(b, bounds());
    view.k = Math.max(minK(), Math.min(maxK(), view.k));
    view.cx = Math.max(b.x, Math.min(b.x + b.w, view.cx));
    view.cy = Math.max(b.y, Math.min(b.y + b.h, view.cy));
  };
  const zoomAt = (factor, sx, sy) => {
    const W = frame.clientWidth, H = frame.clientHeight;
    const wx = view.cx + (sx - W / 2) / view.k, wy = view.cy + (sy - H / 2) / view.k;
    view.k *= factor; clamp();
    view.cx = wx - (sx - W / 2) / view.k; view.cy = wy - (sy - H / 2) / view.k; clamp();
    saveZoom(view.k / refK()); paint();
  };
  frame.addEventListener('click', e => { const b = e.target.closest('[data-legend]'); if (!b) return; const lg = b.closest('.map-legend'); const open = lg.classList.toggle('shut') === false; try { localStorage.setItem('yh-fold-map-legend', open ? '1' : '0'); } catch {} });
  frame.querySelectorAll('[data-zoom]').forEach(btn => btn.onclick = () => {
    const z = btn.dataset.zoom, W = frame.clientWidth, H = frame.clientHeight;
    if (z === 'in') zoomAt(1.4, W / 2, H / 2);
    else if (z === 'out') zoomAt(1 / 1.4, W / 2, H / 2);
    else if (z === 'fit') { view = { cx: b.x + b.w / 2, cy: b.y + b.h / 2, k: fitK() }; saveZoom(view.k / refK()); paint(); }
    else { const r = currentRegion(mapData); if (r) { view.cx = r.world_x; view.cy = r.world_y; view.k = Math.max(view.k, fitK() * 2); clamp(); paint(); } }
  });
  frame.addEventListener('wheel', e => { e.preventDefault(); const r = frame.getBoundingClientRect(); zoomAt(e.deltaY < 0 ? 1.15 : 1 / 1.15, e.clientX - r.left, e.clientY - r.top); }, { passive: false });

  const pts = new Map(); let pinch = null, moved = 0, gesture = false;
  svg.addEventListener('pointerdown', e => { svg.setPointerCapture(e.pointerId); pts.set(e.pointerId, { x: e.clientX, y: e.clientY }); if (pts.size === 1) { moved = 0; gesture = false; } if (pts.size >= 2) { pinch = dist(); gesture = true; } });
  svg.addEventListener('pointermove', e => {
    const p = pts.get(e.pointerId); if (!p) return;
    const dx = e.clientX - p.x, dy = e.clientY - p.y; p.x = e.clientX; p.y = e.clientY;
    if (pts.size === 2 && pinch) {
      const d = dist(), r = frame.getBoundingClientRect(), [a, c] = [...pts.values()];
      zoomAt(d / pinch, (a.x + c.x) / 2 - r.left, (a.y + c.y) / 2 - r.top); pinch = d;
    } else if (pts.size === 1) {
      moved += Math.abs(dx) + Math.abs(dy);
      view.cx -= dx / view.k; view.cy -= dy / view.k; clamp(); paint();
    }
  });
  const up = e => { pts.delete(e.pointerId); if (pts.size < 2) pinch = null; };
  svg.addEventListener('pointerup', e => {
    const wasTap = moved < 6 && pts.size === 1 && !gesture; up(e);
    if (!wasTap) return;
    const els = document.elementsFromPoint(e.clientX, e.clientY);
    const node = els.find(n => n.dataset?.region);
    if (node) tapRegion(node.dataset.region);
  });
  svg.addEventListener('pointercancel', up);
  function dist() { const [a, c] = [...pts.values()]; return Math.hypot(a.x - c.x, a.y - c.y) || 1; }
  svg.addEventListener('keydown', e => { if (e.key === 'Enter' && e.target.dataset?.region) select(e.target.dataset.region, false); });
  window.removeEventListener('resize', onResize); window.addEventListener('resize', onResize);
  paint();
}
function onResize() { if ($('#map-svg', el)) paint(); }

let geom = null, geomKey = '';
const RIDE_WAIT = Number(GAMEDATA.ride?.wait_s) || 60;
const RIDE_TIP = `동승은 같은 파티원끼리만 됩니다. 파티원 누구나 지도에서 목적지를 고르고 요청할 수 있고, 받은 사람이 ${RIDE_WAIT}초 안에 수락하는 순간 요청한 사람의 탈것으로 함께 출발해 같은 때 도착합니다. 운임은 요청한 사람이 한 번(구간 수만큼) 냅니다. 「모두에게 동승 요청」은 같은 곳의 파티원 모두에게 한 번에 보내고(탈것 정원 안에서만), 모두 답하거나 ${RIDE_WAIT}초가 지나면 수락한 사람이 함께 출발합니다. 요청한 사람은 「지금 출발」로 먼저 떠날 수 있습니다. 보낸 요청이 답을 기다리는 동안에는 새 요청을 보낼 수 없고, 한 사람에게 요청이 겹치면 나중에 들어온 것만 남습니다. 전투·원정 중에는 출발할 수 없습니다.`;
let rideUntil = 0, rideGroup = null;
const rideLeft = () => Math.max(0, Math.ceil((rideUntil - Date.now()) / 1000));
window.addEventListener('yh-note', e => { if (e.detail?.kind === 'ride_departed' || (e.detail?.kind === 'ride_declined' && !e.detail?.payload?.group_id)) { rideUntil = 0; rideGroup = null; document.querySelectorAll('[data-ride-wait]').forEach(w => { w.hidden = true; }); document.querySelectorAll('.ride [data-ride]').forEach(x => { x.disabled = false; }); } });
function geometry() {
  const vr = viewRegions(), key = realm + '|' + vr.map(r => `${r.region_id}:${r.world_x},${r.world_y}`).join('|');
  if (key !== geomKey) { geom = buildCells(vr.filter(r => !isPin(r))); geomKey = key; }
  return geom;
}
function isPin(r) { return !!GAMEDATA.domains?.[r.territory_id]?.pin; }
function factionOf(id) { return zones.get(id)?.control_faction_id ?? null; }
const terrOf = id => mapData.regions.find(r => r.region_id === id)?.territory_id;
const terrColor = id => { const c = GAMEDATA.domains?.[terrOf(id)]?.color; if (!c) return null; if (document.documentElement.dataset.theme !== 'heukbaek') return c; const v = Math.round([1, 3, 5].reduce((a, i) => a + parseInt(c.slice(i, i + 2), 16), 0) / 3).toString(16).padStart(2, '0'); return `#${v}${v}${v}`; };
const cellColor = id => terrColor(id) || factionColor(factionOf(id));
const zoneOf = id => GAMEDATA.domains?.[terrOf(id)]?.color ? 't:' + terrOf(id) : factionOf(id);

export function routeTo(target) {
  const here = currentRegion(mapData); if (!here || !mapData) return null;
  const byId = new Map(mapData.regions.map(r => [r.region_id, r]));
  const dist = new Map([[here.region_id, 0]]), prev = new Map(), todo = new Set(mapData.regions.map(r => r.region_id));
  while (todo.size) {
    let u = null, best = Infinity;
    for (const id of todo) { const d = dist.get(id) ?? Infinity; if (d < best) { best = d; u = id; } }
    if (u == null || best === Infinity) break;
    todo.delete(u);
    if (u === target) break;
    const a = byId.get(u);
    for (const v of a.travel_from || []) {
      const b = byId.get(v); if (!b || !todo.has(v) || (b.level_locked && v !== target)) continue;
      const nd = best + hopDist(a, b);
      if (nd < (dist.get(v) ?? Infinity)) { dist.set(v, nd); prev.set(v, u); }
    }
  }
  if (!dist.has(target)) return null;
  const path = [target];
  while (path[0] !== here.region_id) path.unshift(prev.get(path[0]));
  return path.map(id => byId.get(id));
}

const legendOpen = () => foldOpen('map-legend', !matchMedia('(max-width: 640px)').matches);
function legendHtml() {
  return `<button type="button" class="lg-toggle" data-legend aria-label="범례 접고 펴기">${icon('chevron', 12)}범례</button><span><i class="lg here"></i>현재 위치</span><span><i class="lg safe"></i>안전지대</span><span><i class="lg lock"></i>레벨 부족</span><span><i class="lg route"></i>경로</span><span><i class="lg care"></i>돌봄</span><span><i class="lg survey"></i>답사 완료</span><span><i class="lg seafish"></i>바다낚시</span>${mapData && viewRegions().some(r => twinOf(r.region_id)) ? `<span><i class="lg twin"></i>${esc(TWIN_FOLD.legend)}</span>` : ''}${bjMaps().length ? '<span><i class="lg bj"></i>펼친 비장도</span>' : ''}${mapData?.village?.cur && realm === 'hanul' ? '<span><i class="lg vgm"></i>짓는 주민의 집</span>' : ''}${mapData?.beast ? `<span><i class="lg beast"></i>${realm === 'hanul' ? '큰 짐승' : '큰 짐승 거울 자리'}</span>` : ''}${RAID_ON ? '<span><i class="lg sealed"></i>봉연에 잠김</span><span><i class="lg shadow"></i>사슬 벗은 그림자</span>' : ''}${RAID_ON && realm === 'hanul' ? '<span><i class="lg neol"></i>엉긴 너울</span>' : ''}${RAID_ON && realm === 'hanul' && [...flows.values()].includes('flow') ? `<span><i class="lg flowed"></i>${esc(NEOL.winName)}</span>` : ''}${RAID_ON && realm === 'hanul' && [...flows.values()].some(k => k !== 'flow') ? `<span><i class="lg dried"></i>${esc(NEOL.failName)}</span>` : ''}`;
}
function paint() {
  const frame = $('#map-frame', el), svg = $('#map-svg', el); if (!frame || !svg) return;
  const lgd = $('.map-legend', frame), lgh = legendHtml(); if (lgd && lgd.dataset.h !== lgh) { lgd.innerHTML = lgh; lgd.dataset.h = lgh; }
  const W = frame.clientWidth, H = frame.clientHeight;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`); svg.setAttribute('width', W); svg.setAttribute('height', H);
  const X = x => (x - view.cx) * view.k + W / 2, Y = y => (y - view.cy) * view.k + H / 2;
  const P = r => [X(r.world_x), Y(r.world_y)];
  const pathOf = poly => 'M' + poly.map(([x, y]) => `${X(x).toFixed(1)},${Y(y).toFixed(1)}`).join('L') + 'Z';
  const regions = viewRegions(), byId = new Map(regions.map(r => [r.region_id, r])), all = new Map(mapData.regions.map(r => [r.region_id, r]));
  const here = currentRegion(mapData), dest = store.character?.travel_destination;
  const g = geometry(), b = bounds(), bm = bounds(mapData.regions.filter(r => realmOf(r) === 'main')), fitK = Math.min(W / b.w, H / b.h), zoom = view.k / Math.min(fitK, Math.min(W / bm.w, H / bm.h) * 1.2), boxes0 = [];
  viewRealm = realm;

  let land = '', hatch = ''; const careDefs = [];
  for (const r of regions) {
    const poly = g.cells.get(r.region_id); if (!poly?.length) continue;
    const cls = r.region_id === here?.region_id ? ' here' : r.region_id === selected ? ' sel' : '';
    land += `<path d="${pathOf(poly)}" class="cell${cls}" style="--fc:${cellColor(r.region_id)}" data-region="${esc(r.region_id)}"/>`;
    if (r.level_locked) hatch += `<path d="${pathOf(poly)}" class="cell-lock" data-region="${esc(r.region_id)}"/>`;
    if (zones.get(r.region_id)?.contested) hatch += `<path d="${pathOf(poly)}" class="cell-contest"/>`;
    if (twinOf(r.region_id)) hatch += `<path d="${pathOf(poly)}" class="cell-twin"/>`;
    const ch = careHatch(r, careDefs.length, pathOf(poly), `translate(${X(0).toFixed(1)} ${Y(0).toFixed(1)}) scale(${zoom.toFixed(3)})`); if (ch) { careDefs.push(ch.def); hatch += ch.path; }
  }
  let inner = '', border = '', coast = '', seaCoast = '';
  for (const e of g.edges) {
    const d = `M${X(e.p[0]).toFixed(1)},${Y(e.p[1]).toFixed(1)}L${X(e.q[0]).toFixed(1)},${Y(e.q[1]).toFixed(1)}`;
    if (!e.b) { if (SEA_FISH.has(e.a)) seaCoast += d; else coast += d; } else if (zoneOf(e.a) !== zoneOf(e.b)) border += d; else inner += d;
  }
  const seen = new Set(); let roads = '', gates = '';
  const rt = selected && here && selected !== here.region_id ? routeTo(selected) : null;
  const crossAt = new Set((rt || []).flatMap((x, i) => i && realmOf(x) !== realmOf(rt[i - 1]) ? [rt[i - 1].region_id, x.region_id] : []));
  const mid = b.x + b.w / 2, edges = [];
  for (const r of regions) for (const f of r.travel_from || []) {
    const go = all.get(f);
    if (go && !byId.has(f)) {
      const k = realmOf(go); if (edges.some(e => e.k === k)) continue;
      const right = r.world_x >= mid, [gx, gy] = P(r), top = right ? (W < 520 ? 242 : 224) : 56, ey = Math.max(top, Math.min(H - (W < 520 ? 92 : 72), gy));
      const on = crossAt.has(r.region_id) && crossAt.has(f), ex = right ? W : 0;
      gates += `<path d="M${gx.toFixed(1)},${gy.toFixed(1)}C${((gx + ex) / 2).toFixed(1)},${gy.toFixed(1)} ${((gx + ex) / 2).toFixed(1)},${ey.toFixed(1)} ${ex},${ey.toFixed(1)}" class="realm-way${on ? ' route' : ''}"/>`;
      edges.push({ k, gate: f, right, y: ey, on });
      boxes0.push({ x: right ? W - 120 : 0, y: ey - 22, w: 120, h: 44 });
      continue;
    }
    const o = byId.get(f); if (!o) continue;
    const key = [r.region_id, f].sort().join('|'); if (seen.has(key)) continue; seen.add(key);
    const [x1, y1] = P(r), [x2, y2] = P(o);
    roads += `<line x1="${x1.toFixed(1)}" y1="${y1.toFixed(1)}" x2="${x2.toFixed(1)}" y2="${y2.toFixed(1)}" class="road"/>`;
  }
  let route = '';
  const rtv = rt ? rt.filter(r => byId.has(r.region_id)) : null;
  if (rtv && rtv.length > 1) route = `<polyline class="route-line" points="${rtv.map(r => P(r).map(v => v.toFixed(1)).join(',')).join(' ')}"/>`;
  const terr = new Map();
  for (const r of regions) {
    if (isPin(r)) continue;
    const t = r.territory_id || 'none', c = centroid(g.cells.get(r.region_id) || [[r.world_x, r.world_y]]);
    const o = terr.get(t) || { name: r.territory_name || '', x: 0, y: 0, n: 0 }; o.x += c[0]; o.y += c[1]; o.n++; terr.set(t, o);
  }
  const fs = W < 520 ? 12 : 13;
  const rank = r => r.region_id === selected ? 0 : r.region_id === here?.region_id ? 1 : r.region_id === dest ? 2 : r.reachable ? 3 : r.level_locked ? 6 : 4;
  const order = [...regions].sort((a, c) => rank(a) - rank(c) || (c.visits || 0) - (a.visits || 0));
  const boxes = regions.map(r => { const [x, y] = P(r); return { x: x - 8, y: y - 8, w: 16, h: 16 }; }).concat(boxes0);
  boxes.push({ x: W - 60, y: 0, w: 60, h: 190 }, { x: 0, y: H - (W < 520 ? 50 : 30), w: W, h: 50 });
  const chips = [];
  for (const r of regions) { const t = twinOf(r.region_id); if (!t) continue; const [x, y] = P(r); if (x < 0 || y < 0 || x > W || y > H) continue; const cw = [...t.chip].length * 12 + 34; boxes.push({ x: x - cw / 2, y: y + 12, w: cw, h: 26 }); chips.push({ r, t, x, y: y + 12 }); }
  const hit = bx => bx.x < 0 || bx.y < 0 || bx.x + bx.w > W || bx.y + bx.h > H || boxes.some(o => bx.x < o.x + o.w && bx.x + bx.w > o.x && bx.y < o.y + o.h && bx.y + bx.h > o.y);
  const labels = new Map();
  for (const r of order) {
    const must = rank(r) <= 2;
    if (zoom < 1.35 && !must) continue;
    const [x, y] = P(r); if (x < -20 || y < -20 || x > W + 20 || y > H + 20) continue;
    const w = [...r.region_name].length * fs * 0.98 + 10, hgt = fs + 8;
    const tries = [[x + 11, y - hgt / 2, 'start'], [x - 11 - w, y - hgt / 2, 'end'], [x - w / 2, y - 12 - hgt, 'middle'], [x - w / 2, y + 12, 'middle']];
    let placed = null;
    for (const [bx, by, anchor] of tries) { const box = { x: bx, y: by, w, h: hgt }; if (!hit(box)) { placed = { box, anchor }; break; } }
    if (!placed && must) placed = { box: { x: tries[0][0], y: tries[0][1], w, h: hgt }, anchor: 'start' };
    if (placed) { boxes.push(placed.box); labels.set(r.region_id, placed); }
  }
  const tOpacity = zoom < 1.5 ? 0.95 : zoom < 2.4 ? 0.45 : 0.18;
  let tnames = '';
  const wx = store.env?.territories || {};
  const inPoly = (x, y, poly) => { let o = false; for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) { const [xi, yi] = poly[i], [xj, yj] = poly[j]; if ((yi > y) !== (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) o = !o; } return o; };
  const terrPolys = new Map();
  for (const r of regions) { const t = r.territory_id || 'none', poly = g.cells.get(r.region_id); if (poly) (terrPolys.get(t) || terrPolys.set(t, []).get(t)).push(poly.map(([x, y]) => [X(x), Y(y)])); }
  const TRY = [[0, 0]];
  for (let dy = -5; dy <= 5; dy++) for (let dx = -6; dx <= 6; dx++) if (dx || dy) TRY.push([dx * 0.25, dy * 0.6]);
  TRY.sort((a, b) => Math.hypot(a[0] * 2, a[1]) - Math.hypot(b[0] * 2, b[1]));
  const over = bx => bx.x < 0 || bx.y < 0 || bx.x + bx.w > W || bx.y + bx.h > H ? Infinity
    : boxes.reduce((t, o) => t + Math.max(0, Math.min(bx.x + bx.w, o.x + o.w) - Math.max(bx.x, o.x)) * Math.max(0, Math.min(bx.y + bx.h, o.y + o.h) - Math.max(bx.y, o.y)), 0);
  for (const [tid, t] of terr) {
    if (!t.name) continue;
    const tfs = Math.max(13, Math.min(22, 15 * Math.sqrt(zoom))), wfs = Math.max(11, tfs * 0.6);
    const cx = X(t.x / t.n), cy = Y(t.y / t.n), w = [...t.name].length * tfs * 1.25 + 6, h = tfs + 4 + (wx[tid] ? wfs * 1.4 : 0);
    const polys = terrPolys.get(tid) || [], mine = (x, y) => !polys.length || polys.some(p => inPoly(x, y, p));
    let tx = cx, ty = cy, best = Infinity;
    const ax = Math.min(W - w / 2, Math.max(w / 2, cx)), ay = Math.min(H - h, Math.max(h, cy));
    const spots = [...TRY.map(([dx, dy]) => [cx + dx * w, cy + dy * h]),
      ...polys.flatMap(p => { const [px, py] = centroid(p); return [[px, py], [px, py - h * 0.8], [px, py + h * 0.8]]; })
        .sort((a, b) => Math.hypot(a[0] - ax, a[1] - ay) - Math.hypot(b[0] - ax, b[1] - ay))];
    for (const [x, y] of spots) {
      if (!mine(x, y)) continue;
      const o = over({ x: x - w / 2 - 4, y: y - tfs / 2 - 6, w: w + 8, h: h + 8 });
      if (o < best) { best = o; tx = x; ty = y; if (!o) break; }
    }
    if (best > 0 && zoom >= 1.35) continue;
    boxes.push({ x: tx - w / 2, y: ty - tfs / 2 - 2, w, h });
    tnames += `<text x="${tx.toFixed(1)}" y="${ty.toFixed(1)}" class="terr-name" style="opacity:${tOpacity};font-size:${tfs}px" text-anchor="middle" dominant-baseline="central">${esc(t.name)}</text>`;
    if (wx[tid]) tnames += `<text x="${tx.toFixed(1)}" y="${(ty + tfs * 0.95).toFixed(1)}" class="terr-weather w-${esc(wx[tid].key)}" style="opacity:${tOpacity};font-size:${wfs}px" text-anchor="middle" dominant-baseline="central">${esc(wx[tid].name)}</text>`;
  }
  let nodes = '', texts = '';
  for (const r of regions) {
    const [x, y] = P(r); if (x < -30 || y < -30 || x > W + 30 || y > H + 30) continue;
    const cls = r.region_id === here?.region_id ? 'here' : r.level_locked ? 'lock' : r.reachable ? 'near' : 'far';
    const sel = r.region_id === selected ? ' sel' : '', safe = zones.get(r.region_id)?.is_safe_zone;
    nodes += `<g class="node ${cls}${sel}${safe ? ' safe' : ''}${isPin(r) ? ' pin' : ''}" data-region="${esc(r.region_id)}" tabindex="0" role="button" aria-label="${esc(r.region_name)}">
      <circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="15" class="hitbox" data-region="${esc(r.region_id)}"/>
      ${r.region_id === dest ? `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="11" class="dest-ring"/>` : ''}
      ${safe ? `<rect x="${(x - 6).toFixed(1)}" y="${(y - 6).toFixed(1)}" width="12" height="12" rx="2" transform="rotate(45 ${x.toFixed(1)} ${y.toFixed(1)})" class="dot" data-region="${esc(r.region_id)}"/>`
             : `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="${sel ? 6.5 : 5}" class="dot" data-region="${esc(r.region_id)}"/>`}
      ${!safe && surveyed.has(r.region_id) ? `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="${sel ? 9.6 : 8.1}" class="survey-edge"/><circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="${sel ? 8.25 : 6.75}" class="survey-ring"/>` : ''}
      ${r.region_id === here?.region_id ? `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="13" class="here-ring"/>` : ''}
      ${r.region_id === arrive ? `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="16" class="twin-arrive"/>` : ''}
      ${zones.get(r.region_id)?.contested ? `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="10" class="contest-ring"/><circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="10" class="contest-ring late"/>` : ''}
      ${sealed.has(r.region_id) ? `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="9.5" class="seal-ring"/>` : ''}
      ${flows.has(r.region_id) ? `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="13" class="flow-ring ${flows.get(r.region_id) === 'flow' ? 'flow' : 'dry'}"/>` : ''}
      ${mapData?.village?.cur === r.region_id ? `<g class="vg-mark" transform="translate(${(x - 10).toFixed(1)} ${(y - 6).toFixed(1)})"><path d="M-5 0v-5l5 -4l5 4v5z"/><rect x="-1.4" y="-3" width="2.8" height="3"/></g>` : ''}
      ${(mapData?.beast?.region === r.region_id || mapData?.beast?.mirror === r.region_id) ? `<g class="beast-mark${mapData.beast.mirror === r.region_id ? ' mirror' : ''}" transform="translate(${(x + 9).toFixed(1)} ${(y - 4).toFixed(1)})"><g class="bm-bob"><path class="bm-edge" d="M3 -5Q6 -9 8 -13M-5 -3Q-9 -2 -11 0"/><path class="bm-neck" d="M3 -5Q6 -9 8 -13M-5 -3Q-9 -2 -11 0"/><path class="bm-legs" d="M-4 0v3.5M-1 0v3.5M2 0v3.5M4.5 0v3.5"/><ellipse class="bm-body" cx="0" cy="-3" rx="6.5" ry="3.8"/><ellipse class="bm-body" cx="8.6" cy="-13.6" rx="2" ry="1.5"/><path class="bm-tent" d="M-3 -6l2 -3l2 3z"/></g></g>` : ''}
      ${shadow && shadow.region === r.region_name && shadow.boss_key === 'neol' ? `<g class="neol-mark ${shadow.status}" transform="translate(${x.toFixed(1)} ${y.toFixed(1)})"><rect x="-11" y="-11" width="22" height="22" class="nl-sq"/><path d="M-9 -19c3-3 6-3 9 0s6 3 9 0M-9 -14c3-3 6-3 9 0s6 3 9 0" class="nl-wave"/></g>` : ''}
      ${shadow && shadow.region === r.region_name && shadow.boss_key !== 'neol' ? `<g class="shadow-mark ${shadow.status}" transform="translate(${x.toFixed(1)} ${y.toFixed(1)})"><rect x="-11" y="-11" width="22" height="22" class="sh-sq"/><path d="M0 -24 L2.6 -19.4 L7 -17 L2.6 -14.6 L0 -10 L-2.6 -14.6 L-7 -17 L-2.6 -19.4 Z" class="sh-star"/></g>` : ''}
      ${bjAt(r.region_id).length ? `<g class="bj-mark" transform="translate(${x.toFixed(1)} ${y.toFixed(1)})"><path d="M-5 -19 L5 -9 M5 -19 L-5 -9" class="bj-x"/></g>` : ''}
      <title>${esc(r.region_name)}</title></g>`;
    const l = labels.get(r.region_id);
    if (l) {
      const tx = l.anchor === 'start' ? l.box.x + 4 : l.anchor === 'end' ? l.box.x + l.box.w - 4 : l.box.x + l.box.w / 2;
      texts += `<text x="${tx.toFixed(1)}" y="${(l.box.y + l.box.h / 2).toFixed(1)}" text-anchor="${l.anchor}" dominant-baseline="central" class="lbl ${cls}${sel}" style="font-size:${fs}px" data-region="${esc(r.region_id)}">${esc(r.region_name)}</text>`;
    }
  }
  svg.innerHTML = `<defs>
      <pattern id="sea-wave" width="28" height="14" patternUnits="userSpaceOnUse"><path d="M0 7q7-5 14 0t14 0" class="sea-line"/></pattern>
      <pattern id="contest-hatch" width="10" height="10" patternUnits="userSpaceOnUse" patternTransform="rotate(-45)"><line x1="0" y1="0" x2="0" y2="10" class="contest-line"/></pattern>
      ${careDefs.join('')}
      <pattern id="lock-hatch" width="7" height="7" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><line x1="0" y1="0" x2="0" y2="7" class="hatch-line"/></pattern>
      <pattern id="twin-hatch" width="8" height="8" patternUnits="userSpaceOnUse" patternTransform="translate(${X(0).toFixed(1)} ${Y(0).toFixed(1)}) scale(${zoom.toFixed(3)}) rotate(-45)"><line x1="0" y1="0" x2="0" y2="8" class="twin-line"/></pattern>
    </defs>
    <rect width="${W}" height="${H}" class="sea"/><rect width="${W}" height="${H}" fill="url(#sea-wave)"/>
    ${waterUnder(g, X, Y, view.k)}
    <g class="land">${land}</g>${waterOver(g, id => byId.has(id), X, Y, view.k, zoom)}<g>${hatch}</g>
    <path d="${inner}" class="b-inner"/><path d="${coast}" class="b-coast"/><path d="${seaCoast}" class="b-coast sea"/><path d="${border}" class="b-border"/>
    <g class="roads">${roads}</g>${route}
    <g class="gates">${gates}</g><g class="terr">${tnames}</g><g class="labels">${texts}</g><g class="nodes">${nodes}</g>`;
  paintRealm();
  paintEdges(edges, here, dest && all.get(dest));
  const tw = $('#map-twins', el);
  if (tw) { tw.innerHTML = chips.map(c => `<button type="button" class="twin-chip" style="left:${c.x.toFixed(0)}px;top:${c.y.toFixed(0)}px" data-twin="${esc(c.r.region_id)}" aria-label="${esc(TWIN_FOLD.aria(c.t.realm, c.t.chip))}"><span class="ar">⇄</span><b>${esc(c.t.chip)}</b></button>`).join(''); tw.querySelectorAll('[data-twin]').forEach(b => b.onclick = e => { e.stopPropagation(); twinGo(b.dataset.twin); }); }
}
function paintRealm() {
  const lg = $('.faction-legend', el); if (lg && lg.dataset.realm !== realm) lg.outerHTML = factionLegend();
  const box = $('#map-realm', el); if (!box) return;
  const realms = [...new Set(mapData.regions.map(realmOf))];
  box.hidden = realms.length < 2;
  box.innerHTML = realms.map(k => `<button class="realm-tab${k === realm ? ' on' : ''}" data-realm-go="${esc(k)}">${esc(REALM_NAMES[k] || k)}</button>`).join('');
  box.querySelectorAll('[data-realm-go]').forEach(b => b.onclick = () => goRealm(b.dataset.realmGo));
}
function paintEdges(edges, here, dest) {
  const box = $('#map-edges', el); if (!box) return;
  const below = q => { const x = $(q, el); return x && !x.hidden && x.offsetHeight ? x.offsetTop + x.offsetHeight + 28 : 28; };
  const minL = below('#map-realm'), minR = below('.map-tools'), maxY = Math.max(minL, minR, (box.clientHeight || box.parentElement?.clientHeight || 0) - 28);
  edges = edges.filter(e => e.on || (dest && realmOf(dest) === e.k)).map(e => ({ ...e, y: Math.min(maxY, Math.max(e.right ? minR : minL, e.y)) }));
  box.innerHTML = edges.map(e => {
    const name = REALM_NAMES[e.k] || e.k, t = e.right ? `${name} ›` : `‹ ${name}`;
    const note = realmOf(here) === e.k ? '지금 있는 곳' : dest && realmOf(dest) === e.k ? '가는 곳' : e.on ? '경로' : '';
    return `<button type="button" class="realm-edge ${e.right ? 'r' : 'l'}${e.on ? ' route' : ''}${note === '지금 있는 곳' ? ' here' : ''}" style="top:${e.y.toFixed(0)}px" data-realm-go="${esc(e.k)}" data-gate="${esc(e.gate)}" aria-label="${esc(name)} 지도로"><b>${esc(t)}</b>${note ? `<small>${esc(note)}</small>` : ''}</button>`;
  }).join('');
  box.querySelectorAll('[data-realm-go]').forEach(x => x.onclick = () => goRealm(x.dataset.realmGo, x.dataset.gate));
}
function goRealm(k, gate) {
  if (k === realm) return;
  const here = currentRegion(mapData);
  const tgt = (gate && mapData.regions.find(r => r.region_id === gate)) || (realmOf(here) === k ? here : null)
    || mapData.regions.find(r => realmOf(r) === k && (r.travel_from || []).some(f => realmOf(mapData.regions.find(o => o.region_id === f)) !== k))
    || mapData.regions.find(r => realmOf(r) === k);
  if (!tgt) return;
  realm = k; selected = tgt.region_id; geomKey = '';
  realmFit?.(tgt); drawDetail();
}

function tapRegion(id) {
  const peek = $('#map-peek', el), here = currentRegion(mapData)?.region_id;
  if (peek && matchMedia('(max-width: 1099px)').matches && (id === here || (id === selected && !peek.hidden))) {
    peek.hidden = true;
    if (selected !== here && here) { selected = here; paint(); drawDetail(); }
    return;
  }
  select(id, false);
}
function select(id, center) {
  selected = id; if (id !== arrive) arrive = null;
  const sr = mapData.regions.find(x => x.region_id === id);
  if (sr && realmOf(sr) !== realm) { realm = realmOf(sr); geomKey = ''; realmFit?.(sr); }
  if (center) { const r = mapData.regions.find(x => x.region_id === id); if (r) { view.cx = r.world_x; view.cy = r.world_y; } }
  paint(); drawDetail();
  const seats = Number(((mountData?.mounts || []).find(x => x.mount_id === store.character?.mount_id) || {}).passenger_capacity || 1);
  if (partyData?.party && seats >= 2) load('world_party_overview', undefined, { maxAge: 30000 }).then(p => {
    const k = x => JSON.stringify((x?.members || []).map(m => [m.owner_id, m.location, !!m.in_combat, !!m.downed]).concat([x?.party?.leader_id]));
    if (selected === id && k(p) !== k(partyData)) { partyData = p; drawDetail(); }
  }).catch(() => {});
  showPeek(id);
}
function showPeek(id) {
  const peek = $('#map-peek', el), r = mapData.regions.find(x => x.region_id === id);
  if (peek && r && matchMedia('(max-width: 1099px)').matches) {
    const go = $('#travel-go', el), field = $('#go-field', el);
    const line = $('#map-detail .route-box b', el)?.textContent?.trim() || $('#map-detail .hint:not(.ok)', el)?.textContent?.trim() || '';
    peek.hidden = false;
    peek.innerHTML = `<div class="peek-txt"><b>${esc(r.region_name)}</b>${line ? `<small>${esc(line)}</small>` : ''}</div>
      <div class="peek-act"><button class="btn small ghost" type="button" data-peek="more">자세히</button>
        ${field ? `<button class="btn small primary" type="button" data-peek="field">${icon('home', 14)}<span>현장</span></button>`
          : go ? `<button class="btn small primary" type="button" data-peek="go" ${go.disabled ? 'disabled' : ''}>${icon('route', 14)}<span>출발</span></button>` : ''}</div>`;
    peek.onclick = e => {
      const b = e.target.closest('[data-peek]'); if (!b) return;
      if (b.dataset.peek === 'more') $('#map-detail', el)?.scrollIntoView({ block: 'start', behavior: 'smooth' });
      if (b.dataset.peek === 'go') $('#travel-go', el)?.click();
      if (b.dataset.peek === 'field') $('#go-field', el)?.click();
    };
  }
}

function hopSeconds(from, to, speed) {
  const d = hopDist(from, to);
  const terr = Math.max(Number(from.terrain_cost) || 1, Number(to.terrain_cost) || 1);
  const cross = from.territory_id && to.territory_id && from.territory_id !== to.territory_id ? 1.2 : 1;
  return Math.max(12, Math.round((d * 1.4 + Math.abs((to.elevation || 0) - (from.elevation || 0)) * 6 + 12) * terr * cross / speed));
}
function routeEstimate(route) {
  const m = (mountData?.mounts || []).find(x => x.equipped) || (mountData?.mounts || []).find(x => x.mount_id === store.character?.mount_id);
  const hops = route.length - 1;
  const mr = MOUNT_REALM.of(m), rideHop = (a, b) => !!m && MOUNT_REALM.terr(mountData, a.territory_id) === mr && MOUNT_REALM.terr(mountData, b.territory_id) === mr;
  let rides = 0; for (let i = 1; i < route.length; i++) if (rideHop(route[i - 1], route[i])) rides++;
  const need = m && !m.fare_free && !m.river_free ? (Number(m.fare_tokens) || 0) * rides : 0;
  const have = Number(mountData?.mount_tokens ?? store.character?.mount_tokens) || 0;
  const walk = need > have;
  const total = speed => { let s = 0; for (let i = 1; i < route.length; i++) s += hopSeconds(route[i - 1], route[i], rideHop(route[i - 1], route[i]) ? speed : 1); return route.length > 2 ? Math.round(s * 0.9) : s; };
  const rideSecs = total((Number(m?.speed_multiplier) || 1) * (Number(m?.river_speed) || 1));
  return { secs: walk ? total(1) : rideSecs, rideSecs, walk, need, have, mount: m, hops, cross: rides < hops };
}
const quotes = new Map();
async function fillQuote(box, id, est) {
  const key = `${id}:${store.character?.location}:${store.character?.mount_id}:${store.character?.mount_tokens}`;
  let q = quotes.get(key);
  if (!q || Date.now() - q.at > 60000) {
    try { q = { at: Date.now(), v: await rpc('world_travel_quote', { p_region_id: id }) }; } catch { return; }
    quotes.set(key, q);
  }
  const v = q.v;
  if (!v || v.error || selected !== id || !box.isConnected) return;
  const b = $('[data-quote]', box), f = $('[data-quote-fare]', box), w = $('[data-quote-walk]', box);
  const walk = !!v.walked;
  if (b) b.innerHTML = `${icon('route', 14)} 경로 ${v.hops}구간 · 약 ${fmt.remain(v.secs * 1000)}${walk ? ' · 걸어서' : ''}${famTag(id, v.fam)}`;
  const pk = $('#map-peek:not([hidden]) .peek-txt small', el);
  if (b && pk) pk.textContent = b.textContent.trim();
  if (f) f.innerHTML = v.project ? ' · 사업 지름길: 운임 없음' : fareLine({ ...est, walk, need: v.need });
  if (w) w.innerHTML = walkHint({ ...est, walk, need: v.need });
}
function famTag(id, route) {
  if (route > 0) return ` · <span class="fam" data-tip="${esc(TRAVEL_FAMILIAR.routeTip(route))}">${esc(TRAVEL_FAMILIAR.routeTag(route))}</span>`;
  const n = TRAVEL_FAMILIAR.pct(mapData?.regions?.find(x => x.region_id === id));
  return n > 0 ? ` · <span class="fam" data-tip="${esc(TRAVEL_FAMILIAR.tip(n))}">${esc(TRAVEL_FAMILIAR.tag(n))}</span>` : '';
}
function fareLine(est) {
  const m = est.mount; if (!m || m.fare_free) return '';
  if (m.river_free) return ' · 수향연맹 뱃길: 운임 없음';
  return est.walk ? '' : ` · 노정패 ${est.need}개`;
}
function walkHint(est) {
  const cross = est?.cross && est?.mount ? `<p class="hint">${icon('route', 14)}<span>${esc(MOUNT_REALM.route)}</span></p>` : '';
  if (!est?.walk) return cross;
  return `<p class="hint warn">${icon('route', 14)}<span>노정패가 <b>${est.need}개</b> 필요하지만 <b>${est.have}개</b>뿐이라 탈것에서 내려 <b>걸어갑니다</b>. 탈것을 타면 약 ${fmt.remain(est.rideSecs * 1000)}</span></p>${cross}`;
}

function factionLegend() {
  const seen = new Map();
  for (const r of viewRegions()) { const t = GAMEDATA.domains?.[r.territory_id]; const f = t?.color ? 't:' + r.territory_id : factionOf(r.region_id); if (!seen.has(f)) seen.set(f, [t?.color ? t.name : f == null ? '중립' : r.faction_control, cellColor(r.region_id)]); }
  return `<div class="faction-legend" data-realm="${esc(realm || '')}">${[...seen].map(([, [n, c]]) => `<span><i style="background:${c}"></i>${esc(n)}</span>`).join('')}</div>`;
}

const findsAt = new Map();
const FIND_MAX = 5;
const itemLinks = ids => { const b = id => `<button type="button" class="linkish" data-finfo="${esc(id)}">${esc(nameOf(id))}</button>`;
  return ids.length <= FIND_MAX + 1 ? ids.map(b).join(', ') : `${ids.slice(0, FIND_MAX).map(b).join(', ')}<span class="fd-more" hidden>, ${ids.slice(FIND_MAX).map(b).join(', ')}</span> <button type="button" class="linkish muted" data-fmore>외 ${ids.length - FIND_MAX}가지</button>`; };
async function fillFinds(box, rid) {
  const el = $('[data-finds]', box); if (!el) return;
  let f = findsAt.get(rid);
  if (!f || Date.now() - f.at > 300000) {
    try { f = { at: Date.now(), d: await rpc('world_region_finds', { p_region: rid }) }; findsAt.set(rid, f); } catch { return; }
  }
  if (!el.isConnected) return;
  const d = f.d; if (!d) return;
  if (!d.open) { el.innerHTML = `<div><dt>채집</dt><dd class="muted">아직 열리지 않은 곳</dd></div>`; return; }
  const row = (k, v) => `<div><dt>${k}</dt><dd>${v}</dd></div>`;
  const rows = [row('채집', d.gather?.length ? itemLinks(d.gather) : `<span class="muted">${FINDS.noSpot}</span>`)];
  if (d.drops?.length) rows.push(row('전리품', itemLinks(d.drops)));
  else if (!d.drops) rows.push(row('전리품', `<span class="muted">${FINDS.drops(d.pct)}</span>`));
  if (d.rare?.length) rows.push(row('특산', itemLinks(d.rare)));
  for (const g of d.fish || []) rows.push(row(esc(g.name), g.fish?.length ? itemLinks(g.fish) : `<span class="muted">${FINDS.noFish}</span>`));
  if (d.meisho?.length) rows.push(row('명소', d.meisho.map(esc).join(', ')));
  el.innerHTML = rows.join('');
  $$('[data-finfo]', el).forEach(b => b.onclick = () => import('./item.js').then(m => m.openItemInfo(b.dataset.finfo)));
  $$('[data-fmore]', el).forEach(b => b.onclick = () => { b.previousElementSibling.hidden = false; b.hidden = true; });
}
on('changed', ({ name }) => { if (touched('survey', name)) findsAt.clear(); });
function drawDetail() {
  const box = $('#map-detail', el); if (!box) return;
  const r = mapData.regions.find(x => x.region_id === selected); if (!r) { box.innerHTML = ''; return; }
  const c = store.character, here = currentRegion(mapData);
  const isHere = here?.region_id === r.region_id;
  const traveling = c.travel_arrives_at && new Date(c.travel_arrives_at) > new Date();
  const route = !isHere ? routeTo(r.region_id) : null;
  const est = route ? routeEstimate(route) : null;
  const zone = zones.get(r.region_id);
  let reason = '';
  if (isHere) reason = '';
  else if (traveling) reason = '이미 이동 중입니다. 도착하거나 취소한 뒤 출발할 수 있습니다.';
  else if (travelCdLeft() > 0) reason = 'cd';
  else if (r.level_locked) reason = `Lv.${r.min_level} 이상부터 들어갈 수 있습니다.`;
  else if (!route) reason = '지금 갈 수 있는 길이 없습니다. 레벨이 모자라거나 아직 열리지 않은 지역이 길을 막고 있습니다.';
  const members = (partyData?.members || []).filter(m => m.owner_id !== c.owner_id && m.location === c.location && !m.in_combat && !m.downed);
  const monsters = (r.monsters || []).slice(0, 4);
  box.innerHTML = `
    <article class="panel region-detail" style="--fc:${cellColor(r.region_id)}">
      <header class="panel-head"><h2>${esc(r.region_name)}</h2>${isHere ? chip('현재 위치', 'accent') : ''}</header>
      <div class="panel-body">
        <p class="terr-line"><i></i>${esc(r.territory_name || '')} · ${esc(realmOf(r) === 'main' ? r.faction_control || ownerless(r.territory_id) : ownerless(r.territory_id))}${r.care ? ` · <b class="care-txt">돌봄 ${r.care.c}%</b>` : ''}${sealed.has(r.region_id) ? ' · <b class="sealed">봉연에 잠김</b>' : ''}${flows.has(r.region_id) ? ` · <b class="${flows.get(r.region_id) === 'flow' ? 'flowed' : 'dried'}">${esc(flows.get(r.region_id) === 'flow' ? NEOL.winName : NEOL.failName)}</b>` : ''}${shadow && shadow.region === r.region_name ? ` · <b class="shadow">${esc(shadowText(shadow))}</b>` : ''}</p>
        ${mapData?.village?.stages?.[r.region_id] ? `<p class="hint">${icon('home', 14)} ${esc(VILLAGE.mapLine(mapData.village.stages[r.region_id][0], mapData.village.stages[r.region_id][1], mapData.village.cur === r.region_id ? mapData.village.name : ''))} <a class="q-link nowrap" href="#/village">마을 되살리기</a></p>` : ''}
        ${(mapData?.beast?.region === r.region_id || mapData?.beast?.mirror === r.region_id) ? `<p class="hint accent">${icon('route', 14)} ${esc(BEAST.mapLine(mapData.beast, mapData.beast.mirror === r.region_id))}</p>` : ''}
        ${bjAt(r.region_id).map(m => `<p class="hint accent">${icon('chest', 14)} 펼친 ${esc(m.name)}이(가) 이곳을 가리킵니다 · 와서 「비장도 따라 파기」</p>`).join('')}
        ${twinOf(r.region_id) ? (t => `<p class="twin-note"><button type="button" class="twin-chip" data-twin="${esc(r.region_id)}" aria-label="${esc(TWIN_FOLD.aria(t.realm, t.chip))}"><span class="ar">⇄</span><b>${esc(t.chip)}</b></button><span>${esc(TWIN_FOLD.line(t.realm, t.to.region_name))}</span></p>`)(twinOf(r.region_id)) : ''}
        <div class="chips">${zone?.is_safe_zone ? chip('안전지대', 'ok') : danger(r.danger_level)}${chip(nameOf(r.region_type))}${chip(`Lv.${r.min_level}+`)}</div>
        ${zone?.is_safe_zone ? `<p class="hint ok">${icon('shield', 14)} ${esc(zone.shop_name || '상점')}${weakSafe(r.region_id) ? ' · 빈약한 안전지대' : ` · 거래소${zone.has_stable ? ' · 마구간' : ''}`} · 전투 없음</p>` : ''}
        <p class="desc">${esc(r.description || '')}</p>
        ${route && route.length > 1 ? `<div class="route-box"><b data-quote>${icon('route', 14)} 경로 ${est.hops}구간 · 약 ${fmt.remain(est.secs * 1000)}${est.walk ? ' · 걸어서' : ''}${famTag(r.region_id)}</b>
          <ol class="route-steps">${route.map((x, i) => `<li class="${i === 0 ? 'from' : i === route.length - 1 ? 'to' : ''}">${esc(x.region_name)}</li>`).join('')}</ol>
          <p class="muted small">여러 구간을 한 번에 이어 갑니다. 중간 지역에서는 멈추지 않고 마지막 도착만 알립니다. 준비금 ${fmt.jeon(5 * est.hops)}<span data-quote-fare>${fareLine(est)}</span></p><div data-quote-walk>${walkHint(est)}</div></div>` : ''}
        ${reason === 'cd' ? `<p class="hint">${icon('hourglass', 14)}<span>이동을 취소한 뒤라 <b data-tcd>${fmt.remain(travelCdLeft())}</b> 뒤에 다시 출발할 수 있습니다.</span></p>` : reason ? `<p class="hint">${icon('eye', 14)} ${esc(reason)}</p>` : ''}
        <div class="btn-row">
          ${isHere ? `<button class="btn primary" id="go-field">${icon('home', 16)}<span>현장으로</span></button>`
                   : `<button class="btn primary" id="travel-go" ${reason ? 'disabled' : ''}>${icon('route', 16)}<span>${route && route.length > 2 ? '경로 따라 출발' : '이곳으로 출발'}</span></button>`}
        </div>
        ${!reason && !isHere && route?.length > 1 && members.length ? `<div class="ride"><p class="muted small">파티원과 함께 가기${helpQ(RIDE_TIP, '동승 안내')}</p>
          <p class="hint" data-ride-wait ${rideLeft() ? '' : 'hidden'}>${icon('hourglass', 14)}<span>보낸 동승 요청에 답을 기다리는 중 · <b>${rideLeft()}</b>초</span></p>
          <div class="btn-row" data-ride-go-row ${rideLeft() && rideGroup ? '' : 'hidden'}><button class="btn small primary" data-ride-go>지금 출발</button><span class="muted small">수락한 파티원과 바로 떠납니다</span></div>
          <div class="btn-row">${members.length > 1 ? `<button class="btn small primary" data-ride-all ${rideLeft() ? 'disabled' : ''}>${icon('users', 14)}<span>모두에게 동승 요청</span></button>` : ''}${members.map(m => `<button class="btn small" data-ride="${esc(m.owner_id)}" ${rideLeft() ? 'disabled' : ''}>${icon('users', 14)}<span>${esc(m.character_name)} 동승 요청</span></button>`).join('')}</div></div>` : ''}
        ${!reason && !isHere && route?.length > 1 && !members.length && (partyData?.members || []).some(m => m.owner_id !== c.owner_id) ? `<p class="muted small help-line">${icon('users', 14)} ${(partyData?.members || []).some(m => m.owner_id !== c.owner_id && m.location === c.location) ? '같은 곳의 파티원이 싸우는 중이거나 쓰러져 있어 동승을 요청할 수 없습니다' : '같은 곳에 있는 파티원이 없어 동승을 요청할 수 없습니다'}${helpQ(RIDE_TIP, '동승 안내')}</p>` : ''}
        ${!zone?.is_safe_zone ? `<dl class="kv"><div><dt>요괴</dt><dd>${monsters.length ? monsters.map(m => esc(m.monster_name)).join(', ') : '미확인'}</dd></div></dl><dl class="kv finds" data-finds></dl>` : ''}
      </div>
    </article>`;
  if (route && route.length > 1 && !reason) fillQuote(box, r.region_id, est);
  if (!zone?.is_safe_zone) fillFinds(box, r.region_id);
  const go = $('#travel-go', box);
  if (go) go.onclick = () => guard(go, async () => { try { return await act('world_travel_route', { p_region_id: r.region_id }); } catch (e) { if (travelCdFromError(e)) { drawDetail(); if (!$('#map-peek', el)?.hidden) showPeek(selected); } throw e; } });
  const cdEl = $('[data-tcd]', box);
  if (cdEl) { const t = setInterval(() => { if (!cdEl.isConnected) return clearInterval(t); const left = travelCdLeft(); if (left > 0) cdEl.textContent = fmt.remain(left); else { clearInterval(t); drawDetail(); if (!$('#map-peek', el)?.hidden) showPeek(selected); } }, 1000); }
  $('#go-field', box)?.addEventListener('click', () => window.yahangGo('home'));
  $$('[data-twin]', box).forEach(b => b.onclick = () => twinGo(b.dataset.twin));
  $$('[data-ride]', box).forEach(b => b.onclick = () => guard(b, async () => {
    try { const res = await act('world_travel_party_invite_v2', { p_passenger_id: b.dataset.ride, p_region_id: r.region_id }); rideGroup = null; rideUntil = res?.expires_at ? new Date(res.expires_at).getTime() : Date.now() + RIDE_WAIT * 1000; rideTick(box); return res; }
    catch (e) { const m = /^ride_wait:(\d+)$/.exec(e?.hint || ''); if (m) { rideUntil = Date.now() + Number(m[1]) * 1000; rideTick(box); } throw e; }
  }, { success: `동승 요청을 보냈습니다. ${RIDE_WAIT}초 안에 상대가 수락하면 함께 출발합니다.` }).then(() => { if (rideLeft()) rideTick(box); }));
  const all = $('[data-ride-all]', box);
  if (all) all.onclick = () => guard(all, async () => {
    try { const res = await act('world_travel_party_invite_all', { p_region_id: r.region_id }); rideGroup = res?.group_id || null; rideUntil = res?.expires_at ? new Date(res.expires_at).getTime() : Date.now() + RIDE_WAIT * 1000; rideGoLater(rideGroup, res?.expires_at); rideTick(box); return res; }
    catch (e) { const m = /^ride_wait:(\d+)$/.exec(e?.hint || ''); if (m) { rideUntil = Date.now() + Number(m[1]) * 1000; rideTick(box); } throw e; }
  }).then(() => { if (rideLeft()) rideTick(box); });
  const goNow = $('[data-ride-go]', box);
  if (goNow) goNow.onclick = () => guard(goNow, async () => { const res = await act('world_travel_party_depart', { p_group: rideGroup }); rideGroup = null; rideUntil = 0; rideTick(box); return res; });
  if (rideLeft()) rideTick(box);
}
function rideTick(box) {
  const paint = () => {
    const w = $('[data-ride-wait]', box), left = rideLeft();
    if (w) { w.hidden = !left; const b = $('b', w); if (b) b.textContent = left; }
    $$('[data-ride], [data-ride-all]', box).forEach(b => { b.disabled = !!left; });
    const go = $('[data-ride-go-row]', box); if (go) go.hidden = !(left && rideGroup);
    return left;
  };
  if (!paint()) return;
  const t = setInterval(() => { if (!box.isConnected || !paint()) clearInterval(t); }, 1000);
}

function drawList(filter, q) {
  const ul = $('#region-list', el); if (!ul) return;
  const here = currentRegion(mapData);
  let rows = mapData.regions.filter(r => !q || r.region_name.includes(q));
  if (filter === 'near' && !q) rows = rows.filter(r => r.reachable || r.region_id === here?.region_id);
  rows.sort((a, b) => (b.region_id === here?.region_id) - (a.region_id === here?.region_id) || (b.reachable - a.reachable) || a.min_level - b.min_level);
  ul.innerHTML = rows.length ? rows.map(r => `<li><button data-pick="${esc(r.region_id)}" class="${r.region_id === selected ? 'on' : ''}">
      <span class="rl-name">${esc(r.region_name)}</span>
      <span class="rl-meta">${r.region_id === here?.region_id ? '현재 위치' : r.level_locked ? `Lv.${r.min_level} 필요` : r.reachable ? '이웃' : esc(r.territory_name || '')} · 위험 ${r.danger_level}</span></button></li>`).join('')
    : `<li class="muted small">조건에 맞는 지역이 없습니다.</li>`;
  ul.onclick = e => { const b = e.target.closest('[data-pick]'); if (!b) return; select(b.dataset.pick, true); $$('button', ul).forEach(x => x.classList.toggle('on', x === b)); $('#map-frame', el)?.scrollIntoView({ block: 'nearest', behavior: 'smooth' }); };
}

async function drawTravel(body) {
  const [status, mounts, ride, looks] = await Promise.all([
    load('world_travel_status'), load('world_mount_snapshot', undefined, { maxAge: 600000 }), load('world_travel_party_snapshot').catch(() => null), loadMountLooks(),
  ]);
  const c = store.character, me = c.owner_id;
  const incoming = (ride?.requests || []).filter(r => r.passenger_id === me && r.status === 'pending');
  const outgoing = (ride?.requests || []).filter(r => r.leader_id === me && (r.status === 'pending' || r.status === 'accepted'));
  const joined = (ride?.requests || []).filter(r => r.passenger_id === me && r.status === 'accepted');
  const groups = [...new Set(outgoing.filter(r => r.group_id).map(r => r.group_id))];
  const owned = (mounts?.mounts || []).filter(m => m.owned), others = (mounts?.mounts || []).filter(m => !m.owned);
  const now = owned.find(m => m.equipped), spare = mountFavFirst(mounts, owned.filter(m => !m.equipped)), mrBar = mountRealmBar(mounts);
  const mountCard = (m, f = true) => `
      <article ${f ? mountRow(m) : ''} class="mount ${m.equipped ? 'on' : ''}${MOUNT_REALM.ok(mounts, m) ? '' : ' realm-off'}">
        <header><b>${mountFavBtn(mounts, m)}${esc(m.mount_name)}</b><span class="btn-row">${chip(MOUNT_REALM.name(mounts, MOUNT_REALM.of(m)))}${chip(m.tier)}</span></header>
        <p>${esc(m.description || '')}</p>
        <dl class="kv tight"><div><dt>속도</dt><dd>×${m.speed_multiplier}${Number(m.river_speed) > 1 ? ` <small class="good">뱃길 ×${Number(m.river_speed).toFixed(2)}</small>` : ''}</dd></div><div><dt>정원</dt><dd>${m.passenger_capacity}명</dd></div><div><dt>운임</dt><dd>${m.fare_free || m.river_free ? `없음${m.river_free && !m.fare_free ? ' (수향연맹 뱃길)' : ''}` : `구간당 노정패 ${m.fare_tokens}`}</dd></div></dl>
        <span class="btn-row">${m.equipped ? `<span class="btn-row">${chip('사용 중', 'accent')}${RAID_ON && !status?.in_transit ? `<button class="btn small ghost" id="mt-off" title="탈것에서 내려 걸어 다닙니다(속도 ×1, 운임 없음)">내리기</button>` : ''}</span>` : !MOUNT_REALM.ok(mounts, m) ? `<button class="btn small" disabled title="${esc(MOUNT_REALM.tip)}">${esc(MOUNT_REALM.only(mounts, m))}</button>` : status?.in_transit ? `<button class="btn small" disabled title="도착한 뒤에 바꿀 수 있습니다">이동 중에는 못 바꿈</button>` : `<button class="btn small" data-equip="${esc(m.mount_id)}">이 탈것 타기</button>`}${mountLookBtn(looks, m)}</span>
      </article>`;
  const arrives = status?.travel_arrives_at ? new Date(status.travel_arrives_at).getTime() : 0;
  body.innerHTML = `
    <div class="grid-2">
      ${panel('이동 상태', status?.in_transit ? `
        <div class="notice travel">${icon('route', 18)}<div><b>${esc(nameOf(status.travel_destination) + '(으)로')} 이동 중</b><span data-arrive="${arrives}">${fmt.remain(arrives - Date.now())} 후 도착</span></div></div>
        <button class="btn" id="tr-cancel">${icon('close', 16)}<span>이동 취소 (3분 뒤 다시 출발)</span></button>
        <p class="muted small">동승 중이라도 내 이동은 따로 취소할 수 있습니다.</p>`
        : `<p class="desc">현재 <b>${esc(status?.location || c.location)}</b>에 있습니다. 세계 지도에서 아무 지역이나 고르면 길을 따라 한 번에 이동합니다.</p>
           <button class="btn primary" id="tr-map">${icon('map', 16)}<span>세계 지도 열기</span></button>`, { ico: 'route' })}
      ${panel('동승 요청', `
        ${incoming.length ? `<ul class="spot-list">${incoming.map(r => `<li><div><b>${esc(r.to_name || nameOf(r.to_region))}</b><small>${esc(r.leader_name || '파티원')}의 동승 제안${r.hops > 1 ? ` · ${r.hops}구간` : ''} · 운임은 ${esc(r.leader_name || '요청한 쪽')}이(가) 냅니다 · <span data-ride-exp="${new Date(r.expires_at).getTime()}">${Math.max(0, Math.ceil((new Date(r.expires_at) - Date.now()) / 1000))}초</span> 안에 답하기</small></div>
          <div class="btn-row"><button class="btn small primary" data-ride="${esc(r.request_id)}" data-accept="1">수락</button><button class="btn small" data-ride="${esc(r.request_id)}" data-accept="0">거절</button></div></li>`).join('')}</ul>` : ''}
        ${joined.map(r => `<p class="hint">${icon('users', 14)}<span>${esc(r.leader_name || '파티원')}의 동승에 함께 타기로 했습니다 · ${esc(r.to_name || nameOf(r.to_region))} · 모두 답하거나 시간이 지나면 출발합니다.</span></p>`).join('')}
        ${outgoing.filter(r => !r.group_id).length ? `<p class="muted small">${outgoing.filter(r => !r.group_id).map(r => `${esc(r.passenger_name || '파티원')}에게 보낸 동승 요청이 답을 기다리는 중입니다(<span data-ride-exp="${new Date(r.expires_at).getTime()}">${Math.max(0, Math.ceil((new Date(r.expires_at) - Date.now()) / 1000))}초</span>).`).join(' ')}</p>` : ''}
        ${groups.map(g => { const rs = outgoing.filter(r => r.group_id === g), at = new Date(rs[0].expires_at).getTime();
          return `<div class="ride-group"><p class="muted small">${esc(rs[0].to_name || nameOf(rs[0].to_region))}(으)로 보낸 동승 요청 · ${rs.map(r => `${esc(r.passenger_name || '파티원')} ${r.status === 'accepted' ? '<b class="good">함께 탐</b>' : '기다림'}`).join(' · ')} · <span data-ride-exp="${at}">${Math.max(0, Math.ceil((at - Date.now()) / 1000))}초</span></p>
            <div class="btn-row"><button class="btn small primary" data-ride-depart="${esc(g)}">지금 출발</button></div></div>`; }).join('')}
        ${!incoming.length && !outgoing.length && !joined.length ? empty('대기 중인 동승 요청이 없습니다.', 'users') : ''}`, { ico: 'users', extra: helpQ(RIDE_TIP, '동승 안내') })}
    </div>
    <div class="mt-bar"><p class="muted small">지금 선 땅: <b>${esc(MOUNT_REALM.name(mounts, MOUNT_REALM.here(mounts)))}</b> · 이 땅의 탈것만 탈 수 있습니다.${helpQ(MOUNT_REALM.tip, '땅마다 탈것')}</p>${mrBar.html}</div>
    ${mountFold('mt-now', '지금 탈것', now ? now.mount_name : '걸어서', `${now ? `<div class="mount-grid">${mountCard(now, false)}</div>` : `<p class="hint">${icon('route', 14)} 지금은 탈것 없이 <b>걸어 다닙니다</b>(속도 ×1, 노정패 운임 없음). 아래 가진 탈것에서 고르면 다시 탑니다.</p>`}
      ${helpLine(`노정패 ${fmt.num(mounts?.mount_tokens)} / ${fmt.num(TOKEN_CAP)}개 · 탈것은 지나는 구간마다 운임만큼 노정패를 씁니다. 모자라면 탈것에서 내려 걸어갑니다(운임 없음). 노정패는 토벌 승리·탐색·채집(가끔)·이야기·의뢰·원정 귀환으로 얻습니다. ${TOKEN_TIP}`, '노정패 안내', `노정패 ${fmt.num(mounts?.mount_tokens)} / ${fmt.num(TOKEN_CAP)}개`)}`, { first: true })}
    ${mountFold('mt-own', '가진 탈것', mountRealmSum(mounts, spare), spare.length ? `<div class="mount-grid">${spare.map(m => mountCard(m)).join('')}</div>` : empty('다른 탈것이 없습니다.'))}
    ${mountFold('mt-get', '얻을 수 있는 탈것', mountRealmSum(mounts, others), others.length ? `<ul class="spot-list">${others.map(m => `<li ${mountRow(m)}${MOUNT_REALM.ok(mounts, m) ? '' : ' class="realm-off"'}><div><b>${esc(m.mount_name)}</b>
        <small>${esc(MOUNT_REALM.only(mounts, m))} · ${m.acquire_method === 'event' ? (m.tier === '권역' ? '권역 인연 비고에서 인연 표로' : '특별한 사건으로만 얻을 수 있습니다') : m.acquire_method === 'faction' ? `${esc(MAJOR_FACTIONS[m.unlock_faction]?.name || '세력')} 비고에서 공훈으로` : `${esc(m.unlock_region_name || '안전지대')} 마구간 · ${fmt.jeon(m.price)}`} · 속도 ×${m.speed_multiplier} · 정원 ${m.passenger_capacity}</small></div>
        ${m.acquire_method === 'stable' && m.unlock_region ? `<button class="btn small ghost" data-goto="${esc(m.unlock_region)}">지도에서 보기</button>` : ''}</li>`).join('')}</ul>` : empty('모든 탈것을 가지고 있습니다.'), { ico: 'shop' })}`;

  bindMountRealm(body, mounts, mrBar.st); bindMountFav(body); bindMountLook(body, looks);
  $('#tr-map', body)?.addEventListener('click', () => switchTo('world'));
  const cancel = $('#tr-cancel', body);
  if (cancel) cancel.onclick = async () => { if (await ask('이동을 취소할까요? 취소하면 3분 동안 다시 출발할 수 없습니다. 출발할 때 낸 운임은 돌려받지 못합니다.', { title: '이동 취소', ok: '취소하기', cancel: '계속 가기', danger: true })) guard(cancel, () => act('world_travel_cancel')); };
  $$('[data-ride]', body).forEach(b => b.onclick = () => guard(b, async () => { const res = await act('world_travel_party_respond_v2', { p_request_id: b.dataset.ride, p_accept: b.dataset.accept === '1' }); if (res?.waiting) rideGoLater(res.group_id, res.expires_at); return res; }));
  $$('[data-ride-depart]', body).forEach(b => b.onclick = () => guard(b, () => act('world_travel_party_depart', { p_group: b.dataset.rideDepart })));
  $$('[data-equip]', body).forEach(b => b.onclick = () => guard(b, () => act('world_mount_equip', { p_mount_id: b.dataset.equip })));
  const mtOff = $('#mt-off', body); if (mtOff) mtOff.onclick = async () => { if (await ask('탈것에서 내려 걸어 다닐까요? 이동이 느려지는 대신 노정패 운임을 쓰지 않습니다. 언제든 다시 탈 수 있습니다.', { title: '탈것에서 내리기', ok: '내리기' })) guard(mtOff, () => act('world_mount_unequip')); };
  $$('[data-goto]', body).forEach(b => b.onclick = () => { focusRegion(b.dataset.goto); switchTo('world'); });
  const exps = $$('[data-ride-exp]', body);
  if (exps.length) { const t = setInterval(() => { if (!body.isConnected) return clearInterval(t); let any = false; exps.forEach(x => { const left = Math.max(0, Math.ceil((Number(x.dataset.rideExp) - Date.now()) / 1000)); x.textContent = `${left}초`; if (left) any = true; else x.closest('li')?.querySelectorAll('[data-ride]').forEach(b => { b.disabled = true; }); }); if (!any) clearInterval(t); }, 1000); }
  const span = $('[data-arrive]', body);
  if (span) { const t = setInterval(() => { if (!span.isConnected) return clearInterval(t); span.textContent = `${fmt.remain(Number(span.dataset.arrive) - Date.now())} 후 도착`; }, 1000); }
}
function switchTo(k) { sub = k; history.replaceState(null, '', `#/map/${k}`); render(el, k); }
export function focusRegion(id) { selected = id; view = null; focusPending = true; }
