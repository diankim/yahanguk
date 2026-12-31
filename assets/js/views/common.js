import { db, rpc, store, on, emit, equippedIds, registerNames, namesDump, nameOf, esc, icon, fmt, dbVersion, staticCatalog, mapSnapshot, titleSnapshot, pricesSnapshot, MARKET_ONLY, friendlyError } from '../core.js';
import { armAlarm } from '../sound.js';
import { GAMEDATA } from '../gamedata.js';
import { baseOf } from '../hq.js';
import { hit } from '../changes.js';
import { forgetHome } from '../housing/count.js';
import { dropSources } from '../sources.js';
import { helpQ } from '../tips.js';

const inflight = new Map();
const cacheAt = new Map();
const keepKey = key => `yh-keep:${key}:${store.user?.id || ''}`;
const KEEP_NAMES = ['world_avatar_get', 'world_mount_looks'];
const dropKeep = prefix => { try { for (const n of KEEP_NAMES) if (!prefix || (n + 'null').startsWith(prefix)) localStorage.removeItem(keepKey(n + 'null')); } catch {} };
export async function load(name, args, { maxAge = 0, keep = 0 } = {}) {
  const key = name + JSON.stringify(args ?? null);
  if (maxAge && cacheAt.has(key) && key in store.snaps && Date.now() - (cacheAt.get(key) || 0) < maxAge) return store.snaps[key];
  if (keep && store.user?.id && !cacheAt.has(key) && !inflight.has(key)) try { const j = JSON.parse(localStorage.getItem(keepKey(key)) || 'null'); if (j && Date.now() - j.t < keep && j.d != null) { store.snaps[key] = j.d; cacheAt.set(key, j.t); return j.d; } } catch {}
  if (keep && store.user?.id) { const uid = store.user.id; const out = load(name, args, { maxAge }); out.then(d => { if (d != null && store.user?.id === uid && cacheAt.has(key)) try { localStorage.setItem(keepKey(key), JSON.stringify({ t: cacheAt.get(key), d })); } catch {} }, () => {}); return out; }
  if (inflight.has(key)) return inflight.get(key);
  const p = (name === 'world_inventory_snapshot' ? inventorySnap() : name === 'world_map_snapshot' && args === undefined ? mapSnapshot() : name === 'world_title_snapshot' && args === undefined ? titleSnapshot() : name === 'world_economy_price_snapshot' && args === undefined ? pricesSnapshot() : rpc(name, args)).then(d => { store.snaps[key] = d; cacheAt.set(key, Date.now()); register(name, d); if (name === 'world_rest_status') { armAlarm('rest_short', 'end', d?.short_ready_at); armAlarm('rest_full', 'end', d?.full_ready_at); } return d; })
    .finally(() => inflight.delete(key));
  if (name === 'world_storage_snapshot') { const g = stGen; p.then(() => { if (g === stGen) stItemsAt = Date.now(); }, () => {}); }
  inflight.set(key, p);
  return p;
}
let stItemsAt = 0, stGen = 0;
export const loadStorageItems = (maxAge = 300000) => { const d = store.snaps['world_storage_snapshotnull']; return d && Date.now() - stItemsAt < maxAge ? Promise.resolve(d) : load('world_storage_snapshot', undefined, { maxAge }); };
export const loadPrices = () => load('world_economy_price_snapshot', undefined, { maxAge: 6 * 3600000 });
let invFreshAt = 0;
on('snaps', snaps => {
  for (const [name, d] of Object.entries(snaps || {})) {
    if (d == null) continue;
    if (name === 'world_inventory_state') {
      if (!invStatic) continue;
      const key = 'world_inventory_snapshotnull';
      store.snaps[key] = { ...d, catalog: invStatic.catalog, recipes: invStatic.recipes }; cacheAt.set(key, Date.now()); invFreshAt = Date.now();
      continue;
    }
    const key = name + 'null'; store.snaps[key] = d; cacheAt.set(key, Date.now()); register(name, d);
  }
});
let invStatic = null, invLite = true;
export const knownRecipes = () => invStatic?.recipes || [];
const INV_KEY = 'yh-inv-static-v1';
let catMap = null, fxNameMap = {};
function useCatalog(cat, names) {
  if (!cat?.length) return;
  catMap = new Map(cat.map(i => [i.id, i])); fxNameMap = names || {};
  registerNames(cat.filter(i => i.id && i.name).map(i => [i.id, i.name]));
  MARKET_ONLY.clear(); for (const i of cat) if (i.mk) MARKET_ONLY.add(i.id);
  emit('catalog');
}
function catalogMap() {
  if (!catMap) {
    if (invStatic?.catalog) useCatalog(invStatic.catalog, invStatic.fxNames);
    else try { const c = JSON.parse(localStorage.getItem(INV_KEY) || 'null'); if (c?.fxNames) useCatalog(c.catalog, c.fxNames); } catch {}
  }
  return catMap;
}
export const catItem = id => catalogMap()?.get(id) || catMap?.get(baseOf(id)) || null;
export const fxNames = () => (catalogMap(), fxNameMap);
export const catalogList = () => { const m = catalogMap(); return m ? [...m.values()] : null; };
export const itemDesc = id => catItem(id)?.description || '';
let enhMap = null, enhAt = 0, enhUid = null, enhP = null;
export function loadEnh() {
  const uid = store.user?.id; if (!uid) return Promise.resolve({});
  if (enhMap && enhUid === uid && Date.now() - enhAt < 600000) return Promise.resolve(enhMap);
  return enhP ||= db.from('world_gear_enhance').select('item_id,level').eq('owner_id', uid).then(({ data }) => {
    enhMap = Object.fromEntries((data || []).filter(r => r.level > 0).map(r => [r.item_id, r.level])); enhAt = Date.now(); enhUid = uid; enhP = null; return enhMap;
  }, () => { enhP = null; return enhMap || {}; });
}
export const enhOf = id => (enhUid === store.user?.id && enhMap?.[id]) || 0;
export const enhTag = id => enhOf(id) ? `<span class="enh-tag" title="강화 +${enhOf(id)}">+${enhOf(id)}</span>` : '';
export const rarRow = id => { const r = id && catItem(id)?.rarity; return r ? `rr r-${r}` : ''; };
catalogMap();
export async function ensureCatalog() {
  if (invStatic) return;
  const v = await dbVersion();
  try { const c = JSON.parse(localStorage.getItem(INV_KEY) || 'null'); if (v && c?.v === v && c.catalog?.length && c.fxNames) { invStatic = { catalog: c.catalog, recipes: c.recipes || [], fxNames: c.fxNames }; useCatalog(c.catalog, c.fxNames); return; } } catch {}
  if (await useStatic()) return;
  try { await load('world_inventory_snapshot'); } catch {}
}
async function useStatic() {
  const sc = await staticCatalog(); if (!sc) return false;
  if (!invStatic) {
    invStatic = { catalog: sc.catalog, recipes: sc.recipes || [], fxNames: sc.fx_names || {} };
    useCatalog(invStatic.catalog, invStatic.fxNames);
    try { localStorage.setItem(INV_KEY, JSON.stringify({ v: sc.v, ...invStatic })); } catch {}
  }
  return true;
}
async function inventorySnap() {
  if (!invStatic) {
    const v = await dbVersion();
    try { const c = JSON.parse(localStorage.getItem(INV_KEY) || 'null'); if (v && c?.v === v && c.catalog?.length && c.fxNames) { invStatic = { catalog: c.catalog, recipes: c.recipes || [], fxNames: c.fxNames }; useCatalog(c.catalog, c.fxNames); } } catch {}
    if (!invStatic) await useStatic();
  }
  if (invStatic && invLite) {
    try { const d = await rpc('world_inventory_state'); return { ...d, catalog: invStatic.catalog, recipes: invStatic.recipes }; }
    catch (e) { const m = String(e?.message || '') + ' ' + String(e?.code || ''); if (/로그인|권한/.test(m)) throw e; if (/PGRST202|does not exist|Could not find/.test(m)) invLite = false; }
  }
  const d = await rpc('world_inventory_snapshot');
  if (d?.catalog?.length) {
    invStatic = { catalog: d.catalog, recipes: d.recipes || [], fxNames: d.fx_names || {} };
    useCatalog(invStatic.catalog, invStatic.fxNames);
    const v = await dbVersion();
    if (v) try { localStorage.setItem(INV_KEY, JSON.stringify({ v, ...invStatic })); } catch {}
  }
  return d;
}
export const isFresh = (name, maxAge) => { const k = name + 'null'; return cacheAt.has(k) && k in store.snaps && Date.now() - cacheAt.get(k) < maxAge; };
export function seed(name, d, args) { const key = name + JSON.stringify(args ?? null); store.snaps[key] = d; cacheAt.set(key, Date.now()); if (KEEP_NAMES.includes(name)) dropKeep(name); }
export function invalidate(prefix) { for (const k of [...cacheAt.keys()]) if (!prefix || k.startsWith(prefix)) cacheAt.delete(k); dropKeep(prefix); }
const invSigOf = c => c ? JSON.stringify([c.inventory, c.level, c.location, c.crafting_rank, c.gathering_rank, c.crafting_profession, c.gathering_profession]) : '';
let invSig = '';
function fishLocal(name, d) {
  const f = store.snaps['world_fish_spotnull'], inv = store.character?.inventory || {};
  if (!/^world_fish(_at)?$/.test(name) || !f || !d?.ok || d.first || !Array.isArray(f.recent) || !Array.isArray(f.grounds)) return false;
  if (d.caught) { const was = (Number(inv[d.fish]) || 0) - (Number(d.qty) || 1); if (was <= 0 && !f.grounds.some(g => (g.baits || []).some(b => b.fish_id === d.fish))) return false; }
  const grounds = f.grounds.map(g => ({ ...g, baits: (g.baits || []).map(b => ({ ...b, n: Number(inv[b.fish_id]) || 0 })).filter(b => b.n > 0) }));
  const recent = [{ text: d.content, at: new Date().toISOString() }, ...f.recent].slice(0, 5);
  seed('world_fish_spot', { ...f, grounds, recent, ready_at: d.ready_at || f.ready_at });
  return true;
}
let fishPrev = null;
const rodSig = inv => Object.keys(inv || {}).filter(id => Number(inv[id]) > 0 && catItem(id)?.equipment_traits?.life_slot === 'fishing').sort().join(',');
function fishBaits(name, was) {
  const f = store.snaps['world_fish_spotnull'], inv = store.character?.inventory || {};
  if (!was || !f || !catalogMap() || !Array.isArray(f.grounds) || hit('equipped', name) || rodSig(was) !== rodSig(inv)) return false;
  const known = new Set(f.grounds.flatMap(g => (g.baits || []).map(b => b.fish_id)));
  if (Object.keys(inv).some(id => Number(inv[id]) > 0 && !(Number(was[id]) > 0) && !known.has(id) && catItem(id)?.sg === 'fish')) return false;
  const grounds = f.grounds.map(g => ({ ...g, baits: (g.baits || []).map(b => ({ ...b, n: Number(inv[b.fish_id]) || 0 })).filter(b => b.n > 0) }));
  seed('world_fish_spot', { ...f, grounds });
  return true;
}
function giveIds(args) {
  if (!args || typeof args !== 'object') return null;
  const out = []; let seen = false;
  for (const k of ['p_item_id', 'p_item', 'p_items', 'p_give']) {
    const v = args[k]; if (v == null) continue; seen = true;
    if (typeof v === 'string') out.push(v);
    else if (Array.isArray(v)) for (const x of v) { const id = typeof x === 'string' ? x : x?.id ?? x?.item_id ?? x?.item; if (id) out.push(String(id)); }
    else if (typeof v === 'object') out.push(...Object.keys(v));
  }
  return seen ? out : null;
}
function enhTouched(name, args) {
  if (hit('enhAlways', name)) return true;
  if (hit('enhRecv', name) || !enhMap) return false;
  const ids = giveIds(args);
  return !ids || ids.some(id => enhMap[id]);
}
on('changed', ({ name = '', data, field, args } = {}) => {
  if (field === false && !hit('invQuiet', name)) invalidate('world_field_snapshot');
  const sig = invSigOf(store.character), moved = sig !== invSig; invSig = sig;
  if (!hit('invQuiet', name) && (moved || hit('invAlways', name)) && Date.now() - invFreshAt > 1500) invalidate('world_inventory_snapshot');
  const fishInv = fishPrev; fishPrev = { ...(store.character?.inventory || {}) };
  if (hit('fishSpot', name) ? !fishLocal(name, data) : store.snaps['world_fish_spotnull'] != null && hit('fishSpotNone', name) && !fishBaits(name, fishInv)) invalidate('world_fish_spot');
  if (hit('rest', name)) invalidate('world_rest_status');
  if (hit('idle', name)) invalidate('world_idle_activity_snapshot');
  if (hit('storage', name) && !(hit('storageIfUsed', name) && !Object.keys(data?.from_storage || {}).length)) { invalidate('world_storage_snapshot'); if (!hit('storagePlace', name)) { stItemsAt = 0; stGen++; } }
  if (!hit('invQuiet', name)) for (const k of ['world_shop_snapshot', 'world_smithy_snapshot', 'world_enhance_quote', 'world_repair_quote']) invalidate(k);
  if (hit('dismantle', name)) invalidate('world_dismantle_info');
  if (hit('enh', name) && enhTouched(name, args)) enhAt = 0;
  if (hit('mounts', name)) invalidate('world_mount_snapshot');
  if (hit('gearSets', name)) invalidate('world_gear_set_list');
  if (hit('owned', name)) { invalidate('world_pet_snapshot'); forgetHome(); }
  if (hit('avatar', name)) { invalidate('world_avatar_get'); invalidate('world_outfit_design_list'); }
  if (hit('raidBrief', name)) invalidate('world_raid_brief');
  if (hit('gwiryeong', name)) invalidate('world_gwiryeong_mine');
  if (hit('titles', name)) invalidate('world_title_snapshot');
  if (hit('realmBond', name)) invalidate('world_realm_bond_list');
  if (hit('tradeRec', name)) invalidate('world_trade_record_view');
  if (hit('faction', name)) { invalidate('world_faction_snapshot'); invalidate('world_faction_mission_snapshot'); invalidate('world_faction_base_snapshot'); }
});
let mapLv = null;
const mapLevel = () => { const v = store.character?.level ?? null, was = mapLv; mapLv = v; return was != null && v != null && v !== was; };
let combatSig = null;
const combatSigOf = () => { const c = store.character; if (!c) return ''; const sp = c.skill_progress || {}, mn = Number(c.mental), er = Number(c.erosion) || 0;
  return JSON.stringify([c.owner_id, c.level, c.job_key, c.strength, c.agility, c.vitality, c.perception, c.willpower, c.spirit_affinity, c.location, c.major_faction_id, !!c.downed_at, mn < 20 ? 2 : mn < 40 ? 1 : 0, er >= 80 ? 3 : er >= 55 ? 2 : er >= 30 ? 1 : 0, Object.keys(sp).sort().map(k => sp[k]?.rank || 1), [...equippedIds()].sort(), (store.hud?.statuses || []).map(x => `${x.key}:${x.stacks || 1}:${x.potency || 0}`).sort()]); };
on('changed', ({ name, data }) => { const cs = combatSigOf(), csMoved = cs !== combatSig; combatSig = cs; if (hit('combatAlways', name) || csMoved) invalidate('world_combat_profile'); if (hit('skill', name)) invalidate('world_skill_snapshot'); if (hit('codex', name)) { invalidate('world_monster_codex_snapshot'); invalidate('world_gather_codex_snapshot'); } if (hit('roster', name)) { invalidate('world_region_roster'); invalidate('world_party_overview'); } if (hit('map', name) || (hit('mapFind', name) && ['spot', 'meisho'].includes(data?.outcome)) || mapLevel()) { invalidate('world_map_snapshot'); if (hit('map', name)) invalidate('world_travel_status'); } if (hit('journalView', name)) invalidate('world_story_board'); if (hit('survey', name) && (name !== 'world_field_search' || ['spot', 'meisho'].includes(data?.outcome))) dropSources(); });
const ARRIVE_KEEP = /^world_(avatar_get|mount_looks|title_snapshot|cosmetic_snapshot|idle_activity_snapshot|skill_snapshot|pet_snapshot|gear_set_list|outfit_design_list|economy_price_snapshot|raid_brief|spar_watch_list|monster_codex_snapshot|gather_codex_snapshot|friend_overview|patch)/;
window.addEventListener('yahang:arrived', () => { for (const k of [...cacheAt.keys()]) if (!ARRIVE_KEEP.test(k)) cacheAt.delete(k); });
window.addEventListener('yh-note', e => { const k = e.detail?.kind || ''; if (/^friend_/.test(k)) invalidate('world_friend_overview'); if (/^pet_(play|clean|new|skin)$/.test(k)) invalidate('world_pet_snapshot'); if (/^outfit_(got|gift|removed)$/.test(k)) invalidate('world_avatar_get'); if (k === 'title') invalidate('world_title_snapshot'); if (k === 'cosmetic') { invalidate('world_title_snapshot'); invalidate('world_cosmetic_snapshot'); } });

const tcdKey = () => `yh-travel-cd:${store.character?.owner_id || ''}`;
export function jobCdLeft(now = Date.now()) { const u = store.hud?.job_cd; return u ? Math.max(0, new Date(u) - now) : 0; }
let jobCdTimer = 0;
export function paintJobCd(root = document) {
  const els = [...root.querySelectorAll('[data-jobcd]')];
  const left = jobCdLeft(), set = (el, k, v) => { if (el[k] !== v) el[k] = v; };
  for (const el of els) {
    if (el.dataset.jobcd === 'btn') { set(el, 'disabled', left > 0); set(el, 'textContent', left > 0 ? fmt.remain(left) : (el.dataset.jobcdText || '사용')); if (!el.classList.contains('here-locked')) set(el, 'title', left > 0 ? `직업을 바꾼 지 얼마 되지 않았습니다. ${fmt.remain(left)} 뒤에 다시 쓸 수 있습니다.` : ''); }
    else { set(el, 'hidden', left <= 0); set(el, 'textContent', left > 0 ? `${fmt.remain(left)} 뒤에 다시 쓸 수 있음` : ''); }
  }
  clearTimeout(jobCdTimer); jobCdTimer = 0;
  if (els.length && left > 0) jobCdTimer = setTimeout(() => paintJobCd(), 1000);
}
if (typeof MutationObserver !== 'undefined' && document.body) new MutationObserver(() => { if (!jobCdTimer && document.querySelector('[data-jobcd]')) paintJobCd(); }).observe(document.body, { childList: true, subtree: true });
export function travelCdLeft(now = Date.now()) { try { return Math.max(0, Number(localStorage.getItem(tcdKey()) || 0) - now); } catch { return 0; } }
export function setTravelCd(secs) { try { const s = Number(secs) || 0; if (s > 0) localStorage.setItem(tcdKey(), String(Date.now() + s * 1000)); else localStorage.removeItem(tcdKey()); } catch {} }
export const travelCdFromError = err => { const m = /^cd:(\d+)$/.exec(String(err?.hint || '')); if (m) setTravelCd(m[1]); return !!m; };
on('changed', ({ name, data }) => { if (name === 'world_travel_cancel') setTravelCd(data?.cooldown_seconds); });

function register(name, d) {
  if (!d) return;
  if (name === 'world_inventory_snapshot') {
    registerNames((d.catalog || []).map(i => [i.id, i.name]));
    registerNames((d.recipes || []).map(r => [r.id, r.name]));
  } else if (name === 'world_map_snapshot') {
    registerNames((d.regions || []).map(r => [r.region_id, r.region_name]));
    registerNames((d.regions || []).filter(r => r.territory_id).map(r => [r.territory_id, r.territory_name]));
  } else if (name === 'world_mount_snapshot') registerNames((d.mounts || []).map(m => [m.mount_id, m.mount_name]));
  else if (name === 'world_shop_snapshot') registerNames((d.stock || []).map(s => [s.item_id, s.item_name]));
  else if (name === 'world_economy_price_snapshot' || name === 'world_item_rarity_snapshot') registerNames((d || []).map(s => [s.item_id, s.item_name]));
  else if (name === 'world_skill_snapshot') registerNames((d || []).map(s => [s.skill_id, s.skill_name]));
  else if (name === 'world_region_site_snapshot') registerNames((d.sites || []).map(s => [s.site_id, s.site_name]));
}

const NAME_KEY = 'yh-names-v1';
let nameCache = false;
try { const c = JSON.parse(localStorage.getItem(NAME_KEY) || 'null'); if (Array.isArray(c) && c.length) { registerNames(c); nameCache = true; } } catch {}
export const hasNameCache = () => nameCache;
export function preloadNames() {
  return Promise.allSettled([load('world_map_snapshot', undefined, { maxAge: 60000 }), load('world_inventory_snapshot', undefined, { maxAge: 15000 })])
    .then(r => { try { localStorage.setItem(NAME_KEY, JSON.stringify(namesDump())); } catch {} return r; });
}

export const MAJOR_FACTIONS = {
  night_office: { name: '야행국 정통파', type: '관청·퇴마', desc: '관료제와 조사망을 장악한 공인 퇴마 조직. 자원·정보·법적 권한이 강하지만 규정이 엄격합니다.', entry: '기초 교육과 신원 심사 통과', base: 'hq_yard' },
  red_moon_cult: { name: '적월교', type: '마교·주술', desc: '금단의 요기를 흡수하는 마교. 고위험 지역 접근과 강력한 주술을 얻지만 정통파와 적대합니다.', entry: '적월교 거점에서 입교 의식', base: 'bone_market' },
  black_lotus: { name: '흑련회', type: '사교·비밀결사', desc: '정보·암시장·기억술을 다루는 비밀 결사. 잠입과 거래에 강합니다.', entry: '암시장 계약 체결', base: 'hidden_bazaar' },
  north_league: { name: '북령맹', type: '무림 정파 연맹', desc: '산문과 무력 문파의 연맹. 방어·호송·수련에 강하고 적월교와 전쟁 중입니다.', entry: '북령맹 산문에서 맹약 체결', base: 'iron_monastery' },
  river_alliance: { name: '수향연맹', type: '상단·수로', desc: '나루·상단·수로를 통제합니다. 이동과 교역에 강합니다.', entry: '구름나루에서 보증인 확보', base: 'river_ferry' },
  southern_remnant: { name: '남명회', type: '망국 유민·저항', desc: '남부 망국의 유민 집단. 생존·채집·유적 탐사에 능합니다.', entry: '잔불촌의 수호 의뢰 완료', base: 'ember_village' },
  mandate_court: { name: '천명원', type: '황실·천문', desc: '천문과 운명을 관리하는 황실 기관. 고위험 사건 기록을 열람합니다.', entry: '천문대의 관측 시험 통과', base: 'star_observatory' },
};
for (const [k, f] of Object.entries(MAJOR_FACTIONS)) f.base = GAMEDATA.factionHome?.[k]?.[0] || f.base;
registerNames(Object.entries(MAJOR_FACTIONS).map(([k, v]) => [k, v.name]));

export const foldPanel = (key, title, body, { ico, sum = '', dot = false, open = true, help = '', cls = '' } = {}) =>
  `<details class="panel fold pt-fold ${cls}" data-fold="${key}" ${foldOpen(key, open) ? 'open' : ''}><summary class="panel-head"><h2>${ico ? icon(ico, 16) : ''}${esc(title)}${sum ? ` <small class="muted">${esc(sum)}</small>` : ''}${dot ? '<i class="pt-dot"></i>' : ''}${help ? helpQ(help, title + ' 안내') : ''}</h2></summary><div class="panel-body">${body}</div></details>`;
export function foldOpen(k, d = true) { try { const v = localStorage.getItem('yh-fold-' + k); return v == null ? d : v !== '0'; } catch { return d; } }
document.addEventListener('toggle', e => { const d = e.target; if (d?.dataset?.fold) try { localStorage.setItem('yh-fold-' + d.dataset.fold, d.open ? '1' : '0'); } catch {} }, true);
export function panel(title, body, { ico, extra = '', cls = '', id = '' } = {}) {
  return `<section class="panel ${cls}" ${id ? `id="${id}"` : ''}><header class="panel-head"><h2>${ico ? icon(ico, 16) : ''}${esc(title)}</h2>${extra}</header><div class="panel-body">${body}</div></section>`;
}
export function itemsText(obj) {
  const e = Object.entries(obj || {}).filter(([, n]) => Number(n) > 0);
  return e.length ? e.map(([k, n]) => `${nameOf(k)} ×${n}`).join(', ') : '없음';
}
export function chip(text, kind = '') { return `<span class="chip ${kind}">${esc(text)}</span>`; }
export function danger(lv) {
  const n = Number(lv) || 0;
  return chip(`위험 ${n}`, n >= 7 ? 'bad' : n >= 4 ? 'warn' : 'ok');
}
export function loading(text = '불러오는 중…') { return `<div class="loading"><span class="spinner"></span>${esc(text)}</div>`; }
export function errorBox(msg) { return `<div class="empty error">${icon('close', 20)}<p>${esc(friendlyError(msg))}</p></div>`; }
export function currentRegion(mapSnap) {
  const c = store.character; if (!mapSnap || !c) return null;
  return (mapSnap.regions || []).find(r => r.region_id === mapSnap.current_region_id) || (mapSnap.regions || []).find(r => r.region_name === c.location) || null;
}
export { fmt };

let zones = null, zonesAt = 0, zonesFlight = null;
export async function safeZones() {
  if (zones && Date.now() - zonesAt < 600000) return zones;
  if (zonesFlight) return zonesFlight;
  zonesFlight = (async () => {
    const { data, error } = await db.from('world_map_regions').select('region_id,region_name,is_safe_zone,shop_name,has_stable,control_faction_id,territory_name,contested');
    if (error) { if (zones) return zones; throw new Error(error.message); }
    zones = new Map((data || []).map(r => [r.region_id, r])); zonesAt = Date.now();
    return zones;
  })().finally(() => { zonesFlight = null; });
  return zonesFlight;
}
export function zonesNow() { return zones; }
